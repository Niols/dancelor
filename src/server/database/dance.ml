open Nes
open Dancelor_common
open Sql_to_name
open Sql_to_row
open Sql_to_view
open Sql_to_form
open Form_to_sql

module Dance_sql = Dance_sql.Sqlgg(Sqlgg_postgresql)

let book_source_names_for ~actor_id db dance_ids =
  Utils.fold_to_get_list
    (Dance_sql.Fold.book_source_names_for db ~actor_id ~dance_ids)
    (fun k ~dance_id -> book_sql_to_name ~k: (k dance_id))

let get_extra_names_for db dance_ids =
  Utils.fold_to_get_list
    (Dance_sql.Fold.get_extra_names_for db ~dance_ids)
    (fun k ~dance_id ~extra_name -> k dance_id extra_name)

let deviser_names_for db dance_ids =
  Utils.fold_to_get_list
    (Dance_sql.Fold.deviser_names_for db ~dance_ids)
    (fun k ~dance_id -> person_sql_to_name ~k: (k dance_id))

let collection_source_names_for_devisers_of db ~actor_id dance_ids =
  Utils.fold_to_get_list
    (Dance_sql.Fold.collection_source_names_for_devisers_of db ~actor_id ~dance_ids)
    (fun k ~item_id -> collection_sql_to_name ~k: (k @@ Person_id.unsafe_of_any item_id))

let deviser_rows_for db ~actor_id dance_ids =
  let%lwt collection_sources_for = collection_source_names_for_devisers_of db ~actor_id dance_ids in
  Utils.fold_to_get_list
    (Dance_sql.Fold.deviser_rows_for db ~dance_ids)
    (fun k ~dance_id ~id ->
      person_sql_to_row
        ~id
        ~collection_sources: (collection_sources_for id)
        ~k: (k dance_id)
    )

let collection_source_names_for_tunes_of db ~actor_id dance_ids =
  Utils.fold_to_get_list
    (Dance_sql.Fold.collection_source_names_for_tunes_of db ~actor_id ~dance_ids)
    (fun k ~item_id -> collection_sql_to_name ~k: (k @@ Tune_id.unsafe_of_any item_id))

let get_tunes_for db ~actor_id dance_ids =
  let%lwt composers_for = Utils.fold_to_get_list (Dance_sql.Fold.get_composers_for_tunes_for db ~dance_ids) (fun k ~tune_id -> person_sql_to_name ~k: (k tune_id)) in
  let%lwt collection_sources_for = collection_source_names_for_tunes_of db ~actor_id dance_ids in
  Utils.fold_to_get_list (Dance_sql.Fold.get_tunes_for db ~dance_ids) (fun k ~dance_id ~id ->
    tune_sql_to_row
      ~id
      ~collection_sources: (collection_sources_for id)
      ~composers: (composers_for id)
      ~k: (k dance_id)
  )

let collection_source_names_for db ~actor_id dance_ids =
  let dance_ids = match dance_ids with `One_of ids -> `One_of (List.map Dance_id.unsafe_to_any ids) | `All -> `All in
  Utils.fold_to_get_list
    (Dance_sql.Fold.collection_source_names_for db ~actor_id ~item_ids: dance_ids)
    (fun k ~item_id -> collection_sql_to_name ~k: (k @@ Dance_id.unsafe_of_any item_id))

let get_row_for ~actor_id ids : (Dance_id.t -> Dance_row.t option) Lwt.t =
  Connection.with_ @@ fun db ->
  let%lwt collection_sources_for = collection_source_names_for db ~actor_id (`One_of ids) in
  let%lwt book_sources_for = book_source_names_for db ~actor_id (`One_of ids) in
  let%lwt devisers_for = deviser_names_for db (`One_of ids) in
  Utils.fold_to_get_single (Dance_sql.Fold.get_rows db ~ids: (`One_of ids)) (fun k ~id ->
    dance_sql_to_row
      ~id
      ~collection_sources: (collection_sources_for id)
      ~book_sources: (book_sources_for id)
      ~devisers: (devisers_for id)
      ~k: (k id)
  )

let get_view ~actor_id id : Dance_view.t option Lwt.t =
  Connection.with_ @@ fun db ->
  let%lwt collection_sources = (fun f -> f id) <$> collection_source_names_for db ~actor_id (`One_of [id]) in
  let%lwt book_sources = (fun f -> f id) <$> book_source_names_for ~actor_id db (`One_of [id]) in
  let%lwt extra_names = (fun f -> f id) <$> get_extra_names_for db (`One_of [id]) in
  let%lwt devisers = (fun f -> f id) <$> deviser_names_for db (`One_of [id]) in
  let%lwt tunes = (fun f -> f id) <$> get_tunes_for db ~actor_id (`One_of [id]) in
  Dance_sql.Single.get_view db ~id (dance_sql_to_view ~extra_names ~devisers ~tunes ~collection_sources ~book_sources ~k: Fun.id)

let get_form ~actor_id id : Dance_form.t option Lwt.t =
  Connection.with_ @@ fun db ->
  let%lwt extra_names = (fun f -> f id) <$> get_extra_names_for db (`One_of [id]) in
  let%lwt devisers = (fun f -> f id) <$> deviser_rows_for db ~actor_id (`One_of [id]) in
  let%lwt tunes = (fun f -> f id) <$> get_tunes_for db ~actor_id (`One_of [id]) in
  Dance_sql.Single.get_form db ~id (dance_sql_to_form ~extra_names ~devisers ~tunes ~k: With_id.form)

let search ~actor_id query : (Dance_row.t * float) list Lwt.t =
  let {Query.common = {terms; collection}; specific = {Dance_query.deviser}} = query in
  Connection.with_ @@ fun db ->
  let%lwt collection_sources_for = collection_source_names_for ~actor_id db `All in
  let%lwt book_sources_for = book_source_names_for ~actor_id db `All in
  let%lwt devisers_for = deviser_names_for db `All in
  Dance_sql.List.search
    db
    ~terms
    ~deviser: (Utils.option_to_sql deviser)
    ~collection: (Utils.option_to_sql collection)
    (fun ~score ~id ->
      dance_sql_to_row
        ~id
        ~collection_sources: (collection_sources_for id)
        ~book_sources: (book_sources_for id)
        ~devisers: (devisers_for id)
        ~k: (Pair.snoc score)
    )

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
