open Nes
open Dancelor_common
open Sql_to_name
open Sql_to_row
open Sql_to_view
open Sql_to_form
open Form_to_sql

module Set_sql = Set_sql.Sqlgg(Sqlgg_postgresql)

let collection_source_names_for db ~actor_id set_ids =
  let set_ids = match set_ids with `One_of ids -> `One_of (List.map Set_id.unsafe_to_any ids) | `All -> `All in
  Utils.fold_to_get_list
    (Set_sql.Fold.collection_source_names_for db ~actor_id ~item_ids: set_ids)
    (fun k ~item_id -> collection_sql_to_name ~k: (k @@ Set_id.unsafe_of_any item_id))

let collection_source_names_for_versions_of db ~actor_id set_ids =
  let set_ids = match set_ids with `One_of ids -> `One_of (List.map Set_id.unsafe_to_any ids) | `All -> `All in
  Utils.fold_to_get_list
    (Set_sql.Fold.collection_source_names_for_versions_of db ~actor_id ~set_ids)
    (fun k ~version_id ~item_id: _ -> collection_sql_to_name ~k: (k version_id))

let book_source_names_for db ~actor_id set_ids =
  Utils.fold_to_get_list
    (Set_sql.Fold.book_source_names_for db ~actor_id ~set_ids)
    (fun k ~set_id -> book_sql_to_name ~k: (k set_id))

let get_tune_composers_for db set_ids =
  Utils.fold_to_get_list
    (Set_sql.Fold.get_tune_composers_for db ~set_ids)
    (fun k ~tune_id -> person_sql_to_name ~k: (k tune_id))

let get_version_book_sources_for db ~actor_id set_ids =
  Utils.fold_to_get_list
    (Set_sql.Fold.get_version_book_sources_for db ~actor_id ~set_ids)
    (fun k ~version_id -> book_sql_to_name ~k: (k version_id))

let get_version_arrangers_for db set_ids =
  Utils.fold_to_get_list (Set_sql.Fold.get_version_arrangers_for db ~set_ids) (fun k ~version_id -> person_sql_to_name ~k: (k version_id))

let get_tunes_for db set_ids =
  Utils.fold_to_get_list (Set_sql.Fold.get_tunes_for db ~set_ids) (fun k ~set_id ~id -> version_sql_to_name ~id ~k: (k set_id))

let get_conceptors_for db set_ids =
  Utils.fold_to_get_list (Set_sql.Fold.get_conceptors_for db ~set_ids) (fun k ~set_id -> person_sql_to_name ~k: (k set_id))

let get_content_for db ~actor_id set_ids =
  let%lwt tune_composers_for = get_tune_composers_for db set_ids in
  let%lwt collection_sources_for = collection_source_names_for_versions_of db ~actor_id set_ids in
  let%lwt version_book_sources_for = get_version_book_sources_for db ~actor_id set_ids in
  let%lwt version_arrangers_for = get_version_arrangers_for db set_ids in
  Utils.fold_to_get_list
    (Set_sql.Fold.get_content_for db ~set_ids)
    (fun
        k
        ~set_id
        ~version_id
        ~tune_id
        ~version_disambiguation
        ~version_monolithic_bars
        ~version_monolithic_or_default_structure
        ~tune_name
        ~tune_kind
        ~version_parameter_transposition_semitones
        ~version_parameter_first_bar
        ~version_parameter_clef
        ~version_parameter_structure
        ~version_parameter_trivia
        ~version_parameter_display_name
        ~version_parameter_display_composer
      ->
      let version =
        version_sql_to_row
          ~id: version_id
          ~tune_id
          ~disambiguation: version_disambiguation
          ~monolithic_bars: version_monolithic_bars
          ~monolithic_or_default_structure: version_monolithic_or_default_structure
          ~tune_name
          ~tune_kind
          ~tune_composers: (tune_composers_for tune_id)
          ~collection_sources: (collection_sources_for version_id)
          ~book_sources: (version_book_sources_for version_id)
          ~arrangers: (version_arrangers_for version_id)
          ~k: Fun.id
      in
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
      k set_id (version, params)
    )

let get_row_for ~actor_id ids : (Set_id.t -> Set_row.t option) Lwt.t =
  Connection.with_ @@ fun db ->
  let%lwt collection_sources_for = collection_source_names_for db ~actor_id (`One_of ids) in
  let%lwt book_sources_for = book_source_names_for db ~actor_id (`One_of ids) in
  let%lwt tunes_for = get_tunes_for db (`One_of ids) in
  let%lwt conceptors_for = get_conceptors_for db (`One_of ids) in
  Utils.fold_to_get_single
    (Set_sql.Fold.get_rows db ~ids ~actor_id)
    (fun k ~id ->
      set_sql_to_row
        ~id
        ~collection_sources: (collection_sources_for id)
        ~book_sources: (book_sources_for id)
        ~tunes: (tunes_for id)
        ~conceptors: (conceptors_for id)
        ~k: (k id)
    )

let get_view ~actor_id id : Set_view.t option Lwt.t =
  Connection.with_ @@ fun db ->
  let%lwt collection_sources = (fun f -> f id) <$> collection_source_names_for db ~actor_id (`One_of [id]) in
  let%lwt book_sources = (fun f -> f id) <$> book_source_names_for db ~actor_id (`One_of [id]) in
  let%lwt conceptors = (fun f -> f id) <$> get_conceptors_for db (`One_of [id]) in
  let%lwt content = (fun f -> f id) <$> get_content_for db ~actor_id (`One_of [id]) in
  Set_sql.Single.get_view
    db
    ~actor_id
    ~id
    (set_sql_to_view ~conceptors ~content ~collection_sources ~book_sources ~k: Fun.id)

let get_form ~actor_id id : Set_form.t option Lwt.t =
  Connection.with_ @@ fun db ->
  let%lwt conceptors = (fun f -> f id) <$> get_conceptors_for db (`One_of [id]) in
  let%lwt contents = (fun f -> f id) <$> get_content_for db ~actor_id (`One_of [id]) in
  Set_sql.Single.get_form
    db
    ~actor_id
    ~id
    (set_sql_to_form ~conceptors ~contents ~k: With_id.form)

let search ~actor_id query : (Set_row.t * float) list Lwt.t =
  let {Query.common = {terms; collection}; specific = {Set_query.conceptor; contains_version; contains_tune}} = query in
  Connection.with_ @@ fun db ->
  let%lwt book_sources_for = book_source_names_for db ~actor_id `All in
  let%lwt tunes_for = get_tunes_for db `All in
  let%lwt conceptors_for = get_conceptors_for db `All in
  Set_sql.List.search
    db
    ~actor_id
    ~terms
    ~collection: (Utils.option_to_sql collection)
    ~conceptor: (Utils.option_to_sql conceptor)
    ~contains_version: (Utils.option_to_sql contains_version)
    ~contains_tune: (Utils.option_to_sql contains_tune)
    (fun ~score ~id ->
      set_sql_to_row
        ~id
        ~book_sources: (book_sources_for id)
        ~tunes: (tunes_for id)
        ~conceptors: (conceptors_for id)
        ~k: (Pair.snoc score)
    )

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
