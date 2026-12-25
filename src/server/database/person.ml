open Nes
open Dancelor_common
open Sql_to_name
open Sql_to_row
open Sql_to_view
open Sql_to_form
open Form_to_sql

module Person_sql = Person_sql.Sqlgg(Sqlgg_postgresql)

let collection_source_names_for db ~actor_id person_ids =
  let person_ids = match person_ids with `One_of ids -> `One_of (List.map Person_id.unsafe_to_any ids) | `All -> `All in
  Utils.fold_to_get_list
    (Person_sql.Fold.collection_source_names_for db ~actor_id ~item_ids: person_ids)
    (fun k ~item_id -> collection_sql_to_name ~k: (k @@ Person_id.unsafe_of_any item_id))

let get_row_for ~actor_id ids : (Person_id.t -> Person_row.t option) Lwt.t =
  Connection.with_ @@ fun db ->
  let%lwt collection_source_names_for = collection_source_names_for db ~actor_id (`One_of ids) in
  Utils.fold_to_get_single
    (Person_sql.Fold.get_rows db ~ids)
    (fun k ~id -> person_sql_to_row ~collection_sources: (collection_source_names_for id) ~id ~k: (k id))

let get_view ~actor_id id : Person_view.t option Lwt.t =
  Connection.with_ @@ fun db ->
  let%lwt collection_sources = (fun f -> f id) <$> collection_source_names_for db ~actor_id (`One_of [id]) in
  Person_sql.Single.get_view db ~id (person_sql_to_view ~collection_sources ~k: Fun.id)

let get_form ~actor_id: _ id : Person_form.t option Lwt.t =
  Connection.with_ @@ fun db ->
  Person_sql.Single.get_form db ~id (person_sql_to_form ~k: With_id.form)

let search ~actor_id query : (Person_row.t * float) list Lwt.t =
  let {Query.common = {terms; collection}; specific = ()} = query in
  Connection.with_ @@ fun db ->
  let%lwt collection_sources_for = collection_source_names_for db ~actor_id `All in
  Person_sql.List.search
    db
    ~terms
    ~collection: (Utils.option_to_sql collection)
    (fun ~score ~id ->
      person_sql_to_row
        ~id
        ~collection_sources: (collection_sources_for id)
        ~k: (Pair.snoc score)
    )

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
