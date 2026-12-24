open Nes_unix
open Dancelor_common
open Names
open Sql_to_row
open Sql_to_view
open Sql_to_form
open Utils

module User_sql = User_sql.Sqlgg(Sqlgg_postgresql)

let get_row_for db ~actor_id ids : (User_id.t -> User_row.t option) Lwt.t =
  let%lwt row_for =
    iter_to_get_single
      (User_sql.get_rows db ~ids)
      (fun k ~id -> user_sql_to_row ~id ~k: (k id))
  in
  let%lwt collections_for = collection_names_for_items db ~actor_id ids in
  lwt @@ fun id ->
  Option.flip_map (row_for id) @@ fun row ->
  row ~collections_for

let get_row db ~actor_id id =
  (fun f -> f id) <$> get_row_for db ~actor_id [id]

let make_groups_for db ~actor_id user_ids =
  let%lwt (group_ids, groups_for) =
    with_collector @@ fun collect_group_ids ->
    iter_to_get_list
      (User_sql.groups_for db ~user_ids)
      (fun k ~user_id ~id ->
        collect_group_ids id;
        group_sql_to_row ~id ~k: (k user_id)
      )
  in
  let%lwt collections_for = collection_names_for_items db ~actor_id group_ids in
  lwt @@ fun user_id ->
  List.map
    (fun group -> group ~collections_for)
    (groups_for user_id)

let get_view db ~actor_id id : User_view.t option Lwt.t =
  let%lwt groups = (fun f -> f id) <$> make_groups_for db ~actor_id [id] in
  let%lwt collections = (fun f -> f id) <$> collection_names_for_items db ~actor_id [id] in
  User_sql.Single.get_view db ~id (user_sql_to_view ~id ~groups ~collections ~k: Fun.id)

let get_form db id : User_form.t option Lwt.t =
  User_sql.Single.get_form db ~id (user_sql_to_form ~id ~k: With_id.form)

let search db ~actor_id query : (User_row.t * float) list Lwt.t =
  let {common = {terms; collection}; specific = ()} : User_query.t = query in
  let%lwt (ids, results) =
    with_collector @@ fun collect_ids ->
    User_sql.List.search
      db
      ~terms
      ~collection: (option_to_sql collection)
      (fun ~score ~id ->
        collect_ids id;
        user_sql_to_row ~id ~k: (Pair.snoc score)
      )
  in
  let%lwt collections_for = collection_names_for_items db ~actor_id ids in
  lwt @@ List.map (Pair.map_fst @@ fun row -> row ~collections_for) results

let get_actor_gen actor =
  match%lwt actor with
  | None -> lwt_none
  | Some (id, username, full_name, github_handle, role, omniscience, person_id, person_name) ->
    lwt_some {
      Actor.id;
      username = Username.of_string_exn username;
      full_name;
      github_handle;
      role;
      omniscience;
      person =
      match person_id, person_name with
      | None, None -> None
      | Some id, Some name ->
        Some {
          Person_row.id;
          name;
          sources = [];
        };
      | _ -> assert false
    }

let get_actor db id =
  get_actor_gen (User_sql.get_actor db ~id)

let get_actor_from_username db username =
  get_actor_gen (User_sql.get_actor_from_username db ~username: (Username.to_string username))

(* Legacy *)

let get_password_from_username db username =
  let username = Username.to_string username in
  Option.join
  <$> User_sql.Single.get_password_from_username db ~username (fun ~password -> password)

let get_password_reset_token_from_username db username =
  let username = Username.to_string username in
  Option.join
  <$> User_sql.Single.get_password_reset_token_from_username db ~username (fun ~password_reset_token_hash ~password_reset_token_max_date ->
      Option.bind password_reset_token_hash @@ fun password_reset_token_hash ->
      Option.bind password_reset_token_max_date @@ fun password_reset_token_max_date ->
      Some (password_reset_token_hash, password_reset_token_max_date)
    )

let create db {User_form.username; full_name; email} ~password_reset_token_hash ~password_reset_token_max_date =
  let%lwt id = Entity.make_public db `User in
  ignore
  <$> User_sql.create
      db
      ~id
      ~username: (Username.to_string username)
      ~full_name: (Option.map NEString.to_string full_name)
      ~email
      ~password_reset_token_hash: (Some password_reset_token_hash)
      ~password_reset_token_max_date: (Some password_reset_token_max_date);%lwt
  lwt id

let update db id {User_form.username; full_name; email} =
  ignore
  <$> User_sql.update
      db
      ~id
      ~username: (Username.to_string username)
      ~full_name: (Option.map NEString.to_string full_name)
      ~email

let remove_all_remember_me_tokens db user_id =
  (* FIXME: an index covering user_id *)
  ignore
  <$> User_sql.remove_all_remember_me_tokens db ~user_id

let remove_one_remember_me_token db user_id key =
  ignore
  <$> User_sql.remove_one_remember_me_token
      db
      ~user_id
      ~key

let set_password_reset_token db id password_reset_token_hash password_reset_token_max_date =
  ignore <$> remove_all_remember_me_tokens db id;%lwt
  ignore
  <$> User_sql.set_password_reset_token
      db
      ~id
      ~password_reset_token_hash: (Some password_reset_token_hash)
      ~password_reset_token_max_date: (Some password_reset_token_max_date)

let set_password db id password =
  ignore <$> remove_all_remember_me_tokens db id;%lwt
  ignore <$> User_sql.set_password db ~id ~password: (Some password)

let find_remember_me_token db user_id key =
  User_sql.Single.find_remember_me_token
    db
    ~user_id
    ~key
    (fun ~hash ~max_date -> (hash, max_date))

let add_remember_me_token db user_id key hash max_date =
  ignore <$> User_sql.add_remember_me_token db ~user_id ~key ~hash ~max_date

let set_omniscience db id value =
  ignore <$> User_sql.set_omniscience db ~id ~omniscience: value
