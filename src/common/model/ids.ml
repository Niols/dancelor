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

  (* Slightly better than pure [Id.unsafe_coerce] *)
  let unsafe_to_any : t -> _ Id.t = Id.unsafe_coerce
  let unsafe_of_any : _ Id.t -> t = Id.unsafe_coerce
end

module Untagged_id = Make(Untagged)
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

  let of_untagged : Principal_type.t -> Untagged_id.t -> t = fun type_ id ->
    match type_ with
    | `User -> `User (User_id.unsafe_of_any id)
    | `Group -> `Group (Group_id.unsafe_of_any id)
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

  let of_untagged : Resource_type.t -> Untagged_id.t -> t = fun type_ id ->
    match type_ with
    | `Person -> `Person (Person_id.unsafe_of_any id)
    | `Dance -> `Dance (Dance_id.unsafe_of_any id)
    | `Tune -> `Tune (Tune_id.unsafe_of_any id)
    | `Version -> `Version (Version_id.unsafe_of_any id)
    | `Set -> `Set (Set_id.unsafe_of_any id)
    | `Book -> `Book (Book_id.unsafe_of_any id)
    | `Collection -> `Collection (Collection_id.unsafe_of_any id)
end

module Entity_id = struct
  type t =
    [Principal_id.t | Resource_id.t]
  [@@deriving eq, yojson, show {with_path = false}]

  let to_untagged : [< t] -> Untagged_id.t = function
    | `User x -> User_id.unsafe_to_any x
    | `Group x -> Group_id.unsafe_to_any x
    | `Person x -> Person_id.unsafe_to_any x
    | `Dance x -> Dance_id.unsafe_to_any x
    | `Tune x -> Tune_id.unsafe_to_any x
    | `Version x -> Version_id.unsafe_to_any x
    | `Set x -> Set_id.unsafe_to_any x
    | `Book x -> Book_id.unsafe_to_any x
    | `Collection x -> Collection_id.unsafe_to_any x

  let of_untagged : Entity_type.t -> Untagged_id.t -> t = fun type_ id ->
    match type_ with
    | `User -> `User (User_id.unsafe_of_any id)
    | `Group -> `Group (Group_id.unsafe_of_any id)
    | `Person -> `Person (Person_id.unsafe_of_any id)
    | `Dance -> `Dance (Dance_id.unsafe_of_any id)
    | `Tune -> `Tune (Tune_id.unsafe_of_any id)
    | `Version -> `Version (Version_id.unsafe_of_any id)
    | `Set -> `Set (Set_id.unsafe_of_any id)
    | `Book -> `Book (Book_id.unsafe_of_any id)
    | `Collection -> `Collection (Collection_id.unsafe_of_any id)

  let classify : [< t] -> (Resource_id.t, Principal_id.t) resource_or_principal = function
    | #Principal_id.t as p -> Principal p
    | #Resource_id.t as r -> Resource r
end
