open Nes
open Madge
open Model
open Search

module Add_to_collection_response = struct
  type t =
    | Added_to_collection
    | Already_in_collection
  [@@deriving yojson]
end

type (_, _, _) t =
  | Principal_row : (Principal_id.t -> 'w, 'w, Principal_row.t) t
  | Resource_type : (Untagged.t Id.t -> 'w, 'w, Resource_type.t) t
  | Resource_rows : (Resource_id.t list -> 'w, 'w, Resource_row.t list) t
  | Entity_row : (Entity_id.t -> 'w, 'w, Entity_row.t) t
  | Newest_resources : (int -> 'w, 'w, Resource_row.t list) t
  | Search_principals : (Slice.t -> Principal_query.t -> 'w, 'w, Principal_row.t Search_result.t) t
  | Search_resources : (Slice.t -> Resource_query.t -> 'w, 'w, Resource_row.t Search_result.t) t
  | Search_resources_context_5_10 : (Resource_query.t -> Resource_id.t -> 'w, 'w, Resource_id.t Search_context_result.t) t
  | Search_entities : (Slice.t -> Entity_query.t -> 'w, 'w, Entity_row.t Search_result.t) t
  | Get_permissions : (Untagged.t Id.t -> 'w, 'w, Permissions_form.t) t
  | Set_permissions : (Untagged.t Id.t -> Permissions_form.t -> 'w, 'w, unit) t
  | Add_to_collection : (Untagged.t Id.t -> Collection_id.t -> 'w, 'w, Add_to_collection_response.t) t
[@@deriving madge]

let route : type a w r. (a, w, r) t -> (a, w, r) route =
  let open Route in
  function
    | Principal_row -> literal "principal-row" @@ body "ids" (module Principal_id) @@ post (module Principal_row)
    | Resource_type -> literal "resource-type" @@ variable (module Id.S(Untagged)) @@ post (module Resource_type)
    | Resource_rows -> literal "resource-rows" @@ body "ids" (module JList(Resource_id)) @@ post (module JList(Resource_row))
    | Entity_row -> literal "entity-row" @@ body "ids" (module Entity_id) @@ post (module Entity_row)
    | Newest_resources -> literal "newest" @@ query_json "limit" (module JInt) @@ get (module JList(Resource_row))
    | Search_principals -> literal "search-principals" @@ query_json "slice" (module Slice) @@ query_json "query" (module Principal_query) @@ get (module Make_search_result(Principal_row))
    | Search_resources -> literal "search-resources" @@ query_json "slice" (module Slice) @@ query_json "query" (module Resource_query) @@ get (module Make_search_result(Resource_row))
    | Search_resources_context_5_10 -> literal "context" @@ query_json "query" (module Resource_query) @@ query_json "element" (module Resource_id) @@ get (module Make_search_context_result(Resource_id))
    | Search_entities -> literal "search-entities" @@ query_json "slice" (module Slice) @@ query_json "query" (module Entity_query) @@ get (module Make_search_result(Entity_row))
    | Get_permissions -> literal "get-permissions" @@ variable (module Id.S(Untagged)) @@ get (module Permissions_form)
    | Set_permissions -> literal "set-permissions" @@ variable (module Id.S(Untagged)) @@ query_json "actors-list" (module Permissions_form) @@ post (module JUnit)
    | Add_to_collection -> literal "add-to-collection" @@ variable (module Id.S(Untagged)) @@ variable (module Collection_id) @@ post (module Add_to_collection_response)
