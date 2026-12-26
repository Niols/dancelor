open Dancelor_common

val get_row_for : Connection.t -> actor_id: User_id.t option -> Book_id.t list -> (Book_id.t -> Book_row.t option) Lwt.t
val get_view : Connection.t -> actor_id: User_id.t option -> Book_id.t -> Book_view.t option Lwt.t
val get_form : Connection.t -> actor_id: User_id.t option -> Book_id.t -> Book_form.t option Lwt.t
val search : Connection.t -> actor_id: User_id.t option -> Book_query.t -> (Book_row.t * float) list Lwt.t

val create : Connection.t -> owner_id: User_id.t -> Book_form.t -> Book_id.t Lwt.t
val update : Connection.t -> Book_id.t -> Book_form.t -> unit Lwt.t
val delete : Connection.t -> Book_id.t -> unit Lwt.t

val cover : Connection.t -> Book_id.t -> string option Lwt.t
