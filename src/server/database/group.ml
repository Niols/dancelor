open Nes_unix
open Dancelor_common
open Names
open Sql_to_row
open Sql_to_view
open Sql_to_form
open Form_to_sql
open Utils

module Group_sql = Group_sql.Sqlgg(Sqlgg_postgresql)

let get_row_for db ~actor_id ids : (Group_id.t -> Group_row.t option) Lwt.t =
  let%lwt row_for =
    iter_to_get_single
      (Group_sql.get_rows db ~ids)
      (fun k ~id -> group_sql_to_row ~id ~k: (k id))
  in
  let%lwt collections_for = collection_names_for_items db ~actor_id ids in
  lwt @@ fun id ->
  Option.flip_map (row_for id) @@ fun row ->
  row ~collections_for

let get_row db ~actor_id id =
  (fun f -> f id) <$> get_row_for db ~actor_id [id]

let get_members_for db ~actor_id group_ids =
  let%lwt (user_ids, members_for) =
    with_collector @@ fun collect_user_ids ->
    iter_to_get_list
      (Group_sql.get_members_for db ~group_ids)
      (fun k ~group_id ~id ->
        collect_user_ids id;
        user_sql_to_row ~id ~k: (k group_id)
      )
  in
  let%lwt collections_for = collection_names_for_items db ~actor_id user_ids in
  lwt @@ fun group_id ->
  List.map
    (fun member ->
      member ~collections_for
    )
    (members_for group_id)

let get_view db ~actor_id id : Group_view.t option Lwt.t =
  let%lwt members = (fun f -> f id) <$> get_members_for db ~actor_id [id] in
  let%lwt collections = (fun f -> f id) <$> collection_names_for_items db ~actor_id [id] in
  Group_sql.Single.get_view db ~id (group_sql_to_view ~id ~members ~collections ~k: Fun.id)

let get_form db ~actor_id id : Group_form.t option Lwt.t =
  let%lwt members = (fun f -> f id) <$> get_members_for db ~actor_id [id] in
  Group_sql.Single.get_form db ~id (group_sql_to_form ~id ~members ~k: With_id.form)

let search db ~actor_id query : (Group_row.t * float) list Lwt.t =
  let {Query.common = {terms; collection}; specific = ()} = query in
  let%lwt (ids, results) =
    with_collector @@ fun collect_ids ->
    Group_sql.List.search
      db
      ~terms
      ~collection: (option_to_sql collection)
      (fun ~score ~id ->
        collect_ids id;
        group_sql_to_row ~id ~k: (Pair.snoc score)
      )
  in
  let%lwt collections_for = collection_names_for_items db ~actor_id ids in
  lwt @@
    List.map (Pair.map_fst @@ fun row -> row ~collections_for) results

let update_other_tables db ~group_id ~members =
  ignore <$> Group_sql.delete_all_members db ~group_id;%lwt
  Lwt_list.iter_s
    (fun member ->
      ignore <$> Group_sql.add_one_member db ~group_id ~member_id: (User_row.id member)
    )
    members

let create db group =
  let%lwt id = Entity.make_public db `Group in
  ignore <$> group_form_to_sql (Group_sql.create db) id group;%lwt
  update_other_tables db ~group_id: id ~members: group.members;%lwt
  lwt id

let update db id group =
  Entity.touch db id;%lwt
  ignore <$> group_form_to_sql (fun ~id -> Group_sql.update db ~id) id group;%lwt
  update_other_tables db ~group_id: id ~members: group.members
