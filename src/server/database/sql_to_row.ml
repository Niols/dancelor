open Nes
open Dancelor_common
open Names

let user_sql_to_row
    ~id
    ~username
    ~full_name
    ~(k : User_row.t -> 'w)
    : 'w
  =
  k {
    id;
    username = Username.of_string_exn username;
    full_name;
  }

let group_sql_to_row
    ~id
    ~name
    ~(k : Group_row.t -> 'w)
    : 'w
  =
  k {
    id;
    name;
  }

let person_sql_to_row ~id ~name ~(k : Person_row.t -> 'w) : 'w =
  k {id; name}

let dance_sql_to_row
    ~id
    ~name
    ~kind
    ~disambiguation
    ~(k :
      (devisers_for: (Dance_id.t -> Person_name.t list) ->
      book_sources_for: (Dance_id.t -> Book_name.t list) ->
      Dance_row.t) ->
      'w
    )
    : 'w
  =
  k @@ fun ~devisers_for ~book_sources_for ->
  {
    id;
    name;
    kind = Kind.Dance.of_string kind;
    devisers = devisers_for id;
    disambiguation;
    sources = {
      books = book_sources_for id;
    };
  }

let tune_sql_to_row
    ~id
    ~name
    ~kind
    ~(k :
      (composers_for: (Tune_id.t -> Person_name.t list) ->
      Tune_row.t) ->
      'w
    )
    : 'w
  =
  k (fun ~composers_for ->
    {
      id;
      name;
      kind;
      composers = composers_for id;
    }
  )

let version_sql_to_row
    ~id
    ~disambiguation
    ~monolithic_bars
    ~monolithic_or_default_structure
    ~tune_id
    ~name
    ~kind
    ~(k :
      (composers_for: (Tune_id.t -> Person_name.t list) ->
      arrangers_for: (Version_id.t -> Person_name.t list) ->
      book_sources_for: (Version_id.t -> Book_name.t list) ->
      Version_row.t) ->
      'w
    )
    : 'w
  =
  let content : Version_row.content =
    match (monolithic_bars, monolithic_or_default_structure) with
    | (None, None) -> No_content
    | (None, Some _default_structure) -> Destructured
    | (Some bars, Some structure) ->
      Monolithic {
        bars = Int64.to_int bars;
        structure = Option.get (Version_content.Structure.of_string (NEString.of_string_exn structure));
      }
    | _ -> assert false
  in
  tune_sql_to_row
    ~id: tune_id
    ~name
    ~kind
    ~k: (fun tune_row ->
      k (fun ~composers_for ~arrangers_for ~book_sources_for ->
        {
          id;
          tune = tune_row ~composers_for;
          sources = {
            books = book_sources_for id;
          };
          disambiguation;
          arrangers = arrangers_for id;
          content;
        }
      )
    )

let sql_to_permission
    ~entity_is_public
    ~actor_role
    ~actor_group_id
    ~actor_group_name
    ~actor_is_omniscient_administrator
    : Permission.t
  =
  let actor_role =
    match actor_role, actor_group_id, actor_group_name with
    | None, None, None -> None
    | Some role, None, None -> Some (role, Permission.Direct)
    | Some role, Some id, Some name -> Some (role, Permission.Via_group (group_sql_to_name ~id ~name ~k: Fun.id))
    | _ -> assert false
  in
  {
    entity_is_public;
    actor_role;
    actor_is_omniscient_administrator;
  }

let set_sql_to_row
    ~id
    ~entity_is_public
    ~actor_role
    ~actor_group_id
    ~actor_group_name
    ~actor_is_omniscient_administrator
    ~name
    ~kind
    ~(k :
      (book_sources_for: (Set_id.t -> Book_name.t list) ->
      conceptors_for: (Set_id.t -> Person_name.t list) ->
      versions_for: (Set_id.t -> Version_name.t list) ->
      Set_row.t) ->
      'w
    )
    : 'w
  =
  k @@ fun ~book_sources_for ~conceptors_for ~versions_for ->
  {
    id;
    name;
    kind = Kind.Dance.of_string kind;
    conceptors = conceptors_for id;
    versions = versions_for id;
    permission = sql_to_permission ~entity_is_public ~actor_role ~actor_group_id ~actor_group_name ~actor_is_omniscient_administrator;
    sources = {
      books = book_sources_for id;
    };
  }

let book_sql_to_row
    ~id
    ~entity_is_public
    ~actor_role
    ~actor_group_id
    ~actor_group_name
    ~actor_is_omniscient_administrator
    ~name
    ~short_name
    ~date
    ~(k :
      (authors_for: (Book_id.t -> Person_name.t list) ->
      Book_row.t) ->
      'w
    )
    : 'w
  =
  k @@ fun ~authors_for ->
  {
    id;
    name;
    short_name;
    date = Option.map (Option.get % Partial_date.from_string) date;
    authors = authors_for id;
    permission = sql_to_permission ~entity_is_public ~actor_role ~actor_group_id ~actor_group_name ~actor_is_omniscient_administrator;
  }

let collection_sql_to_row
    ~id
    ~entity_is_public
    ~actor_role
    ~actor_group_id
    ~actor_group_name
    ~actor_is_omniscient_administrator
    ~name
    ~short_name
    ~(k : Collection_row.t -> 'w)
    : 'w
  =
  k {
    id;
    name;
    short_name;
    permission = sql_to_permission ~entity_is_public ~actor_role ~actor_group_id ~actor_group_name ~actor_is_omniscient_administrator;
  }
