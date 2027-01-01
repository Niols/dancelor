open Nes
open Dancelor_common
open Html

let details content = span ~a: [a_class ["opacity-50"]] content

let switch_signal_option = function
  | None -> S.Option.none
  | Some signal -> S.Option.some signal

let several f versions =
  versions
  |> List.map (List.singleton % f)
  |> List.interspersei ~last: (fun _ -> [txt " and "]) (fun _ -> [txt ", "])
  |> List.flatten
  |> span

let several' f versions =
  versions
  |> List.map (List.singleton % f)
  |> List.interspersei ~last: (fun _ -> [[txt " and "]]) (fun _ -> [[txt ", "]])
  |> List.flatten
  |> List.flatten
  |> span

let collection_short_name ?(link = true) ?in_search (collection : Collection_name.t) =
  let short_name = Option.value collection.short_name ~default: collection.name in
  if link then
    a
      ~a: [R.a_href @@ S.map (fun in_search -> Endpoints.Page.href_collection ?in_search collection.id) (switch_signal_option in_search)]
      [txt short_name]
  else
    txt short_name

let book_short_name ?(link = true) ?in_search (book : Book_name.t) =
  let short_name = Option.value book.short_name ~default: book.name in
  if link then
    a
      ~a: [R.a_href @@ S.map (fun in_search -> Endpoints.Page.href_book ?in_search book.id) (switch_signal_option in_search)]
      [txt short_name]
  else
    txt short_name

let disambiguation_and_sources_gen ?links (disambiguation : string option) (collections : Collection_name.t list) (books : Book_name.t list) =
  let sources_block =
    match collections, books with
    | [], [] -> []
    | collections, books ->
      List.flatten [
        [txt " (in "];
        List.interspersei
          (fun _ -> txt ", ")
          ~last: (fun _ -> txt " and ")
          (
            List.map (collection_short_name ?link: links) collections @
              List.map (book_short_name ?link: links) books
          );
        [txt ")"];
      ]
  in
  let disambiguation_block =
    Option.fold
      disambiguation
      ~none: []
      ~some: (fun disambiguation -> [txt " "; details [txtf "(%s)" disambiguation]])
  in
  [
    details sources_block;
    details disambiguation_block;
  ]

let disambiguation_and_sources ?links disambiguation (collections : Source_names.collections) =
  disambiguation_and_sources_gen ?links disambiguation collections []

let disambiguation_and_sources' ?links disambiguation (sources : Source_names.collections_and_books) =
  disambiguation_and_sources_gen ?links disambiguation sources.collections sources.books

module Person = struct
  let name ?(link = true) ?in_search (person : Person_name.t) =
    if link then
      a
        ~a: [R.a_href @@ S.map (fun in_search -> Endpoints.Page.href_person ?in_search person.id) (switch_signal_option in_search)]
        [txt person.name]
    else
      txt person.name

  let name_row ?link ?in_search row = name ?link ?in_search (Person_row.to_name row)

  let name_disambiguation_and_sources ?links ?in_search row =
    name_row ?link: links ?in_search row :: disambiguation_and_sources ?links None row.sources

  let names ?(short = false) ?links (persons : Person_name.t list) =
    let persons = List.map (name ?link: links) persons in
    if short then
      match persons with
      | [] -> []
      | [p] -> [p]
      | [p; q] -> [p; txt " & "; q]
      | p :: _ -> [p; txt " et al."]
    else
      List.interspersei (fun _ -> txt ", ") ~last: (fun _ -> txt " and ") persons

  let names_with_details ?links (persons : Person_name_with_details.t list) =
    persons
    |> List.map (fun person ->
        (name ?link: links @@ Person_name_with_details.to_name person) ::
          (match person.details with None -> [] | Some details -> [txtf " (%s)" details])
      )
    |> List.interspersei (fun _ -> [txt ", "]) ~last: (fun _ -> [txt " and "])
    |> List.flatten
end

module Dance = struct
  let name ?(link = true) ?in_search (dance : Dance_name.t) =
    if link then
      a
        ~a: [R.a_href @@ S.map (fun in_search -> Endpoints.Page.href_dance ?in_search dance.id) (switch_signal_option in_search)]
        [txt dance.name]
    else
      txt dance.name

  let name_row ?link ?in_search dance = name ?link ?in_search (Dance_row.to_name dance)

  let name_disambiguation_and_sources ?links ?in_search (dance : Dance_row.t) =
    name_row ?link: links ?in_search dance :: disambiguation_and_sources' ?links dance.disambiguation dance.sources

  let aka (dance : Dance_view.t) =
    match dance.extra_names with
    | [] -> []
    | names -> [txt @@ spf "Also known as %s" @@ String.concat ", " names]

  let description (dance : Dance_view.t) =
    let kind = Kind.Dance.to_pretty_string dance.kind in
    match dance.devisers with
    | [] -> [txt kind]
    | devisers -> (txtf "%s by " kind) :: Person.names devisers
end

module Tune = struct
  let name ?(link = true) ?in_search (tune : Tune_name.t) =
    if link then
      a
        ~a: [R.a_href @@ S.map (fun in_search -> Endpoints.Page.href_tune ?in_search tune.id) (switch_signal_option in_search)]
        [txt tune.name]
    else
      txt tune.name

  let name_row ?link ?in_search (tune : Tune_row.t) = name ?link ?in_search {id = tune.id; name = tune.name}

  let name_disambiguation_and_sources ?links ?in_search (tune : Tune_row.t) =
    name_row ?link: links ?in_search tune :: disambiguation_and_sources ?links None tune.sources

  let description (tune : Tune_view.t) =
    let kind = Kind.Base.to_long_string tune.kind in
    match tune.composers with
    | [] -> [txt @@ kind ~capitalised: true]
    | [composer] when composer.name = "Traditional" -> [txtf "Traditional %s" @@ kind ~capitalised: false]
    | composers ->
      (txtf "%s by " @@ kind ~capitalised: true) :: Person.names_with_details composers
end

module Version = struct
  let id id =
    span [a ~a: [a_href @@ Endpoints.Page.href_version id] [txt @@ Id.to_string id]]

  let name ?(link = true) ?in_search ?in_set (version : Version_name.t) =
    if link then
      a
        ~a: [R.a_href @@ S.map (fun in_search -> Endpoints.Page.href_version ?in_search ?in_set version.id) (switch_signal_option in_search)]
        [txt version.name]
    else
      txt version.name

  let name_row ?(link = true) ?in_search ?in_set (version : Version_row.t) =
    if link then
      a
        ~a: [R.a_href @@ S.map (fun in_search -> Endpoints.Page.href_version ?in_search ?in_set version.id) (switch_signal_option in_search)]
        [txt version.tune.name]
    else
      txt version.tune.name

  let names ?link versions = several (name ?link) versions

  let name_disambiguation_and_sources ?links ?in_search ?in_set (version : Version_row.t) =
    name_row ?link: links ?in_search ?in_set version :: disambiguation_and_sources' ?links version.disambiguation version.sources

  let composer_and_arranger ?(short = false) ?links (version : Version_row.t) =
    Person.names ?links ~short version.tune.composers @
      match version.arrangers with
      | [] -> []
      | _ ->
        [
          details (
            (match version.tune.composers with [] -> [] | _ -> [txt ", "]) @
            [txt (if short then "arr. " else "arranged by ")] @
            Person.names ?links ~short version.arrangers
          )
        ]

  let parameters params =
    let params = Option.value params ~default: Version_parameters.none in
    let display_name_block =
      match Version_parameters.display_name params with
      | None -> []
      | Some display_name -> [txtf " [as “%s”]" @@ NEString.to_string display_name]
    in
    let structure_block =
      match Version_parameters.structure params with
      | None | Some Force_no_structure -> []
      | Some Structure structure -> [txtf " [play %s]" @@ NEString.to_string @@ Version_content.Structure.to_string structure]
    in
    let transposition_block =
      match Version_parameters.transposition params with
      | None -> []
      | Some transposition -> [txtf " [%+d m2]" @@ Music.Transposition.to_semitones transposition]
    in
    display_name_block @ structure_block @ transposition_block

  let display_composer params =
    let params = Option.value params ~default: Version_parameters.none in
    match Version_parameters.display_composer params with
    | None -> []
    | Some display_composer -> [txtf " [as “%s”]" @@ NEString.to_string display_composer]

  let names_disambiguations_sources_and_params ?links versions =
    several' (fun (version, params) -> name_disambiguation_and_sources ?links version @ parameters (Some params)) versions

  let composers_arrangers_and_params ?short ?links versions =
    several' (fun (version, params) -> composer_and_arranger ?short ?links version @ display_composer (Some params)) versions
end

module Set = struct
  let name ?(link = true) ?in_search (set : Set_name.t) =
    if link then
      a
        ~a: [R.a_href @@ S.map (fun in_search -> Endpoints.Page.href_set ?in_search set.id) (switch_signal_option in_search)]
        [txt set.name]
    else
      txt set.name

  let name_row ?(link = true) ?in_search (set : Set_row.t) =
    if link then
      a
        ~a: [R.a_href @@ S.map (fun in_search -> Endpoints.Page.href_set ?in_search set.id) (switch_signal_option in_search)]
        [txt set.name]
    else
      txt set.name

  let name_disambiguation_and_sources ?links ?in_search (set : Set_row.t) =
    name_row ?link: links ?in_search set :: disambiguation_and_sources' ?links None set.sources

  let tunes ?links (set : Set_row.t) =
    set.versions
    |> List.map (Version.name ?link: links)
    |> List.interspersei (fun _ -> txt " - ")
    |> List.cons (txt "Tunes: ")
end

module Book = struct
  let name ?(link = true) ?in_search (book : Book_name.t) =
    if link then
      a
        ~a: [R.a_href @@ S.map (fun in_search -> Endpoints.Page.href_book ?in_search book.id) (switch_signal_option in_search)]
        [txt book.name]
    else
      txt book.name

  let name_row ?(link = true) ?in_search (book : Book_row.t) =
    if link then
      a
        ~a: [R.a_href @@ S.map (fun in_search -> Endpoints.Page.href_book ?in_search book.id) (switch_signal_option in_search)]
        [txt book.name]
    else
      txt book.name

  let name_disambiguation_and_sources ?links ?in_search (book : Book_row.t) =
    name_row ?link: links ?in_search book :: disambiguation_and_sources ?links None book.sources

  let date_and_editors (book : Book_view.t) =
    let date =
      match book.date with
      | None -> []
      | Some date -> [txt (spf "Published %s" (Partial_date.to_pretty_string ~at: true date))]
    in
    let editors =
      match book.authors with
      | [] -> []
      | editors -> txt "by " :: Person.names ~links: true editors
    in
    date @ [txt " "] @ editors
end

module Collection = struct
  let name ?(link = true) ?in_search (collection : Collection_name.t) =
    if link then
      a
        ~a: [R.a_href @@ S.map (fun in_search -> Endpoints.Page.href_collection ?in_search collection.id) (switch_signal_option in_search)]
        [txt collection.name]
    else
      txt collection.name

  let name_row ?(link = true) ?in_search (collection : Collection_row.t) =
    if link then
      a
        ~a: [R.a_href @@ S.map (fun in_search -> Endpoints.Page.href_collection ?in_search collection.id) (switch_signal_option in_search)]
        [txt collection.name]
    else
      txt collection.name

  let name_disambiguation_and_sources ?links ?in_search (collection : Collection_row.t) =
    name_row ?link: links ?in_search collection :: disambiguation_and_sources ?links None collection.sources
end

module User = struct
  let username ?(link = true) (user : User_name.t) =
    if link then
      a
        ~a: [a_href @@ Endpoints.Page.href_user user.id]
        [txt user.username]
    else
      txt user.username

  let username_disambiguation_and_sources ?links (user : User_row.t) =
    username ?link: links (User_row.to_name user) :: disambiguation_and_sources ?links None user.sources
end

module Group = struct
  let name ?(link = true) (group : Group_name.t) =
    if link then
      a
        ~a: [a_href @@ Endpoints.Page.href_group group.id]
        [txt group.name]
    else
      txt group.name

  let name_disambiguation_and_sources ?links (group : Group_row.t) =
    name ?link: links (Group_row.to_name group) :: disambiguation_and_sources ?links None group.sources
end
