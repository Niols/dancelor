open Sql_to_row
open Utils

module Sql = struct
  module Dance_sql = Dance_sql.Sqlgg(Sqlgg_postgresql)
  module Version_sql = Version_sql.Sqlgg(Sqlgg_postgresql)
  module Set_sql = Set_sql.Sqlgg(Sqlgg_postgresql)
end
open Sql (* not include *)

(* Persons *)

let deviser_rows_for_dances db dance_ids =
  iter_to_get_list
    (Dance_sql.deviser_rows_for_dances db ~dance_ids)
    (fun k ~dance_id -> person_sql_to_row ~k: (k dance_id))
