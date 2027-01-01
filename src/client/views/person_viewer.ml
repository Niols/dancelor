open Nes
open Dancelor_common
open Html
open Utils

let view in_search id =
  Main_page.madge_call_or_404 (Person Get_view) id @@ fun person ->
  Page.make'
    ~parent_title: "Person"
    ~before_title: [Components.Context_links.for_search in_search (`Person id)]
    ~title: (lwt person.name)
    ~share: (Sharing_dialog.copy_link_button @@ `Person id)
    ~actions: [
      (
        Add_to.button_to_collection
          ~source_type: "person"
          ~source_id: Person_name.id
          ~source_format: Formatters.Person.name
          (Person_view.to_name person)
      );
      (
        match%lwt Main_page.can_update_public () with
        | None -> lwt_nil
        | Some _ ->
          lwt [
            Button.make_a
              ~label: "Edit"
              ~icon: (Action Edit)
              ~href: (S.const @@ Endpoints.Page.(href @@ Person Edit) id)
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
              ~model: "person"
              ~onclick: (fun () -> Api.call (Person Delete) id)
              ();
          ]
      );
      (lwt @@ Option.map_to_list (Action.scddb Person) person.scddb_id);
    ]
    [
      div (
        match person.copyright_name with
        | None -> []
        | Some n -> [txtf "Copyright name: %s" n]
      );
      div (
        let show_collection_group (collection_group : Collection_name.t list) =
          span [Formatters.Collection.name @@ List.hd collection_group; txt "."]
        in
        let group get_id list = List.group ~by: (fun s1 s2 -> Id.equal' (get_id s1) (get_id s2)) list in
        match group Collection_name.id person.sources with
        | [] -> []
        | collection_groups ->
          [
            section ~a: [a_class ["mt-2"]] [
              txt "This person appears:";
              ul (
                List.map
                  (fun collection_group -> li [txt "in collection "; show_collection_group collection_group])
                  collection_groups
              );
            ];
          ]
      );
      div (
        if person.composed_tunes_are_public then
          [
            txt
              "This person indicates that the tunes they compose can be made \
               publicly available on Dancelor."
          ]
        else []
      );
      div (
        if person.published_tunes_are_public then
          [
            txt
              "This person indicates that the tunes they publish can be made \
               publicly available on Dancelor."
          ]
        else []
      );
      quick_explorer_links [
        ("tunes they composed", Entity_query.specific_only (`Tune (Tune_query.make_specific ~composer: (Some [person.id]) ())));
        ("versions of tunes they composed", Entity_query.specific_only (`Version (Version_query.make_specific ~tune: (Tune_query.make_specific ~composer: (Some [person.id]) ()) ())));
        ("dances they devised", Entity_query.specific_only (`Dance (Dance_query.make_specific ~deviser: (Some [person.id]) ())));
        ("sets they conceived", Entity_query.specific_only (`Set (Set_query.make_specific ~conceptor: (Some [person.id]) ())));
        ("books they edited", Entity_query.specific_only (`Book (Book_query.make_specific ~author: (Some [person.id]) ())));
        ("collections containing this person", Entity_query.specific_only (`Collection (Collection_query.make_specific ~contains: [id] ())));
      ];
    ]
