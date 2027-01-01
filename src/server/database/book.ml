open Nes
open Dancelor_common
open Names
open Sql_to_row
open Sql_to_view
open Sql_to_form
open Form_to_sql
open Utils

module Book_sql = Book_sql.Sqlgg(Sqlgg_postgresql)

let author_names_for db book_ids =
  iter_to_get_list
    (Book_sql.author_names_for db ~book_ids)
    (fun k ~book_id -> person_sql_to_name ~k: (k book_id))

let author_rows_for db ~actor_id book_ids =
  let%lwt (author_ids, authors_for) =
    with_collector @@ fun collect_author_ids ->
    iter_to_get_list
      (Book_sql.author_rows_for db ~book_ids)
      (fun k ~book_id ~id ->
        collect_author_ids id;
        person_sql_to_row ~id ~k: (k book_id)
      )
  in
  let%lwt collections_for = collection_names_for_items db ~actor_id author_ids in
  lwt @@ fun book_id ->
  List.map (fun author -> author ~collections_for) (authors_for book_id)

let get_content_versions_for db ~actor_id book_ids =
  let%lwt (version_ids, (tune_ids, version_rows_for)) =
    with_collector @@ fun collect_version_ids ->
    with_collector @@ fun collect_tune_ids ->
    iter_to_get_list
      (Book_sql.get_content_versions_for db ~book_ids)
      (fun
          k
          ~book_id
          ~content_index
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
        collect_version_ids version_id;
        collect_tune_ids tune_id;
        let version_params =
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
          ~disambiguation
          ~monolithic_bars
          ~monolithic_or_default_structure
          ~tune_id
          ~name
          ~kind
          ~k: (fun version_row ->
            k (book_id, content_index) (version_row, version_params)
          )
      )
  in
  let%lwt composers_for = Tune.composer_names_for db tune_ids in
  let%lwt arrangers_for = Version.arranger_names_for db version_ids in
  let%lwt book_sources_for = book_source_names_for_versions db ~actor_id version_ids in
  let%lwt collections_for = collection_names_for_items db ~actor_id version_ids in
  let%lwt tune_collections_for = collection_names_for_items db ~actor_id tune_ids in
  lwt @@ fun book_id ->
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
    (version_rows_for book_id)

let get_contents_for ~actor_id db book_ids =
  let%lwt content_versions_for = get_content_versions_for ~actor_id db book_ids in
  let%lwt (dance_ids, (set_ids, contents_for)) =
    with_collector @@ fun collect_dance_ids ->
    with_collector @@ fun collect_set_ids ->
    iter_to_get_list
      (Book_sql.get_content_for db ~actor_id ~book_ids)
      (fun
          k
          ~book_id
          ~page_type
          ~index
          ~part_title
          ~dance_id
          ~dance_name
          ~dance_kind
          ~dance_disambiguation
          ~set_id
          ~set_name
          ~set_kind
          ~set_entity_is_public
          ~set_actor_role
          ~set_actor_group_id
          ~set_actor_group_name
          ~set_actor_is_omniscient_administrator
          ~set_parameter_display_name
          ~set_parameter_display_conceptor
          ~set_parameter_display_kind
          ~set_parameter_version_parameter_transposition_semitones
          ~set_parameter_version_parameter_first_bar
          ~set_parameter_version_parameter_clef
          ~set_parameter_version_parameter_structure
          ~set_parameter_version_parameter_trivia
          ~set_parameter_version_parameter_display_name
          ~set_parameter_version_parameter_display_composer
        ->
        let set_params =
          Set_parameters.make
            ?display_name: (Option.map NEString.of_string_exn set_parameter_display_name)
            ?display_conceptor: (Option.map NEString.of_string_exn set_parameter_display_conceptor)
            ?display_kind: (Option.map NEString.of_string_exn set_parameter_display_kind)
            ~every_version: (
              Version_parameters.make
                ?transposition: (Option.map (Music.Transposition.from_semitones % Int64.to_int) set_parameter_version_parameter_transposition_semitones)
                ?first_bar: (Option.map Int64.to_int set_parameter_version_parameter_first_bar)
                ?clef: (Option.map Music.Clef.of_string set_parameter_version_parameter_clef)
                ?structure: (Option.map (Option.get % Version_parameters.maybe_structure_of_string % NEString.of_string_exn) set_parameter_version_parameter_structure)
                ?trivia: set_parameter_version_parameter_trivia
                ?display_name: (Option.map NEString.of_string_exn set_parameter_version_parameter_display_name)
                ?display_composer: (Option.map NEString.of_string_exn set_parameter_version_parameter_display_composer)
                ()
            )
            ()
        in
        let dance =
          Option.flip_map dance_id @@ fun dance_id ->
          collect_dance_ids dance_id;
          dance_sql_to_row
            ~id: dance_id
            ~name: (Option.get dance_name)
            ~kind: (Option.get dance_kind)
            ~disambiguation: dance_disambiguation
            ~k: Fun.id
        in
        let set =
          Option.flip_map set_id @@ fun set_id ->
          collect_set_ids set_id;
          match set_entity_is_public, (* set_actor_role, *) set_actor_is_omniscient_administrator with
          | None, (* None, *) None -> Forbidden
          | Some set_entity_is_public, (* Some set_actor_role, *) Some set_actor_is_omniscient_administrator ->
            Allowed (
              set_sql_to_row
                ~id: set_id
                ~entity_is_public: set_entity_is_public
                ~actor_role: set_actor_role
                ~actor_group_id: set_actor_group_id
                ~actor_group_name: set_actor_group_name
                ~actor_is_omniscient_administrator: set_actor_is_omniscient_administrator
                ~name: (Option.get set_name)
                ~kind: (Option.get set_kind)
                ~k: Fun.id
            )
          | _ -> assert false
        in
        let page =
          match page_type with
          | `Part -> `Part (Option.get part_title)
          | `Dance_only -> `Dance (Option.get dance, `Dance_only)
          | `Dance_versions -> `Dance (Option.get dance, `Dance_versions (content_versions_for (book_id, index)))
          | `Dance_set -> `Dance (Option.get dance, `Dance_set (Option.get set, set_params))
          | `Versions -> `Versions (content_versions_for (book_id, index))
          | `Set -> `Set (Option.get set, set_params)
        in
        k book_id page
      )
  in
  let%lwt book_sources_for_dance = book_source_names_for_dances db ~actor_id dance_ids in
  let%lwt devisers_for_dance = deviser_names_for_dances db dance_ids in
  let%lwt collections_for_dance = collection_names_for_items db ~actor_id dance_ids in
  let%lwt versions_for_set = version_names_for_sets db set_ids in
  let%lwt book_sources_for_set = book_source_names_for_sets db ~actor_id set_ids in
  let%lwt conceptors_for_set = conceptor_names_for_sets db set_ids in
  let%lwt collections_for_set = collection_names_for_items db ~actor_id set_ids in
  lwt @@ fun book_id ->
  List.map
    (function
      | `Part title -> Book_view.Part title
      | `Dance (dance, dance_page) ->
        let dance =
          dance
            ~devisers_for: devisers_for_dance
            ~book_sources_for: book_sources_for_dance
            ~collections_for: collections_for_dance
        in
        Dance (
          dance,
          match dance_page with
          | `Dance_only -> Dance_only
          | `Dance_versions versions -> Dance_versions versions
          | `Dance_set (set, set_params) ->
            let set =
              map_allowed
                (fun set ->
                  set
                    ~book_sources_for: book_sources_for_set
                    ~collections_for: collections_for_set
                    ~conceptors_for: conceptors_for_set
                    ~versions_for: versions_for_set
                )
                set
            in
            Dance_set (set, set_params)
        )
      | `Versions versions -> Versions versions
      | `Set (set, set_params) ->
        let set =
          map_allowed
            (fun set ->
              set
                ~book_sources_for: book_sources_for_set
                ~collections_for: collections_for_set
                ~conceptors_for: conceptors_for_set
                ~versions_for: versions_for_set
            )
            set
        in
        Set (set, set_params)
    )
    (contents_for book_id)

let get_form_contents_for db ~actor_id book_ids =
  let%lwt content_versions_for = get_content_versions_for ~actor_id db book_ids in
  let%lwt (dance_ids, (set_ids, contents_for)) =
    with_collector @@ fun collect_dance_ids ->
    with_collector @@ fun collect_set_ids ->
    iter_to_get_list
      (Book_sql.get_content_for db ~actor_id ~book_ids)
      (fun
          k
          ~book_id
          ~page_type
          ~index
          ~part_title
          ~dance_id
          ~dance_name
          ~dance_kind
          ~dance_disambiguation
          ~set_id
          ~set_name
          ~set_kind
          ~set_entity_is_public
          ~set_actor_role
          ~set_actor_group_id
          ~set_actor_group_name
          ~set_actor_is_omniscient_administrator
          ~set_parameter_display_name
          ~set_parameter_display_conceptor
          ~set_parameter_display_kind
          ~set_parameter_version_parameter_transposition_semitones
          ~set_parameter_version_parameter_first_bar
          ~set_parameter_version_parameter_clef
          ~set_parameter_version_parameter_structure
          ~set_parameter_version_parameter_trivia
          ~set_parameter_version_parameter_display_name
          ~set_parameter_version_parameter_display_composer
        ->
        let set_params =
          Set_parameters.make
            ?display_name: (Option.map NEString.of_string_exn set_parameter_display_name)
            ?display_conceptor: (Option.map NEString.of_string_exn set_parameter_display_conceptor)
            ?display_kind: (Option.map NEString.of_string_exn set_parameter_display_kind)
            ~every_version: (
              Version_parameters.make
                ?transposition: (Option.map (Music.Transposition.from_semitones % Int64.to_int) set_parameter_version_parameter_transposition_semitones)
                ?first_bar: (Option.map Int64.to_int set_parameter_version_parameter_first_bar)
                ?clef: (Option.map Music.Clef.of_string set_parameter_version_parameter_clef)
                ?structure: (Option.map (Option.get % Version_parameters.maybe_structure_of_string % NEString.of_string_exn) set_parameter_version_parameter_structure)
                ?trivia: set_parameter_version_parameter_trivia
                ?display_name: (Option.map NEString.of_string_exn set_parameter_version_parameter_display_name)
                ?display_composer: (Option.map NEString.of_string_exn set_parameter_version_parameter_display_composer)
                ()
            )
            ()
        in
        let dance =
          Option.flip_map dance_id @@ fun dance_id ->
          collect_dance_ids dance_id;
          dance_sql_to_row
            ~id: dance_id
            ~name: (Option.get dance_name)
            ~kind: (Option.get dance_kind)
            ~disambiguation: dance_disambiguation
            ~k: Fun.id
        in
        let set =
          Option.flip_map set_id @@ fun set_id ->
          collect_set_ids set_id;
          match set_entity_is_public, (* set_actor_role, *) set_actor_is_omniscient_administrator with
          | None, (* None, *) None -> Forbidden
          | Some set_entity_is_public, (* Some set_actor_role, *) Some set_actor_is_omniscient_administrator ->
            Allowed (
              set_sql_to_row
                ~id: set_id
                ~entity_is_public: set_entity_is_public
                ~actor_role: set_actor_role
                ~actor_group_id: set_actor_group_id
                ~actor_group_name: set_actor_group_name
                ~actor_is_omniscient_administrator: set_actor_is_omniscient_administrator
                ~name: (Option.get set_name)
                ~kind: (Option.get set_kind)
                ~k: Fun.id
            )
          | _ -> assert false
        in
        let page =
          match page_type with
          | `Part -> `Part (NEString.of_string_exn @@ Option.get part_title)
          | `Dance_only -> `Dance (Option.get dance, `Dance_only)
          | `Dance_versions -> `Dance (Option.get dance, `Dance_versions (NEList.of_list_exn @@ content_versions_for (book_id, index)))
          | `Dance_set -> `Dance (Option.get dance, `Dance_set (get_allowed @@ Option.get set, set_params))
          | `Versions -> `Versions (NEList.of_list_exn @@ content_versions_for (book_id, index))
          | `Set -> `Set (get_allowed @@ Option.get set, set_params)
        in
        k book_id page
      )
  in
  let%lwt book_sources_for_dance = book_source_names_for_dances db ~actor_id dance_ids in
  let%lwt devisers_for_dance = deviser_names_for_dances db dance_ids in
  let%lwt collections_for_dance = collection_names_for_items db ~actor_id dance_ids in
  let%lwt versions_for_set = version_names_for_sets db set_ids in
  let%lwt book_sources_for_set = book_source_names_for_sets db ~actor_id set_ids in
  let%lwt conceptors_for_set = conceptor_names_for_sets db set_ids in
  let%lwt collections_for_set = collection_names_for_items db ~actor_id set_ids in
  lwt @@ fun book_id ->
  List.map
    (function
      | `Part title -> Book_form.Part title
      | `Dance (dance, dance_page) ->
        let dance =
          dance
            ~devisers_for: devisers_for_dance
            ~book_sources_for: book_sources_for_dance
            ~collections_for: collections_for_dance
        in
        Dance (
          dance,
          match dance_page with
          | `Dance_only -> Dance_only
          | `Dance_versions versions -> Dance_versions versions
          | `Dance_set (set, set_params) ->
            let set =
              set
                ~book_sources_for: book_sources_for_set
                ~collections_for: collections_for_set
                ~conceptors_for: conceptors_for_set
                ~versions_for: versions_for_set
            in
            Dance_set (set, set_params)
        )
      | `Versions versions -> Versions versions
      | `Set (set, set_params) ->
        let set =
          set
            ~book_sources_for: book_sources_for_set
            ~collections_for: collections_for_set
            ~conceptors_for: conceptors_for_set
            ~versions_for: versions_for_set
        in
        Set (set, set_params)
    )
    (contents_for book_id)

let get_row_for db ~actor_id ids : (Book_id.t -> Book_row.t option) Lwt.t =
  let%lwt row_for =
    iter_to_get_single
      (Book_sql.get_rows db ~ids ~actor_id)
      (fun k ~id -> book_sql_to_row ~id ~k: (k id))
  in
  let%lwt authors_for = author_names_for db ids in
  let%lwt collections_for = collection_names_for_items db ~actor_id ids in
  lwt @@ fun id -> Option.map (fun row -> row ~authors_for ~collections_for) (row_for id)

let get_view db ~actor_id id : Book_view.t option Lwt.t =
  let%lwt authors = (fun f -> f id) <$> author_names_for db [id] in
  let%lwt collections = (fun f -> f id) <$> collection_names_for_items db ~actor_id [id] in
  let%lwt contents = (fun f -> f id) <$> get_contents_for ~actor_id db [id] in
  Book_sql.Single.get_view db ~actor_id ~id (book_sql_to_view ~authors ~collections ~contents ~k: Fun.id)

let get_form db ~actor_id id : Book_form.t option Lwt.t =
  let%lwt authors = (fun f -> f id) <$> author_rows_for db ~actor_id [id] in
  let%lwt contents = (fun f -> f id) <$> get_form_contents_for db ~actor_id [id] in
  Book_sql.Single.get_form
    db
    ~actor_id
    ~id
    (book_sql_to_form ~authors ~contents ~k: With_id.form)

let search db ~actor_id query : (Book_row.t * float) list Lwt.t =
  let {
    Query.common = {terms; collection};
    specific = {Book_query.author; contains_version; contains_tune; contains_set}
  }
    =
    query
  in
  let%lwt (ids, rows) =
    with_collector @@ fun collect_ids ->
    Book_sql.List.search
      db
      ~actor_id
      ~terms
      ~collection: (option_to_sql collection)
      ~author: (option_to_sql author)
      ~contains_version: (option_to_sql contains_version)
      ~contains_tune: (option_to_sql contains_tune)
      ~contains_set: (option_to_sql contains_set)
      (fun ~score ~id ->
        collect_ids id;
        book_sql_to_row
          ~id
          ~k: (Pair.snoc score)
      )
  in
  let%lwt authors_for = author_names_for db ids in
  let%lwt collections_for = collection_names_for_items db ~actor_id ids in
  lwt @@ List.map (Pair.map_fst @@ fun row -> row ~authors_for ~collections_for) rows

let update_other_tables db ~book_id ~authors ~contents =
  ignore <$> Book_sql.delete_all_authors db ~book_id;%lwt
  Lwt_list.iter_s
    (fun author ->
      ignore
      <$> Book_sql.add_one_author
          db
          ~book_id
          ~author_id: author.Person_row.id
    )
    authors;%lwt
  ignore <$> Book_sql.delete_all_contents db ~book_id;%lwt
  ignore <$> Book_sql.delete_all_content_versions db ~book_id;%lwt
  Lwt_list.iteri_s
    (fun content_index page ->
      let (page_type, part_title, dance, set, set_params, versions_and_params) =
        match (page : Book_form.page) with
        | Part title -> (`Part, Some title, None, None, Set_parameters.none, [])
        | Dance (dance, Dance_only) -> (`Dance_only, None, Some dance, None, Set_parameters.none, [])
        | Dance (dance, Dance_versions versions_and_params) -> (`Dance_versions, None, Some dance, None, Set_parameters.none, NEList.to_list versions_and_params)
        | Dance (dance, Dance_set (set, set_params)) -> (`Dance_set, None, Some dance, Some set, set_params, [])
        | Versions versions_and_params -> (`Versions, None, None, None, Set_parameters.none, NEList.to_list versions_and_params)
        | Set (set, set_params) -> (`Set, None, None, Some set, set_params, [])
      in
      let set_version_params = Set_parameters.every_version set_params in
      ignore
      <$> Book_sql.add_one_content_item
          db
          ~book_id
          ~index: (Int64.of_int content_index)
          ~page_type
          ~part_title: (Option.map NEString.to_string part_title)
          ~dance_id: (Option.map Dance_row.id dance)
          ~set_id: (Option.map Set_row.id set)
          ~set_parameter_display_name: (Option.map NEString.to_string @@ Set_parameters.display_name set_params)
          ~set_parameter_display_conceptor: (Option.map NEString.to_string @@ Set_parameters.display_conceptor set_params)
          ~set_parameter_display_kind: (Option.map NEString.to_string @@ Set_parameters.display_kind set_params)
          ~set_parameter_version_parameter_transposition_semitones: (Option.map (Int64.of_int % Music.Transposition.to_semitones) @@ Version_parameters.transposition set_version_params)
          ~set_parameter_version_parameter_first_bar: (Option.map Int64.of_int @@ Version_parameters.first_bar set_version_params)
          ~set_parameter_version_parameter_clef: (Option.map Music.Clef.to_string @@ Version_parameters.clef set_version_params)
          ~set_parameter_version_parameter_structure: (Option.map (NEString.to_string % Version_parameters.maybe_structure_to_string) @@ Version_parameters.structure set_version_params)
          ~set_parameter_version_parameter_trivia: (Version_parameters.trivia set_version_params)
          ~set_parameter_version_parameter_display_name: (Option.map NEString.to_string @@ Version_parameters.display_name set_version_params)
          ~set_parameter_version_parameter_display_composer: (Option.map NEString.to_string @@ Version_parameters.display_composer set_version_params);%lwt
      Lwt_list.iteri_s
        (fun index (version, params) ->
          ignore
          <$> Book_sql.add_one_content_version
              db
              ~book_id
              ~content_index: (Int64.of_int content_index)
              ~index: (Int64.of_int index)
              ~version_id: (Version_row.id version)
              ~version_parameter_transposition_semitones: (Option.map (Int64.of_int % Music.Transposition.to_semitones) @@ Version_parameters.transposition params)
              ~version_parameter_first_bar: (Option.map Int64.of_int @@ Version_parameters.first_bar params)
              ~version_parameter_clef: (Option.map Music.Clef.to_string @@ Version_parameters.clef params)
              ~version_parameter_structure: (Option.map (NEString.to_string % Version_parameters.maybe_structure_to_string) @@ Version_parameters.structure params)
              ~version_parameter_trivia: (Version_parameters.trivia params)
              ~version_parameter_display_name: (Option.map NEString.to_string @@ Version_parameters.display_name params)
              ~version_parameter_display_composer: (Option.map NEString.to_string @@ Version_parameters.display_composer params)
        )
        versions_and_params
    )
    contents

let create db ~owner_id book =
  let%lwt id = Entity.make_private db `Book owner_id in
  ignore <$> book_form_to_sql (Book_sql.create db) id book;%lwt
  update_other_tables db ~book_id: id ~authors: book.authors ~contents: book.contents;%lwt
  lwt id

let update db id book =
  Entity.touch db id;%lwt
  ignore <$> book_form_to_sql (fun ~id -> Book_sql.update db ~id) id book;%lwt
  update_other_tables db ~book_id: id ~authors: book.authors ~contents: book.contents

let delete db id =
  ignore <$> Book_sql.delete_all_authors db ~book_id: id;%lwt
  ignore <$> Book_sql.delete_all_content_versions db ~book_id: id;%lwt
  ignore <$> Book_sql.delete_all_contents db ~book_id: id;%lwt
  ignore <$> Book_sql.delete db ~id;%lwt
  Entity.delete db id

let cover db id =
  match%lwt Option.join <$> Book_sql.get_cover db ~id with
  | None -> lwt_none
  | Some cover -> lwt_some @@ Postgresql.unescape_bytea cover
