(** {1 User} *)

open Nes
open Model_unix

(** {2 Queries} *)

val get_row_for : Connection.t -> actor_id: User_id.t option -> User_id.t list -> (User_id.t -> User_row.t option) Lwt.t
val get_row : Connection.t -> actor_id: User_id.t option -> User_id.t -> User_row.t option Lwt.t
val get_view : Connection.t -> actor_id: User_id.t option -> User_id.t -> User_view.t option Lwt.t
val get_form : Connection.t -> User_id.t -> User_form.t option Lwt.t
val get_actor : Connection.t -> User_id.t -> Actor.t option Lwt.t
val search : Connection.t -> actor_id: User_id.t option -> User_query.t -> (User_row.t * float) list Lwt.t

val create :
  Connection.t ->
  User_form.t ->
  password_reset_token_hash: Password_reset_token_hash.t ->
  password_reset_token_max_date: Time.t ->
  User_id.t Lwt.t

val update : Connection.t -> User_id.t -> User_form.t -> unit Lwt.t

(** {2 From username} *)

val get_actor_from_username : Connection.t -> Username.t -> Actor.t option Lwt.t
val get_password_from_username : Connection.t -> Username.t -> Password_hash.t option Lwt.t
val get_password_reset_token_from_username : Connection.t -> Username.t -> (Password_reset_token_hash.t * Time.t) option Lwt.t

(** {2 FIXME: Clean up the following} *)

val set_password_reset_token : Connection.t -> User_id.t -> Password_reset_token_hash.t -> Time.t -> unit Lwt.t
(** For the given user, set the password reset token and max date, and clear the
    password and remember me tokens. *)

val set_password : Connection.t -> User_id.t -> Password_hash.t -> unit Lwt.t
(** For the given user, set the password and clear the password reset token. *)

val find_remember_me_token : Connection.t -> User_id.t -> Remember_me_key.t -> (Remember_me_token_hash.t * Time.t) option Lwt.t
val add_remember_me_token : Connection.t -> User_id.t -> Remember_me_key.t -> Remember_me_token_hash.t -> Time.t -> unit Lwt.t
val remove_one_remember_me_token : Connection.t -> User_id.t -> Remember_me_key.t -> unit Lwt.t
val remove_all_remember_me_tokens : Connection.t -> User_id.t -> unit Lwt.t

val set_omniscience : Connection.t -> User_id.t -> bool -> unit Lwt.t
(** For the given user, set omniscience to the given boolean. *)
