open Nes
open Dancelor_common

val get_row_for : Connection.t -> actor_id: User_id.t option -> Dance_id.t list -> (Dance_id.t -> Dance_row.t option) Lwt.t
val get_view : Connection.t -> actor_id: User_id.t option -> Dance_id.t -> Dance_view.t option Lwt.t
val get_form : Connection.t -> actor_id: User_id.t option -> Dance_id.t -> Dance_form.t option Lwt.t
val search : Connection.t -> actor_id: User_id.t option -> Dance_query.t -> (Dance_row.t * float) list Lwt.t

val create : Connection.t -> owner_id: User_id.t -> Dance_form.t -> Dance_id.t Lwt.t
val update : Connection.t -> Dance_id.t -> Dance_form.t -> unit Lwt.t
val delete : Connection.t -> Dance_id.t -> unit Lwt.t
