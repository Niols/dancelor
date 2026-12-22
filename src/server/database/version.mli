open Nes
open Dancelor_common

val get_row_for : actor_id: User_id.t option -> Version_id.t list -> (Version_id.t -> Version_row.t option) Lwt.t
val get_view : actor_id: User_id.t option -> Version_id.t -> Version_view.t option Lwt.t
val get_form : actor_id: User_id.t option -> Version_id.t -> Version_form.t option Lwt.t
val get_views_for_tune : actor_id: User_id.t option -> Tune_id.t -> Version_view.t list Lwt.t
val get_content : actor_id: User_id.t option -> Version_id.t -> Version_content.t option Lwt.t
val search : actor_id: User_id.t option -> Version_query.t -> (Version_row.t * float) list Lwt.t

val create : Connection.t -> owner_id: User_id.t -> Version_form.t -> Version_id.t Lwt.t
val update : Connection.t -> Version_id.t -> Version_form.t -> unit Lwt.t
val delete : Connection.t -> Version_id.t -> unit Lwt.t

(** Returns all the versions of the database, without filtering anything on the
    current actor. Only meant for internal use. *)
val unsafe_get_all_forms : unit -> (Version_id.t, Version_form.t) With_id.t list Lwt.t
