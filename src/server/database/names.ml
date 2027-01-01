open Dancelor_common
open Utils

module Sql = struct
  module Dance_sql = Dance_sql.Sqlgg(Sqlgg_postgresql)
  module Version_sql = Version_sql.Sqlgg(Sqlgg_postgresql)
  module Set_sql = Set_sql.Sqlgg(Sqlgg_postgresql)
  module Collection_sql = Collection_sql.Sqlgg(Sqlgg_postgresql)
end
open Sql (* not include *)

(* Groups *)

let group_sql_to_name ~id ~name ~(k : Group_name.t -> 'w) : 'w =
  k {id; name}

(* Persons *)

let person_sql_to_name ~id ~name ~(k : Person_name.t -> 'w) : 'w =
  k {id; name}

let person_sql_to_name_with_details
    ~id
    ~name
    ~details
    ~(k : Person_name_with_details.t -> 'w)
    : 'w
  =
  k {id; name; details}

let deviser_names_for_dances db dance_ids =
  iter_to_get_list
    (Dance_sql.deviser_names_for_dances db ~dance_ids)
    (fun k ~dance_id -> person_sql_to_name ~k: (k dance_id))

let conceptor_names_for_sets db set_ids =
  iter_to_get_list
    (Set_sql.conceptor_names_for db ~set_ids)
    (fun k ~set_id -> person_sql_to_name ~k: (k set_id))

(* Tunes *)

let tune_sql_to_name ~id ~name ~(k : Tune_name.t -> 'w) : 'w =
  k {id; name}

(* Versions *)

let version_sql_to_name ~id ~name ~(k : Version_name.t -> 'w) : 'w =
  k {id; name}

let version_names_for_sets db set_ids =
  iter_to_get_list
    (Set_sql.version_names_for_sets db ~set_ids)
    (fun k ~set_id ~id -> version_sql_to_name ~id ~k: (k set_id))

(* Books *)

let book_sql_to_name
    ~id
    ~name
    ~short_name
    ~(k : Book_name.t -> 'w)
    : 'w
  =
  k {id; name; short_name}

let book_source_names_for_dances ~actor_id db dance_ids =
  iter_to_get_list
    (Dance_sql.book_source_names_for_dances db ~actor_id ~dance_ids)
    (fun k ~dance_id -> book_sql_to_name ~k: (k dance_id))

let book_source_names_for_versions ~actor_id db version_ids =
  iter_to_get_list
    (Version_sql.book_source_names_for_versions db ~actor_id ~version_ids)
    (fun k ~version_id -> book_sql_to_name ~k: (k version_id))

let book_source_names_for_sets db ~actor_id set_ids =
  iter_to_get_list
    (Set_sql.book_source_names_for_sets db ~actor_id ~set_ids)
    (fun k ~set_id -> book_sql_to_name ~k: (k set_id))

let source_sql_to_book_name_with_details
    ~id
    ~name
    ~short_name
    ~display_name
    ~(k : Source_names.book_name_with_details -> 'w)
    : 'w
  =
  k {name = {id; name; short_name}; display_name}

(* Collections *)

let collection_sql_to_name
    ~id
    ~name
    ~short_name
    ~(k : Collection_name.t -> 'w)
    : 'w
  =
  k {
    id;
    name;
    short_name;
  }

let collection_names_for_items
  : 'tag. _ -> actor_id: _ -> 'tag Id.t list -> ('tag Id.t -> Collection_name.t list) Lwt.t
= fun db ~actor_id item_ids ->
  let item_ids = Id.unsafe_coerce_list item_ids in
  iter_to_get_list
    (Collection_sql.collection_names_for_items db ~actor_id ~item_ids)
    (fun k ~item_id ->
      let item_id = Id.unsafe_coerce item_id in
      collection_sql_to_name ~k: (k item_id)
    )
