open Nes
open Dancelor_common

val get_row_for : Connection.t -> actor_id: User_id.t option -> Tune_id.t list -> (Tune_id.t -> Tune_row.t option) Lwt.t
val get_rows_for_dance : Connection.t -> actor_id: User_id.t option -> Dance_id.t -> Tune_row.t list Lwt.t
val get_view : Connection.t -> actor_id: User_id.t option -> Tune_id.t -> Tune_view.t option Lwt.t
val get_form : Connection.t -> actor_id: User_id.t option -> Tune_id.t -> Tune_form.t option Lwt.t
val search : Connection.t -> actor_id: User_id.t option -> Tune_query.t -> (Tune_row.t * float) list Lwt.t

val create : Connection.t -> owner_id: User_id.t -> Tune_form.t -> Tune_id.t Lwt.t
val update : Connection.t -> Tune_id.t -> Tune_form.t -> unit Lwt.t
val delete : Connection.t -> Tune_id.t -> unit Lwt.t

val composer_names_for : Connection.t -> Tune_id.t list -> (Tune_id.t -> Person_name.t list) Lwt.t
val composer_rows_for : Connection.t -> actor_id: User_id.t option -> Tune_id.t list -> (Tune_id.t -> Person_row.t list) Lwt.t
val extra_names_for : Connection.t -> Tune_id.t list -> (Tune_id.t -> string list) Lwt.t
val dance_rows_for : Connection.t -> actor_id: User_id.t option -> Tune_id.t list -> (Tune_id.t -> Dance_row.t list) Lwt.t
