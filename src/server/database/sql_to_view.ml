open Nes
open Dancelor_common
open Sql_to_row

let user_sql_to_view
    ~id
    ~username
    ~full_name
    ~joined
    ~groups
    ~collections
    ~(k : User_view.t -> 'w)
    : 'w
  =
  k {
    id;
    username = Username.of_string_exn username;
    full_name;
    joined = Partial_date.(strip_day % of_timestamp) @@ Time.to_timestamp joined;
    groups;
    sources = collections;
  }

let group_sql_to_view
    ~id
    ~name
    ~members
    ~description
    ~collections
    ~(k : Group_view.t -> 'w)
    : 'w
  =
  k {
    id;
    name;
    members;
    description;
    sources = collections;
  }

let person_sql_to_view
    ~id
    ~name
    ~copyright_name
    ~scddb_id
    ~composed_tunes_are_public
    ~published_tunes_are_public
    ~collections
    ~(k : Person_view.t -> 'w)
    : 'w
  =
  k {
    id;
    name;
    copyright_name;
    scddb_id = Option.map Int64.to_int scddb_id;
    composed_tunes_are_public;
    published_tunes_are_public;
    sources = collections;
  }

let dance_sql_to_view
    ~id
    ~name
    ~extra_names
    ~kind
    ~devisers
    ~scddb_id
    ~disambiguation
    ~date
    ~two_chords
    ~tunes
    ~collections
    ~book_sources
    ~(k : Dance_view.t -> 'w)
    : 'w
  =
  k {
    id;
    name;
    extra_names;
    kind = Kind.Dance.of_string kind;
    devisers;
    scddb_id = Option.map Int64.to_int scddb_id;
    disambiguation;
    date = Option.map (Option.get % Partial_date.from_string) date;
    two_chords;
    tunes;
    sources = {
      collections;
      books = book_sources;
    };
  }

let tune_sql_to_version_row_without_tune
    ~id
    ~book_sources
    ~disambiguation
    ~arrangers
    ~monolithic_bars
    ~monolithic_or_default_structure
    ~(k :
      (collections_for: (Version_id.t -> Collection_name.t list) ->
      Tune_view.version_row_without_tune) ->
      'w
    )
    : 'w
  =
  let content : Version_row.content =
    match (monolithic_bars, monolithic_or_default_structure) with
    | (None, None) -> No_content
    | (None, Some _default_structure) -> Destructured
    | (Some bars, Some structure) ->
      Monolithic {
        bars = Int64.to_int bars;
        structure = Option.get (Version_content.Structure.of_string (NEString.of_string_exn structure));
      }
    | _ -> assert false
  in
  k @@ fun ~collections_for ->
  {
    id;
    sources = {
      collections = collections_for id;
      books = book_sources;
    };
    disambiguation;
    arrangers;
    content;
  }

let tune_sql_to_view
    ~id
    ~name
    ~extra_names
    ~kind
    ~composers
    ~dances
    ~remark
    ~scddb_id
    ~date
    ~versions
    ~collections
    ~(k : Tune_view.t -> 'w)
    : 'w
  =
  k {
    id;
    name;
    extra_names;
    kind;
    composers;
    dances;
    remark;
    scddb_id = Option.map Int64.to_int scddb_id;
    date = Option.map (Option.get % Partial_date.from_string) date;
    versions;
    sources = collections;
  }

let version_sql_to_view
    ~id
    ~tune_id
    ~disambiguation
    ~key
    ~remark
    ~monolithic_bars
    ~monolithic_or_default_structure
    ~tune_name
    ~tune_kind
    ~tune_extra_names
    ~tune_dances
    ~tune_remark
    ~tune_scddb_id
    ~tune_date
    ~(k :
      (composers_for: (Tune_id.t -> Person_name_with_details.t list) ->
      other_versions_for: (Version_id.t -> Tune_view.version_row_without_tune list) ->
      book_sources_for: (Version_id.t -> Source_names.book_name_with_details list) ->
      arrangers_for: (Version_id.t -> Person_name.t list) ->
      collections_for: (Version_id.t -> Collection_name.t list) ->
      tune_collections_for: (Tune_id.t -> Collection_name.t list) ->
      Version_view.t) ->
      'w
    )
    : 'w
  =
  let content : Version_view.content =
    match (monolithic_bars, monolithic_or_default_structure) with
    | (None, None) -> No_content
    | (None, Some default_structure) ->
      Destructured {
        default_structure =
        Option.get (Version_content.Structure.of_string (NEString.of_string_exn default_structure));
      }
    | (Some bars, Some structure) ->
      Monolithic {
        bars = Int64.to_int bars;
        structure = Option.get (Version_content.Structure.of_string (NEString.of_string_exn structure));
      }
    | _ -> assert false
  in
  k @@ fun ~composers_for ~other_versions_for ~book_sources_for ~arrangers_for ~collections_for ~tune_collections_for ->
  {
    id;
    tune =
    tune_sql_to_view
      ~id: tune_id
      ~name: tune_name
      ~extra_names: tune_extra_names
      ~kind: tune_kind
      ~composers: (composers_for tune_id)
      ~dances: tune_dances
      ~remark: tune_remark
      ~scddb_id: tune_scddb_id
      ~date: tune_date
      ~versions: (other_versions_for id)
      ~collections: (tune_collections_for tune_id)
      ~k: Fun.id;
    key = Music.Key.of_string key;
    sources = {
      collections = collections_for id;
      books = book_sources_for id;
    };
    remark;
    disambiguation;
    arrangers = arrangers_for id;
    content;
  }

let set_sql_to_view
    ~id
    ~entity_is_public
    ~actor_role
    ~actor_group_id
    ~actor_group_name
    ~actor_is_omniscient_administrator
    ~name
    ~kind
    ~conceptors
    ~content
    ~order
    ~remark
    ~collections
    ~book_sources
    ~(k : Set_view.t -> 'w)
    : 'w
  =
  k {
    id;
    name;
    kind = Kind.Dance.of_string kind;
    conceptors;
    content; (* (Version_row.t * Model_builder.Core.Version_parameters.t) list *)
    order = Set_order.of_string order;
    remark;
    permission = sql_to_permission ~entity_is_public ~actor_role ~actor_group_id ~actor_group_name ~actor_is_omniscient_administrator;
    sources = {
      collections;
      books = book_sources;
    };
  }

let book_sql_to_view
    ~id
    ~entity_is_public
    ~actor_role
    ~actor_group_id
    ~actor_group_name
    ~actor_is_omniscient_administrator
    ~name
    ~short_name
    ~description
    ~date
    ~authors
    ~contents
    ~remark
    ~scddb_id
    ~is_source
    ~has_cover
    ~collections
    ~(k : Book_view.t -> 'w)
    : 'w
  =
  k {
    id;
    name;
    short_name;
    description;
    date = Option.map (Option.get % Partial_date.from_string) date;
    authors;
    contents;
    remark;
    scddb_id = Option.map Int64.to_int scddb_id;
    is_source;
    has_cover;
    warnings = [];
    permission = sql_to_permission ~entity_is_public ~actor_role ~actor_group_id ~actor_group_name ~actor_is_omniscient_administrator;
    sources = collections;
  }

let collection_sql_to_view
    ~id
    ~entity_is_public
    ~actor_role
    ~actor_group_id
    ~actor_group_name
    ~actor_is_omniscient_administrator
    ~name
    ~short_name
    ~collections
    ~(k : Collection_view.t -> 'w)
    : 'w
  =
  k {
    id;
    name;
    short_name;
    permission = sql_to_permission ~entity_is_public ~actor_role ~actor_group_id ~actor_group_name ~actor_is_omniscient_administrator;
    sources = collections;
  }
