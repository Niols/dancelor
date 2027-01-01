open Nes
open Dancelor_common
open Names
open Sql_to_row
open Sql_to_view
open Sql_to_form
open Form_to_sql
open Utils

module Person_sql = Person_sql.Sqlgg(Sqlgg_postgresql)

let get_row_for db ~actor_id ids : (Person_id.t -> Person_row.t option) Lwt.t =
  let%lwt row_for =
    iter_to_get_single
      (Person_sql.get_rows db ~ids)
      (fun k ~id -> person_sql_to_row ~id ~k: (k id))
  in
  let%lwt collections_for = collection_names_for_items db ~actor_id ids in
  lwt @@ fun id ->
  Option.flip_map (row_for id) @@ fun row ->
  row ~collections_for

let get_view db ~actor_id id : Person_view.t option Lwt.t =
  let%lwt collections = (fun f -> f id) <$> collection_names_for_items db ~actor_id [id] in
  Person_sql.Single.get_view db ~id (person_sql_to_view ~collections ~k: Fun.id)

let get_form db ~actor_id: _ id : Person_form.t option Lwt.t =
  Person_sql.Single.get_form db ~id (person_sql_to_form ~k: With_id.form)

let search db ~actor_id query : (Person_row.t * float) list Lwt.t =
  let {Query.common = {terms; collection}; specific = ()} = query in
  let%lwt (ids, results) =
    with_collector @@ fun collect_ids ->
    Person_sql.List.search
      db
      ~terms
      ~collection: (Utils.option_to_sql collection)
      (fun ~score ~id ->
        collect_ids id;
        person_sql_to_row ~id ~k: (Pair.snoc score)
      )
  in
  let%lwt collections_for = collection_names_for_items db ~actor_id ids in
  lwt @@
    List.map
      (Pair.map_fst @@ fun row -> row ~collections_for)
      results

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
