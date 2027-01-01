open Nes
open Dancelor_common
open Html
open Utils

type add_source_to_content_result =
  | Added_to_target
  | Already_in_target

let dialog
  ~source_type
  ~target_type
  ~target_icon
  ~source_format
  ~target_format
  ~target_href
  ~(target_result : ?onclick: 'a -> ?in_search: 'b -> 'c -> 'd)
  ~target_search
  ~target_history
  ~target_add_source_to_content
= fun source ->
  let make_result ?in_search ~return target =
    target_result
      ?in_search
      target
      ~onclick: (fun () ->
        let%lwt add_source_to_content_result = target_add_source_to_content target source in
        (
          match add_source_to_content_result with
          | Added_to_target ->
            Toast.open_
              ~title: (spf "Added to %s" target_type)
              [txtf "The %s " source_type;
              source_format source;
              txtf " has been added to %s " target_type;
              target_format target;
              txt " successfully.";
              ]
              ~buttons: [
                Button.make_a
                  ~label: ("Go to " ^ target_type)
                  ~icon: target_icon
                  ~classes: ["btn-primary"]
                  ~href: (S.const @@ target_href target)
                  ();
              ];
          | Already_in_target ->
            Toast.open_
              ~title: (spf "Already in %s" target_type)
              [txtf "The %s " source_type;
              source_format source;
              txtf " was already present in %s " target_type;
              target_format target;
              txt " and was not added again.";
              ]
              ~buttons: [
                Button.make_a
                  ~label: ("Go to " ^ target_type)
                  ~icon: target_icon
                  ~classes: ["btn-primary"]
                  ~href: (S.const @@ target_href target)
                  ();
              ];
        );
        return (Some ());
        lwt_unit
      )
  in
  let quick_search =
    (* FIXME: filter only on the items that the user owns / is allowed to edit *)
    Components.Search.Quick.make ~search: target_search ()
  in
  let%lwt results_when_no_search =
    (* FIXME: filter only on the items that the user owns / is allowed to edit *)
    let%lwt targets = target_history () in
    lwt @@ List.take 10 @@ List.deduplicate targets
  in
  ignore
  <$> Page.open_dialog ~hide_body_overflow_y: true @@ fun return ->
    Components.Search.Quick.render
      ~return
      ~dialog_title: (lwt @@ spf "Add to %s" target_type)
      ~make_result: (make_result ~return)
      ~results_when_no_search
      quick_search

(** {!dialog} specialised for when the target is a book. *)
let dialog_to_book ~source_type ~source_id ~source_format endpoint source =
  dialog
    source
    ~source_type
    ~source_format
    ~target_type: "book"
    ~target_icon: Icon.(Entity Book)
    ~target_format: (Formatters.Book.name % Book_row.to_name)
    ~target_href: (Endpoints.Page.href_book % Book_row.id)
    ~target_result: (Tables.book_row ?classes: None ?prefix: None ?suffix: None)
    ~target_search: (fun slice query -> Api.book_search slice query)
    ~target_history: History.get_books
    ~target_add_source_to_content: (fun (book : Book_row.t) source ->
      let%lwt () = Api.call_exn (Book endpoint) book.id (source_id source) in
      lwt Added_to_target
    )

(** {!dialog} specialised for when the target is a collection. *)
let dialog_to_collection ~source_type ~source_id ~source_format source =
  dialog
    source
    ~source_type
    ~source_format
    ~target_type: "collection"
    ~target_icon: Icon.(Entity Collection)
    ~target_format: (Formatters.Collection.name % Collection_row.to_name)
    ~target_href: (Endpoints.Page.href_collection % Collection_row.id)
    ~target_result: (Tables.collection_row ?classes: None ?prefix: None ?suffix: None)
    ~target_search: (fun slice query -> Api.collection_search slice query)
    ~target_history: History.get_collections
    ~target_add_source_to_content: (fun (collection : Collection_row.t) source ->
      match%lwt Api.call_exn (Entity Add_to_collection) (Id.unsafe_coerce @@ source_id source) collection.id with
      | Added_to_collection -> lwt Added_to_target
      | Already_in_collection -> lwt Already_in_target
    )

let button ~target_type ~source_type create_dialog =
  match%lwt Environment.actor with
  | None -> lwt_nil
  | Some actor ->
    lwt [
      Button.make
        ~label: (
          spf
            "Add %sto %s"
            (match source_type with `Show type_ -> spf "%s " type_ | `Do_not_show -> "")
            target_type
        )
        ~label_processing: (spf "Adding to %s..." target_type)
        ~icon: (Action Add)
        ~dropdown: true
        ~onclick: (fun () -> create_dialog actor)
        ()
    ]

let button_to_book ~source_type ~source_id ~source_format endpoint source =
  button
    ~target_type: "book"
    ~source_type: `Do_not_show
    (fun _user -> dialog_to_book ~source_type ~source_id ~source_format endpoint source)

let button_to_collection ?(show_source_type = false) ~source_type ~source_id ~source_format source =
  button
    ~target_type: "collection"
    ~source_type: (if show_source_type then `Show source_type else `Do_not_show)
    (fun _user -> dialog_to_collection ~source_type ~source_id ~source_format source)
