open Nes
open Dancelor_common

val get_row_for : actor_id: User_id.t option -> Tune_id.t list -> (Tune_id.t -> Tune_row.t option) Lwt.t
val get_rows_for_dance : actor_id: User_id.t option -> Dance_id.t -> Tune_row.t list Lwt.t
val get_view : actor_id: User_id.t option -> Tune_id.t -> Tune_view.t option Lwt.t
val get_form : actor_id: User_id.t option -> Tune_id.t -> Tune_form.t option Lwt.t
val search : actor_id: User_id.t option -> Tune_query.t -> (Tune_row.t * float) list Lwt.t

val create : Connection.t -> owner_id: User_id.t -> Tune_form.t -> Tune_id.t Lwt.t
val update : Connection.t -> Tune_id.t -> Tune_form.t -> unit Lwt.t
val delete : Connection.t -> Tune_id.t -> unit Lwt.t
