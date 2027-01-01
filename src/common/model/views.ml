open Nes
open Ids
open Names
open Rows

type 'a or_forbidden =
  | Forbidden
  | Allowed of 'a
[@@deriving eq, yojson]

let get_allowed = function
  | Allowed x -> x
  | Forbidden -> failwith "get_allowed"

let map_allowed f = function
  | Allowed x -> Allowed (f x)
  | Forbidden -> Forbidden

module User_view = struct
  type t = {
    id: User_id.t;
    username: Username.t;
    full_name: string option; [@default None]
    joined: Partial_date.t;
    groups: Group_row.t list; [@default []]
    sources: Source_names.collections;
  }
  [@@deriving eq, yojson, fields]

  let to_name : t -> User_name.t = fun {id; username; _} ->
    {id; username = Username.to_string username}
end

module Group_view = struct
  type t = {
    id: Group_id.t;
    name: string;
    members: User_row.t list; [@default []]
    description: string option; [@default None]
    sources: Source_names.collections;
  }
  [@@deriving eq, yojson, fields]

  let to_name : t -> Group_name.t = fun {id; name; _} ->
    {id; name}
end

module Person_view = struct
  type t = {
    id: Person_id.t;
    name: string;
    copyright_name: string option; [@default None]
    scddb_id: int option; [@default None]
    composed_tunes_are_public: bool; [@default false]
    published_tunes_are_public: bool; [@default false]
    sources: Source_names.collections;
  }
  [@@deriving yojson, fields]

  let to_name : t -> Person_name.t = fun {id; name; _} ->
    {id; name}
end

module Dance_view = struct
  type two_chords =
    | Dont_know
    | One_chord
    | Two_chords
  [@@deriving eq, yojson]

  type t = {
    id: Dance_id.t;
    name: string;
    extra_names: string list; [@default []]
    kind: Kind_dance.t;
    devisers: Person_name.t list; [@default []]
    scddb_id: int option; [@default None]
    disambiguation: string option; [@default None]
    date: Partial_date.t option; [@default None]
    two_chords: two_chords;
    tunes: Tune_row.t list; [@default []]
    sources: Source_names.collections_and_books;
  }
  [@@deriving yojson, fields]

  let to_name : t -> Dance_name.t = fun {id; name; _} ->
    {id; name}
end

module Tune_view = struct
  type version_row_without_tune = {
    id: Version_id.t;
    sources: Source_names.collections_and_books;
    disambiguation: string option; [@default None]
    arrangers: Person_name.t list; [@default []]
    content: Version_row.content;
  }
  [@@deriving yojson, fields]

  type t = {
    id: Tune_id.t;
    name: string;
    kind: Kind_base.t;
    extra_names: string list; [@default []]
    composers: Person_name_with_details.t list; [@default []]
    dances: Dance_row.t list; [@default []]
    remark: string option; [@default None]
    scddb_id: int option; [@default None]
    date: Partial_date.t option; [@default None]
    versions: version_row_without_tune list; [@default []]
    sources: Source_names.collections;
  }
  [@@deriving yojson, fields]

  let to_name : t -> Tune_name.t = fun {id; name; _} ->
    {id; name}

  let to_row : t -> Tune_row.t = fun {id; name; kind; composers; sources; _} ->
    {
      id;
      name;
      kind;
      composers = List.map Person_name_with_details.to_name composers;
      sources;
    }

  let version_row_without_tune_to_version_row (tune : t) (version : version_row_without_tune) : Version_row.t = {
    id = version.id;
    tune = to_row tune;
    sources = version.sources;
    disambiguation = version.disambiguation;
    arrangers = version.arrangers;
    content = version.content;
  }
end

module Version_view = struct
  type content =
    | No_content
    | Destructured of {default_structure: Version_content.Structure.t}
    | Monolithic of {bars: int; structure: Version_content.Structure.t}
  [@@deriving yojson]

  type t = {
    id: Version_id.t;
    tune: Tune_view.t;
    key: Music.Key.t;
    sources: Source_names.collections_and_books_with_details;
    arrangers: Person_name.t list; [@default []]
    remark: string option; [@default None]
    disambiguation: string option; [@default None]
    content: content;
  }
  [@@deriving yojson, fields]

  let to_name : t -> Version_name.t = fun {id; tune; _} ->
    {id; name = tune.name}
end

module Set_view = struct
  type t = {
    id: Set_id.t;
    name: string;
    conceptors: Person_name.t list; [@default []]
    kind: Kind.Dance.t;
    content: (Version_row.t * Version_parameters.t) list; [@default []] (** FIXME: more compact content *)
    order: Set_order.t;
    sources: Source_names.collections_and_books;
    remark: string option; [@default None]
    permission: Permission.t;
  }
  [@@deriving yojson, fields]

  let to_name : t -> Set_name.t = fun {id; name; _} ->
    {id; name}
end

module Book_view = struct
  type warning =
    | Empty
    | Duplicate_set of Set_name.t
    | Duplicate_tune of Tune_name.t * (Set_name.t option * int) list
    (** [Duplicate_tune] contains the list of sets in which the tune appears, as
      well as the number of times this set is present *)
    | Set_dance_kind_mismatch of Set_name.t * Dance_name.t
  (** [Set_dance_kind_mismatch] contains a set where one of the associated dances
    does not have the same kind *)
  [@@deriving yojson]

  type dance_page =
    | Dance_only
    | Dance_versions of (Version_row.t * Version_parameters.t) list
    | Dance_set of Set_row.t or_forbidden * Set_parameters.t
  [@@deriving eq, yojson]

  type page =
    | Part of string
    | Dance of Dance_row.t * dance_page
    | Versions of (Version_row.t * Version_parameters.t) list
    | Set of Set_row.t or_forbidden * Set_parameters.t
  [@@deriving eq, yojson]

  type t = {
    id: Book_id.t;
    name: string;
    short_name: string option; [@default None]
    authors: Person_name.t list; [@default []]
    date: Partial_date.t option; [@default None]
    contents: page list;
    remark: string option; [@default None]
    scddb_id: int option; [@default None]
    warnings: warning list; [@default []]
    permission: Permission.t;
    description: string option; [@default None]
    is_source: bool; [@default false]
    has_cover: bool; [@default false]
    sources: Source_names.collections;
  }
  [@@deriving yojson, fields]

  let to_name : t -> Book_name.t = fun {id; name; short_name; _} ->
    {id; name; short_name}
end

module Collection_view = struct
  type t = {
    id: Collection_id.t;
    name: string;
    short_name: string option; [@default None]
    permission: Permission.t;
    sources: Source_names.collections;
  }
  [@@deriving yojson, fields]

  let to_name : t -> Collection_name.t = fun {id; name; short_name; _} ->
    {id; name; short_name}
end
