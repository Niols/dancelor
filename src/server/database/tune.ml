open Nes
open Dancelor_common
open Names
open Sql_to_row
open Sql_to_view
open Sql_to_form
open Form_to_sql
open Utils

module Tune_sql = Tune_sql.Sqlgg(Sqlgg_postgresql)

let extra_names_for db tune_ids =
  iter_to_get_list
    (Tune_sql.extra_names_for db ~tune_ids)
    (fun k ~tune_id ~extra_name -> k tune_id extra_name)

let dance_rows_for db ~actor_id tune_ids =
  let%lwt (dance_ids, dances_for) =
    with_collector @@ fun collect_dance_ids ->
    iter_to_get_list
      (Tune_sql.dances_for db ~tune_ids)
      (fun k ~tune_id ~id ->
        collect_dance_ids id;
        dance_sql_to_row
          ~id
          ~k: (k tune_id)
      )
  in
  let%lwt devisers_for = deviser_names_for_dances db dance_ids in
  let%lwt book_sources_for = book_source_names_for_dances db ~actor_id dance_ids in
  let%lwt collections_for = collection_names_for_items db ~actor_id dance_ids in
  lwt @@ fun tune_id ->
  List.map
    (fun dance -> dance ~devisers_for ~book_sources_for ~collections_for)
    (dances_for tune_id)

let get_versions_for ~actor_id db tune_ids =
  let%lwt book_sources_for =
    (* FIXME: move to hydration *)
    iter_to_get_list
      (Tune_sql.get_book_sources_for_versions_of db ~actor_id ~tune_ids)
      (fun k ~version_id -> book_sql_to_name ~k: (k version_id))
  in
  let%lwt arrangers_for =
    (* FIXME: move to hydration *)
    iter_to_get_list
      (Tune_sql.get_arrangers_for_versions_of db ~tune_ids)
      (fun k ~version_id -> person_sql_to_name ~k: (k version_id))
  in
  let%lwt (version_ids, versions_for) =
    with_collector @@ fun collect_version_ids ->
    iter_to_get_list
      (Tune_sql.get_versions_for db ~tune_ids)
      (fun k ~id ~tune_id ->
        collect_version_ids id;
        tune_sql_to_version_row_without_tune
          ~id
          ~arrangers: (arrangers_for id)
          ~book_sources: (book_sources_for id)
          ~k: (k tune_id)
      )
  in
  let%lwt collections_for = collection_names_for_items db ~actor_id version_ids in
  lwt @@ fun tune_id ->
  List.map (fun version -> version ~collections_for) (versions_for tune_id)

let composer_names_for db tune_ids =
  iter_to_get_list
    (Tune_sql.composer_names_with_details_for db ~tune_ids)
    (fun k ~tune_id ~index: _ ~details: _ -> person_sql_to_name ~k: (k tune_id))

let composer_names_with_details_for db tune_ids =
  iter_to_get_list
    (Tune_sql.composer_names_with_details_for db ~tune_ids)
    (fun k ~tune_id ~index: _ ~details ~id -> person_sql_to_name_with_details ~id ~details ~k: (k tune_id))

let composer_rows_for db ~actor_id tune_ids =
  let%lwt (composer_ids, composers_for) =
    with_collector @@ fun collect_composer_ids ->
    iter_to_get_list
      (Tune_sql.composer_rows_with_details_for db ~tune_ids)
      (fun k ~tune_id ~index: _ ~details: _ ~id ->
        collect_composer_ids id;
        person_sql_to_row ~id ~k: (k tune_id)
      )
  in
  let%lwt collections_for = collection_names_for_items db ~actor_id composer_ids in
  lwt @@ fun tune_id ->
  List.map (fun composer -> composer ~collections_for) (composers_for tune_id)

let composer_rows_with_details_for db ~actor_id tune_ids =
  let%lwt (composer_ids, composers_for) =
    with_collector @@ fun collect_composer_ids ->
    iter_to_get_list
      (Tune_sql.composer_rows_with_details_for db ~tune_ids)
      (fun k ~tune_id ~index: _ ~details ~id ->
        collect_composer_ids id;
        person_sql_to_tune_form_composer ~id ~details ~k: (k tune_id)
      )
  in
  let%lwt collections_for = collection_names_for_items db ~actor_id composer_ids in
  lwt @@ fun tune_id ->
  List.map (fun composer -> composer ~collections_for) (composers_for tune_id)

let get_row_for db ~actor_id ids : (Tune_id.t -> Tune_row.t option) Lwt.t =
  let%lwt row_for =
    iter_to_get_single
      (Tune_sql.get_rows db ~ids)
      (fun k ~id ->
        tune_sql_to_row
          ~id
          ~k: (k id)
      )
  in
  let%lwt composers_for = composer_names_for db ids in
  let%lwt collections_for = collection_names_for_items db ~actor_id ids in
  lwt (fun id ->
    Option.map (fun row -> row ~composers_for ~collections_for) (row_for id)
  )

let get_rows_for_dance db ~actor_id dance_id : Tune_row.t list Lwt.t =
  let%lwt ids, row_for =
    with_collector @@ fun collect_ids ->
    iter_to_get_single
      (Tune_sql.get_rows_for_dance db ~dance_id)
      (fun k ~id ->
        collect_ids id;
        tune_sql_to_row ~id ~k: (k id)
      )
  in
  let%lwt composers_for = composer_names_for db ids in
  let%lwt collections_for = collection_names_for_items db ~actor_id ids in
  lwt (
    List.map
      (fun id -> Option.get (row_for id) ~composers_for ~collections_for)
      ids
  )

let get_view db ~actor_id id : Tune_view.t option Lwt.t =
  let%lwt extra_names = (fun f -> f id) <$> extra_names_for db [id] in
  let%lwt dances = (fun f -> f id) <$> dance_rows_for db ~actor_id [id] in
  let%lwt versions = (fun f -> f id) <$> get_versions_for db ~actor_id [id] in
  let%lwt composers = (fun f -> f id) <$> composer_names_with_details_for db [id] in
  let%lwt collections = (fun f -> f id) <$> collection_names_for_items db ~actor_id [id] in
  Tune_sql.Single.get_view db ~id (tune_sql_to_view ~extra_names ~dances ~composers ~versions ~collections ~k: Fun.id)

let get_form db ~actor_id id : Tune_form.t option Lwt.t =
  let%lwt extra_names = (fun f -> f id) <$> extra_names_for db [id] in
  let%lwt dances = (fun f -> f id) <$> dance_rows_for db ~actor_id [id] in
  let%lwt composers = (fun f -> f id) <$> composer_rows_with_details_for db ~actor_id [id] in
  Tune_sql.Single.get_form db ~id (tune_sql_to_form ~extra_names ~dances ~composers ~k: With_id.form)

let search db ~actor_id query : (Tune_row.t * float) list Lwt.t =
  let {Query.common = {terms; collection}; specific = {Tune_query.kind; composer}} = query in
  let%lwt ids, results =
    with_collector @@ fun collect_ids ->
    Tune_sql.List.search
      db
      ~terms
      ~collection: (option_to_sql collection)
      ~kind
      ~composer: (option_to_sql composer)
      (fun ~score ~id ->
        collect_ids id;
        tune_sql_to_row
          ~id
          ~k: (Pair.snoc score)
      )
  in
  let%lwt composers_for = composer_names_for db ids in
  let%lwt collections_for = collection_names_for_items db ~actor_id ids in
  lwt @@ List.map (Pair.map_fst @@ fun row -> row ~composers_for ~collections_for) results

let update_other_tables db ~tune_id ~extra_names ~composers ~dances =
  ignore <$> Tune_sql.delete_all_extra_names db ~tune_id;%lwt
  Lwt_list.iter_s
    (fun extra_name ->
      ignore <$> Tune_sql.add_one_extra_name db ~tune_id ~extra_name: (NEString.to_string extra_name)
    )
    extra_names;%lwt
  ignore <$> Tune_sql.delete_all_composers db ~tune_id;%lwt
  Lwt_list.iteri_s
    (fun index {Tune_form.composer; details} ->
      ignore
      <$> Tune_sql.add_one_composer
          db
          ~tune_id
          ~index: (Int64.of_int index)
          ~composer_id: composer.id
          ~details: (Option.map NEString.to_string details)
    )
    composers;%lwt
  ignore <$> Tune_sql.delete_all_dances db ~tune_id;%lwt
  Lwt_list.iter_s
    (fun {Dance_row.id; _} ->
      ignore <$> Tune_sql.add_one_dance db ~tune_id ~dance_id: id
    )
    dances

let create db ~owner_id tune =
  let%lwt id = ignore owner_id; Entity.make_public db `Tune in
  ignore <$> tune_form_to_sql (Tune_sql.create db) id tune;%lwt
  update_other_tables db ~tune_id: id ~extra_names: (NEList.tl tune.names) ~composers: tune.composers ~dances: tune.dances;%lwt
  lwt id

let update db id tune =
  Entity.touch db id;%lwt
  ignore <$> tune_form_to_sql (fun ~id -> Tune_sql.update db ~id) id tune;%lwt
  update_other_tables db ~tune_id: id ~extra_names: (NEList.tl tune.names) ~composers: tune.composers ~dances: tune.dances

let delete db id =
  ignore <$> Tune_sql.delete_all_extra_names db ~tune_id: id;%lwt
  ignore <$> Tune_sql.delete_all_composers db ~tune_id: id;%lwt
  ignore <$> Tune_sql.delete_all_dances db ~tune_id: id;%lwt
  ignore <$> Tune_sql.delete db ~id;%lwt
  Entity.delete db id
