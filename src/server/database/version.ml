open Nes
open Dancelor_common
open Names
open Sql_to_row
open Sql_to_view
open Sql_to_form
open Form_to_sql
open Utils

module Version_sql = Version_sql.Sqlgg(Sqlgg_postgresql)

let get_tune_extra_names_for db version_ids =
  iter_to_get_list
    (Version_sql.get_tune_extra_names_for db ~version_ids)
    (fun k ~tune_id ~extra_name -> k tune_id extra_name)

let devisers_for_dances_of db version_ids =
  iter_to_get_list
    (Version_sql.get_devisers_for_dances_of db ~version_ids)
    (fun k ~dance_id -> person_sql_to_name ~k: (k dance_id))

let get_tune_dances_for db ~actor_id version_ids =
  let%lwt (dance_ids, dances_for) =
    with_collector @@ fun collect_dance_ids ->
    iter_to_get_list
      (Version_sql.get_dances_for db ~version_ids)
      (fun k ~tune_id ~id ->
        collect_dance_ids id;
        dance_sql_to_row
          ~id
          ~k: (k tune_id)
      )
  in
  let%lwt book_sources_for = book_source_names_for_dances db ~actor_id dance_ids in
  let%lwt devisers_for = devisers_for_dances_of db version_ids in
  let%lwt collections_for = collection_names_for_items db ~actor_id dance_ids in
  lwt @@ fun version_id ->
  List.map
    (fun dance -> dance ~devisers_for ~book_sources_for ~collections_for)
    (dances_for version_id)

let get_tune_composers_with_details_for db version_ids =
  iter_to_get_list
    (Version_sql.get_tune_composers_with_details_for db ~version_ids)
    (fun k ~tune_id -> person_sql_to_name_with_details ~k: (k tune_id))

let book_source_names_for db ~actor_id version_ids =
  iter_to_get_list
    (Version_sql.book_source_names_for_versions db ~actor_id ~version_ids)
    (fun k ~version_id -> book_sql_to_name ~k: (k version_id))

let get_book_sources_with_details_for db ~actor_id version_ids =
  iter_to_get_list
    (Version_sql.get_book_sources_with_details_for db ~actor_id ~version_ids)
    (fun k ~version_id -> source_sql_to_book_name_with_details ~k: (k version_id))

let arranger_names_for db version_ids =
  iter_to_get_list
    (Version_sql.arranger_names_for db ~version_ids)
    (fun k ~version_id -> person_sql_to_name ~k: (k version_id))

let arranger_rows_for db ~actor_id version_ids =
  let%lwt (arranger_ids, arrangers_for) =
    with_collector @@ fun collect_arranger_ids ->
    iter_to_get_list
      (Version_sql.arranger_rows_for db ~version_ids)
      (fun k ~version_id ~id ->
        collect_arranger_ids id;
        person_sql_to_row ~id ~k: (k version_id)
      )
  in
  let%lwt collections_for = collection_names_for_items db ~actor_id arranger_ids in
  lwt @@ fun version_id ->
  List.map (fun arranger -> arranger ~collections_for) (arrangers_for version_id)

let get_other_versions_for db ~actor_id version_ids =
  let%lwt book_sources_for =
    iter_to_get_list
      (Version_sql.get_book_sources_for_other_versions_of db ~actor_id ~version_ids)
      (fun k ~version_id -> book_sql_to_name ~k: (k version_id))
  in
  let%lwt arrangers_for =
    iter_to_get_list
      (Version_sql.get_arrangers_for_other_versions_of db ~version_ids)
      (fun k ~version_id -> person_sql_to_name ~k: (k version_id))
  in
  let%lwt (other_version_ids, other_versions_for) =
    with_collector @@ fun collect_ids ->
    iter_to_get_list
      (Version_sql.get_other_versions_for db ~version_ids)
      (fun k ~this_version_id ~id ~tune_id: _ ->
        collect_ids id;
        tune_sql_to_version_row_without_tune
          ~id
          ~arrangers: (arrangers_for id)
          ~book_sources: (book_sources_for id)
          ~k: (k this_version_id)
      )
  in
  let%lwt collections_for = collection_names_for_items db ~actor_id other_version_ids in
  lwt @@ fun version_id ->
  List.map
    (fun other_version -> other_version ~collections_for)
    (other_versions_for version_id)

let destructured_parts_for =
  let check_destructured_parts =
    (* NOTE: A bit weird: on the OCaml side, part names are implicit and just come
       from the order in the list, while in SQL we store the part name/number. SQL
       sorts for us, but now we need to check that they correspond. *)
    List.mapi (fun i (part, voices) ->
      if Version_content.Part_name.to_int part <> i then assert false
      else voices
    )
  in
  fun db version_ids ->
    let%lwt get_list =
      iter_to_get_list
        (Version_sql.destructured_parts_for db ~version_ids)
        (fun k ~version_id ~part ~melody ~chords ->
          k version_id (
            Option.get (Version_content.Part_name.of_string part),
            {Version_content.Voices.melody; chords}
          )
        )
    in
    lwt (check_destructured_parts % get_list)

let destructured_transitions_for db version_ids =
  iter_to_get_list
    (Version_sql.destructured_transitions_for db ~version_ids)
    (fun k ~version_id ~from_parts ~to_parts ~melody ~chords ->
      k version_id (
        Option.get (Version_content.Part_name.opens_of_string from_parts),
        Option.get (Version_content.Part_name.opens_of_string to_parts),
        {Version_content.Voices.melody; chords}
      )
    )

let get_row_for db ~actor_id ids : (Version_id.t -> Version_row.t option) Lwt.t =
  let%lwt (tune_ids, row_for) =
    with_collector @@ fun collect_tune_ids ->
    iter_to_get_single
      (Version_sql.get_rows db ~ids)
      (fun k ~id ~tune_id ->
        collect_tune_ids tune_id;
        version_sql_to_row
          ~id
          ~tune_id
          ~k: (k id)
      )
  in
  let%lwt composers_for = Tune.composer_names_for db tune_ids in
  let%lwt book_sources_for = book_source_names_for db ~actor_id ids in
  let%lwt arrangers_for = arranger_names_for db ids in
  let%lwt collections_for = collection_names_for_items db ~actor_id ids in
  let%lwt tune_collections_for = collection_names_for_items db ~actor_id tune_ids in
  lwt (fun id ->
    Option.map
      (fun version ->
        version
          ~composers_for
          ~arrangers_for
          ~book_sources_for
          ~collections_for
          ~tune_collections_for
      )
      (row_for id)
  )

let get_view db ~actor_id id : Version_view.t option Lwt.t =
  let%lwt tune_extra_names_for = get_tune_extra_names_for db [id] in
  let%lwt tune_dances_for = get_tune_dances_for db ~actor_id [id] in
  let%lwt other_versions_for = get_other_versions_for db ~actor_id [id] in
  let%lwt composers_for = get_tune_composers_with_details_for db [id] in
  let%lwt arrangers_for = arranger_names_for db [id] in
  let%lwt book_sources_for = get_book_sources_with_details_for db ~actor_id [id] in
  let%lwt collections_for = collection_names_for_items db ~actor_id [id] in
  let%lwt (tune_ids, view) =
    with_collector @@ fun collect_tune_ids ->
    Version_sql.Single.get_view
      db
      ~id
      (fun ~id ~tune_id ->
        collect_tune_ids tune_id;
        version_sql_to_view
          ~id
          ~tune_id
          ~tune_extra_names: (tune_extra_names_for tune_id)
          ~tune_dances: (tune_dances_for tune_id)
          ~k: Fun.id
          ~composers_for
          ~other_versions_for
          ~book_sources_for
          ~arrangers_for
          ~collections_for
      )
  in
  let%lwt tune_collections_for = collection_names_for_items db ~actor_id tune_ids in
  lwt @@ Option.flip_map view @@ fun view -> view ~tune_collections_for

let get_views_for_tune db ~actor_id tune_id =
  let%lwt tune_extra_names = (fun f -> f tune_id) <$> Tune.extra_names_for db [tune_id] in
  let%lwt tune_dances = (fun f -> f tune_id) <$> Tune.dance_rows_for db ~actor_id [tune_id] in
  let%lwt version_ids, views =
    with_collector @@ fun collect_version_ids ->
    Version_sql.List.get_views_for_tune
      db
      ~tune_id
      (fun ~id ~tune_id ->
        collect_version_ids id;
        version_sql_to_view
          ~id
          ~tune_id
          ~tune_extra_names
          ~tune_dances
          ~k: Fun.id
      )
  in
  let%lwt other_versions_for = get_other_versions_for db ~actor_id version_ids in
  let%lwt composers_for = get_tune_composers_with_details_for db version_ids in
  let%lwt arrangers_for = arranger_names_for db version_ids in
  let%lwt book_sources_for = get_book_sources_with_details_for db ~actor_id version_ids in
  let%lwt collections_for = collection_names_for_items db ~actor_id version_ids in
  let%lwt tune_collections_for = collection_names_for_items db ~actor_id [tune_id] in
  lwt @@
    List.map
      (fun view ->
        view
          ~composers_for
          ~other_versions_for
          ~book_sources_for
          ~arrangers_for
          ~collections_for
          ~tune_collections_for
      )
      views

let get_form db ~actor_id id : Version_form.t option Lwt.t =
  let%lwt destructured_parts = (fun f -> f id) <$> destructured_parts_for db (Some [id]) in
  let%lwt destructured_transitions = (fun f -> f id) <$> destructured_transitions_for db (Some [id]) in
  let%lwt (tune_ids, form) =
    with_collector @@ fun collect_tune_ids ->
    Version_sql.Single.get_form
      db
      ~id
      (fun ~id ~tune_id ->
        collect_tune_ids tune_id;
        version_sql_to_form
          ~id
          ~tune_id
          ~destructured_parts
          ~destructured_transitions
          ~k: (fun version_form ->
            (fun
                ~composers_for
                ~arrangers_for
                ~tune_collections_for
              ->
              With_id.form (version_form ~composers_for ~arrangers_for ~tune_collections_for)
            )
          )
      )
  in
  let%lwt arrangers_for = arranger_rows_for db ~actor_id [id] in
  let%lwt composers_for = Tune.composer_names_for db tune_ids in
  let%lwt tune_collections_for = collection_names_for_items db ~actor_id tune_ids in
  lwt @@
    Option.flip_map form (fun form ->
      form
        ~composers_for
        ~arrangers_for
        ~tune_collections_for
    )

let unsafe_get_all_forms db : (Version_id.t, Version_form.t) With_id.t list Lwt.t =
  let%lwt destructured_parts_for = destructured_parts_for db None in
  let%lwt destructured_transitions_for = destructured_transitions_for db None in
  let%lwt (version_ids, (tune_ids, forms)) =
    with_collector @@ fun collect_version_ids ->
    with_collector @@ fun collect_tune_ids ->
    Version_sql.List.get_all_forms db (fun ~id ~tune_id ->
      collect_version_ids id;
      collect_tune_ids tune_id;
      version_sql_to_form
        ~id
        ~tune_id
        ~destructured_parts: (destructured_parts_for id)
        ~destructured_transitions: (destructured_transitions_for id)
        ~k: Fun.id
    )
  in
  let%lwt composers_for = Tune.composer_names_for db tune_ids in
  let%lwt arrangers_for = arranger_rows_for db ~actor_id: None version_ids in
  let%lwt tune_collections_for = collection_names_for_items db ~actor_id: None tune_ids in
  lwt @@ List.map (fun form -> form ~composers_for ~arrangers_for ~tune_collections_for) forms

let get_content db ~actor_id: _ id : Version_content.t option Lwt.t =
  let%lwt destructured_parts = (fun f -> f id) <$> destructured_parts_for db (Some [id]) in
  let%lwt destructured_transitions = (fun f -> f id) <$> destructured_transitions_for db (Some [id]) in
  Version_sql.Single.get_content db ~id (fun ~id: _ ~monolithic_lilypond ~monolithic_bars ~monolithic_or_default_structure ~destructured_as_2_4 ->
    match (monolithic_lilypond, monolithic_bars), (destructured_parts, destructured_transitions), monolithic_or_default_structure with
    | (None, None), ([], []), None ->
      Version_content.No_content
    | (Some lilypond, Some bars), ([], []), Some structure ->
      Monolithic {
        lilypond;
        bars = Int64.to_int bars;
        structure = Option.get (Version_content.Structure.of_string (NEString.of_string_exn structure));
      }
    | (None, None), (parts, transitions), Some default_structure ->
      (
        match NEList.of_list parts with
        | None -> assert false
        | Some parts ->
          Destructured {
            parts;
            transitions;
            default_structure = Option.get (Version_content.Structure.of_string (NEString.of_string_exn default_structure));
            as_2_4 = destructured_as_2_4;
          }
      )
    | _ -> assert false
  )

let search db ~actor_id query : (Version_row.t * float) list Lwt.t =
  let {Query.common = {terms; collection}; specific = {Version_query.tune; key}} = query in
  let%lwt (version_ids, (tune_ids, results)) =
    with_collector @@ fun collect_version_ids ->
    with_collector @@ fun collect_tune_ids ->
    Version_sql.List.search
      db
      ~terms
      ~collection: (option_to_sql collection)
      ~key: (Option.map (List.map Music.Key.to_string) key)
      ~tune_kind: tune.kind
      ~composer: (option_to_sql tune.composer)
      (fun ~score ~id ~tune_id ->
        collect_version_ids id;
        collect_tune_ids tune_id;
        version_sql_to_row
          ~id
          ~tune_id
          ~k: (Pair.snoc score)
      )
  in
  let%lwt composers_for = Tune.composer_names_for db tune_ids in
  let%lwt arrangers_for = arranger_names_for db version_ids in
  let%lwt book_sources_for = book_source_names_for_versions db ~actor_id version_ids in
  let%lwt collections_for = collection_names_for_items db ~actor_id version_ids in
  let%lwt tune_collections_for = collection_names_for_items db ~actor_id tune_ids in
  lwt @@
    List.map
      (
        Pair.map_fst @@ fun row ->
        row
          ~composers_for
          ~arrangers_for
          ~book_sources_for
          ~collections_for
          ~tune_collections_for
      )
      results

let update_other_tables db ~version_id ~arrangers ~content =
  ignore <$> Version_sql.delete_all_arrangers db ~version_id;%lwt
  Lwt_list.iter_s
    (fun arranger ->
      ignore <$> Version_sql.add_one_arranger db ~version_id ~arranger_id: arranger.Person_row.id
    )
    arrangers;%lwt
  ignore <$> Version_sql.delete_all_destructured_parts db ~version_id;%lwt
  ignore <$> Version_sql.delete_all_destructured_transitions db ~version_id;%lwt
  (
    match content with
    | Version_content.No_content | Monolithic _ -> lwt_unit
    | Destructured {parts; transitions; default_structure = _; as_2_4 = _} ->
      Lwt_list.iteri_s
        (fun part {Version_content.Voices.melody; chords} ->
          ignore
          <$> Version_sql.add_one_destructured_part
              db
              ~version_id
              ~part: Version_content.Part_name.(to_string @@ of_int part)
              ~melody
              ~chords
        )
        (NEList.to_list parts);%lwt
      Lwt_list.iter_s
        (fun (from_parts, to_parts, {Version_content.Voices.melody; chords}) ->
          ignore
          <$> Version_sql.add_one_destructured_transition
              db
              ~version_id
              ~from_parts: (Version_content.Part_name.opens_to_string from_parts)
              ~to_parts: (Version_content.Part_name.opens_to_string to_parts)
              ~melody
              ~chords
        )
        transitions
  )

let create db ~owner_id version =
  let%lwt id = ignore owner_id; Entity.make_public db `Version in
  ignore <$> version_form_to_sql (Version_sql.create db) id version;%lwt
  update_other_tables db ~version_id: id ~arrangers: version.arrangers ~content: version.content;%lwt
  lwt id

let update db id version =
  Entity.touch db id;%lwt
  ignore <$> version_form_to_sql (fun ~id -> Version_sql.update db ~id) id version;%lwt
  update_other_tables db ~version_id: id ~arrangers: version.arrangers ~content: version.content

let delete db id =
  ignore <$> Version_sql.delete_all_arrangers db ~version_id: id;%lwt
  ignore <$> Version_sql.delete_all_destructured_parts db ~version_id: id;%lwt
  ignore <$> Version_sql.delete_all_destructured_transitions db ~version_id: id;%lwt
  ignore <$> Version_sql.delete db ~id;%lwt
  Entity.delete db id
