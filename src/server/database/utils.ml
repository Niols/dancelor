open Nes

(** [iter_to_get_single fold k] transforms an sqlgg [iter] function into a
    key-value function by folding over [k] to which we pass a function
    registering a new key-value binding. *)
let iter_to_get_single iter k =
  let t = Hashtbl.create 8 in
  iter (k (fun key value -> assert (not @@ Hashtbl.mem t key); Hashtbl.add t key value));%lwt
  lwt (Hashtbl.find_opt t)

(** Same as {!iter_to_get_single} but several values can appear for the same
    key. They appear in the resulting list in original order. *)
let iter_to_get_list iter k =
  let t = Hashtbl.create 8 in
  iter (k (fun key value -> Hashtbl.add t key value));%lwt
  lwt (List.rev % Hashtbl.find_all t)

type 'a sql_option = [`None | `Some of 'a]

let option_to_sql : 'a option -> 'a sql_option = function
  | None -> `None
  | Some x -> `Some x

let sql_to_option : 'a sql_option -> 'a option = function
  | `None -> None
  | `Some x -> Some x

type 'a all_or_one_of = [`All | `One_of of 'a list]

let map_all_or_one_of f = function
  | `All -> `All
  | `One_of xs -> `One_of (List.map f xs)

let with_collector f =
  let collector = ref [] in
  let%lwt result = f (fun xs -> collector := xs :: !collector) in
  lwt (List.rev !collector, result)
