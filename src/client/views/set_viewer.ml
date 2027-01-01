open Nes
open Dancelor_common
open Html
open Utils

let subtitles_gen kind order conceptors = [
  span
    [
      txt (Kind.Dance.to_pretty_string kind);
      span (
        match order with
        | None -> []
        | Some order ->
          [
            txt " — Play ";
            txt (Set_order.to_pretty_string order);
          ]
      );
    ];
  span (
    match conceptors with
    | [] -> []
    | conceptors ->
      txt "Set by " :: Formatters.Person.names ~links: true conceptors
  );
]

let subtitles (set : Set_view.t) =
  subtitles_gen set.kind (Some set.order) set.conceptors

let actions (set : Set_view.t) = [
  lwt [
    Button.make
      ~label: "Download PDF"
      ~icon: (Other File_pdf)
      ~onclick: (fun _ -> ignore <$> Set_download_dialog.create_and_open set)
      ~dropdown: true
      ();
  ];
  (
    Add_to.button_to_book
      ~source_type: "set"
      ~source_id: Set_name.id
      ~source_format: Formatters.Set.name
      Endpoints.Book.Add_set_to_contents
      (Set_view.to_name set)
  );
  (
    Add_to.button_to_collection
      ~source_type: "set"
      ~source_id: Set_name.id
      ~source_format: Formatters.Set.name
      (Set_view.to_name set)
  );
  (
    lwt @@
      match Permission.edit_reason set.permission with
      | None -> []
      | Some _ ->
        [
          Button.make_a
            ~label: "Edit"
            ~icon: (Action Edit)
            ~href: (S.const @@ Endpoints.Page.(href @@ Set Edit) set.id)
            ~dropdown: true
            ();
          Action.delete
            ~onclick: (fun () -> Api.call (Set Delete) set.id)
            ~model: "set"
            ();
        ]
  );
]

let body_gen
  (content : (Version_row.t * Version_parameters.t) list)
  (sources : Source_names.collections_and_books)
  (id : Set_id.t option)
= [
  div
    (
      List.mapi
        (fun index (version, params) ->
          let in_set = Option.map (fun id -> (id, index)) id in
          div
            ~a: [a_class ["mt-4"]]
            [
              div ~a: [a_class ["row"; "justify-content-between"; "mb-2"]] [
                div ~a: [a_class ["col"; "text-start"]] (
                  Formatters.Version.name_disambiguation_and_sources ?in_set version @
                    Formatters.Version.parameters (Some params)
                );
                div ~a: [a_class ["col"; "text-end"]] (
                  Formatters.Version.composer_and_arranger
                    ~short: true
                    version @
                    Formatters.Version.display_composer (Some params)
                );
              ];
              Components.Version_snippets.make ~show_audio: false ~params (Version_row.to_name version);
            ]
        )
        content
    );
  div (
    let show_collection_group (collection_group : Collection_name.t list) =
      span [Formatters.Collection.name @@ List.hd collection_group; txt "."]
    in
    let show_book_source_group (book_source_group : Book_name.t list) =
      span [Formatters.Book.name @@ List.hd book_source_group; txt "."]
    in
    let group get_id list = List.group ~by: (fun s1 s2 -> Id.equal' (get_id s1) (get_id s2)) list in
    match group Collection_name.id sources.collections,
    group Book_name.id sources.books with
    | [], [] -> []
    | collection_groups, book_source_groups ->
      [
        section ~a: [a_class ["mt-2"]] [
          txt "This set appears:";
          ul (
            List.map
              (fun collection_group -> li [txt "in collection "; show_collection_group collection_group])
              collection_groups @
              List.map
                (fun book_source_group -> li [txt "in book "; show_book_source_group book_source_group])
                book_source_groups
          );
        ];
      ]
  );
  div (
    match id with
    | None -> []
    | Some id ->
      [
        quick_explorer_links [
          ("books containing this set", Entity_query.specific_only (`Book (Book_query.make_specific ~contains_set: (Some [id]) ())));
          ("collections containing this set", Entity_query.specific_only (`Collection (Collection_query.make_specific ~contains: [id] ())));
        ];
      ]
  );
]

let body (set : Set_view.t) =
  body_gen set.content set.sources (Some set.id)

let view in_search id =
  Main_page.madge_call_or_404 (Set Get_view) id @@ fun set ->
  Page.make'
    ~parent_title: "Set"
    ~before_title: [Components.Context_links.for_search in_search @@ `Set id]
    ~title: (lwt set.name)
    ~subtitles: (subtitles set)
    ~share: (
      match Permission.share_reason set.permission with
      | Some _ -> Sharing_dialog.open_dialog_button @@ `Set id
      | None -> Sharing_dialog.copy_link_button @@ `Set id
    )
    ~actions: (actions set)
    (body set)
