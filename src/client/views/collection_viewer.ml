open Nes
open Dancelor_common
open Html
open Utils

let view in_search id =
  Main_page.madge_call_or_404 (Collection Get_view) id @@ fun collection ->
  Page.make'
    ~parent_title: "Collection"
    ~before_title: [Components.Context_links.for_search in_search (`Collection id)]
    ~title: (lwt collection.name)
    ~share: (Sharing_dialog.copy_link_button @@ `Collection id)
    ~actions: [
      (
        Add_to.button_to_collection
          ~source_type: "collection"
          ~source_id: Collection_name.id
          ~source_format: Formatters.Collection.name
          (Collection_view.to_name collection)
      );
      (
        match%lwt Main_page.can_update_public () with
        | None -> lwt_nil
        | Some _ ->
          lwt [
            Button.make_a
              ~label: "Edit"
              ~icon: (Action Edit)
              ~href: (S.const @@ Endpoints.Page.(href @@ Collection Edit) id)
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
              ~model: "collection"
              ~onclick: (fun () -> Api.call (Collection Delete) id)
              ();
          ]
      );
    ]
    [
      quick_explorer_links [
        ("items it contains", Entity_query.collection_only [collection.id]);
        ("collections containing this collection", Entity_query.specific_only (`Collection (Collection_query.make_specific ~contains: [id] ())));
      ];
    ]
