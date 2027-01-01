open Nes
open Dancelor_common
open Html
open Utils

let view id =
  Main_page.madge_call_or_404 (Group Get_view) id @@ fun group ->
  Page.make'
    ~parent_title: "Group"
    ~title: (lwt group.name)
    ~actions: [
      (
        Add_to.button_to_collection
          ~source_type: "group"
          ~source_id: Group_name.id
          ~source_format: Formatters.Group.name
          (Group_view.to_name group)
      );
      (
        match%lwt Main_page.can_update_public () with
        | None -> lwt_nil
        | Some _ ->
          lwt [
            Button.make_a
              ~label: "Edit"
              ~icon: (Action Edit)
              ~href: (S.const @@ Endpoints.Page.(href @@ Group Edit) id)
              ~dropdown: true
              ();
          ]
      );
    ]
    [
      section (
        match group.description with
        | None -> []
        | Some description -> [h3 [txt "Description"]; Markdown.to_html description]
      );
      section ~a: [a_class ["mt-4"]] [
        h3 [txt "Members"];
        Tables.users group.members;
      ];
      div [
        quick_explorer_links [
          ("collections containing this group", Entity_query.specific_only (`Collection (Collection_query.make_specific ~contains: [id] ())));
        ];
      ];
    ]
