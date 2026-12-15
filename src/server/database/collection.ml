open Nes
open Dancelor_common
open Sql_to_row
open Sql_to_view
open Sql_to_form
open Form_to_sql

module Collection_sql = Collection_sql.Sqlgg(Sqlgg_postgresql)

let get_person_rows_for db collection_ids =
  Utils.fold_to_get_list
    (Collection_sql.Fold.person_rows_for db ~collection_ids)
    (fun k ~collection_id -> person_sql_to_row ~k: (k collection_id))

let get_dance_rows_for db collection_ids =
  Utils.fold_to_get_list
    (Collection_sql.Fold.dance_rows_for db ~collection_ids)
    (fun k ~collection_id -> dance_sql_to_row ~k: (k collection_id))

let get_tune_rows_for db collection_ids =
  Utils.fold_to_get_list
    (Collection_sql.Fold.tune_rows_for db ~collection_ids)
    (fun k ~collection_id -> tune_sql_to_row ~k: (k collection_id))

let get_version_rows_for db collection_ids =
  Utils.fold_to_get_list
    (Collection_sql.Fold.version_rows_for db ~collection_ids)
    (fun k ~collection_id -> version_sql_to_row ~k: (k collection_id))

let get_set_rows_for db collection_ids =
  Utils.fold_to_get_list
    (Collection_sql.Fold.set_rows_for db ~collection_ids)
    (fun k ~collection_id -> set_sql_to_row ~k: (k collection_id))

let get_set_rows_for db collection_ids =
  Utils.fold_to_get_list
    (Collection_sql.Fold.set_rows_for db ~collection_ids)
    (fun k ~collection_id -> set_sql_to_row ~k: (k collection_id))

let get_item_rows_for db collection_ids =
  let%lwt person_rows_for = get_person_rows_for db collection_ids in
  lwt @@ fun id : Entity_row.t list ->
  List.map Resource_row.person (person_rows_for id)
(* FIXME: all the others *)

let get_row_for ~actor_id ids : (Collection_id.t -> Collection_row.t option) Lwt.t =
  Connection.with_ @@ fun db ->
  Utils.fold_to_get_single
    (Collection_sql.Fold.get_rows db ~ids: (List.map Id.unsafe_coerce ids) ~actor_id)
    (fun k ~id ->
      let id = Id.unsafe_coerce id in
      collection_sql_to_row ~id ~k: (k id)
    )

let get_view ~actor_id id : Collection_view.t option Lwt.t =
  Connection.with_ @@ fun db ->
  let%lwt items = (fun f -> f id) <$> get_item_rows_for db (`One_of [id]) in
  Collection_sql.Single.get_view db ~id ~actor_id (fun ~id ->
    collection_sql_to_view
      ~id: (Id.unsafe_coerce id)
      ~items
      ~k: Fun.id
  )

let get_form ~actor_id id : Collection_form.t option Lwt.t =
  Connection.with_ @@ fun db ->
  let%lwt items = (fun f -> f id) <$> get_item_rows_for db (`One_of [id]) in
  Collection_sql.Single.get_form db ~id ~actor_id (
    collection_sql_to_form
      ~items
      ~k: With_id.form
  )

let search ~actor_id query : (Collection_row.t * float) list Lwt.t =
  let {Query.common = {terms}; specific = ()} = query in
  Connection.with_ @@ fun db ->
  Collection_sql.List.search
    db
    ~actor_id
    ~terms
    (fun ~score ~id ->
      let id = Id.unsafe_coerce id in
      collection_sql_to_row ~id ~k: (Pair.snoc score)
    )

let update_other_tables db ~collection_id ~items =
  ignore <$> Collection_sql.delete_all_items db ~collection_id;%lwt
  Lwt_list.iter_s
    (fun item ->
      ignore
      <$> Collection_sql.add_one_item
          db
          ~collection_id
          ~item_id: (Entity_id.to_untagged @@ Entity_row.to_id item)
    )
    items

let create db ~owner_id collection =
  let%lwt id = Entity.make_private db `Collection owner_id in
  ignore <$> collection_form_to_sql (Collection_sql.create db) id collection;%lwt
  update_other_tables db ~collection_id: id ~items: collection.items;%lwt
  lwt id

let update db id collection =
  Entity.touch db id;%lwt
  ignore <$> collection_form_to_sql (fun ~id -> Collection_sql.update db ~id) id collection;%lwt
  update_other_tables db ~collection_id: id ~items: collection.items

let delete db id =
  ignore <$> Collection_sql.delete_all_items db ~collection_id: id;%lwt
  ignore <$> Collection_sql.delete db ~id;%lwt
  Entity.delete db id
