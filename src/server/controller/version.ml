open Nes_unix
open Dancelor_common

module Log = (val Logs.src_log @@ Logs.Src.create "server.controller.version": Logs.LOG)

include Shared.Make_public(struct
  type tag = Version_tag.t
  type id = Version_id.t
  type row = Version_row.t
  type view = Version_view.t
  type form = Version_form.t
  type query = Version_query.t
  include Database.Version
end)

(* Legacy *)

(** Additionnally to the low-level permission system, version content is
    protected by copyright, so we check whether the composer or the publisher of
    the tune agree on this publication *)
let with_copyright_check env (version : Version_view.t) f =
  let actor_id = Environment.actor_id env in
  let%lwt connected = Shared.is_connected env in
  let%lwt composer_agrees =
    let%lwt composers = Lwt_list.map_p (Option.get <%> Database.Person.get_view % Person_name_with_details.id) version.tune.composers in
    let%lwt arrangers = Lwt_list.map_p (Option.get <%> Database.Person.get_view % Person_name.id) version.arrangers in
    lwt (
      composers <> [] (* there must be at least one composer to agree *)
      && List.for_all Person_view.composed_tunes_are_public composers
      && List.for_all Person_view.composed_tunes_are_public arrangers
    )
  in
  let%lwt publisher_agrees =
    let%lwt book_publisher_agrees =
      let book_editors_agree (book : Book_view.t) =
        let%lwt editors = Lwt_list.map_s (Option.get <%> Database.Person.get_view % Person_name.id) book.authors in
        lwt @@ List.exists Person_view.published_tunes_are_public editors
      in
      Lwt_list.filter_map_s
        (fun ({id; _}: Version_view.book_source) ->
          let%lwt book = Option.get <$> Database.Book.get_view ~actor_id id in
          if%lwt book_editors_agree book then
            lwt_some (Book_view.to_name book)
          else
            lwt_none
        )
        version.sources.books
    in
    let%lwt source_publisher_agrees =
      let source_editors_agree (source : Source_view.t) =
        let%lwt editors = Lwt_list.map_s (Option.get <%> Database.Person.get_view % Person_name.id) source.editors in
        lwt @@ List.exists Person_view.published_tunes_are_public editors
      in
      Lwt_list.filter_map_s
        (fun ({id; _}: Version_view.source_source) ->
          let%lwt source = Option.get <$> Database.Source.get_view id in
          if%lwt source_editors_agree source then
            lwt_some (Source_view.to_name source)
          else
            lwt_none
        )
        version.sources.sources
    in
    match book_publisher_agrees, source_publisher_agrees with
    | [], [] -> lwt_none
    | book :: _, _ -> lwt_some @@ Endpoints.Version.Book_publisher book
    | [], source :: _ -> lwt_some @@ Endpoints.Version.Source_publisher source
  in
  (* let's see if we have a reason to agree to showing this version's content;
     if the composer (and arranger) agrees, that's it; otherwise, if there is a
     book or a source and the publisher agrees, that's is; and finally, if we are
     connected, we get a pass (for now) *)
  let reason =
    if composer_agrees then
      Some Endpoints.Version.Composer_agrees
    else
      match publisher_agrees with
      | Some publisher_agrees -> Some (Endpoints.Version.Publisher_agrees publisher_agrees)
      | None ->
        if connected then
          Some Endpoints.Version.Connected
        else None
  in
  match reason with
  | None -> lwt Endpoints.Version.Protected
  | Some reason ->
    let%lwt payload = f () in
    lwt (Endpoints.Version.Granted {payload; reason})

let can_get_and_copyright_ok env (version : Version_view.t) =
  ((<>) Endpoints.Version.Protected) <$> with_copyright_check env version (const lwt_unit)

let get_view_for_tune env id =
  let views = Database.Version.get_views_for_tune id in
  let stream = (Lwt_stream.filter_s (can_get_and_copyright_ok env) % Lwt_stream.of_list) <$> views in
  let stream = Lwt_stream.flip_lwt stream in
  (* FIXME: some logic to choose a “good” version? *)
  match%lwt Lwt_stream.get stream with
  | Some version -> lwt @@ Endpoints.Version.Version_view_fallback.Found version
  | None -> (fun t -> Endpoints.Version.Version_view_fallback.Fallback t) <$> Tune.get_view env id

let content env id =
  Log.debug (fun m -> m "content %a" Id.pp' id);
  get_view env id >>= fun version ->
  with_copyright_check env version @@ fun () ->
  let%lwt content = Option.get <$> Database.Version.get_content version.id in
  lwt @@ Option.get @@ Version_content.lilypond ~kind: version.tune.kind ~key: version.key content

let build_pdf env id version_params rendering_params =
  Log.debug (fun m -> m "build_pdf %a" Id.pp' id);
  get_view env id >>= fun version ->
  with_copyright_check env version @@ fun () ->
  (* never show the headers for a simple version *)
  Job.prepare_and_register_job_and_file ~kind: "version-pdf" @@ fun () ->
  let rendering_params = Rendering_parameters.update ~show_headers: (const (some false)) rendering_params in
  let set_params = Set_parameters.make ?display_name: (Version_parameters.display_name version_params) () in
  let version_params = Version_parameters.set_display_name (NEString.of_string_exn " ") version_params in
  let%lwt version_form = Option.get <$> Database.Version.get_form version.id in
  let set = Model_to_renderer.versions_to_renderer_set (NEList.singleton (version_form, version_params)) set_params in
  let set_pdf_arg = Model_to_renderer.renderer_set_to_renderer_set_pdf_arg set rendering_params in
  Renderer.make_set_pdf set_pdf_arg

(** For use in {!Routine}. *)
let render_snippets ?version_params version =
  let tune = Model_to_renderer.version_to_renderer_tune ?version_params version in
  Renderer.make_tune_snippets tune

let register_snippets_job_gen make_renderer_tune =
  let%lwt svg_job_resp =
    Job.prepare_and_register_job_and_file ~kind: "version-snippets" (fun () ->
      Renderer.make_tune_svg (make_renderer_tune ())
    )
  in
  let%lwt ogg_job_resp =
    Job.prepare_and_register_job_and_file ~kind: "version-snippets" (fun () ->
      Renderer.make_tune_ogg (make_renderer_tune ())
    )
  in
  lwt @@
    match svg_job_resp, ogg_job_resp with
    | Already_succeeded svg_job_id, Already_succeeded ogg_job_id -> Endpoints.Job.Already_succeeded {Endpoints.Version.Snippet_ids.svg_job_id; ogg_job_id}
    | Registered svg_job_id, Already_succeeded ogg_job_id -> Registered {svg_job_id; ogg_job_id}
    | Already_succeeded svg_job_id, Registered ogg_job_id -> Registered {svg_job_id; ogg_job_id}
    | Registered svg_job_id, Registered ogg_job_id -> Registered {svg_job_id; ogg_job_id}

let register_snippets_job ?version_params version =
  register_snippets_job_gen @@ fun () ->
  Model_to_renderer.version_to_renderer_tune ?version_params version

let build_snippets env id version_params _rendering_params =
  Log.debug (fun m -> m "build_snippets %a" Id.pp' id);
  get_view env id >>= fun version ->
  with_copyright_check env version @@ fun () ->
  let%lwt version_form = Option.get <$> Database.Version.get_form version.id in
  register_snippets_job ~version_params version_form

let build_snippets' env version version_params _rendering_params =
  Log.debug (fun m -> m "build_snippets'");
  Shared.assert_can_create () env @@ fun _actor ->
  register_snippets_job ~version_params version

(* Dispatch *)

let dispatch : type a r. Environment.t -> (a, r Lwt.t, r) Endpoints.Version.t -> a = fun env endpoint ->
  match endpoint with
  | Get_row -> get_row env
  | Get_view -> get_view env
  | Get_form -> get_form env
  | Get_view_for_tune -> get_view_for_tune env
  | Content -> content env
  | Search -> search env
  | Create -> create env
  | Update -> update env
  | Delete -> delete env
  | Build_pdf -> build_pdf env
  | Build_snippets -> build_snippets env
  | Build_snippets' -> build_snippets' env
