open Nes
open Names
open Rows
open Views

module With_id = struct
  type ('id, 'form) t = {
    id: 'id;
    form: 'form;
  }
  [@@deriving fields, yojson]

  let map f {id; form} = f id form
end

module User_form = struct
  type t = {
    username: Username.t;
    full_name: NEString.t option;
    email: Email.t;
  }
  [@@deriving eq, yojson, fields]

  let to_name id {username; _} : User_name.t =
    {id; username = Username.to_string username}

  let to_row id {username; full_name; _} : User_row.t = {
    id;
    username;
    full_name = Option.map NEString.to_string full_name;
    sources = {collections = []};
  }
end

module Group_form = struct
  type t = {
    name: NEString.t;
    members: User_row.t list;
    description: NEString.t option;
  }
  [@@deriving eq, yojson, fields]

  let to_name id {name; _} : Group_name.t =
    {id; name = NEString.to_string name}

  let to_row id {name; _} : Group_row.t = {
    id;
    name = NEString.to_string name;
    sources = {collections = []};
  }
end

module Person_form = struct
  type t = {
    name: NEString.t;
    copyright_name: NEString.t option;
    scddb_id: int option;
  }
  [@@deriving eq, yojson]

  let to_name id {name; _} : Person_name.t =
    {id; name = NEString.to_string name}

  let to_row id {name; _} : Person_row.t =
    {id; name = NEString.to_string name; sources = {collections = []}}
end

module Dance_form = struct
  type t = {
    names: NEString.t NEList.t;
    kind: Kind.Dance.t;
    devisers: Person_row.t list; [@default []]
    two_chords: Dance_view.two_chords;
    scddb_id: int option; [@default None]
    disambiguation: NEString.t option; [@default None]
    date: Partial_date.t option; [@default None]
    tunes: Tune_row.t list; [@default []]
  }
  [@@deriving eq, yojson]

  let to_name id {names; _} : Dance_name.t =
    {id; name = NEString.to_string (NEList.hd names)}

  let to_row id {names; kind; devisers; disambiguation; _} : Dance_row.t = {
    id;
    name = NEString.to_string (NEList.hd names);
    kind;
    devisers = List.map Person_row.to_name devisers;
    disambiguation = Option.map NEString.to_string disambiguation;
    sources = {collections = []; books = []};
  }
end

module Tune_form = struct
  type composer = {
    composer: Person_row.t;
    details: NEString.t option;
  }
  [@@deriving eq, yojson]

  type t = {
    names: NEString.t NEList.t;
    kind: Kind.Base.t;
    composers: composer list; [@default []]
    dances: Dance_row.t list; [@default []]
    remark: NEString.t option; [@default None]
    scddb_id: int option; [@default None]
    date: Partial_date.t option; [@default None]
  }
  [@@deriving eq, yojson]

  let to_name id {names; _} : Tune_name.t =
    {id; name = NEString.to_string (NEList.hd names)}

  let to_row id {names; kind; composers; _} : Tune_row.t = {
    id;
    name = NEString.to_string (NEList.hd names);
    kind;
    composers = List.map (fun {composer; _} -> Person_row.to_name composer) composers;
    sources = {collections = []};
  }
end

module Version_form = struct
  type t = {
    tune: Tune_row.t;
    key: Music.Key.t;
    arrangers: Person_row.t list;
    remark: NEString.t option;
    disambiguation: NEString.t option;
    content: Version_content.t;
  }
  [@@deriving eq, fields, yojson, show {with_path = false}]

  let to_name id {tune; _} : Version_name.t =
    {id; name = tune.name}

  let content_to_row_content : Version_content.t -> Version_row.content = function
    | No_content -> No_content
    | Destructured _ -> Destructured
    | Monolithic {lilypond = _; bars; structure} -> Monolithic {bars; structure}

  let to_row id {tune; disambiguation; arrangers; content; _} : Version_row.t = {
    id;
    tune;
    sources = {collections = []; books = []};
    disambiguation = Option.map NEString.to_string disambiguation;
    arrangers = List.map Person_row.to_name arrangers;
    content = content_to_row_content content;
  }
end

module Set_form = struct
  type t = {
    name: NEString.t;
    kind: Kind.Dance.t;
    conceptors: Person_row.t list;
    contents: (Version_row.t * Version_parameters.t) list;
    order: Set_order.t;
  }
  [@@deriving eq, yojson]

  let to_name id {name; _} : Set_name.t =
    {id; name = NEString.to_string name}

  let to_row id {name; kind; conceptors; contents; _} : Set_row.t =
    let tunes = List.map (Version_row.to_name % fst) contents in
    (* FIXME: grab proper permissions from somewhere, maybe pass to [to_row] *)
    let permission = {Permission.entity_is_public = false; actor_role = None; actor_is_omniscient_administrator = false} in
    {
      id;
      name = NEString.to_string name;
      kind;
      conceptors = List.map Person_row.to_name conceptors;
      tunes;
      permission;
      sources = {collections = []; books = []};
    }
end

module Book_form = struct
  type dance_page =
    | Dance_only
    | Dance_versions of (Version_row.t * Version_parameters.t) NEList.t
    | Dance_set of Set_row.t * Set_parameters.t
  [@@deriving eq, yojson]

  type page =
    | Part of NEString.t
    | Dance of Dance_row.t * dance_page
    | Versions of (Version_row.t * Version_parameters.t) NEList.t
    | Set of Set_row.t * Set_parameters.t
  [@@deriving eq, yojson]

  type t = {
    name: NEString.t;
    short_name: NEString.t option;
    description: string option;
    authors: Person_row.t list;
    date: Partial_date.t option;
    contents: page list;
    remark: NEString.t option;
    scddb_id: int option;
    is_source: bool;
  }
  [@@deriving eq, yojson]

  let to_name id {name; short_name; _} : Book_name.t =
    {id; name = NEString.to_string name; short_name = Option.map NEString.to_string short_name}
end

module Collection_form = struct
  type t = {
    name: NEString.t;
    short_name: NEString.t option;
    items: Entity_row.t list;
  }
  [@@deriving eq, yojson]

  let to_name id {name; short_name; _} : Collection_name.t =
    {id; name = NEString.to_string name; short_name = Option.map NEString.to_string short_name}
end

module Permissions_form = struct
  type t = {
    entity_is_public: bool;
    actor_roles: (Principal_row.t * Permission.actor_role) list;
  }
  [@@deriving eq, yojson]
end
