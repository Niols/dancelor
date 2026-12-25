open Nes
open Dancelor_common
open Sql_to_row

let user_sql_to_view
    ~id
    ~username
    ~full_name
    ~joined
    ~groups
    ~collection_sources
    ~(k : User_view.t -> 'w)
    : 'w
  =
  k {
    id;
    username = Username.of_string_exn username;
    full_name;
    joined = Partial_date.(strip_day % of_timestamp) @@ Time.to_timestamp joined;
    groups;
    sources = {collections = collection_sources};
  }

let group_sql_to_view
    ~id
    ~name
    ~members
    ~description
    ~collection_sources
    ~(k : Group_view.t -> 'w)
    : 'w
  =
  k {
    id;
    name;
    members;
    description;
    sources = {collections = collection_sources};
  }

let person_sql_to_view
    ~id
    ~collection_sources
    ~name
    ~copyright_name
    ~scddb_id
    ~composed_tunes_are_public
    ~published_tunes_are_public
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
    sources = {collections = collection_sources};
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
    ~collection_sources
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
      collections = collection_sources;
      books = book_sources;
    };
  }

let tune_sql_to_version_row_without_tune
    ~id
    ~collection_sources
    ~book_sources
    ~disambiguation
    ~arrangers
    ~monolithic_bars
    ~monolithic_or_default_structure
    ~(k : Tune_view.version_row_without_tune -> 'w)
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
  k {
    id;
    sources = {
      collections = collection_sources;
      books = book_sources;
    };
    disambiguation;
    arrangers;
    content;
  }

let tune_sql_to_view
    ~id
    ~collection_sources
    ~name
    ~extra_names
    ~kind
    ~composers
    ~dances
    ~remark
    ~scddb_id
    ~date
    ~versions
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
    sources = {collections = collection_sources};
  }

let version_sql_to_view
    ~id
    ~tune_id
    ~disambiguation
    ~key
    ~remark
    ~monolithic_bars
    ~monolithic_or_default_structure
    ~collection_sources
    ~book_sources
    ~arrangers
    ~tune_name
    ~tune_kind
    ~tune_extra_names
    ~tune_dances
    ~tune_composers
    ~tune_versions
    ~tune_remark
    ~tune_scddb_id
    ~tune_date
    ~tune_collection_sources
    ~(k : Version_view.t -> 'w)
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
  k {
    id;
    tune =
    tune_sql_to_view
      ~id: tune_id
      ~name: tune_name
      ~extra_names: tune_extra_names
      ~kind: tune_kind
      ~composers: tune_composers
      ~dances: tune_dances
      ~remark: tune_remark
      ~scddb_id: tune_scddb_id
      ~date: tune_date
      ~versions: tune_versions
      ~collection_sources: tune_collection_sources
      ~k: Fun.id;
    key = Music.Key.of_string key;
    sources = {
      collections = collection_sources;
      books = book_sources;
    };
    remark;
    disambiguation;
    arrangers;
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
    ~collection_sources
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
      collections = collection_sources;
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
    ~collection_sources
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
    sources = {collections = collection_sources};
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
    ~collection_sources
    ~(k : Collection_view.t -> 'w)
    : 'w
  =
  k {
    id;
    name;
    short_name;
    permission = sql_to_permission ~entity_is_public ~actor_role ~actor_group_id ~actor_group_name ~actor_is_omniscient_administrator;
    sources = {collections = collection_sources};
  }
