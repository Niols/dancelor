open Nes
open Dancelor_common
open Sql_to_row

let person_sql_to_form ~id ~name ~copyright_name ~scddb_id ~(k : (Person_id.t, Person_form.t) With_id.t -> 'w) : 'w =
  k {
    id;
    form = {
      name = NEString.of_string_exn name;
      copyright_name = Option.map NEString.of_string_exn copyright_name;
      scddb_id = Option.map Int64.to_int scddb_id;
    };
  }

let dance_sql_to_form ~id ~name ~extra_names ~kind ~devisers ~tunes ~scddb_id ~disambiguation ~date ~two_chords ~(k : (Dance_id.t, Dance_form.t) With_id.t -> 'w) : 'w =
  k {
    id;
    form = {
      names = NEList.map NEString.of_string_exn (NEList.cons name extra_names);
      kind = Kind.Dance.of_string kind;
      devisers;
      tunes;
      scddb_id = Option.map Int64.to_int scddb_id;
      disambiguation = Option.map NEString.of_string_exn disambiguation;
      date = Option.map (Option.get % Partial_date.from_string) date;
      two_chords;
    };
  }

let person_sql_to_tune_form_composer
    ~id
    ~name
    ~details
    ~(k :
      (collections_for: (Person_id.t -> Collection_name.t list) ->
      Tune_form.composer) ->
      'w
    )
    : 'w
  =
  k @@ fun ~collections_for ->
  {
    composer = {
      id;
      name;
      sources = collections_for id;
    };
    details = Option.map NEString.of_string_exn details;
  }

let tune_sql_to_form ~id ~name ~extra_names ~kind ~composers ~dances ~remark ~scddb_id ~date ~(k : (Tune_id.t, Tune_form.t) With_id.t -> 'w) : 'w =
  k {
    id;
    form = {
      names = NEList.map NEString.of_string_exn (NEList.cons name extra_names);
      kind;
      composers;
      dances;
      remark = Option.map NEString.of_string_exn remark;
      scddb_id = Option.map Int64.to_int scddb_id;
      date = Option.map (Option.get % Partial_date.from_string) date;
    };
  }

let version_sql_to_form
    ~id
    ~tune_id
    ~disambiguation
    ~key
    ~remark
    ~monolithic_bars
    ~monolithic_or_default_structure
    ~monolithic_lilypond
    ~destructured_parts
    ~destructured_transitions
    ~destructured_as_2_4
    ~name
    ~kind
    ~(k :
      (composers_for: (Tune_id.t -> Person_name.t list) ->
      arrangers_for: (Version_id.t -> Person_row.t list) ->
      tune_collections_for: (Tune_id.t -> Collection_name.t list) ->
      (Version_id.t, Version_form.t) With_id.t) ->
      'w
    )
    : 'w
  =
  let content : Version_content.t =
    match (monolithic_bars, monolithic_or_default_structure, monolithic_lilypond) with
    | (None, None, None) -> No_content
    | (None, Some default_structure, None) ->
      Destructured {
        default_structure =
        Option.get (Version_content.Structure.of_string (NEString.of_string_exn default_structure));
        parts = NEList.of_list_exn destructured_parts;
        transitions = destructured_transitions;
        as_2_4 = destructured_as_2_4;
      }
    | (Some bars, Some structure, Some monolithic_lilypond) ->
      Monolithic {
        lilypond = monolithic_lilypond;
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
      k (fun ~composers_for ~arrangers_for ~tune_collections_for ->
        {
          id;
          form = {
            tune = tune_row ~composers_for ~collections_for: tune_collections_for;
            key = Music.Key.of_string key;
            remark = Option.map NEString.of_string_exn remark;
            disambiguation = Option.map NEString.of_string_exn disambiguation;
            arrangers = arrangers_for id;
            content;
          };
        }
      )
    )

let set_sql_to_form
    ~id
    ~name
    ~kind
    ~conceptors
    ~contents
    ~order
    ~(k : (Set_id.t, Set_form.t) With_id.t -> 'w)
    : 'w
  =
  k {
    id;
    form = {
      name = NEString.of_string_exn name;
      kind = Kind.Dance.of_string kind;
      conceptors;
      contents;
      order = Set_order.of_string order;
    };
  }

let book_sql_to_form
    ~id
    ~name
    ~short_name
    ~description
    ~date
    ~authors
    ~contents
    ~remark
    ~scddb_id
    ~is_source
    ~(k : (Book_id.t, Book_form.t) With_id.t -> 'w)
    : 'w
  =
  k {
    id;
    form = {
      name = NEString.of_string_exn name;
      short_name = Option.map NEString.of_string_exn short_name;
      description;
      date = Option.map (Option.get % Partial_date.from_string) date;
      authors;
      contents;
      remark = Option.map NEString.of_string_exn remark;
      scddb_id = Option.map Int64.to_int scddb_id;
      is_source;
    };
  }

let collection_sql_to_form
    ~id
    ~name
    ~short_name
    ~items
    ~(k : (Collection_id.t, Collection_form.t) With_id.t -> 'w)
    : 'w
  =
  k {
    id;
    form = {
      name = NEString.of_string_exn name;
      short_name = Option.map NEString.of_string_exn short_name;
      items;
    };
  }

let user_sql_to_form
    ~id
    ~username
    ~full_name
    ~email
    ~(k : (User_id.t, User_form.t) With_id.t -> 'w)
    : 'w
  =
  k {
    id;
    form = {
      username = Username.of_string_exn username;
      full_name = Option.map NEString.of_string_exn full_name;
      email;
    };
  }

let group_sql_to_form
    ~id
    ~name
    ~description
    ~members
    ~(k : (Group_id.t, Group_form.t) With_id.t -> 'w)
    : 'w
  =
  k {
    id;
    form = {
      name = NEString.of_string_exn name;
      description = Option.map NEString.of_string_exn description;
      members;
    };
  }
