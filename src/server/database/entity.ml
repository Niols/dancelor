open Nes
open Dancelor_common
open Names
open Sql_to_row
open Utils

module Entity_sql = Entity_sql.Sqlgg(Sqlgg_postgresql)

type visibility = [
  | `Owners_only
  | `Everyone
  | `Select_viewers
]

type visibility_or_public = [visibility | `Public]

let classify_type : Entity_type.t -> [`Public | `Private] = function
  | `Dance | `Person | `Tune | `User | `Version | `Group -> `Public
  | `Set | `Book | `Collection -> `Private

(** Handles only the insertion into the ["entities"] table. In particular, this
    function does not handle the ["entity_actors"] table; see
    {!insert_or_update_private}. *)
let insert_to_entities_table db ~is_public type_ =
  let rec make () =
    let id = Id.make () in
    match%lwt Entity_sql.get_type_unsafe db ~id with
    | None ->
      let%lwt _ = Entity_sql.register db ~id ~type_ ~is_public in
      lwt @@ Id.unsafe_coerce id
    | Some _ ->
      make () (* extremely unlikely *)
  in make ()

let make_public db type_ =
  assert (classify_type type_ = `Public);
  (* Public objects only need the ["entities"] table in which they have no
     visibility field. *)
  insert_to_entities_table db type_ ~is_public: true

let make_private db type_ owner =
  assert (classify_type type_ = `Private);
  let%lwt id = insert_to_entities_table db type_ ~is_public: false in
  ignore
  <$> Entity_sql.add_one_actor
      db
      ~entity_id: id
      ~user_id: (Some owner)
      ~group_id: None
      ~role: Owner;%lwt
  lwt @@ Id.unsafe_coerce id

let touch db id =
  ignore <$> Entity_sql.touch db ~id: (Id.unsafe_coerce id)

let delete db id =
  let id = Id.unsafe_coerce id in
  ignore <$> Entity_sql.delete_all_actors db ~entity_id: id;%lwt
  ignore <$> Entity_sql.delete db ~id

let get_newest_resources db ~actor_id ~limit =
  assert (limit <= 1000);
  let%lwt newest =
    Entity_sql.List.get_newest_resources db ~actor_id ~limit: (Int64.of_int limit) (fun ~id ~type_ ->
      let type_ = match type_ with #Resource_type.t as t -> t | _ -> assert false in
      some @@ Resource_id.of_untagged type_ id
    )
  in
  lwt @@ List.filter_map Fun.id newest

let get_permission db ~actor_id id =
  let id = Id.unsafe_coerce id in
  Entity_sql.Single.get_permission db ~actor_id ~id sql_to_permission

let get_actor_roles db ~actor_id entity_id =
  let entity_id = Id.unsafe_coerce entity_id in
  let%lwt (user_ids, (group_ids, actor_roles)) =
    with_collector @@ fun collect_user_ids ->
    with_collector @@ fun collect_group_ids ->
    Entity_sql.List.get_actor_roles
      db
      ~entity_id
      (fun ~role ~user_id ~username ~user_full_name ~group_id ~group_name ->
        match (user_id, username), (group_id, group_name) with
        | (Some id, Some username), (None, None) ->
          collect_user_ids id;
          let full_name = user_full_name in
          user_sql_to_row ~id ~username ~full_name ~k: (fun user -> (`User user, role))
        | (None, None), (Some id, Some name) ->
          collect_group_ids id;
          group_sql_to_row ~id ~name ~k: (fun group -> (`Group group, role))
        | _ -> assert false
      )
  in
  let%lwt user_collections_for = collection_names_for_items db ~actor_id user_ids in
  let%lwt group_collections_for = collection_names_for_items db ~actor_id group_ids in
  lwt @@
    List.map
      (
        Pair.map_fst @@ function
          | `User user -> `User (user ~collections_for: user_collections_for)
          | `Group group -> `Group (group ~collections_for: group_collections_for)
      )
      actor_roles

let set_is_public db id is_public =
  let id = Id.unsafe_coerce id in
  ignore <$> Entity_sql.set_is_public db ~id ~is_public

let set_actor_roles db id actor_roles =
  let id = Id.unsafe_coerce id in
  ignore <$> Entity_sql.delete_all_actors db ~entity_id: id;%lwt
  Lwt_list.iter_s
    (fun (principal_row, role) ->
      let (user_id, group_id) =
        match principal_row with
        | `User {User_row.id; _} -> (Some id, None)
        | `Group {Group_row.id; _} -> (None, Some id)
      in
      ignore <$> Entity_sql.add_one_actor db ~entity_id: id ~user_id ~group_id ~role
    )
    actor_roles

let get_type db ~actor_id id =
  Entity_sql.Single.get_type db ~actor_id ~id (fun ~type_ -> type_)
