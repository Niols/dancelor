open Nes
open Dancelor_common
open Names
open Rows
open Sql_to_row
open Sql_to_view
open Sql_to_form
open Form_to_sql
open Utils

module Dance_sql = Dance_sql.Sqlgg(Sqlgg_postgresql)

let get_extra_names_for db dance_ids =
  iter_to_get_list
    (Dance_sql.get_extra_names_for db ~dance_ids)
    (fun k ~dance_id ~extra_name -> k dance_id extra_name)

let tune_rows_for db ~actor_id dance_ids =
  let%lwt tune_ids, tunes_for =
    with_collector @@ fun collect_tune_ids ->
    iter_to_get_list
      (Dance_sql.tune_rows_for db ~dance_ids)
      (fun k ~dance_id ~id ->
        collect_tune_ids id;
        tune_sql_to_row
          ~id
          ~k: (k dance_id)
      )
  in
  let%lwt composers_for = Tune.composer_names_for db tune_ids in
  let%lwt collections_for = collection_names_for_items db ~actor_id tune_ids in
  lwt @@ fun dance_id ->
  List.map (fun tune -> tune ~composers_for ~collections_for) (tunes_for dance_id)

let get_row_for db ~actor_id ids : (Dance_id.t -> Dance_row.t option) Lwt.t =
  let%lwt row_for =
    iter_to_get_single
      (Dance_sql.get_rows db ~ids)
      (fun k ~id ->
        dance_sql_to_row
          ~id
          ~k: (k id)
      )
  in
  let%lwt devisers_for = deviser_names_for_dances db ids in
  let%lwt collections_for = collection_names_for_items db ~actor_id ids in
  let%lwt book_sources_for = book_source_names_for_dances db ~actor_id ids in
  lwt @@ fun id -> Option.map (fun row -> row ~devisers_for ~book_sources_for ~collections_for) (row_for id)

let get_view db ~actor_id id : Dance_view.t option Lwt.t =
  let%lwt book_sources = (fun f -> f id) <$> book_source_names_for_dances ~actor_id db [id] in
  let%lwt collections = (fun f -> f id) <$> collection_names_for_items ~actor_id db [id] in
  let%lwt extra_names = (fun f -> f id) <$> get_extra_names_for db [id] in
  let%lwt devisers = (fun f -> f id) <$> deviser_names_for_dances db [id] in
  let%lwt tunes = (fun f -> f id) <$> tune_rows_for db ~actor_id [id] in
  Dance_sql.Single.get_view db ~id (dance_sql_to_view ~extra_names ~devisers ~tunes ~book_sources ~collections ~k: Fun.id)

let get_form db ~actor_id id : Dance_form.t option Lwt.t =
  let%lwt extra_names = (fun f -> f id) <$> get_extra_names_for db [id] in
  let%lwt devisers = (fun f -> f id) <$> deviser_rows_for_dances db ~actor_id [id] in
  let%lwt tunes = (fun f -> f id) <$> tune_rows_for db ~actor_id [id] in
  Dance_sql.Single.get_form db ~id (dance_sql_to_form ~extra_names ~devisers ~tunes ~k: With_id.form)

let search db ~actor_id query : (Dance_row.t * float) list Lwt.t =
  let {Query.common = {terms; collection}; specific = {Dance_query.deviser}} = query in
  let%lwt (ids, rows) =
    with_collector @@ fun collect_ids ->
    Dance_sql.List.search
      db
      ~terms
      ~deviser: (option_to_sql deviser)
      ~collection: (option_to_sql collection)
      (fun ~score ~id ->
        collect_ids id;
        dance_sql_to_row
          ~id
          ~k: (Pair.snoc score)
      )
  in
  let%lwt devisers_for = deviser_names_for_dances db ids in
  let%lwt collections_for = collection_names_for_items db ~actor_id ids in
  let%lwt book_sources_for = book_source_names_for_dances ~actor_id db ids in
  lwt @@ List.map (Pair.map_fst @@ fun row -> row ~devisers_for ~book_sources_for ~collections_for) rows

let update_other_tables db ~dance_id ~extra_names ~devisers ~tunes =
  ignore <$> Dance_sql.delete_all_extra_names db ~dance_id;%lwt
  Lwt_list.iter_s
    (fun extra_name ->
      ignore <$> Dance_sql.add_one_extra_name db ~dance_id ~extra_name: (NEString.to_string extra_name)
    )
    extra_names;%lwt
  ignore <$> Dance_sql.delete_all_devisers db ~dance_id;%lwt
  Lwt_list.iteri_s
    (fun index deviser ->
      ignore <$> Dance_sql.add_one_deviser db ~dance_id ~index: (Int64.of_int index) ~deviser_id: (Person_row.id deviser)
    )
    devisers;%lwt
  ignore <$> Dance_sql.delete_all_tunes db ~dance_id;%lwt
  Lwt_list.iter_s
    (fun tune ->
      ignore <$> Dance_sql.add_one_tune db ~dance_id ~tune_id: (Tune_row.id tune)
    )
    tunes

let create db ~owner_id dance =
  let%lwt id = ignore owner_id; Entity.make_public db `Dance in
  ignore <$> dance_form_to_sql (Dance_sql.create db) id dance;%lwt
  update_other_tables db ~dance_id: id ~extra_names: (NEList.tl dance.names) ~devisers: dance.devisers ~tunes: dance.tunes;%lwt
  lwt id

let update db id dance =
  Entity.touch db id;%lwt
  ignore <$> dance_form_to_sql (fun ~id -> Dance_sql.update db ~id) id dance;%lwt
  update_other_tables db ~dance_id: id ~extra_names: (NEList.tl dance.names) ~devisers: dance.devisers ~tunes: dance.tunes

let delete db id =
  ignore <$> Dance_sql.delete_all_extra_names db ~dance_id: id;%lwt
  ignore <$> Dance_sql.delete_all_devisers db ~dance_id: id;%lwt
  ignore <$> Dance_sql.delete db ~id;%lwt
  Entity.delete db id
