open Nes
open Dancelor_common
open Names
open Sql_to_row
open Sql_to_view
open Sql_to_form
open Form_to_sql
open Utils

module Collection_sql = Collection_sql.Sqlgg(Sqlgg_postgresql)

let get_row_for db ~actor_id ids : (Collection_id.t -> Collection_row.t option) Lwt.t =
  let%lwt row_for =
    iter_to_get_single
      (Collection_sql.get_rows db ~ids ~actor_id)
      (fun k ~id -> collection_sql_to_row ~id ~k: (k id))
  in
  let%lwt collections_for = collection_names_for_items db ~actor_id ids in
  lwt @@ fun id ->
  Option.map (fun row -> row ~collections_for) (row_for id)

let get_view db ~actor_id id : Collection_view.t option Lwt.t =
  let%lwt collections = (fun f -> f id) <$> collection_names_for_items db ~actor_id [id] in
  Collection_sql.Single.get_view
    db
    ~id
    ~actor_id
    (collection_sql_to_view ~collections ~k: Fun.id)

let item_rows_for db ~actor_id id =
  let user_ids : User_id.t list ref = ref [] in
  let group_ids : Group_id.t list ref = ref [] in
  let person_ids : Person_id.t list ref = ref [] in
  let dance_ids : Dance_id.t list ref = ref [] in
  let tune_ids : Tune_id.t list ref = ref [] in
  let version_ids : Version_id.t list ref = ref [] in
  let set_ids : Set_id.t list ref = ref [] in
  let book_ids : Book_id.t list ref = ref [] in
  let subcollection_ids : Collection_id.t list ref = ref [] in
  let tuck x r = r := x :: !r in
  Collection_sql.Fold.item_ids_with_types
    db
    ~actor_id
    ~id
    (fun ~item_id ~item_type () ->
      match Entity_id.of_untagged item_type item_id with
      | `User id -> tuck id user_ids
      | `Group id -> tuck id group_ids
      | `Person id -> tuck id person_ids
      | `Dance id -> tuck id dance_ids
      | `Tune id -> tuck id tune_ids
      | `Version id -> tuck id version_ids
      | `Set id -> tuck id set_ids
      | `Book id -> tuck id book_ids
      | `Collection id -> tuck id subcollection_ids
    )
    ();%lwt
  let%lwt user_row_for = User.get_row_for db ~actor_id !user_ids in
  let%lwt group_row_for = Group.get_row_for db ~actor_id !group_ids in
  let%lwt person_row_for = Person.get_row_for db ~actor_id !person_ids in
  let%lwt dance_row_for = Dance.get_row_for db ~actor_id !dance_ids in
  let%lwt tune_row_for = Tune.get_row_for db ~actor_id !tune_ids in
  let%lwt version_row_for = Version.get_row_for db ~actor_id !version_ids in
  let%lwt set_row_for = Set.get_row_for db ~actor_id !set_ids in
  let%lwt book_row_for = Book.get_row_for db ~actor_id !book_ids in
  let%lwt subcollection_row_for = get_row_for db ~actor_id !subcollection_ids in
  lwt @@
    List.flatten [
      List.map (Principal_row.user % Option.get % user_row_for) !user_ids;
      List.map (Principal_row.group % Option.get % group_row_for) !group_ids;
      List.map (Resource_row.person % Option.get % person_row_for) !person_ids;
      List.map (Resource_row.dance % Option.get % dance_row_for) !dance_ids;
      List.map (Resource_row.tune % Option.get % tune_row_for) !tune_ids;
      List.map (Resource_row.version % Option.get % version_row_for) !version_ids;
      List.map (Resource_row.set % Option.get % set_row_for) !set_ids;
      List.map (Resource_row.book % Option.get % book_row_for) !book_ids;
      List.map (Resource_row.collection % Option.get % subcollection_row_for) !subcollection_ids;
    ]

let get_form db ~actor_id id : Collection_form.t option Lwt.t =
  let%lwt items = item_rows_for db ~actor_id id in
  Collection_sql.Single.get_form db ~id ~actor_id (
    collection_sql_to_form
      ~items
      ~k: With_id.form
  )

let search db ~actor_id query : (Collection_row.t * float) list Lwt.t =
  let {Query.common = {terms; collection}; specific = {Collection_query.contains}} = query in
  let%lwt (ids, results) =
    with_collector @@ fun collect_ids ->
    Collection_sql.List.search
      db
      ~actor_id
      ~terms
      ~collection: (option_to_sql collection)
      ~contains: (option_to_sql contains)
      (fun ~score ~id ->
        collect_ids id;
        collection_sql_to_row ~id ~k: (Pair.snoc score)
      )
  in
  let%lwt collections_for = collection_names_for_items db ~actor_id ids in
  lwt @@ List.map (Pair.map_fst @@ fun row -> row ~collections_for) results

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
