open Nes
open Dancelor_common
open Names
open Sql_to_row
open Sql_to_view
open Sql_to_form
open Form_to_sql
open Utils

module Set_sql = Set_sql.Sqlgg(Sqlgg_postgresql)

let conceptor_rows_for db ~actor_id set_ids =
  let%lwt (conceptor_ids, conceptors_for) =
    with_collector @@ fun collect_conceptor_ids ->
    iter_to_get_list
      (Set_sql.conceptor_rows_for db ~set_ids)
      (fun k ~set_id ~id ->
        collect_conceptor_ids id;
        person_sql_to_row ~id ~k: (k set_id)
      )
  in
  let%lwt collections_for = collection_names_for_items db ~actor_id conceptor_ids in
  lwt @@ fun set_id ->
  List.map (fun conceptor -> conceptor ~collections_for) (conceptors_for set_id)

let content_for db ~actor_id set_ids =
  let%lwt (version_ids, (tune_ids, content_for)) =
    Utils.with_collector @@ fun collect_version_ids ->
    Utils.with_collector @@ fun collect_tune_ids ->
    iter_to_get_list
      (Set_sql.get_content_for db ~set_ids)
      (fun
          k
          ~set_id
          ~version_id
          ~tune_id
          ~disambiguation
          ~monolithic_bars
          ~monolithic_or_default_structure
          ~name
          ~kind
          ~version_parameter_transposition_semitones
          ~version_parameter_first_bar
          ~version_parameter_clef
          ~version_parameter_structure
          ~version_parameter_trivia
          ~version_parameter_display_name
          ~version_parameter_display_composer
        ->
        let params =
          Version_parameters.make
            ?transposition: (Option.map (Music.Transposition.from_semitones % Int64.to_int) version_parameter_transposition_semitones)
            ?first_bar: (Option.map Int64.to_int version_parameter_first_bar)
            ?clef: (Option.map Music.Clef.of_string version_parameter_clef)
            ?structure: (Option.map (Option.get % Version_parameters.maybe_structure_of_string % NEString.of_string_exn) version_parameter_structure)
            ?trivia: version_parameter_trivia
            ?display_name: (Option.map NEString.of_string_exn version_parameter_display_name)
            ?display_composer: (Option.map NEString.of_string_exn version_parameter_display_composer)
            ()
        in
        version_sql_to_row
          ~id: version_id
          ~tune_id
          ~disambiguation
          ~monolithic_bars
          ~monolithic_or_default_structure
          ~name
          ~kind
          ~k: (fun version_row ->
            collect_version_ids version_id;
            collect_tune_ids tune_id;
            k set_id (version_row, params)
          )
      )
  in
  let%lwt book_sources_for = book_source_names_for_versions db ~actor_id version_ids in
  let%lwt arrangers_for = Version.arranger_names_for db version_ids in
  let%lwt composers_for = Tune.composer_names_for db tune_ids in
  let%lwt collections_for = collection_names_for_items db ~actor_id version_ids in
  let%lwt tune_collections_for = collection_names_for_items db ~actor_id tune_ids in
  lwt (fun set_id ->
    List.map
      (
        Pair.map_fst @@ fun version ->
        version
          ~composers_for
          ~arrangers_for
          ~book_sources_for
          ~collections_for
          ~tune_collections_for
      )
      (content_for set_id)
  )

let get_row_for db ~actor_id ids : (Set_id.t -> Set_row.t option) Lwt.t =
  let%lwt row_for =
    iter_to_get_single
      (Set_sql.get_rows db ~ids ~actor_id)
      (fun k ~id ->
        set_sql_to_row
          ~id
          ~k: (k id)
      )
  in
  let%lwt book_sources_for = book_source_names_for_sets db ~actor_id ids in
  let%lwt versions_for = version_names_for_sets db ids in
  let%lwt conceptors_for = conceptor_names_for_sets db ids in
  let%lwt collections_for = collection_names_for_items db ~actor_id ids in
  lwt (fun id ->
    Option.map
      (fun row ->
        row
          ~book_sources_for
          ~collections_for
          ~conceptors_for
          ~versions_for
      )
      (row_for id)
  )

let get_view db ~actor_id id : Set_view.t option Lwt.t =
  let%lwt book_sources = (fun f -> f id) <$> book_source_names_for_sets db ~actor_id [id] in
  let%lwt collections = (fun f -> f id) <$> collection_names_for_items db ~actor_id [id] in
  let%lwt conceptors = (fun f -> f id) <$> conceptor_names_for_sets db [id] in
  let%lwt content = (fun f -> f id) <$> content_for db ~actor_id [id] in
  Set_sql.Single.get_view
    db
    ~actor_id
    ~id
    (
      set_sql_to_view
        ~conceptors
        ~content
        ~book_sources
        ~collections
        ~k: Fun.id
    )

let get_form db ~actor_id id : Set_form.t option Lwt.t =
  let%lwt conceptors = (fun f -> f id) <$> conceptor_rows_for db ~actor_id [id] in
  let%lwt contents = (fun f -> f id) <$> content_for db ~actor_id [id] in
  Set_sql.Single.get_form
    db
    ~actor_id
    ~id
    (set_sql_to_form ~conceptors ~contents ~k: With_id.form)

let search db ~actor_id query : (Set_row.t * float) list Lwt.t =
  let {common = {terms; collection}; specific = {conceptor; contains_version; contains_tune}} : Set_query.t = query in
  let%lwt (ids, rows) =
    with_collector @@ fun collect_ids ->
    Set_sql.List.search
      db
      ~actor_id
      ~terms
      ~collection: (Utils.option_to_sql collection)
      ~conceptor: (Utils.option_to_sql conceptor)
      ~contains_version: (Utils.option_to_sql contains_version)
      ~contains_tune: (Utils.option_to_sql contains_tune)
      (fun ~score ~id ->
        collect_ids id;
        set_sql_to_row
          ~id
          ~k: (Pair.snoc score)
      )
  in
  let%lwt book_sources_for = book_source_names_for_sets db ~actor_id ids in
  let%lwt versions_for = version_names_for_sets db ids in
  let%lwt conceptors_for = conceptor_names_for_sets db ids in
  let%lwt collections_for = collection_names_for_items db ~actor_id ids in
  lwt @@
    List.map
      (
        Pair.map_fst @@ fun row ->
        row
          ~book_sources_for
          ~collections_for
          ~conceptors_for
          ~versions_for
      )
      rows

let update_other_tables db ~set_id ~conceptors ~contents =
  ignore <$> Set_sql.delete_all_conceptors db ~set_id;%lwt
  Lwt_list.iter_s
    (fun conceptor ->
      ignore
      <$> Set_sql.add_one_conceptor
          db
          ~set_id
          ~conceptor_id: conceptor.Person_row.id
    )
    conceptors;%lwt
  ignore <$> Set_sql.delete_all_content db ~set_id;%lwt
  Lwt_list.iteri_s
    (fun index (version, params) ->
      ignore
      <$> Set_sql.add_one_content_item
          db
          ~set_id
          ~index: (Int64.of_int index)
          ~version_id: version.Version_row.id
          ~version_parameter_transposition_semitones: (Option.map (Int64.of_int % Music.Transposition.to_semitones) @@ Version_parameters.transposition params)
          ~version_parameter_first_bar: (Option.map Int64.of_int @@ Version_parameters.first_bar params)
          ~version_parameter_clef: (Option.map Music.Clef.to_string @@ Version_parameters.clef params)
          ~version_parameter_structure: (Option.map (NEString.to_string % Version_parameters.maybe_structure_to_string) @@ Version_parameters.structure params)
          ~version_parameter_trivia: (Version_parameters.trivia params)
          ~version_parameter_display_name: (Option.map NEString.to_string @@ Version_parameters.display_name params)
          ~version_parameter_display_composer: (Option.map NEString.to_string @@ Version_parameters.display_composer params)
    )
    contents

let create db ~owner_id set =
  let%lwt id = Entity.make_private db `Set owner_id in
  ignore <$> set_form_to_sql (Set_sql.create db) id set;%lwt
  update_other_tables db ~set_id: id ~conceptors: set.conceptors ~contents: set.contents;%lwt
  lwt id

let update db id set =
  Entity.touch db id;%lwt
  ignore <$> set_form_to_sql (fun ~id -> Set_sql.update db ~id) id set;%lwt
  update_other_tables db ~set_id: id ~conceptors: set.conceptors ~contents: set.contents

let delete db id =
  ignore <$> Set_sql.delete_all_conceptors db ~set_id: id;%lwt
  ignore <$> Set_sql.delete_all_content db ~set_id: id;%lwt
  ignore <$> Set_sql.delete db ~id;%lwt
  Entity.delete db id
