open Nes_unix
open Dancelor_common

include Shared.Make_private(struct
  type tag = Collection_tag.t
  type id = Collection_id.t
  type row = Collection_row.t
  type view = Collection_view.t
  type form = Collection_form.t
  type query = Collection_query.t
  include Database.Collection
end)

(* let add_version_to_contents env id version_id = *)
(*   (\* FIXME: make all the database endpoints take the database such that *)
(*      endpoints like this one can share a transaction *\) *)
(*   (\* A bit stupid to have to get a whole version row to put back into the form *)
(*      when updating the database doesn't need the row at all. On the other hand, *)
(*      updating the database doesn't happen this often. *\) *)
(*   let%lwt form = get_form env id in *)
(*   let%lwt version_row = Version.get_row env version_id in *)
(*   update env id {form with contents = form.contents @ [Versions (NEList.singleton (version_row, Version_parameters.none))]} *)

(* Dispatch *)

let dispatch : type a r. Environment.t -> (a, r Lwt.t, r) Endpoints.Collection.t -> a = fun env endpoint ->
  match endpoint with
  | Get_row -> get_row env
  | Get_view -> get_view env
  | Get_form -> get_form env
  | Get_rows -> get_rows env
  | Search -> search env
  | Create -> create env
  | Update -> update env
  | Delete -> delete env
(* | Add_version_to_contents -> add_version_to_contents env *)
(* | Add_set_to_contents -> add_set_to_contents env *)
(* | Add_dance_to_contents -> add_dance_to_contents env *)
