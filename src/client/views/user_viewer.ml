open Nes
open Dancelor_common
open Html
open Utils

let view id =
  Main_page.madge_call_or_404 (User Get_view) id @@ fun user ->
  Page.make'
    ~parent_title: "User"
    ~title: (lwt @@ Username.to_string user.username)
    ~actions: [
      (
        Add_to.button_to_collection
          ~source_type: "user"
          ~source_id: User_name.id
          ~source_format: Formatters.User.username
          (User_view.to_name user)
      );
      (
        match%lwt Environment.actor with
        | None -> lwt_nil
        | Some actor ->
          match User_id.equal actor.id id || actor.role = Administrator with
          | false -> lwt_nil
          | true ->
            lwt [
              Button.make_a
                ~label: "Edit"
                ~icon: (Action Edit)
                ~href: (S.const @@ Endpoints.Page.(href @@ User Edit) id)
                ~dropdown: true
                ();
            ]
      );
    ]
    [
      div [
        txtf "Joined %s" @@ Partial_date.to_pretty_string ~at: true user.joined
      ];
      section [
        h3 ~a: [a_class ["mt-4"]] [txt "Groups"];
        (
          match user.groups with
          | [] -> txt "This user does not belong to any group."
          | groups -> Tables.groups groups
        );
      ];
      div [
        quick_explorer_links [
          ("collections containing this user", Entity_query.specific_only (`Collection (Collection_query.make_specific ~contains: [id] ())));
        ];
      ];
    ]
