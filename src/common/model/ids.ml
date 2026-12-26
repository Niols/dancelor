open Tags

module type Tag = sig
  type t
  [@@deriving eq, yojson, show]
end

module Make (Tag : Tag) = struct
  type t = Tag.t Id.t
  [@@deriving eq, yojson, show {with_path = false}]

  (* For URI serialisation *)
  let to_string = Id.to_string
  let of_string = Id.of_string
  let of_string_exn = Id.of_string_exn
end

module User_id = Make(User_tag)
module Group_id = Make(Group_tag)
module Person_id = Make(Person_tag)
module Dance_id = Make(Dance_tag)
module Tune_id = Make(Tune_tag)
module Version_id = Make(Version_tag)
module Set_id = Make(Set_tag)
module Book_id = Make(Book_tag)
module Collection_id = Make(Collection_tag)

module Principal_id = struct
  type t = [
    | `User of User_id.t
    | `Group of Group_id.t
  ]
  [@@deriving eq, yojson, variants, show {with_path = false}]

  let of_untagged : Principal_type.t -> Untagged.t Id.t -> t = fun type_ id ->
    match type_ with
    | `User -> `User (Id.unsafe_coerce id)
    | `Group -> `Group (Id.unsafe_coerce id)
end

module Resource_id = struct
  type t = [
    | `Person of Person_id.t
    | `Dance of Dance_id.t
    | `Tune of Tune_id.t
    | `Version of Version_id.t
    | `Set of Set_id.t
    | `Book of Book_id.t
    | `Collection of Collection_id.t
  ]
  [@@deriving eq, yojson, variants, show {with_path = false}]

  let of_untagged : Resource_type.t -> Untagged.t Id.t -> t = fun type_ id ->
    match type_ with
    | `Person -> `Person (Id.unsafe_coerce id)
    | `Dance -> `Dance (Id.unsafe_coerce id)
    | `Tune -> `Tune (Id.unsafe_coerce id)
    | `Version -> `Version (Id.unsafe_coerce id)
    | `Set -> `Set (Id.unsafe_coerce id)
    | `Book -> `Book (Id.unsafe_coerce id)
    | `Collection -> `Collection (Id.unsafe_coerce id)
end

module Entity_id = struct
  type t =
    [Principal_id.t | Resource_id.t]
  [@@deriving eq, yojson, show {with_path = false}]

  let to_untagged : [< t] -> Untagged.t Id.t = function
    | `User x -> Id.unsafe_coerce x
    | `Group x -> Id.unsafe_coerce x
    | `Person x -> Id.unsafe_coerce x
    | `Dance x -> Id.unsafe_coerce x
    | `Tune x -> Id.unsafe_coerce x
    | `Version x -> Id.unsafe_coerce x
    | `Set x -> Id.unsafe_coerce x
    | `Book x -> Id.unsafe_coerce x
    | `Collection x -> Id.unsafe_coerce x

  let of_untagged : Entity_type.t -> Untagged.t Id.t -> t = fun type_ id ->
    match type_ with
    | `User -> `User (Id.unsafe_coerce id)
    | `Group -> `Group (Id.unsafe_coerce id)
    | `Person -> `Person (Id.unsafe_coerce id)
    | `Dance -> `Dance (Id.unsafe_coerce id)
    | `Tune -> `Tune (Id.unsafe_coerce id)
    | `Version -> `Version (Id.unsafe_coerce id)
    | `Set -> `Set (Id.unsafe_coerce id)
    | `Book -> `Book (Id.unsafe_coerce id)
    | `Collection -> `Collection (Id.unsafe_coerce id)

  let classify : [< t] -> (Resource_id.t, Principal_id.t) resource_or_principal = function
    | #Principal_id.t as p -> Principal p
    | #Resource_id.t as r -> Resource r
end
