open Dancelor_common

let person_sql_to_name ~id ~name ~(k : Person_name.t -> 'w) : 'w =
  k {id; name}

let person_sql_to_name_with_details ~id ~name ~details ~(k : Person_name_with_details.t -> 'w) : 'w =
  k {id; name; details}

let tune_sql_to_name ~id ~name ~(k : Tune_name.t -> 'w) : 'w =
  k {id; name}

let version_sql_to_name ~id ~name ~(k : Version_name.t -> 'w) : 'w =
  k {id; name}

let group_sql_to_name ~id ~name ~(k : Group_name.t -> 'w) : 'w =
  k {id; name}

let book_sql_to_name ~id ~name ~short_name ~(k : Book_name.t -> 'w) : 'w =
  k {id; name; short_name}

let source_sql_to_book_name_with_details ~id ~name ~short_name ~display_name ~(k : Source_names.book_name_with_details -> 'w) : 'w =
  k {name = {id; name; short_name}; display_name}

let collection_sql_to_name ~id ~name ~short_name ~(k : Collection_name.t -> 'w) : 'w =
  k {id; name; short_name}
