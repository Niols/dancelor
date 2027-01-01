open Nes
open Dancelor_common
open Html
open Utils

let subtitles dance = [
  span (Formatters.Dance.aka dance);
  span (Formatters.Dance.description dance);
]

let actions (dance : Dance_view.t) = [
  (
    Add_to.button_to_book
      ~source_type: "dance"
      ~source_id: Dance_name.id
      ~source_format: Formatters.Dance.name
      Endpoints.Book.Add_dance_to_contents
      (Dance_view.to_name dance)
  );
  (
    Add_to.button_to_collection
      ~source_type: "dance"
      ~source_id: Dance_name.id
      ~source_format: Formatters.Dance.name
      (Dance_view.to_name dance)
  );
  (
    match%lwt Main_page.can_update_public () with
    | None -> lwt_nil
    | Some _ ->
      lwt [
        Button.make_a
          ~label: "Edit"
          ~icon: (Action Edit)
          ~href: (S.const @@ Endpoints.Page.(href @@ Dance Edit) dance.id)
          ~dropdown: true
          ();
      ]
  );
  (
    match%lwt Main_page.can_delete_public () with
    | None -> lwt_nil
    | Some _ ->
      lwt [
        Action.delete
          ~onclick: (fun () -> Api.call (Dance Delete) dance.id)
          ~model: "dance"
          ();
      ]
  );
  (lwt @@ Option.map_to_list (Action.scddb Dance) dance.scddb_id);
]

let body (dance : Dance_view.t) = [
  div
    (
      match dance.two_chords with
      | One_chord -> []
      | Two_chords -> [txt "Two Chords"]
      | Dont_know -> [txt "Two Chords: unknown"]
    );
  div
    (
      match dance.date with
      | None -> []
      | Some date -> [txt "Devised "; txt (Partial_date.to_pretty_string ~at: true date); txt "."]
    );
  div (
    let show_collection_group (collection_group : Collection_name.t list) =
      span [Formatters.Collection.name @@ List.hd collection_group; txt "."]
    in
    let show_book_source_group (book_source_group : Book_name.t list) =
      span [Formatters.Book.name @@ List.hd book_source_group; txt "."]
    in
    let group get_id list = List.group ~by: (fun s1 s2 -> Id.equal' (get_id s1) (get_id s2)) list in
    match group Collection_name.id dance.sources.collections,
    group Book_name.id dance.sources.books with
    | [], [] -> []
    | collection_groups, book_source_groups ->
      [
        section ~a: [a_class ["mt-2"]] [
          txt "This dance appears:";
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
  div [
    h3 [txt "Recommended Tunes"];
    (
      match dance.tunes with
      | [] ->
        txt @@
        "There are no recommended tunes for this dance. " ^
        "Dancelor is not all-knowing: go check the Strathspey Database! " ^
        "And if you find something that is not known here, report it to someone."
      | tunes -> Tables.tunes tunes
    );
  ];
  div [
    quick_explorer_links [
      ("collections containing this dance", Entity_query.specific_only (`Collection (Collection_query.make_specific ~contains: [dance.id] ())));
    ];
  ];
]

let view in_search id =
  Main_page.madge_call_or_404 (Dance Get_view) id @@ fun dance ->
  Page.make'
    ~parent_title: "Dance"
    ~before_title: [Components.Context_links.for_search in_search @@ `Dance id]
    ~title: (lwt dance.name)
    ~subtitles: (subtitles dance)
    ~share: (Sharing_dialog.copy_link_button @@ `Dance id)
    ~actions: (actions dance)
    (body dance)
