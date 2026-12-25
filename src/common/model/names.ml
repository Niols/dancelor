open Ids

module Person_name = struct
  type t = {
    id: Person_id.t;
    name: string;
  }
  [@@deriving eq, yojson, fields, show {with_path = false}]
end

module Person_name_with_details = struct
  type t = {
    id: Person_id.t;
    name: string;
    details: string option; [@default None]
  }
  [@@deriving eq, yojson, fields, show {with_path = false}]

  let to_name : t -> Person_name.t = fun {id; name; _} ->
    {id; name}
end

module Dance_name = struct
  type t = {
    id: Dance_id.t;
    name: string;
  }
  [@@deriving eq, yojson, fields, show {with_path = false}]
end

module Tune_name = struct
  type t = {
    id: Tune_id.t;
    name: string;
  }
  [@@deriving eq, yojson, fields, show {with_path = false}]
end

module Version_name = struct
  type t = {
    id: Version_id.t;
    name: string;
  }
  [@@deriving eq, yojson, fields, show {with_path = false}]
end

module Set_name = struct
  type t = {
    id: Set_id.t;
    name: string;
  }
  [@@deriving eq, yojson, fields, show {with_path = false}]
end

module Book_name = struct
  type t = {
    id: Book_id.t;
    name: string;
    short_name: string option; [@default None]
  }
  [@@deriving eq, yojson, fields, show {with_path = false}]
end

module Collection_name = struct
  type t = {
    id: Collection_id.t;
    name: string;
    short_name: string option; [@default None]
  }
  [@@deriving eq, yojson, fields, show {with_path = false}]
end

module User_name = struct
  type t = {
    id: User_id.t;
    username: string;
  }
  [@@deriving eq, yojson, fields, show {with_path = false}]
end

module Group_name = struct
  type t = {
    id: Group_id.t;
    name: string;
  }
  [@@deriving eq, yojson, fields, show {with_path = false}]
end

module Source_names = struct
  type collections = {
    collections: Collection_name.t list; [@default []]
  }
  [@@deriving eq, yojson, fields, show {with_path = false}]

  type collections_and_books = {
    collections: Collection_name.t list; [@default []]
    books: Book_name.t list; [@default []]
  }
  [@@deriving eq, yojson, fields, show {with_path = false}]

  type book_name_with_details = {
    name: Book_name.t;
    display_name: string option; [@default None]
  }
  [@@deriving eq, yojson, fields, show {with_path = false}]

  type collections_and_books_with_details = {
    collections: Collection_name.t list; [@default []]
    books: book_name_with_details list; [@default []]
  }
  [@@deriving eq, yojson, fields, show {with_path = false}]

  let strip_details : collections_and_books_with_details -> collections_and_books = fun s ->
    {
      collections = s.collections;
      books = List.map (fun {name; _} -> name) s.books;
    }
end
