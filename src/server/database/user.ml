open Nes_unix
open Dancelor_common
open Sql_to_name
open Sql_to_row
open Sql_to_view
open Sql_to_form

module User_sql = User_sql.Sqlgg(Sqlgg_postgresql)

let collection_source_names_for db ~actor_id user_ids =
  let user_ids = match user_ids with `One_of ids -> `One_of (List.map User_id.unsafe_to_any ids) | `All -> `All in
  Utils.fold_to_get_list
    (User_sql.Fold.collection_source_names_for db ~actor_id ~item_ids: user_ids)
    (fun k ~item_id -> collection_sql_to_name ~k: (k @@ User_id.unsafe_of_any item_id))

let get_row_for ~actor_id ids : (User_id.t -> User_row.t option) Lwt.t =
  Connection.with_ @@ fun db ->
  let%lwt collection_source_names_for = collection_source_names_for db ~actor_id (`One_of ids) in
  Utils.fold_to_get_single
    (User_sql.Fold.get_rows db ~ids)
    (fun k ~id -> user_sql_to_row ~id ~collection_sources: (collection_source_names_for id) ~k: (k id))

let get_row ~actor_id id =
  (fun f -> f id) <$> get_row_for ~actor_id [id]

let collection_source_names_for_groups_of db ~actor_id user_ids =
  Utils.fold_to_get_list
    (User_sql.Fold.collection_source_names_for_groups_of db ~actor_id ~user_ids)
    (fun k ~item_id -> collection_sql_to_name ~k: (k @@ Group_id.unsafe_of_any item_id))

let make_groups_for db ~actor_id user_ids =
  let%lwt collection_source_names_for = collection_source_names_for_groups_of db ~actor_id user_ids in
  Utils.fold_to_get_list
    (User_sql.Fold.groups_for db ~user_ids)
    (fun k ~user_id ~id -> group_sql_to_row ~id ~collection_sources: (collection_source_names_for id) ~k: (k user_id))

let get_view ~actor_id id : User_view.t option Lwt.t =
  Connection.with_ @@ fun db ->
  let%lwt collection_sources = (fun f -> f id) <$> collection_source_names_for db ~actor_id (`One_of [id]) in
  let%lwt groups = (fun f -> f id) <$> make_groups_for db ~actor_id (`One_of [id]) in
  User_sql.Single.get_view db ~id (user_sql_to_view ~id ~collection_sources ~groups ~k: Fun.id)

let get_form id : User_form.t option Lwt.t =
  Connection.with_ @@ fun db ->
  User_sql.Single.get_form db ~id (user_sql_to_form ~id ~k: With_id.form)

let search ~actor_id query : (User_row.t * float) list Lwt.t =
  let {Query.common = {terms; collection}; specific = ()} = query in
  Connection.with_ @@ fun db ->
  let%lwt collection_source_names_for = collection_source_names_for db ~actor_id `All in
  User_sql.List.search
    db
    ~terms
    ~collection: (Utils.option_to_sql collection)
    (fun ~score ~id ->
      user_sql_to_row
        ~id
        ~collection_sources: (collection_source_names_for id)
        ~k: (Pair.snoc score)
    )

let get_actor_gen f =
  Connection.with_ @@ fun db ->
  match%lwt f db with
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
      | Some id, Some name -> Some {Person_row.id; name};
      | _ -> assert false
    }

let get_actor id =
  get_actor_gen (fun db -> User_sql.get_actor db ~id)

let get_actor_from_username username =
  get_actor_gen (fun db -> User_sql.get_actor_from_username db ~username: (Username.to_string username))

(* Legacy *)

let get_password_from_username username =
  let username = Username.to_string username in
  Connection.with_ @@ fun db ->
  Option.join
  <$> User_sql.Single.get_password_from_username db ~username (fun ~password -> password)

let get_password_reset_token_from_username username =
  let username = Username.to_string username in
  Connection.with_ @@ fun db ->
  Option.join
  <$> User_sql.Single.get_password_reset_token_from_username db ~username (fun ~password_reset_token_hash ~password_reset_token_max_date ->
      Option.bind password_reset_token_hash @@ fun password_reset_token_hash ->
      Option.bind password_reset_token_max_date @@ fun password_reset_token_max_date ->
      Some (password_reset_token_hash, password_reset_token_max_date)
    )

let create {User_form.username; full_name; email} ~password_reset_token_hash ~password_reset_token_max_date =
  Connection.with_ @@ fun db ->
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

let update id {User_form.username; full_name; email} =
  Connection.with_ @@ fun db ->
  ignore
  <$> User_sql.update
      db
      ~id
      ~username: (Username.to_string username)
      ~full_name: (Option.map NEString.to_string full_name)
      ~email

let remove_all_remember_me_tokens user_id =
  Connection.with_ @@ fun db ->
  (* FIXME: an index covering user_id *)
  ignore
  <$> User_sql.remove_all_remember_me_tokens db ~user_id

let remove_one_remember_me_token user_id key =
  Connection.with_ @@ fun db ->
  ignore
  <$> User_sql.remove_one_remember_me_token
      db
      ~user_id
      ~key

let set_password_reset_token id password_reset_token_hash password_reset_token_max_date =
  Connection.with_ @@ fun db ->
  ignore <$> remove_all_remember_me_tokens id;%lwt
  ignore
  <$> User_sql.set_password_reset_token
      db
      ~id
      ~password_reset_token_hash: (Some password_reset_token_hash)
      ~password_reset_token_max_date: (Some password_reset_token_max_date)

let set_password id password =
  Connection.with_ @@ fun db ->
  ignore <$> remove_all_remember_me_tokens id;%lwt
  ignore <$> User_sql.set_password db ~id ~password: (Some password)

let find_remember_me_token user_id key =
  Connection.with_ @@ fun db ->
  User_sql.Single.find_remember_me_token
    db
    ~user_id
    ~key
    (fun ~hash ~max_date -> (hash, max_date))

let add_remember_me_token user_id key hash max_date =
  Connection.with_ @@ fun db ->
  ignore <$> User_sql.add_remember_me_token db ~user_id ~key ~hash ~max_date

let set_omniscience id value =
  Connection.with_ @@ fun db ->
  ignore <$> User_sql.set_omniscience db ~id ~omniscience: value
