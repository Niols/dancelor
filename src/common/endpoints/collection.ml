open Nes
open Madge
open Model
open Search

type (_, _, _) t =
  | Get_row : (Collection_id.t -> 'w, 'w, Collection_row.t) t
  | Get_view : (Collection_id.t -> 'w, 'w, Collection_view.t) t
  | Get_form : (Collection_id.t -> 'w, 'w, Collection_form.t) t
  | Get_rows : (Collection_id.t list -> 'w, 'w, Collection_row.t list) t
  | Search : (Slice.t -> Collection_query.t -> 'w, 'w, Collection_row.t Search_result.t) t
  | Create : (Collection_form.t -> 'w, 'w, Collection_id.t) t
  | Update : (Collection_id.t -> Collection_form.t -> 'w, 'w, unit) t
  | Delete : (Collection_id.t -> 'w, 'w, unit) t
(* | Add_version_to_contents : (Collection_id.t -> Version_id.t -> 'w, 'w, unit) t *)
(* | Add_set_to_contents : (Collection_id.t -> Set_id.t -> 'w, 'w, unit) t *)
(* | Add_dance_to_contents : (Collection_id.t -> Dance_id.t -> 'w, 'w, unit) t *)
[@@deriving madge]

let route : type a w r. (a, w, r) t -> (a, w, r) route =
  let open Route in
  function
    | Get_row -> variable (module Collection_id) @@ literal "row" @@ get (module Collection_row)
    | Get_view -> variable (module Collection_id) @@ literal "view" @@ get (module Collection_view)
    | Get_form -> variable (module Collection_id) @@ literal "form" @@ get (module Collection_form)
    | Get_rows -> literal "rows" @@ body "ids" (module JList(Collection_id)) @@ post (module JList(Collection_row))
    | Search -> literal "search" @@ query_json "slice" (module Slice) @@ query_json "query" (module Collection_query) @@ get (module Make_search_result(Collection_row))
    | Create -> body "collection" (module Collection_form) @@ post (module Collection_id)
    | Update -> variable (module Collection_id) @@ body "collection" (module Collection_form) @@ put (module JUnit)
    | Delete -> variable (module Collection_id) @@ delete (module JUnit)
(* | Add_version_to_contents -> variable (module Collection_id) @@ body "version" (module Version_id) @@ put (module JUnit) *)
(* | Add_set_to_contents -> variable (module Collection_id) @@ body "set" (module Set_id) @@ put (module JUnit) *)
(* | Add_dance_to_contents -> variable (module Collection_id) @@ body "dance" (module Dance_id) @@ put (module JUnit) *)
