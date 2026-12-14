open Nes
open Dancelor_common
open Components
open Html
open Utils

let (show_preview, set_show_preview) = S.create false
let flip_show_preview () = set_show_preview (not (S.value show_preview))

let editor =
  let open Bundle in
  group
    ~wrap: (fun (name, (short_name, (items, ()))) ->
      {Collection_form.name; short_name; items}
    )
    ~unwrap: (fun {Collection_form.name; short_name; items} ->
      (name, (short_name, (items, ())))
    )
    ~check: Collection_form.equal
    (
      Input.prepare_non_empty
        ~type_: Text
        ~label: "Name"
        ~placeholder: "eg. The Dusty Miller Collection"
        () ^::
      Input.prepare_option
        ~type_: Text
        ~label: "Short name"
        ~placeholder: "eg. Dusty Miller"
        ~serialise: id
        ~validate: (S.const % ok)
        () ^::
      Star.prepare
        ~label: "Items"
        (
          Selector.prepare
            ~label: "Item"
            ~make_descr: (const @@ lwt "FIXME entity description")
            ~make_result: (Tables.entity_row ?in_search: None ~permission_suffix: false)
            ~model_name: "entity"
            ~search: Api.entity_search
            ~id_to_yojson: Entity_id.to_yojson
            ~id_of_yojson: Entity_id.of_yojson
            ~serialise: Entity_row.to_id
            ~unserialise: (Api.call_or_option @@ Entity Entity_row)
            ()
        ) ^::
      nil
    )

let submit mode collection =
  let%lwt id =
    match mode with
    | Editor.Edit {With_id.id; _} -> Api.call_exn (Collection Update) id collection;%lwt lwt id
    | _ -> Api.call_exn (Collection Create) collection
  in
  lwt {With_id.id; form = collection}

let unsubmit = lwt % With_id.form

let create mode =
  (* FIXME: if [mode] is an edition, then we should [assert_can_update_public] *)
  (* FIXME: reintroduce the [?pre_body] explaining why the actor is allowed to
     edit; maybe just via a helper [assert_can_create_private]? *)
  Main_page.assert_can_create_public @@ fun () ->
  Editor.make_page
    ~key: "collection"
    ~icon: (Entity Collection)
    editor
    ~mode
    ~format: (Formatters.Collection.name % With_id.map Collection_form.to_name)
    ~href: (Endpoints.Page.href_collection % With_id.id)
    ~submit
    ~unsubmit

let add () =
  create Create_with_local_storage

let edit id =
  let%lwt form = Api.call_exn (Collection Get_form) id in
  create @@ Edit {With_id.id; form}
