type owner

type connection'

val wrap_connection : Postgresql.connection -> connection'
val unwrap_connection : connection' -> Postgresql.connection

(** With owner should be called whenever some piece of code is claiming
    ownership on a connection. It will track the ownership through Lwt threads
    on one hand and via the database handle on the other hand and will report
    any inconsistencies. This is useful to detect incorrect concurrent uses of
    the same database handle. *)
val with_owner : label: string -> connection' -> (unit -> 'a Lwt.t) -> 'a Lwt.t

include Sqlgg_traits.M_io with
type 'a connection = connection'
and type 'a IO.future = 'a Lwt.t
and type Types.Bool.t = bool
and type Types.Int.t = int64
and type Types.UInt64.t = Unsigned.UInt64.t
and type Types.Float.t = float
and type Types.Text.t = string
and type Types.Blob.t = string
and type Types.Decimal.t = float
and type Types.Datetime.t = NesTime.t
and type Types.Json.t = Sqlgg_trait_types.json
and type Types.Json_path.t = Sqlgg_trait_types.json_path
and type Types.One_or_all.t = Sqlgg_trait_types.one_or_all
and type Types.Any.t = string
