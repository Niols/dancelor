open Nes
open Dancelor_common
open Html
open Utils

let show_lilypond_dialog (version : Version_view.t) =
  let content_promise =
    let%lwt content = Api.call_exn (Version Content) version.id in
    match content with
    | Endpoints.Version.Protected -> assert false
    | Endpoints.Version.Granted {payload; _} -> lwt payload
  in
  ignore
  <$> Page.open_dialog @@ fun return ->
    Page.make'
      ~title: (lwt "LilyPond")
      [with_div_placeholder (
        let%lwt content = content_promise in
        lwt [pre [txt content]]
      )]
      ~buttons: [
        Button.close' ~return ();
        Button.make
          ~label: "Copy to clipboard"
          ~icon: (Other Clipboard)
          ~classes: ["btn-primary"]
          ~disabled: (S.const @@ not @@ is_clipboard_supported ())
          ~onclick: (fun _ ->
            let%lwt content = content_promise in
            write_to_clipboard content;%lwt
            Toast.open_ ~title: "Copied to clipboard" [txt "The LilyPond content was copied to your clipboard."];
            return (some ());
            lwt_unit
          )
          ()
      ]

let add_to_set_dialog =
  Add_to.dialog
    ~source_type: "version"
    ~source_format: (txt % Version_name.name)
    ~target_type: "set"
    ~target_icon: Icon.(Entity Set)
    ~target_format: (Formatters.Set.name % Set_row.to_name)
    ~target_href: (Endpoints.Page.href_set % Set_row.id)
    ~target_result: (Tables.set_row ?classes: None ?params: None ?prefix: None ?suffix: None)
    ~target_search: (fun slice query -> Api.set_search slice query)
    ~target_history: History.get_sets
    ~target_add_source_to_content: (fun (set : Set_row.t) (version : Version_name.t) ->
      let%lwt () = Api.call_exn (Set Add_version_to_contents) set.id version.id in
      lwt Add_to.Added_to_target
    )

let madge_call_tune_or_version ~preloaded_api_payload tune_or_version_id f =
  match tune_or_version_id with
  | `Tune id ->
    Main_page.madge_call_or_404 ~preloaded_api_payload (Version Get_view_for_tune) id (function
      | Found version -> f version.tune (Some version)
      | Fallback tune -> f tune None
    )
  | `Version id ->
    Main_page.madge_call_or_404 ~preloaded_api_payload (Version Get_view) id (fun version ->
      f version.tune (Some version)
    )

let subtitles (tune : Tune_view.t) =
  [span (Formatters.Tune.description tune)]

let actions (tune : Tune_view.t) (version : Version_view.t option) = [
  (
    lwt @@
    Option.to_list @@
    Option.bind version @@ fun version ->
    match version.content with
    | No_content -> None
    | _ ->
      some @@
        Button.make
          ~label: "Download PDF"
          ~icon: (Other File_pdf)
          ~dropdown: true
          ~onclick: (fun _ -> ignore <$> Version_download_dialog.create_and_open (Version_view.to_name version))
          ()
  );
  (
    lwt @@
    Option.to_list @@
    Option.bind version @@ fun version ->
    match version.content with
    | No_content -> None
    | _ ->
      some @@
        Button.make
          ~label: "Show LilyPond"
          ~label_processing: "Showing LilyPond..."
          ~icon: (Other File_lilypond)
          ~dropdown: true
          ~onclick: (fun () -> show_lilypond_dialog version)
          ()
  );
  (
    let%lwt add_tune_to_collection_button =
      Add_to.button_to_collection
        ~source_type: "tune"
        ~show_source_type: true
        ~source_id: Tune_name.id
        ~source_format: Formatters.Tune.name
        (Tune_view.to_name tune)
    in
    match version with
    | None -> lwt add_tune_to_collection_button
    | Some version ->
      let%lwt add_to_set_button =
        Add_to.button
          ~target_type: "set"
          ~source_type: `Do_not_show
          (fun _user -> add_to_set_dialog @@ Version_view.to_name version)
      in
      let%lwt add_to_book_button =
        Add_to.button_to_book
          ~source_type: "version"
          ~source_id: Version_name.id
          ~source_format: (txt % Version_name.name)
          Endpoints.Book.Add_version_to_contents
          (Version_view.to_name version)
      in
      let%lwt add_to_collection_button =
        Add_to.button_to_collection
          ~source_type: "version"
          ~show_source_type: true
          ~source_id: Version_name.id
          ~source_format: Formatters.Version.name
          (Version_view.to_name version)
      in
      lwt (add_to_set_button @ add_to_book_button @ add_tune_to_collection_button @ add_to_collection_button)
  );
  (
    Option.fold
      version
      ~none: lwt_nil
      ~some: (fun version ->
        match%lwt Main_page.can_update_public version with
        | None -> lwt_nil
        | Some _ ->
          lwt [
            Button.make_a
              ~label: "Edit version"
              ~icon: (Action Edit)
              ~href: (S.const @@ Endpoints.Page.(href @@ Version Edit) version.Version_view.id)
              ~dropdown: true
              ()
          ]
      )
  );
  (
    match%lwt Main_page.can_update_public tune with
    | None -> lwt_nil
    | Some _ ->
      lwt [
        Button.make_a
          ~label: "Edit tune"
          ~icon: (Action Edit)
          ~href: (S.const @@ Endpoints.Page.(href @@ Tune Edit) tune.id)
          ~dropdown: true
          ()
      ]
  );
  (
    Option.fold
      version
      ~none: lwt_nil
      ~some: (fun version ->
        match%lwt Main_page.can_delete_public version with
        | None -> lwt_nil
        | Some _ ->
          lwt [
            Action.delete
              ~label_suffix: "version"
              ~model: "version"
              ~onclick: (fun () -> Api.call (Version Delete) version.Version_view.id)
              ()
          ]
      )
  );
  (
    match%lwt Main_page.can_delete_public tune with
    | None -> lwt_nil
    | Some _ ->
      lwt [
        Action.delete
          ~label_suffix: "tune"
          ~model: "tune"
          ~onclick: (fun () -> Api.call (Tune Delete) tune.id)
          ()
      ]
  );
  (
    Option.fold
      version
      ~none: lwt_nil
      ~some: (fun version ->
        match%lwt Main_page.can_admin () with
        | false -> lwt_nil
        | true ->
          let other_versions = List.filter (fun (v : Tune_view.version_row_without_tune) -> not @@ Id.equal' v.id version.Version_view.id) tune.versions in
          let other_versions = List.map (Tune_view.version_row_without_tune_to_version_row tune) other_versions in
          lwt [
            Button.make
              ~label: "De-duplicate"
              ~icon: (Action Deduplicate)
              ~dropdown: true
              ~classes: ["btn-warning"]
              ~onclick: (fun () -> Version_deduplicator.dialog version other_versions)
              ()
          ]
      )
  );
  (lwt @@ Option.to_list @@ Option.map (Action.scddb Tune) tune.scddb_id);
]

let body tune_or_version_id (tune : Tune_view.t) (version : Version_view.t option) = [
  div
    (
      match tune.date with
      | None -> []
      | Some date -> [txtf "Composed %s." (Partial_date.to_pretty_string ~at: true date)]
    );
  (
    div @@
    Option.value ~default: [] @@
    Option.flip_map version @@ fun version ->
    [div ~a: [a_class ["row"; "justify-content-between"]] [
      div ~a: [a_class ["col-auto"; "text-start"]] (
        match version.content with
        | No_content -> []
        | Monolithic {bars; structure} ->
          [
            txtf
              "Monolithic %d-bar %s version in %s"
              bars
              (NEString.to_string @@ Version_content.Structure.to_string structure)
              (Music.Key.to_pretty_string version.key);
          ]
        | Destructured {default_structure} ->
          [
            txt "Destructured version ";
            Documentation.link "destructured-versions";
            txtf
              " in %s, shown here as %s"
              (Music.Key.to_pretty_string version.key)
              (NEString.to_string @@ Version_content.Structure.to_string default_structure);
          ]
      );
      div ~a: [a_class ["col-auto"; "text-end"]] (
        Option.fold version.disambiguation ~none: [] ~some: (List.singleton % txtf " %s") @
          match version.arrangers with
          | [] -> []
          | arrangers -> txt " arranged by " :: Formatters.Person.names ~links: true arrangers
      );
    ];
    (
      match version.content with
      | No_content -> div [Alert.make ~level: Info [txt "This version does not have any content. This is usually because it has not been added yet. If you have access to the source of this precise version, consider sending it to an administrator."]]
      | Monolithic _ | Destructured _ -> Components.Version_snippets.make (Version_view.to_name version)
    );
    (
      match tune_or_version_id with
      | `Version _ -> div []
      | `Tune _ -> div ~a: [a_class ["my-3"]] [Alert.make ~level: Info [txtf "This is the page of the tune “%s”; this specific version was selected by Dancelor." tune.name]]
    );
    ];
  );
  div (
    match tune.extra_names with
    | [] -> []
    | extra_names ->
      [
        section ~a: [a_class ["mt-2"]] [
          txt "Also known as:";
          ul (List.map (li % List.singleton % txt) extra_names);
        ];
      ]
  );
  div (
    let show_collection_group (collection_group : Collection_name.t list) =
      span [Formatters.Collection.name @@ List.hd collection_group; txt "."]
    in
    let group get_id list = List.group ~by: (fun s1 s2 -> Id.equal' (get_id s1) (get_id s2)) list in
    match group Collection_name.id tune.sources with
    | [] -> []
    | collection_groups ->
      [
        section ~a: [a_class ["mt-2"]] [
          txt "This tune appears:";
          ul (
            List.map
              (fun collection_group -> li [txt "in collection "; show_collection_group collection_group])
              collection_groups
          );
        ];
      ]
  );
  div (
    Option.fold
      version
      ~none: []
      ~some: (fun version ->
        let show_collection_group (collection_group : Collection_name.t list) =
          span [Formatters.Collection.name @@ List.hd collection_group; txt "."]
        in
        let show_book_source_group (book_source_group : Source_names.book_name_with_details list) =
          let name = (List.hd book_source_group).name in
          let display_names =
            List.sort_uniq compare @@
              List.map (fun {Source_names.display_name; _} -> display_name) book_source_group
          in
          [Formatters.Book.name name] @
          (
            match display_names with
            | [None] -> []
            | _ ->
              List.cons (txt " as ") @@
              List.interspersei (fun _ -> txt ", ") ~last: (fun _ -> txt " and ") @@
              List.map
                (fun display_name ->
                  txt @@ Option.fold display_name ~none: "as-is" ~some: (spf "“%s”")
                )
                display_names
          ) @
            [txt "."]
        in
        let group get_id list = List.group ~by: (fun s1 s2 -> Id.equal' (get_id s1) (get_id s2)) list in
        match group Collection_name.id version.Version_view.sources.collections,
        group (fun {Source_names.name; _} -> Book_name.id name) version.Version_view.sources.books with
        | [], [] -> []
        | collection_groups, book_source_groups ->
          [
            section ~a: [a_class ["mt-2"]] [
              txt "This specific version appears:";
              ul (
                List.map
                  (fun collection_group -> li [txt "in collection "; show_collection_group collection_group])
                  collection_groups @
                  List.map
                    (fun book_source_group -> li (txt "in book " :: show_book_source_group book_source_group))
                    book_source_groups
              );
            ];
          ]
      )
  );
  quick_explorer_links @@
    List.filter_map Fun.id [
      Option.flip_map version (fun version -> ("sets containing this version", Entity_query.specific_only (`Set (Set_query.make_specific ~contains_version: (Some [version.id]) ()))));
      Some ("sets containing this tune", Entity_query.specific_only (`Set (Set_query.make_specific ~contains_tune: (Some [tune.id]) ())));
      Option.flip_map version (fun version -> ("books containing this version", Entity_query.specific_only (`Book (Book_query.make_specific ~contains_version: (Some [version.id]) ()))));
      Some ("books containing this tune", Entity_query.specific_only (`Book (Book_query.make_specific ~contains_tune: (Some [tune.id]) ())));
      Option.flip_map version (fun version -> ("collections containing this version", Entity_query.specific_only (`Collection (Collection_query.make_specific ~contains: [version.id] ()))));
      Some ("collections containing this tune", Entity_query.specific_only (`Collection (Collection_query.make_specific ~contains: [tune.id] ())));
    ];
  div (
    let (title, versions) =
      match version with
      | None -> ("Versions", tune.versions)
      | Some version -> ("Other versions", List.filter (fun (v : Tune_view.version_row_without_tune) -> not @@ Id.equal' v.id version.Version_view.id) tune.versions)
    in
    let versions = List.map (Tune_view.version_row_without_tune_to_version_row tune) versions in
    [
      h3 ~a: [a_class ["mt-3"]] [txtf "%s of this tune" title];
      (
        match versions with
        | [] ->
          Alert.make ~level: Info [
            txtf "There are no %sversions for this tune. " (if Option.is_some version then "other " else "");
            R.span (
              S.from_lwt [] @@
                if%lwt Environment.is_connected then
                  lwt [
                    txt "Do you maybe want to ";
                    a ~a: [a_href @@ Endpoints.Page.(href (Version Add) (Some tune.id))] [txt "add one"];
                    txt "?";
                  ]
                else lwt [txt "Did you maybe forget to sign in?"]
            )
          ]
        | _ ->
          Tables.versions versions
      );
    ]
  );
  div [
    h3 ~a: [a_class ["mt-3"]] [txt "Dances that recommend this tune"];
    (
      let dances = tune.dances in
      if dances = [] then
        txt "There are no dances that recommend this tune."
      else
        Tables.dances dances
    )
  ];
]

let view in_search in_set tune_or_version_id =
  madge_call_tune_or_version tune_or_version_id @@ fun tune version ->
  let (any_id, this_page) =
    match tune_or_version_id with
    | `Tune _ -> (`Tune tune.id, Endpoints.Page.href_tune tune.id)
    | `Version id -> (`Version id, Endpoints.Page.href_version id)
  in
  Page.make'
    ~parent_title: "Tune"
    ~before_title: [
      Components.Context_links.for_search in_search any_id;
      Components.Context_links.for_set ~this_page in_set;
    ]
    ~title: (lwt tune.name)
    ~subtitles: (subtitles tune)
    ~share: (
      Sharing_dialog.copy_link_button @@
        Option.fold version ~none: (`Tune tune.id) ~some: (fun version -> `Version version.Version_view.id)
    )
    ~actions: (actions tune version)
    (body tune_or_version_id tune version)

let view_version in_search in_set id = view in_search in_set (`Version id)
let view_tune in_search id = view in_search None (`Tune id)
