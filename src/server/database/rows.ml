open Nes
open Names
open Sql_to_row
open Utils

module Sql = struct
  module Dance_sql = Dance_sql.Sqlgg(Sqlgg_postgresql)
  module Version_sql = Version_sql.Sqlgg(Sqlgg_postgresql)
  module Set_sql = Set_sql.Sqlgg(Sqlgg_postgresql)
end
open Sql (* not include *)

(* Persons *)

let deviser_rows_for_dances db ~actor_id dance_ids =
  let%lwt (deviser_ids, devisers_for) =
    with_collector @@ fun collect_deviser_ids ->
    iter_to_get_list
      (Dance_sql.deviser_rows_for_dances db ~dance_ids)
      (fun k ~dance_id ~id ->
        collect_deviser_ids id;
        person_sql_to_row ~id ~k: (k dance_id)
      )
  in
  let%lwt collections_for = collection_names_for_items db ~actor_id deviser_ids in
  lwt @@ fun dance_id ->
  List.map (fun deviser -> deviser ~collections_for) (devisers_for dance_id)
