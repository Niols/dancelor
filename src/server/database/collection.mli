open Dancelor_common

val get_row_for : Connection.t -> actor_id: User_id.t option -> Collection_id.t list -> (Collection_id.t -> Collection_row.t option) Lwt.t
val get_view : Connection.t -> actor_id: User_id.t option -> Collection_id.t -> Collection_view.t option Lwt.t
val get_form : Connection.t -> actor_id: User_id.t option -> Collection_id.t -> Collection_form.t option Lwt.t
val search : Connection.t -> actor_id: User_id.t option -> Collection_query.t -> (Collection_row.t * float) list Lwt.t

val create : Connection.t -> owner_id: User_id.t -> Collection_form.t -> Collection_id.t Lwt.t
val update : Connection.t -> Collection_id.t -> Collection_form.t -> unit Lwt.t
val delete : Connection.t -> Collection_id.t -> unit Lwt.t
