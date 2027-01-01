open Nes_unix
open Dancelor_common

include Shared.Make(struct
  let module_name = "Collection"
  type tag = Collection_tag.t
  type id = Collection_id.t
  type row = Collection_row.t
  type view = Collection_view.t
  type form = Collection_form.t
  type query = Collection_query.t
  include Database.Collection
end)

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
