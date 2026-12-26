open Nes
open Dancelor_common
open Sql_to_row
open Sql_to_view
open Sql_to_form
open Form_to_sql
open Utils

module Person_sql = Person_sql.Sqlgg(Sqlgg_postgresql)

let get_row_for db ~actor_id: _ ids : (Person_id.t -> Person_row.t option) Lwt.t =
  iter_to_get_single
    (Person_sql.get_rows db ~ids)
    (fun k ~id -> person_sql_to_row ~id ~k: (k id))

let get_view db ~actor_id: _ id : Person_view.t option Lwt.t =
  Person_sql.Single.get_view db ~id (person_sql_to_view ~k: Fun.id)

let get_form db ~actor_id: _ id : Person_form.t option Lwt.t =
  Person_sql.Single.get_form db ~id (person_sql_to_form ~k: With_id.form)

let search db ~actor_id: _ query : (Person_row.t * float) list Lwt.t =
  let {Query.common = {terms; collection}; specific = ()} = query in
  Person_sql.List.search
    db
    ~terms
    ~collection: (Utils.option_to_sql collection)
    (fun ~score -> person_sql_to_row ~k: (Pair.snoc score))

let create db ~owner_id person =
  let%lwt id = ignore owner_id; Entity.make_public db `Person in
  let%lwt _ = person_form_to_sql (Person_sql.create db) id person in
  lwt id

let update db id person =
  Entity.touch db id;%lwt
  ignore <$> person_form_to_sql (fun ~id -> Person_sql.update db ~id) id person

let delete db id =
  ignore <$> Person_sql.delete db ~id;%lwt
  Entity.delete db id
