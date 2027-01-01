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
      div (
        let show_collection_group (collection_group : Collection_name.t list) =
          span [Formatters.Collection.name @@ List.hd collection_group; txt "."]
        in
        let group get_id list = List.group ~by: (fun s1 s2 -> Id.equal' (get_id s1) (get_id s2)) list in
        match group Collection_name.id collection.sources with
        | [] -> []
        | collection_groups ->
          [
            section ~a: [a_class ["mt-2"]] [
              txt "This book appears:";
              ul (
                List.map
                  (fun collection_group -> li [txt "in collection "; show_collection_group collection_group])
                  collection_groups
              );
            ];
          ]
      );
      quick_explorer_links [
        ("items it contains", Entity_query.collection_only [collection.id]);
        ("collections containing this collection", Entity_query.specific_only (`Collection (Collection_query.make_specific ~contains: [id] ())));
      ];
    ]
