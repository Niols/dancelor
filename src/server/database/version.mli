open Nes
open Dancelor_common

val get_row_for : Connection.t -> actor_id: User_id.t option -> Version_id.t list -> (Version_id.t -> Version_row.t option) Lwt.t
val get_view : Connection.t -> actor_id: User_id.t option -> Version_id.t -> Version_view.t option Lwt.t
val get_form : Connection.t -> actor_id: User_id.t option -> Version_id.t -> Version_form.t option Lwt.t
val get_views_for_tune : Connection.t -> actor_id: User_id.t option -> Tune_id.t -> Version_view.t list Lwt.t
val get_content : Connection.t -> actor_id: User_id.t option -> Version_id.t -> Version_content.t option Lwt.t
val search : Connection.t -> actor_id: User_id.t option -> Version_query.t -> (Version_row.t * float) list Lwt.t

val create : Connection.t -> owner_id: User_id.t -> Version_form.t -> Version_id.t Lwt.t
val update : Connection.t -> Version_id.t -> Version_form.t -> unit Lwt.t
val delete : Connection.t -> Version_id.t -> unit Lwt.t

(** Returns all the versions of the database, without filtering anything on the
    current actor. Only meant for internal use. *)
val unsafe_get_all_forms : Connection.t -> (Version_id.t, Version_form.t) With_id.t list Lwt.t

val arranger_names_for : Connection.t -> Version_id.t list -> (Version_id.t -> Person_name.t list) Lwt.t
val arranger_rows_for : Connection.t -> actor_id: User_id.t option -> Version_id.t list -> (Version_id.t -> Person_row.t list) Lwt.t
