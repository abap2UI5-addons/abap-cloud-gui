"! Report runtime - write an abap2UI5 app the way a classic ABAP report is
"! written. Inherit from this class, declare the fields of the selection
"! screen as PUBLIC attributes and redefine the event blocks you need:
"!   initialization        once, before the selection screen is shown
"!   selection_screen      the layout: parameter( ), select_option( ), ...
"!   at_selection_screen_output
"!                         before the selection screen is shown - change
"!                         it with loop_at_screen( ) / modify_screen( )
"!   at_selection_screen_on
"!                         after F8, once per field - a message( ) of type E
"!                         marks the field and keeps the user on the screen
"!   at_selection_screen   after F8, before the run - message( type = `E` )
"!                         keeps the user on the selection screen
"!   start_of_selection    read the data, output it with write( ) or alv( )
"!   end_of_selection      after start_of_selection
"!   top_of_page           the page header of the list, written first and
"!                         repeated after every new_page( )
"!   at_line_selection     a hotspot of the list or a row of the ALV clicked;
"!                         what it writes is a secondary list. The fields of
"!                         list( )->hide_field( ) are back in their
"!                         attributes when it runs
"!   at_link_click         a hotspot column of the ALV clicked
"!   at_user_command       a button of the selection screen or the ALV, a
"!                         checkbox or radio button with user_command, or a
"!                         confirmed popup
"!   at_value_request      F4 on a field - the default shows the standard F4
"!                         of its DDIC type: domain fixed values, search help
"!                         or value table with its texts
"!   authority_check       before anything else and before every run - no
"!                         authorization, no report
"! What only a classic report has - dynpros, table controls, the list read
"! back, SAP memory, the command field - is z2ui5_cl_cgui_classic, which
"! inherits from this class and which report2UI5 writes against. The
"! PROTECTED methods named cgui_* are the hooks and helpers of that layer:
"! a report neither calls nor redefines them (but cgui_statics_keep / _restore
"! and cgui_report_new).
"! The runtime shows the selection screen, runs the blocks on Execute (F8),
"! shows the output and goes back on Back (F3). The values of the selection
"! screen can be saved as variants, kept in table Z2UI5_UTK1 of ui-kit per report,
"! in a store of your own or in the browser's local storage
"! (set_variant_store( )) - start with one by
"! set_variant( ) in initialization( ) or with the URL parameter
"! variant=NAME. The fields can be filled from the URL as well
"! (&P_CARRID=LH&S_DATE=20260101..20260331&skip_screen=X), and submit( )
"! starts another report with values. Messages follow the classic
"! semantics - S as a toast, I as a box, E stops the run - and are collected
"! in the message popover of the run: a button in the footer counts them,
"! W and E open it, and a message of a field leads to the field.
CLASS /z2ui5/cl_cgui_report DEFINITION PUBLIC ABSTRACT CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES /z2ui5/if_app.
    " the files of cl_gui_frontend_services - z2ui5_cl_cgui_frontend
    INTERFACES /z2ui5/if_cgui_files.
    " the SAP GUI controls - z2ui5_cl_cgui_gui and its subclasses
    INTERFACES /z2ui5/if_cgui_gui.
    " the messages and popups of the short API - _msg( ), _msg_box( ), _popup( )
    INTERFACES /z2ui5/if_cgui_dialogs.

    CONSTANTS:
      BEGIN OF cs_ucomm,
        execute           TYPE string VALUE `CGUI_EXECUTE`,
        back              TYPE string VALUE `CGUI_BACK`,
        cancel            TYPE string VALUE `CGUI_CANCEL`,
        variant_get       TYPE string VALUE `CGUI_VARIANT_GET`,
        variant_save   TYPE string VALUE `CGUI_VARIANT_SAVE`,
        variant_delete    TYPE string VALUE `CGUI_VARIANT_DELETE`,
        variant_delete_ok TYPE string VALUE `CGUI_VARIANT_DELETE_OK`,
        variants_loaded   TYPE string VALUE `CGUI_VARIANTS_LOADED`,
        message_focus     TYPE string VALUE `CGUI_MESSAGE_FOCUS`,
        messages_open     TYPE string VALUE `CGUI_MESSAGES_OPEN`,
        link_copy         TYPE string VALUE `CGUI_LINK_COPY`,
        auto_execute      TYPE string VALUE `CGUI_AUTO_EXECUTE`,
        screen_ok         TYPE string VALUE `CGUI_SCREEN_OK`,
        screen_cancel     TYPE string VALUE `CGUI_SCREEN_CANCEL`,
        popup_answer      TYPE string VALUE `CGUI_POPUP_ANSWER`,
        variant_saved     TYPE string VALUE `CGUI_VARIANT_SAVED`,
        print             TYPE string VALUE `CGUI_PRINT`,
        background        TYPE string VALUE `CGUI_BACKGROUND`,
        okcode            TYPE string VALUE `CGUI_OKCODE`,
        palette           TYPE string VALUE `CGUI_PALETTE`,
        enter             TYPE string VALUE `CGUI_ENTER`,
        gui               TYPE string VALUE `CGUI_GUI`,
        " F1 and F4 in a text editor that registered them
        gui_f1            TYPE string VALUE `CGUI_GUI_F1`,
        gui_f4            TYPE string VALUE `CGUI_GUI_F4`,
        draft_discard     TYPE string VALUE `CGUI_DRAFT_DISCARD`,
      END OF cs_ucomm.

    "! the prefix of the browser's local storage the variants are kept
    "! under, the key is the name of the report class
    CONSTANTS cv_cgui_variant_prefix TYPE string VALUE `z2ui5_cgui_variants`.

    "! the browser's local storage of SET / GET PARAMETER ID - one entry for
    "! every report of the browser, the SAP memory of this addon
    CONSTANTS cv_cgui_spa_prefix TYPE string VALUE `z2ui5_cgui_spa`.
    "! the user parameters in a server store: the "report" of the variants
    "! that hold them, one variant per user, named by the user
    CONSTANTS cv_cgui_spa_report TYPE string VALUE `%SPA`.
    CONSTANTS cv_cgui_spa_key    TYPE string VALUE `PARAMETERS`.
    " the customizing parameters - a variant of the store's report %SPA,
    " beside the user's own
    CONSTANTS cv_cgui_spa_customizing TYPE string VALUE `%CUSTOMIZING`.

    "! the browser's local storage of the input history - the last entries
    "! of every field, the key is the name of the report class
    CONSTANTS cv_cgui_history_prefix TYPE string VALUE `z2ui5_cgui_history`.
    "! how many entries of a field the history keeps
    CONSTANTS cv_cgui_history_size   TYPE i VALUE 10.

    "! the id of the footer button the message popover opens on, and of the
    "! popover itself
    CONSTANTS cv_cgui_messages_id TYPE string VALUE `cgui_messages`.
    CONSTANTS cv_cgui_popover_id  TYPE string VALUE `cgui_message_popover`.

    "! the URL parameter that runs the report without its selection screen
    CONSTANTS cv_cgui_url_skip TYPE string VALUE `SKIP_SCREEN`.
    "! the id of the text area of text editor n - prefix and n
    CONSTANTS cv_cgui_textedit_id TYPE string VALUE `cgui_textedit_`.

    TYPES:
      "! the inputs from and to of the select-options - the buffer the screen
      "! binds to, turned into the ranges on every roundtrip
      BEGIN OF ty_s_cgui_so,
        name TYPE string,
        low  TYPE string,
        high TYPE string,
      END OF ty_s_cgui_so.
    TYPES ty_t_cgui_so TYPE STANDARD TABLE OF ty_s_cgui_so WITH DEFAULT KEY.

    TYPES:
      "! a handler of mt_cgui_handler - its object a line of
      "! mt_cgui_handler_obj, each object there once
      BEGIN OF ty_s_cgui_handler,
        id      TYPE i,
        event   TYPE string,
        object  TYPE i,
        class   TYPE string,
        method  TYPE string,
      END OF ty_s_cgui_handler.
    TYPES ty_t_cgui_handler TYPE STANDARD TABLE OF ty_s_cgui_handler WITH DEFAULT KEY.

    TYPES:
      "! CONTROLS name TYPE TABSTRIP - the function code of the selected tab
      "! of the tabstrip of a dynpro; empty, its first tab is selected
      BEGIN OF ty_s_tabstrip,
        activetab TYPE c LENGTH 132,
      END OF ty_s_tabstrip.

    TYPES:
      "! CONTROLS name TYPE TABLEVIEW - the table control of a dynpro: its
      "! lines, the line the loop is at, the first line shown
      BEGIN OF ty_s_tableview,
        fixed_cols    TYPE i,
        lines         TYPE i,
        top_line      TYPE i,
        current_line  TYPE i,
        left_col      TYPE i,
        line_sel_mode TYPE i,
        col_sel_mode  TYPE i,
        line_selector TYPE c LENGTH 1,
        h_grid        TYPE c LENGTH 1,
        v_grid        TYPE c LENGTH 1,
        invisible     TYPE c LENGTH 1,
      END OF ty_s_tableview.

    TYPES:
      "! a line of the table control the browser shows - its cells as text,
      "! the columns in their order
      BEGIN OF ty_s_cgui_tc_row,
        c01 TYPE string,
        c02 TYPE string,
        c03 TYPE string,
        c04 TYPE string,
        c05 TYPE string,
        c06 TYPE string,
        c07 TYPE string,
        c08 TYPE string,
        c09 TYPE string,
        c10 TYPE string,
        c11 TYPE string,
        c12 TYPE string,
        c13 TYPE string,
        c14 TYPE string,
        c15 TYPE string,
        c16 TYPE string,
      END OF ty_s_cgui_tc_row.
    TYPES ty_t_cgui_tc_row TYPE STANDARD TABLE OF ty_s_cgui_tc_row WITH DEFAULT KEY.

    "! the most columns a table control shows
    CONSTANTS cv_cgui_tc_columns TYPE i VALUE 16.

    TYPES:
      "! the subscreen called into an area of a dynpro (CALL SUBSCREEN)
      BEGIN OF ty_s_cgui_subscreen,
        area  TYPE string,
        dynnr TYPE string,
      END OF ty_s_cgui_subscreen.
    TYPES ty_t_cgui_subscreen TYPE STANDARD TABLE OF ty_s_cgui_subscreen WITH DEFAULT KEY.

    TYPES:
      "! the selected tab of each tabbed block
      BEGIN OF ty_s_cgui_tab,
        key TYPE string,
      END OF ty_s_cgui_tab.
    TYPES ty_t_cgui_tab TYPE STANDARD TABLE OF ty_s_cgui_tab WITH DEFAULT KEY.

    TYPES:
      "! a keyboard shortcut of set_pf_status( ) - key as the frontend
      "! spells it (F5, Shift+F2, Ctrl+F1), ucomm the function it raises
      BEGIN OF ty_s_shortcut,
        key   TYPE string,
        ucomm TYPE string,
      END OF ty_s_shortcut.
    TYPES ty_t_shortcut TYPE STANDARD TABLE OF ty_s_shortcut WITH DEFAULT KEY.

    TYPES:
      "! a message of a run - the result of cgui_run_in_background( )
      BEGIN OF ty_s_cgui_message,
        type TYPE string,
        text TYPE string,
      END OF ty_s_cgui_message.
    TYPES ty_t_cgui_message TYPE STANDARD TABLE OF ty_s_cgui_message WITH DEFAULT KEY.

    "! the output of alv( ) when the table passed is no attribute of the
    "! report - a copy, bound to the grid
    DATA mr_cgui_alv TYPE REF TO data.

    "! the table the grid shows when it has a selection column and the table
    "! of the report no box field: a copy with the field ZZSELKZ
    DATA mr_cgui_alv_box TYPE REF TO data.
    " the rows the grid shows when it is filtered or paged - a copy; per row
    " the row of the table it comes from is mt_cgui_alv_index. Paged, the
    " page shown of mt_cgui_alv_order
    DATA mr_cgui_alv_page TYPE REF TO data.
    "! the rows the paged grid pages through in all
    DATA mv_cgui_alv_total TYPE i.

    "! the variants of the report as the browser's local storage holds them
    "! (z2ui5_cl_cgui_variant=>catalog_to_string( )) - bound to the storage
    "! control that reads them, hence PUBLIC
    DATA mv_cgui_variants TYPE string.

    "! the parameter IDs of the browser - ID=value lines, bound to the
    "! storage control that reads them
    DATA mv_cgui_spa TYPE string.
    "! the command field of the page header
    DATA mv_cgui_okcode TYPE string.
    "! the input history in the browser - a line per field: NAME, a tab,
    "! the entries apart by tabs, the latest first
    DATA mv_cgui_history TYPE string.

    DATA mt_cgui_so  TYPE ty_t_cgui_so.
    DATA mt_cgui_tab TYPE ty_t_cgui_tab.

    "! the input fields of the list (WRITE ... INPUT) - every field is bound
    "! to its line
    DATA mt_cgui_list_input TYPE /z2ui5/cl_cgui_list=>ty_t_input.
    "! the lines of the table control of the dynpro (LOOP WITH CONTROL)
    DATA mt_cgui_tc_row TYPE ty_t_cgui_tc_row.
    "! the lines of the table control the browser holds - a copy of
    "! mt_cgui_tc_row; bound to its inputs
    DATA mt_cgui_tc_view TYPE ty_t_cgui_tc_row.
    "! the lines of the table control in all
    DATA mv_cgui_tc_total TYPE i.
    "! the SAP GUI controls of the report (z2ui5_if_cgui_gui) - a text
    "! editor is bound to its line
    DATA mt_cgui_gui TYPE /z2ui5/if_cgui_gui=>ty_t_control.
    "! the rows of the ALV tree the browser shows - bound to the tree table
    DATA mt_cgui_tree_view TYPE /z2ui5/cl_cgui_tree=>ty_t_view.


    "! the report without a browser - e.g. in an application job of your
    "! own: the values are set, the events of the selection screen,
    "! START-OF-SELECTION and END-OF-SELECTION run; list and alv return the
    "! output, pdf its printout, messages what the run reported. A run
    "! stopped by an error returns no output
    METHODS cgui_run_in_background
      IMPORTING
        values   TYPE /z2ui5/cl_cgui_variant=>ty_t_value
      EXPORTING
        list     TYPE REF TO /z2ui5/cl_cgui_list
        alv      TYPE REF TO /z2ui5/cl_cgui_alv
        alv_data TYPE REF TO data
        pdf      TYPE xstring
        messages TYPE ty_t_cgui_message.

  PROTECTED SECTION.
    "! the controls themselves, line by line of mt_cgui_gui - the events of
    "! the browser go to them
    TYPES temp1_dc62f61289 TYPE STANDARD TABLE OF REF TO object WITH DEFAULT KEY.
DATA mt_cgui_gui_obj TYPE temp1_dc62f61289.
    "! the handlers SET HANDLER set for the events of the controls, and
    "! their objects - once each: the handler of two events stays one object
    "! wherever the app is restored from its serialized form
    DATA mt_cgui_handler TYPE ty_t_cgui_handler.
    TYPES temp2_dc62f61289 TYPE STANDARD TABLE OF REF TO object WITH DEFAULT KEY.
DATA mt_cgui_handler_obj TYPE temp2_dc62f61289.
    "! the grids (z2ui5_cl_cgui_alv_grid) and the one the ALV shows
    DATA mt_cgui_grid TYPE /z2ui5/if_cgui_gui=>ty_t_grid.
    DATA mv_cgui_grid TYPE i.
    "! the field catalog and the layout of the grid shown - attributes of
    "! their own: a data reference in a line of a table does not come back
    "! from the serialized app of the transpiled runtime
    DATA mr_cgui_grid_fieldcat TYPE REF TO data.
    DATA mr_cgui_grid_layout TYPE REF TO data.

    TYPES:
      BEGIN OF ty_s_cgui_msg,
        type  TYPE string,
        text  TYPE string,
        field TYPE string,
      END OF ty_s_cgui_msg.
    TYPES ty_t_cgui_msg TYPE STANDARD TABLE OF ty_s_cgui_msg WITH DEFAULT KEY.

    TYPES:
      " character types: the popup heads a column with the DDIC label of its
      " type, the component name when it has none - and STRING for a string
      BEGIN OF ty_s_cgui_value,
        value TYPE c LENGTH 10,
        text  TYPE c LENGTH 60,
      END OF ty_s_cgui_value.
    TYPES ty_t_cgui_value TYPE STANDARD TABLE OF ty_s_cgui_value WITH DEFAULT KEY.

    TYPES:
      "! a level of the output - the basic list and every secondary list
      BEGIN OF ty_s_cgui_level,
        list     TYPE REF TO /z2ui5/cl_cgui_list,
        alv      TYPE REF TO /z2ui5/cl_cgui_alv,
        tree     TYPE REF TO /z2ui5/cl_cgui_tree,
        alv_name TYPE string,
        alv_data TYPE REF TO data,
        " the copy with the box field - the rows selected in the ALV
        alv_box  TYPE REF TO data,
        window   TYPE abap_bool,
        w_title  TYPE string,
        w_cols   TYPE i,
        w_lines  TYPE i,
        " the grid the ALV of the level shows, and its field catalog and layout
        grid     TYPE i,
        grid_cat TYPE REF TO data,
        grid_lay TYPE REF TO data,
        " the controls there were - those created after belong to the next level
        gui      TYPE i,
        " SET PF-STATUS of the level
        pf       TYPE /z2ui5/cl_cgui_alv=>ty_t_function,
        pf_keys  TYPE ty_t_shortcut,
        pf_excl  TYPE string_table,
      END OF ty_s_cgui_level.
    TYPES ty_t_cgui_level TYPE STANDARD TABLE OF ty_s_cgui_level WITH DEFAULT KEY.

    TYPES:
      " the screen and the dynpro CALL SCREEN came from, and the dynpro it called
      " and the status it showed
      "! a screen CALL SCREEN returns to - the selection screen, the output
      "! or a dynpro (dynnr)
      BEGIN OF ty_s_cgui_call,
        screen  TYPE string,
        dynnr   TYPE string,
        called  TYPE string,
        pf      TYPE /z2ui5/cl_cgui_alv=>ty_t_function,
        pf_keys TYPE ty_t_shortcut,
        pf_excl TYPE string_table,
      END OF ty_s_cgui_call.
    TYPES ty_t_cgui_call TYPE STANDARD TABLE OF ty_s_cgui_call WITH DEFAULT KEY.

    " GET CURSOR FIELD f VALUE v LINE l OFFSET o - what was clicked
    TYPES:
      BEGIN OF ty_s_cgui_cursor,
        field  TYPE string,
        value  TYPE string,
        line   TYPE i,
        offset TYPE i,
      END OF ty_s_cgui_cursor.

    TYPES:
      BEGIN OF ty_s_cgui_vrm,
        name   TYPE string,
        values TYPE /z2ui5/cl_cgui_selscreen=>ty_t_value,
      END OF ty_s_cgui_vrm.
    TYPES ty_t_cgui_vrm TYPE STANDARD TABLE OF ty_s_cgui_vrm WITH DEFAULT KEY.

    DATA client TYPE REF TO /z2ui5/if_client.

    METHODS initialization.

    METHODS selection_screen
      IMPORTING
        screen TYPE REF TO /z2ui5/cl_cgui_selscreen.

    "! AT SELECTION-SCREEN OUTPUT - runs every time the selection screen is
    "! shown, after selection_screen( ): change it with
    "! screen->loop_at_screen( ) and screen->modify_screen( )
    METHODS at_selection_screen_output
      IMPORTING
        screen TYPE REF TO /z2ui5/cl_cgui_selscreen.

    "! AT SELECTION-SCREEN ON field - runs after Execute once for every field
    "! shown on the screen, field is its attribute name. A message( ) of
    "! type E belongs to the field: it is marked and the run stops
    METHODS at_selection_screen_on
      IMPORTING
        field TYPE string.

    METHODS at_selection_screen.

    METHODS start_of_selection.

    "! END-OF-SELECTION - after start_of_selection( ), unless it stopped
    METHODS end_of_selection.

    "! END-OF-PAGE - the page footer of the list: what is written here ends
    "! every page, &PAGE& in it is the page number. With set_line_count( )
    "! the pages break after so many lines
    METHODS cgui_end_of_page.

    "! AT SELECTION-SCREEN ON BLOCK - after Execute, once for every block
    "! named in block_begin( ); a message( ) of type E stops the run
    METHODS cgui_on_block
      IMPORTING
        block TYPE string.

    "! AT SELECTION-SCREEN ON RADIOBUTTON GROUP - after Execute, once for
    "! every group; a message( ) of type E stops at its first button
    METHODS cgui_on_radio
      IMPORTING
        group TYPE string.

    "! AT SELECTION-SCREEN ON END OF - the multiple selection of a
    "! select-option was left with OK; a message( ) of type E opens it again
    METHODS cgui_on_end_of
      IMPORTING
        field TYPE string.

    "! AT SELECTION-SCREEN ON HELP-REQUEST - F1 on a field. The default
    "! shows the documentation of its data element
    METHODS at_selection_screen_on_help
      IMPORTING
        field TYPE string.

    "! AT SELECTION-SCREEN ON EXIT-COMMAND - Back on the selection screen or
    "! Cancel on a popup screen, before it is left. Nothing is checked; an
    "! error message keeps the screen
    METHODS cgui_on_exit
      IMPORTING
        ucomm TYPE string.

    "! TOP-OF-PAGE - the page header of the basic list: what is written here
    "! stands above the list and again after every new_page( )
    METHODS top_of_page.

    "! TOP-OF-PAGE DURING LINE-SELECTION - the header of a secondary list
    METHODS cgui_top_of_page_line.

    "! row is the line number of the list or the row index of the ALV table,
    "! hide the value the list hotspot was written with. What is written or
    "! shown with alv( ) here is a secondary list - Back returns to the list
    "! it was called from
    METHODS at_line_selection
      IMPORTING
        row  TYPE i
        hide TYPE string.

    "! a hotspot column of the ALV - row index and column name. The default
    "! runs at_line_selection( ) with the column as hide
    METHODS at_link_click
      IMPORTING
        row    TYPE i
        column TYPE string.

    "! the text of a node of the ALV tree was clicked - its key and the value
    "! passed to add_node( ). The classic DOUBLE_CLICK / NODE_DOUBLE_CLICK;
    "! what is written or shown here is a secondary list
    METHODS at_tree_node
      IMPORTING
        key   TYPE i
        value TYPE string.

    "! a checkbox of the tree was ticked or cleared - CHECKBOX_CHANGE. Only
    "! with tree( )->set_checkboxes( event = abap_true ); the tick is in the
    "! node already
    METHODS at_tree_checkbox
      IMPORTING
        key     TYPE i
        checked TYPE abap_bool.

    "! a node added with lazy = abap_true was opened the first time - add
    "! its children here (EXPAND_NO_CHILDREN)
    METHODS at_tree_expand_no_children
      IMPORTING
        key TYPE i.

    "! a cell of an editable ALV changed - row index and column name, the
    "! table already holds the new value. The classic DATA_CHANGED; a
    "! message( ) of type E reports a wrong value
    METHODS at_data_changed
      IMPORTING
        row    TYPE i
        column TYPE string.

    METHODS at_user_command
      IMPORTING
        ucomm TYPE string.

    "! AT SELECTION-SCREEN ON VALUE-REQUEST - F4 on a field, field is its
    "! attribute name. Answer with value_help_popup( ) or by setting the
    "! attribute directly. This implementation is the standard F4: the
    "! fixed values of the domain, the search help of the data element or
    "! the value table with its texts (on premise) - call
    "! super->at_value_request( field ) for the fields you do not answer
    METHODS at_value_request
      IMPORTING
        field TYPE string.

    "! F4 in a cell of the ALV - row of the table and the column; the classic
    "! ONF4 of CL_GUI_ALV_GRID. The default shows the value help of the
    "! DDIC for the column, its pick lands in the cell and raises
    "! at_data_changed( )
    METHODS at_alv_value_request
      IMPORTING
        row    TYPE i
        column TYPE string.

    "! the authorization to run the report - checked at the start and before
    "! every run; abap_false shows nothing but the message. Redefine it with
    "! the AUTHORITY-CHECK of the report
    METHODS authority_check
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! the layout of selection screen dynnr, called by
    "! call_selection_screen( ) - the counterpart of SELECTION-SCREEN BEGIN
    "! OF SCREEN dynnr AS WINDOW
    METHODS cgui_selscreen_dynnr
      IMPORTING
        dynnr  TYPE string
        screen TYPE REF TO /z2ui5/cl_cgui_selscreen.

    "! the fields of dynpro dynnr, written onto screen like the selection
    "! screen - report2UI5 writes it from the screen of the .prog.xml
    METHODS cgui_dynpro_screen
      IMPORTING
        dynnr  TYPE string
        screen TYPE REF TO /z2ui5/cl_cgui_selscreen.

    "! PROCESS BEFORE OUTPUT of dynpro dynnr - before it shows, every time;
    "! current_screen( ) is its screen (LOOP AT SCREEN)
    METHODS cgui_dynpro_pbo
      IMPORTING
        dynnr TYPE string.

    "! PROCESS AFTER INPUT of dynpro dynnr - for every function: a push
    "! button, a function of the status, Back (`BACK`), Enter (empty)
    METHODS cgui_dynpro_pai
      IMPORTING
        dynnr TYPE string
        ucomm TYPE string.

    "! an event of a SAP GUI control, before its handlers run (SET HANDLER)
    METHODS cgui_gui_event.

    "! the start of every roundtrip, before any event - where the report
    "! hands itself to its local classes (lcl_r2c=>app = me), once instead
    "! of in every event method
    METHODS cgui_roundtrip_start.

    "! the CLASS-DATA of the local classes of the report into attributes of
    "! the report - at the end of every roundtrip. A roundtrip is a session
    "! of its own on a system: the static attributes of a class start
    "! initial, only the app is kept (serialized) from one to the next
    METHODS cgui_statics_keep.

    "! and back into the CLASS-DATA - at the start of every roundtrip
    METHODS cgui_statics_restore.

    "! after call_screen( ) - when the dynpro was left with
    "! leave_to_screen( `0` ): what followed CALL SCREEN in the report;
    "! dynnr is the screen call_screen( ) called, whichever screen SET
    "! SCREEN went on to after it
    METHODS cgui_after_call_screen
      IMPORTING
        dynnr TYPE string.

    "! after call_selection_screen( ) - subrc 0 when the user confirmed,
    "! 4 when he cancelled, as sy-subrc after CALL SELECTION-SCREEN
    METHODS cgui_after_call_selscreen
      IMPORTING
        dynnr TYPE string
        subrc TYPE i.

    "! WRITE - returns the list for further WRITEs, NEW-LINE, ULINE, ...
    "! pos and len are WRITE AT pos(len)
    "! the options are those of z2ui5_cl_cgui_list=>write( ) - what is not
    "! passed takes FORMAT
    METHODS write
      IMPORTING
        VALUE(val)    TYPE any
        color         TYPE clike     DEFAULT /z2ui5/cl_cgui_list=>cs_color-none
        hotspot       TYPE abap_bool DEFAULT abap_false
        VALUE(hide)   TYPE any       OPTIONAL
        pos           TYPE i         DEFAULT 0
        len           TYPE i         DEFAULT 0
        intensified   TYPE abap_bool OPTIONAL
        inverse       TYPE abap_bool OPTIONAL
        input         TYPE abap_bool OPTIONAL
        no_zero       TYPE abap_bool OPTIONAL
        no_sign       TYPE abap_bool OPTIONAL
        currency      TYPE clike     OPTIONAL
        unit          TYPE clike     OPTIONAL
        decimals      TYPE i         OPTIONAL
        justify       TYPE clike     OPTIONAL
        no_gap        TYPE abap_bool OPTIONAL
        edit_mask     TYPE clike     OPTIONAL
        no_grouping   TYPE abap_bool OPTIONAL
        round         TYPE i         OPTIONAL
        date_format   TYPE clike     OPTIONAL
        time_zone     TYPE clike     OPTIONAL
        quickinfo     TYPE clike     OPTIONAL
        name          TYPE clike     OPTIONAL
        under         TYPE clike     OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_cgui_list.

    "! GET CURSOR FIELD ... VALUE ... LINE ... OFFSET - in
    "! at_line_selection( ): the field clicked (its name( ) of the WRITE, the
    "! column of the ALV), its value, line and column
    METHODS cgui_get_cursor
      RETURNING
        VALUE(result) TYPE ty_s_cgui_cursor.

    "! the list output of this run
    METHODS list
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_cgui_list.

    "! NEW-LINE - returns the list, as write( ) does
    METHODS new_line
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_cgui_list.

    "! SKIP val - empty lines
    METHODS skip
      IMPORTING
        val           TYPE i DEFAULT 1
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_cgui_list.

    "! ULINE - ULINE AT pos(len) with pos and len
    METHODS uline
      IMPORTING
        pos           TYPE i DEFAULT 0
        len           TYPE i DEFAULT 0
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_cgui_list.

    "! show tab as ALV grid - returns the ALV for its settings. Pass a PUBLIC
    "! attribute of the report: the grid binds it directly. Anything else is
    "! copied into mr_cgui_alv, whose type the draft has to rebuild with RTTI
    "! on every roundtrip
    METHODS alv
      IMPORTING
        tab           TYPE STANDARD TABLE
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_cgui_alv.

    "! show an ALV tree - CL_SALV_TREE: add its nodes with add_node( ). A
    "! click on the text of a node raises at_tree_node( )
    METHODS tree
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_cgui_tree.

    "! the rows selected in the ALV (set_selection_mode( )) - indices of the
    "! table passed to alv( )
    METHODS get_selected_rows
      RETURNING
        VALUE(result) TYPE /z2ui5/cl_cgui_alv=>ty_t_row.

    "! SY-LSIND - 0 for the basic list, 1 for the first secondary list, ...
    METHODS cgui_lsind
      RETURNING
        VALUE(result) TYPE i.

    "! MESSAGE text TYPE type - S, I, W, E or A. field, the attribute name of
    "! a field of the selection screen, marks that field with the message;
    "! inside at_selection_screen_on( ) it is that method's field by default
    METHODS message
      IMPORTING
        text  TYPE clike
        type  TYPE clike DEFAULT `S`
        field TYPE clike OPTIONAL.

    "! the selection screen starts with the last entries of the fields:
    "! an empty field takes the latest entry of its input history (a
    "! variant to start with and the URL still win) - in initialization( )
    "! Execute in Background on the selection screen: the button hands the
    "! report and its values to the job - in initialization( )
    METHODS set_job
      IMPORTING
        val TYPE REF TO /z2ui5/if_cgui_job.

    "! the transactions the command field and the palette (Ctrl+K) start
    METHODS set_catalog
      IMPORTING
        val TYPE REF TO /z2ui5/if_cgui_catalog.

    "! what the command field does with a command - the event of the field
    METHODS cgui_okcode_execute
      IMPORTING
        val TYPE clike.

    "! keep a draft: what the user enters on the selection screen and does
    "! not execute is kept - with every roundtrip of the screen, as a variant
    "! of the user's own (in the store of the variants) - and comes back at
    "! the next start, with Discard Draft beside it. Execute uses it up
    METHODS set_draft
      IMPORTING
        val TYPE abap_bool DEFAULT abap_true.

    METHODS set_prefill_last
      IMPORTING
        val TYPE abap_bool DEFAULT abap_true.

    "! the short API of the messages, in the style of abap2UI5:
    "! _msg( )->e( `No flights found` ) is message( text = ... type = `E` );
    "! the methods chain
    METHODS _msg
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_cgui_msg.

    "! _msg_box( )->i( `Saved` ) - a message box of its own, whatever the
    "! type; not in the message popover, the run goes on
    METHODS _msg_box
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_cgui_msg.

    "! the short API of the popups: _popup( )->confirm( ), decide( ),
    "! get_values( ) - popup_to_confirm( ), popup_to_decide( ),
    "! popup_get_values( )
    METHODS _popup
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_cgui_dialog.

    "! MESSAGE ID id TYPE type NUMBER number WITH v1 ... v4 - the text of the
    "! message class in the logon language
    METHODS message_t100
      IMPORTING
        id     TYPE clike
        number TYPE numeric
        type   TYPE clike DEFAULT `S`
        v1     TYPE any   OPTIONAL
        v2     TYPE any   OPTIONAL
        v3     TYPE any   OPTIONAL
        v4     TYPE any   OPTIONAL
        field  TYPE clike OPTIONAL.

    "! every message of a BAPIRET2 table - what a BAPI returned
    METHODS messages_from_bapiret
      IMPORTING
        tab TYPE STANDARD TABLE.

    "! the transport request popup - the modifiable requests of the user;
    "! on a pick or "No Transport" at_user_command( ) runs with ucomm,
    "! get_transport( ) returns the answer (with then: `1` picked, `A` not)
    "! then names a PUBLIC method of the report with IMPORTING answer TYPE
    "! string - it runs instead of at_user_command( ) with the answer
    METHODS popup_transport
      IMPORTING
        ucomm TYPE clike OPTIONAL
        title TYPE clike OPTIONAL
        then  TYPE clike OPTIONAL.

    "! the answer of popup_transport( ) - confirmed, local (no transport),
    "! the request and the task of the user
    METHODS get_transport
      RETURNING
        VALUE(result) TYPE /z2ui5/cl_cgui_popup=>ty_s_transport.

    "! POPUP_TO_CONFIRM - on Yes, at_user_command( ) runs with ucomm; with
    "! then the method runs on both answers, answer `1` for Yes, `A` for No
    "! then names a PUBLIC method of the report with IMPORTING answer TYPE
    "! string - it runs instead of at_user_command( ) with the answer
    METHODS popup_to_confirm
      IMPORTING
        question TYPE clike
        ucomm    TYPE clike OPTIONAL
        title    TYPE clike DEFAULT `Confirm`
        then     TYPE clike OPTIONAL.

    "! POPUP_TO_DECIDE - on an answer at_user_command( ) runs with ucomm,
    "! popup_answer( ) returns `1`, `2`, ... for the option or `A` for cancel
    "! then names a PUBLIC method of the report with IMPORTING answer TYPE
    "! string - it runs instead of at_user_command( ) with the answer
    METHODS popup_to_decide
      IMPORTING
        question TYPE clike
        options  TYPE string_table
        ucomm    TYPE clike OPTIONAL
        title    TYPE clike OPTIONAL
        then     TYPE clike OPTIONAL.

    "! POPUP_GET_VALUES - on OK at_user_command( ) runs with ucomm and
    "! popup_values( ) returns the fields with what the user entered
    "! then names a PUBLIC method of the report with IMPORTING answer TYPE
    "! string - it runs instead of at_user_command( ) with the answer
    METHODS popup_get_values
      IMPORTING
        fields  TYPE /z2ui5/cl_cgui_popup=>ty_t_field
        ucomm   TYPE clike                         OPTIONAL
        title   TYPE clike                         OPTIONAL
        text    TYPE clike                         OPTIONAL
        listbox TYPE /z2ui5/cl_cgui_popup=>ty_t_listbox OPTIONAL
        then    TYPE clike                         OPTIONAL.

    "! the answer of the last popup_to_decide( )
    METHODS popup_answer
      RETURNING
        VALUE(result) TYPE string.

    "! the fields of the last popup_get_values( )
    METHODS popup_values
      RETURNING
        VALUE(result) TYPE /z2ui5/cl_cgui_popup=>ty_t_field.

    "! F4 help for the field of at_value_request( ): the user picks a row of
    "! tab, and its component col (the first one when empty) is written
    "! into the field. For a select-option the user picks any number of
    "! rows, which replace its lines as I EQ
    METHODS value_help_popup
      IMPORTING
        tab   TYPE STANDARD TABLE
        col   TYPE clike OPTIONAL
        title TYPE clike OPTIONAL.

    "! LEAVE TO LIST-PROCESSING's way back - show the selection screen again
    METHODS leave_to_selection_screen.

    "! the screen of at_selection_screen_output( ) while it runs - cleared
    "! after it, so no roundtrip carries it
    DATA mo_cgui_screen TYPE REF TO /z2ui5/cl_cgui_selscreen.

    "! SUBMIT report WITH ... AND RETURN - starts the report class report
    "! with values; Back returns here. Without via_selection_screen it runs
    "! straight away, as SUBMIT does without VIA SELECTION-SCREEN
    "! USING SELECTION-SCREEN dynnr - the report shows its screen dynnr
    "! (cgui_selscreen_dynnr( )) instead of its selection screen; as_window
    "! - its screen as a dialog box over this one, VIA SELECTION-SCREEN
    "! STARTING AT: Execute shows its output, Back returns here
    METHODS submit
      IMPORTING
        report                 TYPE clike
        values                 TYPE /z2ui5/cl_cgui_variant=>ty_t_value OPTIONAL
        via_selection_screen   TYPE abap_bool DEFAULT abap_false
        using_variant          TYPE clike     OPTIONAL
        using_selection_screen TYPE clike     OPTIONAL
        as_window              TYPE abap_bool DEFAULT abap_false.

    "! CALL TRANSACTION code [AND SKIP FIRST SCREEN] - the transaction of
    "! the catalog (set_catalog( )) starts its report class with its
    "! variant, else code is taken as the class; Back returns here.
    "! skip_first runs it straight away with the values - SET PARAMETER ID
    "! fills the fields with a MEMORY ID as before
    "! Inside the Fiori launchpad a transaction of the catalog with an intent
    "! (semantic_object, action) navigates there, the values as its startup
    "! parameters - the shell's history and Back keep working
    METHODS call_transaction
      IMPORTING
        code       TYPE clike
        skip_first TYPE abap_bool DEFAULT abap_false
        values     TYPE /z2ui5/cl_cgui_variant=>ty_t_value OPTIONAL.

    "! the intent semantic_object-action of the Fiori launchpad, the values
    "! as its startup parameters (each parameter, the first single value of
    "! each select-option); outside the launchpad the transaction of the
    "! catalog with this intent starts
    METHODS call_intent
      IMPORTING
        semantic_object TYPE clike
        action          TYPE clike DEFAULT `display`
        values          TYPE /z2ui5/cl_cgui_variant=>ty_t_value OPTIONAL.

    "! may the user maintain the customizing parameters - SPRO in the
    "! command field. abap_false unless redefined: redefine it with the
    "! AUTHORITY-CHECK the installation asks for its customizing
    METHODS authority_check_customizing
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! REPORT ... LINE-COUNT n - the list breaks into pages of n lines
    METHODS set_line_count
      IMPORTING
        val TYPE i.

    "! the title of the report, the class name when not set
    METHODS set_title
      IMPORTING
        val TYPE clike.

    "! load the selection variant name - in initialization( ) the report
    "! starts with it, as soon as the variants are read. A variant that does
    "! not exist is passed over without a message, so a report can start
    "! with a variant DEFAULT whenever the user saved one
    METHODS set_variant
      IMPORTING
        name TYPE clike.

    "! keep the selection variants in store instead of table Z2UI5_UTK1 (ui-kit)
    "! (ui-kit's z2ui5_cl_utk_var_store, the default) - set it in initialization( ).
    "! Without a store the variants are kept in the browser's local storage
    METHODS set_variant_store
      IMPORTING
        store TYPE REF TO /z2ui5/cl_utk_var_store OPTIONAL.

    "! keep the ALV layouts in store instead of table Z2UI5_UTK1
    "! (ui-kit's z2ui5_cl_utk_layo_store, the default) - set it in initialization( ).
    "! Without a store the layouts are kept with the selection variants
    METHODS set_layout_store
      IMPORTING
        store TYPE REF TO /z2ui5/cl_utk_layo_store OPTIONAL.

    "! the URL that starts the report with the values of the selection screen
    "! - run straight away with skip_screen
    METHODS get_link
      IMPORTING
        skip_screen   TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE string.

    " the runtime's own state - PROTECTED, not PRIVATE: the draft persists
    " the app with CALL TRANSFORMATION id, and the transpiled runtime reaches
    " PROTECTED attributes but not PRIVATE ones. The cgui prefix keeps them
    " apart from the attributes of the report that inherits
    DATA mv_cgui_screen        TYPE string.
    DATA mv_cgui_title         TYPE string.
    " the title the launchpad shell shows - set again when it changed
    DATA mv_cgui_title_shell   TYPE string.
    DATA mo_cgui_list          TYPE REF TO /z2ui5/cl_cgui_list.
    DATA mo_cgui_alv           TYPE REF TO /z2ui5/cl_cgui_alv.
    DATA mo_cgui_tree          TYPE REF TO /z2ui5/cl_cgui_tree.
    " per row of mr_cgui_alv_page the row of the table it comes from
    DATA mt_cgui_alv_index     TYPE /z2ui5/cl_cgui_alv=>ty_t_index.
    " paged: the rows of the table the grid shows, in its order - its
    " pages are cut from it (alv_page_load( ))
    DATA mt_cgui_alv_order     TYPE /z2ui5/cl_cgui_alv=>ty_t_index.

    DATA mv_cgui_alv_name      TYPE string.
    DATA mt_cgui_level         TYPE ty_t_cgui_level.
    DATA mt_cgui_field         TYPE /z2ui5/cl_cgui_selscreen=>ty_t_field.
    DATA mt_cgui_msg           TYPE ty_t_cgui_msg.
    DATA mv_cgui_prefill TYPE abap_bool.
    " set_draft( ): on, what was kept last, and a draft restored at the start
    DATA mv_cgui_draft          TYPE abap_bool.
    DATA mv_cgui_draft_last     TYPE string.
    DATA mv_cgui_draft_restored TYPE abap_bool.
    DATA mo_cgui_job     TYPE REF TO /z2ui5/if_cgui_job.
    DATA mo_cgui_catalog TYPE REF TO /z2ui5/if_cgui_catalog.
    " the customizing parameters (spa_load( ), SPRO) and the system ones
    " (set_system_parameters( )) - ID=value lines and a table
    DATA mv_cgui_spa_cust   TYPE string.
    DATA mt_cgui_spa_system TYPE /z2ui5/if_client=>ty_t_name_value.
    DATA mo_cgui_app_log TYPE REF TO /z2ui5/if_cgui_log.
    DATA mo_cgui_tree_handler TYPE REF TO /z2ui5/if_cgui_tree_events.
    DATA mv_cgui_fresh_off TYPE abap_bool.
    TYPES:
      BEGIN OF ty_s_cgui_fresh,
        name  TYPE string,
        kind  TYPE abap_typekind,
        " a copy of the value - an object or data reference as the reference
        value  TYPE REF TO data,
        obj    TYPE REF TO object,
        dref   TYPE REF TO data,
        " the copy as asXML (as_xml) - it is kept with the report in its
        " draft, and a reference to a copy of a select-option has no type
        " with a name: the draft cannot be written with one
        " (CX_REFERENCE_NOT_SERIALIZABLE)
        as_xml TYPE abap_bool,
        xml    TYPE string,
      END OF ty_s_cgui_fresh.
    TYPES ty_t_cgui_fresh TYPE STANDARD TABLE OF ty_s_cgui_fresh WITH DEFAULT KEY.
    "! the global data of the report after initialization( ) - set_fresh_start( )
    DATA mt_cgui_fresh TYPE ty_t_cgui_fresh.
    DATA ms_cgui_transport TYPE /z2ui5/cl_cgui_popup=>ty_s_transport.
    DATA mv_cgui_cmd_on  TYPE abap_bool.
    " the message boxes of _msg_box( ) - shown at the end of the roundtrip
    DATA mt_cgui_box           TYPE ty_t_cgui_msg.
    " the messages of the run, I, W, E and A - what the message popover
    " lists; kept while the user picks one of them
    DATA mt_cgui_log           TYPE ty_t_cgui_msg.
    " W, E or A came in a roundtrip that opened a popup - the popover opens
    " when the screen shows again, the log stays until then
    DATA mv_cgui_log_later     TYPE abap_bool.
    " every message of the run, S included - what cgui_run_in_background( )
    " returns
    DATA mt_cgui_run_msg       TYPE ty_t_cgui_msg.
    DATA mv_cgui_stop          TYPE abap_bool.
    " the run is on: a control created now is on the list it writes
    DATA mv_cgui_in_run        TYPE abap_bool.
    " leave_to_selection_screen( ) during the run - LEAVE PROGRAM, LEAVE TO
    " SCREEN 0: no END-OF-SELECTION, no list
    DATA mv_cgui_left          TYPE abap_bool.
    DATA mv_cgui_nav           TYPE abap_bool.
    DATA mv_cgui_value_field   TYPE string.
    " F4 on the upper limit of a select-option (HIGH) - and in a cell of
    " the ALV: its row of the table shown and its column
    DATA mv_cgui_value_part    TYPE string.
    DATA mv_cgui_pending_part  TYPE string.
    DATA mv_cgui_alv_f4_row    TYPE i.
    DATA mv_cgui_alv_f4_col    TYPE string.
    DATA mv_cgui_pending_field TYPE string.
    DATA mv_cgui_pending_kind  TYPE string.
    DATA mv_cgui_pending_col   TYPE string.
    DATA mv_cgui_pending_ucomm TYPE string.
    " at_line_selection( ) / at_link_click( ) runs - read_list( ) is the
    " list clicked
    DATA mv_cgui_on_line       TYPE abap_bool.
    " at_user_command( ) runs on the output: what it writes, the ALV or the
    " tree it shows is the next level - opened by the first of them
    " (mv_cgui_level_new), so that up to there the event works on the list
    " shown
    DATA mv_cgui_on_command    TYPE abap_bool.
    DATA mv_cgui_level_new     TYPE abap_bool.
    " the run ended on the selection screen: the classic report restarts
    " after the event (restart_pending( ))
    DATA mv_cgui_restart       TYPE abap_bool.
    " START-OF-SELECTION called a dynpro or opened a popup that answers
    " with a user command: END-OF-SELECTION and the list follow when the
    " dynpro returns or the answer comes (run_answer_output( ))
    DATA mv_cgui_run_wait      TYPE abap_bool.
    " the method a popup with then calls back with its answer
    DATA mv_cgui_then          TYPE string.
    DATA mv_cgui_on_field      TYPE string.
    DATA mv_cgui_variant       TYPE string.
    DATA mv_cgui_variant_start TYPE string.
    DATA mv_cgui_variant_url   TYPE abap_bool.
    " the store of the selection variants - z2ui5_cl_utk_var_store unless
    " set_variant_store( ) named another one or none (mv_cgui_store_none:
    " the browser's local storage)
    DATA mo_cgui_store         TYPE REF TO /z2ui5/cl_utk_var_store.
    DATA mv_cgui_store_none    TYPE abap_bool.
    " the store of the ALV layouts - z2ui5_cl_utk_layo_store unless
    " set_layout_store( ) named another one or none (mv_cgui_lay_none)
    DATA mo_cgui_lay_store     TYPE REF TO /z2ui5/cl_utk_layo_store.
    DATA mv_cgui_lay_none      TYPE abap_bool.
    DATA mt_cgui_vrm           TYPE ty_t_cgui_vrm.
    DATA mt_cgui_url           TYPE /z2ui5/cl_cgui_variant=>ty_t_value.
    DATA mt_cgui_submit        TYPE /z2ui5/cl_cgui_variant=>ty_t_value.
    DATA mv_cgui_called        TYPE abap_bool.
    " SUBMIT ... USING SELECTION-SCREEN dynnr, and the dialog box of
    " submit( as_window ) - shown or not
    DATA mv_cgui_using_dynnr   TYPE string.
    DATA mv_cgui_as_window     TYPE abap_bool.
    DATA mv_cgui_as_window_on  TYPE abap_bool.
    DATA mv_cgui_skip          TYPE abap_bool.
    DATA mv_cgui_skipped       TYPE abap_bool.
    DATA mv_cgui_auto_exec     TYPE abap_bool.
    DATA mv_cgui_denied        TYPE abap_bool.

    DATA mv_cgui_batch         TYPE abap_bool.
    DATA mv_cgui_answer        TYPE string.
    " popup_to_decide_list( ): the line of the table each option stands for -
    " lines with HIDE or INACTIVE are no option
    TYPES temp3_dc62f61289 TYPE STANDARD TABLE OF i WITH DEFAULT KEY.
DATA mt_cgui_decide_line   TYPE temp3_dc62f61289.
    DATA mt_cgui_popup_values  TYPE /z2ui5/cl_cgui_popup=>ty_t_field.
    DATA mv_cgui_dynnr         TYPE string.
    DATA mv_cgui_dynnr_title   TYPE string.
    DATA mt_cgui_dynnr_field   TYPE /z2ui5/cl_cgui_selscreen=>ty_t_field.
    " the multiple selection while F4 on one of its lines runs: the lines,
    " the select-option, the line and part F4 is for (no line - several
    " new values) and whether value_help_popup( ) answers the popup
    DATA mt_cgui_range_row     TYPE /z2ui5/cl_utk_pop_range=>ty_t_row.
    DATA mv_cgui_range_field   TYPE string.
    DATA mv_cgui_range_key     TYPE string.
    DATA mv_cgui_range_part    TYPE string.
    DATA mv_cgui_range_f4      TYPE abap_bool.
    " the ALV layout in use and whether the default one was looked for
    DATA mv_cgui_layout        TYPE string.
    DATA mv_cgui_layout_done   TYPE abap_bool.
    " WINDOW STARTING AT - the current list in a dialog box
    DATA mv_cgui_window        TYPE abap_bool.
    DATA mv_cgui_window_title  TYPE string.
    DATA mv_cgui_window_cols   TYPE i.
    DATA mv_cgui_window_lines  TYPE i.
    DATA mv_cgui_window_shown  TYPE abap_bool.
    " the column the filter dialog is open for
    DATA mv_cgui_filter_col    TYPE string.
    " GET CURSOR and SY-LISEL of the last line selection
    DATA ms_cgui_cursor        TYPE ty_s_cgui_cursor.
    DATA mv_cgui_lisel         TYPE string.
    " SET CURSOR FIELD on the selection screen
    DATA mv_cgui_cursor_field  TYPE string.
    " the standard functions switched off - selection screen and output
    DATA mt_cgui_excl_sel      TYPE string_table.
    DATA mt_cgui_excl_out      TYPE string_table.
    DATA mt_cgui_pf_keys       TYPE ty_t_shortcut.
    DATA mv_cgui_line_count    TYPE i.
    DATA mt_cgui_pf            TYPE /z2ui5/cl_cgui_alv=>ty_t_function.
    DATA mt_cgui_fkey          TYPE /z2ui5/cl_cgui_selscreen=>ty_t_function_key.
    " the variant attributes of the fields shown: not ready for input, hidden
    DATA mt_cgui_var_protect   TYPE string_table.
    DATA mt_cgui_var_hide      TYPE string_table.
    " the files the user uploaded (z2ui5_cl_cgui_frontend=>gui_upload( )
    " reads them), the names file_open_dialog( ) answers on its second run
    " and what runs again after the upload: the F4 of mv_cgui_pending_field
    " or Execute
    DATA mt_cgui_file          TYPE /z2ui5/cl_utk_pop_file_ul=>ty_t_file.
    " the dynpro shown (CALL SCREEN), the screens it returns to, the next
    " screen of the PAI and whether the PAI left it
    DATA mv_cgui_dynpro        TYPE string.
    " the subscreens the PBO called into the areas of the dynpro
    DATA mt_cgui_subscreen     TYPE ty_t_cgui_subscreen.
    " the table control whose lines mt_cgui_tc_row holds
    DATA mv_cgui_tc            TYPE string.
    " HTMLFrame of the frontend: initial not yet asked, X there, - not there
    DATA mv_cgui_html_frame    TYPE c LENGTH 1.
    DATA mt_cgui_dynpro_stack  TYPE ty_t_cgui_call.
    " call_screen( owner = ) of another class: the dynpro the caller called -
    " when it is left, the owner returns to the caller
    DATA mv_cgui_owner_dynnr   TYPE string.
    DATA mv_cgui_dynpro_next   TYPE string.
    DATA mv_cgui_dynpro_left   TYPE abap_bool.
    DATA mt_cgui_file_pick     TYPE string_table.
    DATA mv_cgui_file_rerun    TYPE string.

    " internals the classic layer (z2ui5_cl_cgui_classic) builds on
    "! the next level, when an event on the output opens one now
    "! (mv_cgui_level_new)
    METHODS cgui_level_open.

    METHODS cgui_level_push.

    "! the layout of the selection screen the report shows: its own, or the
    "! screen of SUBMIT ... USING SELECTION-SCREEN
    METHODS cgui_selscreen_layout
      IMPORTING
        screen TYPE REF TO /z2ui5/cl_cgui_selscreen.

    "! the event a popup leaves with - ucomm, or with then the one of the
    "! callback (kept in mv_cgui_then)
    METHODS cgui_popup_event
      IMPORTING
        ucomm         TYPE clike
        then          TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    METHODS cgui_memory_ctx
      RETURNING
        VALUE(result) TYPE /z2ui5/cl_cgui_memory=>ty_s_ctx.

    METHODS cgui_variant_key
      RETURNING
        VALUE(result) TYPE string.

    "! the report class name of submit( ) and call_transaction( ) as an
    "! object - a dynamic name resolves in this class pool, so a report that
    "! is a local class is created by the class pool that holds it
    METHODS cgui_report_new
      IMPORTING
        name          TYPE string
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_cgui_report
      RAISING
        cx_sy_create_object_error
        cx_sy_move_cast_error.

    "! a screen number as four digits - 100 is 0100
    METHODS cgui_dynnr_norm
      IMPORTING
        dynnr         TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    CONSTANTS:
      BEGIN OF cs_cgui_screen,
        selection TYPE string VALUE `SELECTION`,
        output    TYPE string VALUE `OUTPUT`,
        dynpro    TYPE string VALUE `DYNPRO`,
      END OF cs_cgui_screen.

    CONSTANTS:
      BEGIN OF cs_cgui_pending,
        range          TYPE string VALUE `RANGE`,
        f4             TYPE string VALUE `F4`,
        variant_get    TYPE string VALUE `VARIANT_GET`,
        variant_save   TYPE string VALUE `VARIANT_SAVE`,
        variant_delete TYPE string VALUE `VARIANT_DELETE`,
        decide         TYPE string VALUE `DECIDE`,
        values         TYPE string VALUE `VALUES`,
        layout         TYPE string VALUE `LAYOUT`,
        filter_col     TYPE string VALUE `FILTER_COL`,
        filter         TYPE string VALUE `FILTER`,
        alv_f4         TYPE string VALUE `ALV_F4`,
        file           TYPE string VALUE `FILE`,
        palette        TYPE string VALUE `PALETTE`,
        su3            TYPE string VALUE `SU3`,
        spro           TYPE string VALUE `SPRO`,
        transport      TYPE string VALUE `TRANSPORT`,
        screen         TYPE string VALUE `SCREEN`,
      END OF cs_cgui_pending.

    "! the table of alv( ) and the one the grid shows - the copy with the
    "! box field when the grid has a selection column the table lacks
    METHODS cgui_alv_source
      RETURNING
        VALUE(result) TYPE REF TO data.

    "! the state of the memory of the report (z2ui5_cl_cgui_memory) for one
    "! call: references to the attributes it reads and writes, built now
    "! and kept by nobody
    METHODS cgui_command_ctx
      RETURNING
        VALUE(result) TYPE /z2ui5/cl_cgui_command=>ty_s_ctx.

    "! the ALV the layouts belong to - the attribute alv( ) shows
    METHODS cgui_layout_handle
      RETURNING
        VALUE(result) TYPE string.

    METHODS cgui_level_pop.

    METHODS cgui_messages_display.

    METHODS cgui_on_f4_result
      IMPORTING
        field TYPE string
        col   TYPE string.

    METHODS cgui_print_lines
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS cgui_value_help_ddic
      IMPORTING
        field TYPE string.

    METHODS cgui_variant_save
      IMPORTING
        popup TYPE REF TO /z2ui5/cl_utk_pop_values.

    METHODS cgui_view_display.

  PRIVATE SECTION.
    "! the controls of a container (or the control) id into node
    METHODS gui_render
      IMPORTING
        id   TYPE i
        node TYPE REF TO /z2ui5/cl_ui5_view_builder.

    "! an event of the browser for the control id
    METHODS gui_event
      IMPORTING
        id    TYPE i
        event TYPE string
        value TYPE string
        post  TYPE string OPTIONAL.

    "! the grid id shows in place of the one that shows
    METHODS grid_show
      IMPORTING
        id TYPE i.

    "! whether the control id and its containers are still there
    METHODS gui_alive
      IMPORTING
        id            TYPE i
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! a copy of the data val refers to
    CLASS-METHODS grid_copy
      IMPORTING
        val           TYPE REF TO data
      RETURNING
        VALUE(result) TYPE REF TO data.

    "! the ALV into node - on the page of the output, or in the container of
    "! the grid that shows it
    METHODS alv_render
      IMPORTING
        node TYPE REF TO /z2ui5/cl_ui5_view_builder.

    "! the docking containers of the screen dynnr
    METHODS gui_docked
      IMPORTING
        dynnr TYPE string
        node  TYPE REF TO /z2ui5/cl_ui5_view_builder.

    "! what the view of the controls reads of the report, by reference
    METHODS gui_ctx
      RETURNING
        VALUE(result) TYPE /z2ui5/cl_cgui_view=>ty_s_ctx.


    TYPES:
      " character types - the popup heads its columns with their names
      BEGIN OF ty_s_variant_row,
        variant TYPE c LENGTH 40,
        values  TYPE c LENGTH 255,
      END OF ty_s_variant_row.
    TYPES ty_t_variant_row TYPE STANDARD TABLE OF ty_s_variant_row WITH DEFAULT KEY.

    METHODS on_init.

    "! the memory of the report at the start: the store of the variants,
    "! the parameter IDs, the variant of the URL or of initialization( ),
    "! the draft
    METHODS on_init_memory.

    METHODS on_event.

    "! before an event: the input and the selection of the grid, the ticks
    "! of the tree and the inputs of the list back into their tables
    METHODS on_event_sync.

    "! an event of the tree - handled when it was one
    METHODS on_event_tree
      IMPORTING
        event         TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! the events of the selection screen and the popup screen: Execute,
    "! Back, the storage, a select-option, F4, F1, the background job
    METHODS on_event_selection
      IMPORTING
        event         TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! the events that open a popup or come back from one: the messages,
    "! the variants
    METHODS on_event_popup
      IMPORTING
        event         TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! the events of the output: Print, the command field, the palette, a
    "! line of the list, a row or cell of the ALV
    METHODS on_event_output
      IMPORTING
        event         TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! the events of the SAP GUI controls and of a dynpro
    METHODS on_event_gui
      IMPORTING
        event         TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    METHODS on_navigated.

    "! back from a popup of the variants: the one picked is loaded, saved
    "! or deleted after a confirmation
    METHODS on_navigated_variant
      IMPORTING
        kind TYPE string.

    "! back from a popup to decide or a popup of values: its answer and
    "! its fields
    METHODS popup_answer_take.

    METHODS on_back.

    METHODS on_line_selection
      IMPORTING
        row    TYPE i
        hide   TYPE string
        column TYPE string OPTIONAL
        link   TYPE abap_bool DEFAULT abap_false.

    "! the fields of z2ui5_cl_cgui_list=>hide_field( ) back into the PUBLIC
    "! attributes they were hidden from - before at_line_selection( )
    METHODS hide_fields_restore
      IMPORTING
        hide TYPE string.

    "! after an event that may have started a level: a level that shows
    "! nothing is dropped, the list shows again; CALL SCREEN keeps it for
    "! the return; the selection screen has no levels
    METHODS level_settle.

    "! the current level shows nothing - no list content, ALV, tree or
    "! control of its own
    METHODS level_empty
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! the controls on the list created at the level shown and after it
    "! (from: the controls there were) are gone
    METHODS level_free
      IMPORTING
        from TYPE i.

    "! the controls freed are gone for good: their objects, texts, HTML,
    "! buttons, handlers and grids no longer travel with the draft and the
    "! response - the line of mt_cgui_gui stays, its index is the id
    METHODS gui_release.

    "! the run ended on the selection screen (mv_cgui_restart): the classic
    "! report restarts - its data as after INITIALIZATION, no output
    METHODS restart_pending.

    "! the output of the last run is gone
    METHODS output_clear.

    "! the name of the user's draft - a variant of the report
    METHODS intent_navigate
      IMPORTING
        semantic_object TYPE clike
        action          TYPE clike
        values          TYPE /z2ui5/cl_cgui_variant=>ty_t_value.

    "! the values of the selection screen kept as the draft, when they
    "! changed since it was kept last
    METHODS draft_keep.

    "! the draft restored at the start - before the start variant
    METHODS draft_restore.

    "! the draft gone - used up by Execute, or discarded
    METHODS draft_drop.

    "! Discard Draft: the draft gone, the fields as initialization( ) sets them
    METHODS draft_discard.

    "! the selection screen prepared for rendering - its values, listboxes,
    "! AT SELECTION-SCREEN OUTPUT, the history
    METHODS selection_screen_prepare
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_cgui_selscreen.

    "! submit( as_window ): the selection screen as a dialog box over the
    "! report that called this one
    METHODS view_display_submit_window.

    METHODS screen_fields
      RETURNING
        VALUE(result) TYPE /z2ui5/cl_cgui_selscreen=>ty_t_field.

    "! abap_true when selection_screen( ) declares nothing - no field, no
    "! comment, no button: a classic report without a selection screen goes
    "! on with START-OF-SELECTION right after INITIALIZATION
    METHODS screen_empty
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! abap_true when field is a field of the selection screen or of the
    "! popup screen - the attribute name an event argument carries
    "! a field of the screen the user sees and may change - of kind
    "! (z2ui5_cl_cgui_selscreen=>cs_field_kind) when given
    METHODS screen_field_check
      IMPORTING
        field         TYPE string
        kind          TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! upper case and ALPHA of the parameters among fields, as SAP GUI
    "! converts the input
    METHODS input_convert
      IMPORTING
        fields TYPE /z2ui5/cl_cgui_selscreen=>ty_t_field.

    "! the inputs of the roundtrip: the select-option buffer into the ranges,
    "! character fields to upper case
    METHODS input_sync.

    METHODS so_buffer_prepare
      IMPORTING
        screen TYPE REF TO /z2ui5/cl_cgui_selscreen.

    METHODS tab_binding_prepare
      IMPORTING
        screen TYPE REF TO /z2ui5/cl_cgui_selscreen.

    METHODS memory_id_store.

    METHODS on_storage_loaded.

    "! SU3 in the command field: the user's parameters in a popup to change
    METHODS su3_open.
    METHODS su3_result.

    "! SPRO in the command field: the customizing parameters in a popup to
    "! change - with authority_check_customizing( ) and a server store only
    METHODS spro_open.
    METHODS spro_result.

    METHODS auto_execute.

    METHODS variant_popup
      IMPORTING
        kind TYPE string.

    "! Save as Variant: the name, the sharing, the protected and hidden
    "! fields, the dynamic dates - current is the variant of that name
    METHODS variant_popup_save
      IMPORTING
        current TYPE /z2ui5/cl_cgui_variant=>ty_s_variant.

    "! a dynamic date for every date of the screen - the fields of the
    "! popup and the values of their listboxes
    METHODS variant_popup_dynamic
      IMPORTING
        current TYPE /z2ui5/cl_cgui_variant=>ty_s_variant
      CHANGING
        fields  TYPE /z2ui5/cl_cgui_popup=>ty_t_field
        listbox TYPE /z2ui5/cl_cgui_popup=>ty_t_listbox.

    METHODS variant_selected
      RETURNING
        VALUE(result) TYPE string.

    METHODS variant_delete
      IMPORTING
        name TYPE string.

    METHODS variant_from_url
      RETURNING
        VALUE(result) TYPE string.

    METHODS on_execute.

    "! the run - or, with end, its end after a dynpro or a popup of
    "! START-OF-SELECTION
    METHODS run
      IMPORTING
        end           TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE abap_bool.

    METHODS run_steps
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! the run after START-OF-SELECTION: END-OF-SELECTION, the page footer
    "! and whether there is a list
    METHODS run_end
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! the run waits: for a dynpro it called, a dynpro of another class, a
    "! popup that answers with a user command
    METHODS run_waits
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! what follows a run: the output, or the restart on the selection
    "! screen
    METHODS run_done
      IMPORTING
        ok TYPE abap_bool.

    METHODS check_screen
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! every required field of fields filled - one message at each empty
    "! one; without fields the ones of the selection screen
    METHODS check_obligatory
      IMPORTING
        fields        TYPE /z2ui5/cl_cgui_selscreen=>ty_t_field OPTIONAL
      RETURNING
        VALUE(result) TYPE abap_bool.

    METHODS on_range_popup
      IMPORTING
        field TYPE string.

    METHODS on_range_result
      IMPORTING
        field TYPE string.

    "! the multiple selection of mv_cgui_range_field with rows
    METHODS range_popup_open
      IMPORTING
        rows  TYPE /z2ui5/cl_utk_pop_range=>ty_t_row
        error TYPE string OPTIONAL.

    METHODS range_setting
      IMPORTING
        field         TYPE string
      RETURNING
        VALUE(result) TYPE /z2ui5/cl_utk_pop_range=>ty_s_setting.

    "! F4 asked for in the multiple selection - at_value_request( ) of the
    "! select-option, answered into mt_cgui_range_row
    METHODS range_value_request.

    "! the values picked in the value help into mt_cgui_range_row
    METHODS range_f4_values
      IMPORTING
        popup TYPE REF TO /z2ui5/cl_utk_pop_select
        col   TYPE string.

    "! the value picked in the value help: column col of its row, else the
    "! first column - unbound when there is none
    METHODS f4_row_value
      IMPORTING
        row           TYPE REF TO data
        col           TYPE string
      RETURNING
        VALUE(result) TYPE REF TO data.

    "! a parameter: the value picked into the field
    METHODS f4_result_value
      IMPORTING
        field TYPE REF TO data
        row   TYPE REF TO data
        col   TYPE string.

    "! the upper limit of a select-option: the first line becomes an
    "! interval up to the value picked
    METHODS f4_result_high
      IMPORTING
        range TYPE REF TO data
        row   TYPE REF TO data
        col   TYPE string.

    "! a select-option: every row picked becomes a line I EQ
    METHODS f4_result_rows
      IMPORTING
        range TYPE REF TO data
        rows  TYPE REF TO data
        col   TYPE string.

    "! the value help of a CDS entity named at the field - shown when it
    "! has rows
    METHODS value_help_entity
      IMPORTING
        field         TYPE string
        pattern       TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! MATCHCODE OBJECT - the search help named at the field
    METHODS value_help_matchcode
      IMPORTING
        field         TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! what the type of the field knows: its fixed values, the search help
    "! of its data element, its value table with the texts
    METHODS value_help_descr
      IMPORTING
        field         TYPE string
        descr         TYPE REF TO cl_abap_typedescr
        pattern       TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! tab with a column ZZSELKZ, set for every row whose col is a line
    "! I EQ of range - the selection the popup starts with
    METHODS value_help_preselect
      IMPORTING
        tab           TYPE STANDARD TABLE
        col           TYPE string
        range         TYPE STANDARD TABLE
      RETURNING
        VALUE(result) TYPE REF TO data.

    METHODS value_help_title
      IMPORTING
        field         TYPE string
      RETURNING
        VALUE(result) TYPE string.

    METHODS attri_assign
      IMPORTING
        name          TYPE string
      RETURNING
        VALUE(result) TYPE REF TO data.

    METHODS alv_shown
      RETURNING
        VALUE(result) TYPE REF TO data.

    METHODS alv_box_refresh
      IMPORTING
        source TYPE REF TO data.

    "! the layouts of the ALV saved for the report
    METHODS layouts
      RETURNING
        VALUE(result) TYPE /z2ui5/cl_cgui_layout=>ty_t_saved.

    "! the store of the ALV layouts - unbound when they are kept with the
    "! selection variants
    METHODS layout_store
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_utk_layo_store.

    "! save or delete a layout in the layout store - abap_false and an
    "! error message when the store refused
    METHODS layout_store_change
      IMPORTING
        layout        TYPE /z2ui5/cl_cgui_layout=>ty_s_saved
        delete        TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE abap_bool.

    METHODS layout_popup.

    METHODS layout_result.

    "! the default layout - once for a grid, before it is shown first
    METHODS layout_default_apply
      IMPORTING
        tab TYPE STANDARD TABLE.

    "! save variant in the store of the report - selection variants and
    "! layouts alike
    METHODS variant_put
      IMPORTING
        variant       TYPE /z2ui5/cl_cgui_variant=>ty_s_variant
      RETURNING
        VALUE(result) TYPE abap_bool.

    METHODS variant_remove
      IMPORTING
        name          TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! the input of an editable grid shown as copy into the report's table
    METHODS alv_edit_sync.

    "! the rows the grid shows - filtered or paged - back into the table
    "! they are cut from
    METHODS alv_page_sync.

    "! single selection: one row stays selected
    METHODS alv_single_sync.

    "! what F4 fills: the cell of the ALV asked for, or the field
    METHODS value_help_target
      IMPORTING
        field         TYPE string
      RETURNING
        VALUE(result) TYPE REF TO data.

    "! a click on a node of the tree - a secondary list as for a line
    METHODS on_tree_node
      IMPORTING
        key TYPE i.

    "! back from the value help of an ALV cell
    METHODS alv_f4_result
      IMPORTING
        col TYPE string.

    "! a function on the dynpro: its PAI, then the next screen
    METHODS on_dynpro_command
      IMPORTING
        ucomm TYPE string.

    "! back from the dynpro to the screen of CALL SCREEN
    METHODS dynpro_return
      IMPORTING
        dynnr TYPE string.

    "! the dynpro shown - cgui_dynpro_screen( ) and its PBO, before the page is
    "! built: SET TITLEBAR and SET PF-STATUS of the PBO are its title and
    "! its toolbar
    METHODS view_display_dynpro
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_cgui_selscreen.

    "! the files the user picked in the upload dialog of upload_popup( ) -
    "! stored, and the F4 or Execute that opened it run again
    METHODS file_result
      IMPORTING
        field TYPE string.

    "! GET CURSOR and SY-LISEL of a click into the list
    METHODS cursor_from_list
      IMPORTING
        line TYPE i
        id   TYPE i.

    "! the first output parameter of search help name
    METHODS matchcode_field
      IMPORTING
        name          TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! the page shown of mt_cgui_alv_order into the copy the paged grid
    "! shows
    METHODS alv_page_load.

    "! the rows of tab the order of the paged grid holds (mt_cgui_alv_order)
    "! - tab itself when no filter leaves one out; a copy of this
    "! roundtrip, not kept in the draft
    METHODS alv_order_rows
      IMPORTING
        tab           TYPE REF TO data
      RETURNING
        VALUE(result) TYPE REF TO data.

    "! the row of the table behind row of the grid
    METHODS alv_row
      IMPORTING
        row           TYPE i
      RETURNING
        VALUE(result) TYPE i.

    "! the table of the report as the grid shows it - only the rows that
    "! pass the filter; export and printout take it
    METHODS alv_visible_source
      RETURNING
        VALUE(result) TYPE REF TO data.

    "! the filter button: the columns to pick one from
    METHODS alv_filter_popup.

    "! back from the columns - the multiple selection of the column picked
    METHODS alv_filter_column_result.

    "! the multiple selection for the filter of column mv_cgui_filter_col
    METHODS alv_filter_open
      IMPORTING
        rows  TYPE /z2ui5/cl_utk_pop_range=>ty_t_row
        error TYPE string OPTIONAL.

    "! back from the multiple selection - the filter is set
    METHODS alv_filter_result.

    "! the list below the dialog box of WINDOW, as text
    METHODS view_display_window_base
      IMPORTING
        page TYPE REF TO /z2ui5/cl_ui5_view_builder.

    "! the dialog box of WINDOW with the current list
    METHODS view_display_window.

    "! the printout of the output - a PDF to the browser
    METHODS on_print.

    "! Execute in Background: the checks of Execute, then the job
    METHODS on_background.

    "! the global data of the report after initialization( ) - a copy of
    "! each public attribute the report declares, not the runtime's
    METHODS fresh_keep.

    "! Back from the output: the copies back, initialization( ) again, the
    "! fields of the selection screen with the input they had
    METHODS fresh_restart.

    "! a function of the screen, as a button or an OK code would run it
    METHODS user_command
      IMPORTING
        ucomm TYPE string.

    "! the rest of a run on the selection screen wrote something: the
    "! output shows - unless it opened the next popup
    METHODS run_answer_output.

    "! start a report: code - a transaction of the catalog or a report
    "! class; new_window - in a new browser tab
    METHODS okcode_start
      IMPORTING
        code       TYPE string
        new_window TYPE abap_bool.

    "! the command palette - the transactions and the functions of the
    "! screen in a popup to search
    METHODS palette_open.
    METHODS palette_result.

    "! VALUE CHECK - with OBLIGATORY the checks of the screen itself, before
    "! any event of the report
    METHODS check_values
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! AT SELECTION-SCREEN ON field, field by field in the order of the
    "! screen; ON BLOCK after the last field of the block (an inner block
    "! before the outer one), ON RADIOBUTTON GROUP after the last button
    "! of the group - the order of the PAI of the classic selection screen
    METHODS check_events
      RETURNING
        VALUE(result) TYPE abap_bool.

    METHODS on_alv_event
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! F4 of a cell of the grid - the value help of the report for it
    METHODS alv_event_f4.

    "! the details of the selected row of the grid in a popup
    METHODS alv_event_details
      IMPORTING
        full TYPE REF TO data.

    "! an event of the grid the ALV handles itself - the export takes the
    "! table of the report, the selection the table the grid shows
    METHODS alv_event_forward
      IMPORTING
        event TYPE string.

    TYPES:
      "! the main button of the footer - Execute, Back or Continue
      BEGIN OF ty_s_cgui_button,
        text  TYPE string,
        icon  TYPE string,
        ucomm TYPE string,
      END OF ty_s_cgui_button.

    "! the command field and the storage controls of the page
    METHODS view_display_header
      IMPORTING
        page TYPE REF TO /z2ui5/cl_ui5_view_builder.

    "! the screen shown into the page - the dynpro, the output or the
    "! selection screen - and the main button that goes with it
    METHODS view_display_body
      IMPORTING
        page          TYPE REF TO /z2ui5/cl_ui5_view_builder
        dynpro        TYPE REF TO /z2ui5/cl_cgui_selscreen
        window        TYPE abap_bool
      RETURNING
        VALUE(result) TYPE ty_s_cgui_button.

    "! the buttons of the footer: the standard functions of the selection
    "! screen, then the function keys and the main button
    METHODS view_display_toolbar
      IMPORTING
        toolbar TYPE REF TO /z2ui5/cl_ui5_view_builder
        button  TYPE ty_s_cgui_button.

    "! SELECTION-SCREEN FUNCTION KEY, SET PF-STATUS on the output, Print,
    "! and the main button
    METHODS view_display_toolbar_keys
      IMPORTING
        toolbar TYPE REF TO /z2ui5/cl_ui5_view_builder
        button  TYPE ty_s_cgui_button.

    "! after the view: the title of the launchpad shell, SET CURSOR, the
    "! dialog box of WINDOW and the popup screen
    METHODS view_display_after
      IMPORTING
        window TYPE abap_bool.

    METHODS view_display_output
      IMPORTING
        page TYPE REF TO /z2ui5/cl_ui5_view_builder.

    METHODS view_display_dynnr.

    METHODS on_screen_ok.

    METHODS shortcuts_register.

    METHODS messages_render
      IMPORTING
        page    TYPE REF TO /z2ui5/cl_ui5_view_builder
        toolbar TYPE REF TO /z2ui5/cl_ui5_view_builder.

    METHODS message_focus
      IMPORTING
        arg TYPE string.

    METHODS message_field_text
      IMPORTING
        field         TYPE string
      RETURNING
        VALUE(result) TYPE string.

    METHODS value_state_set
      IMPORTING
        screen TYPE REF TO /z2ui5/cl_cgui_selscreen.

    "! the start variant (set_variant( ), the URL, a transaction) onto the
    "! screen - once; one of the URL that does not exist is a warning
    METHODS variant_start_apply.

    "! a lazy node opened the first time: at_tree_expand_no_children( ),
    "! and EXPAND_EMPTY_FOLDER of the stand-in of cl_salv_tree
    METHODS tree_expand
      IMPORTING
        key TYPE i.

ENDCLASS.


CLASS /z2ui5/cl_cgui_report IMPLEMENTATION.

  METHOD /z2ui5/if_app~main.
    DATA temp1 LIKE sy-subrc.
    DATA temp2 LIKE sy-subrc.

    me->client = client.
    " cl_gui_frontend_services of the report - its files are the report's
    /z2ui5/cl_cgui_frontend=>set_files( me ).
    /z2ui5/cl_cgui_gui=>set_report( me ).
    cgui_statics_restore( ).
    cgui_roundtrip_start( ).
    CLEAR: mt_cgui_msg, mt_cgui_box.
    mv_cgui_nav = abap_false.
    " the messages of the run stay while the popover opens and the user
    " picks one of them
    IF client->get_event( ) <> cs_ucomm-message_focus AND client->get_event( ) <> cs_ucomm-messages_open
        AND mv_cgui_log_later = abap_false.
      CLEAR mt_cgui_log.
    ENDIF.

    IF client->check_on_init( ) IS NOT INITIAL.
      on_init( ).
    ELSEIF client->check_on_navigated( ) IS NOT INITIAL.
      " back from a popup or a called report - a popup that confirms returns
      " with its ucomm as event, handled like any other user command
      on_navigated( ).
      IF client->get_event( ) IS NOT INITIAL.
        on_event( ).
      ENDIF.
      restart_pending( ).
      IF mv_cgui_nav = abap_false.
        cgui_view_display( ).
      ENDIF.
    ELSEIF client->check_on_event( ) IS NOT INITIAL.
      input_sync( ).
      on_event( ).
      restart_pending( ).
      IF mv_cgui_nav = abap_false.
        cgui_view_display( ).
      ENDIF.
    ENDIF.

    " set_draft( ): what is on the selection screen now is the draft
    IF mv_cgui_draft = abap_true AND mv_cgui_screen = cs_cgui_screen-selection
        AND client->check_on_event( ) IS NOT INITIAL AND mt_cgui_field IS NOT INITIAL.
      draft_keep( ).
    ENDIF.

    gui_release( ).
    cgui_messages_display( ).
    cgui_statics_keep( ).

    " the end of the dialog step: a classic report's database changes are
    " committed here implicitly, and abap2UI5 rolls back what an app that is
    " not stateful leaves open after main( ) - so the report commits, unless
    " a termination message (A, X) rolled the step back as it does in SAP GUI.
    " An exception never gets here: abap2UI5 rolls the LUW back
    READ TABLE mt_cgui_msg WITH KEY type = `A` TRANSPORTING NO FIELDS.
    temp1 = sy-subrc.
    IF NOT temp1 = 0.
      READ TABLE mt_cgui_msg WITH KEY type = `X` TRANSPORTING NO FIELDS.
      temp2 = sy-subrc.
    ENDIF.
    IF NOT temp1 = 0 AND NOT temp2 = 0.
      COMMIT WORK.
    ENDIF.

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_gui~list.

    result = list( ).

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_gui~cursor.

    MOVE-CORRESPONDING cgui_get_cursor( ) TO result.

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_gui~tree.

    result = tree( ).

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_gui~tree_handler.

    mo_cgui_tree_handler = handler.

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_gui~control_add.

    DATA ls_control LIKE control.
      FIELD-SYMBOLS <old> LIKE LINE OF mt_cgui_gui.
    ls_control = control.
    ls_control-id = lines( mt_cgui_gui ) + 1.
    " a docking container sits on the screen it is created for, and so
    " does a control on the screen itself (cl_gui_container=>default_screen)
    IF ls_control-parent IS INITIAL AND ls_control-name IS INITIAL AND ls_control-dynnr IS INITIAL.
      ls_control-dynnr = /z2ui5/cl_cgui_view=>screen( gui_ctx( ) ).
    ELSEIF ls_control-dynnr IS NOT INITIAL AND ls_control-dynnr CO `0123456789`.
      ls_control-dynnr = cgui_dynnr_norm( ls_control-dynnr ).
    ENDIF.
    " a custom control area holds one container - a new one (the PBO of a
    " run that starts afresh) replaces the one before
    IF ls_control-kind = /z2ui5/if_cgui_gui=>cs_kind-container AND ls_control-parent IS INITIAL
        AND ls_control-name IS NOT INITIAL.
      LOOP AT mt_cgui_gui ASSIGNING <old>
           WHERE kind = /z2ui5/if_cgui_gui=>cs_kind-container AND parent = 0 AND name = ls_control-name.
        <old>-freed = abap_true.
      ENDLOOP.
    ENDIF.
    INSERT ls_control INTO TABLE mt_cgui_gui.
    INSERT object INTO TABLE mt_cgui_gui_obj.
    result = ls_control-id.

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_gui~control_get.

    READ TABLE mt_cgui_gui INTO result INDEX id.

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_gui~control_set.

    MODIFY mt_cgui_gui FROM control INDEX control-id.

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_gui~handlers_get.

    DATA ls_handler LIKE LINE OF mt_cgui_handler.
      DATA temp2 TYPE /z2ui5/if_cgui_gui=>ty_s_handler.
      DATA ls_result LIKE temp2.
    LOOP AT mt_cgui_handler INTO ls_handler.
      CLEAR temp2.
      temp2-id = ls_handler-id.
      temp2-event = ls_handler-event.
      temp2-class = ls_handler-class.
      temp2-method = ls_handler-method.
      ls_result = temp2.
      IF ls_handler-object IS NOT INITIAL.
        READ TABLE mt_cgui_handler_obj INTO ls_result-handler INDEX ls_handler-object.
      ENDIF.
      INSERT ls_result INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_gui~handlers_set.
    DATA ls_handler LIKE LINE OF handlers.
      DATA temp3 TYPE ty_s_cgui_handler.
      DATA ls_line LIKE temp3.

    CLEAR mt_cgui_handler.
    CLEAR mt_cgui_handler_obj.
    LOOP AT handlers INTO ls_handler.
      CLEAR temp3.
      temp3-id = ls_handler-id.
      temp3-event = ls_handler-event.
      temp3-class = ls_handler-class.
      temp3-method = ls_handler-method.
      ls_line = temp3.
      IF ls_handler-handler IS BOUND.
        READ TABLE mt_cgui_handler_obj TRANSPORTING NO FIELDS WITH KEY table_line = ls_handler-handler.
        IF sy-subrc = 0.
          ls_line-object = sy-tabix.
        ELSE.
          INSERT ls_handler-handler INTO TABLE mt_cgui_handler_obj.
          ls_line-object = lines( mt_cgui_handler_obj ).
        ENDIF.
      ENDIF.
      INSERT ls_line INTO TABLE mt_cgui_handler.
    ENDLOOP.

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_gui~grid_display.

    FIELD-SYMBOLS <tab>  TYPE STANDARD TABLE.
    FIELD-SYMBOLS <copy> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <part> TYPE any.
    FIELD-SYMBOLS <grid> TYPE /z2ui5/if_cgui_gui=>ty_s_grid.
      DATA temp4 TYPE /z2ui5/if_cgui_gui=>ty_s_grid.
    DATA lo_alv TYPE REF TO /z2ui5/cl_cgui_alv.
      DATA lt_function TYPE /z2ui5/if_cgui_gui=>ty_t_button.
      DATA ls_function LIKE LINE OF lt_function.
        DATA temp5 LIKE sy-subrc.
        DATA temp6 TYPE /z2ui5/if_cgui_gui=>ty_s_button-icon.

    " a grid that does not show: it keeps what it is displayed with itself,
    " its container offers to show it - so does the first display of a
    " grid while another one shows
    IF mv_cgui_grid <> id AND mv_cgui_grid IS NOT INITIAL AND gui_alive( mv_cgui_grid ) = abap_true
        AND ( tab IS NOT BOUND OR first = abap_true ).
      RETURN.
    ENDIF.

    READ TABLE mt_cgui_grid ASSIGNING <grid> WITH KEY id = id.
    IF sy-subrc <> 0.
      CLEAR temp4.
      temp4-id = id.
      INSERT temp4 INTO TABLE mt_cgui_grid ASSIGNING <grid>.
    ENDIF.
    " another grid shows now - the field catalog and the layout are its
    IF mv_cgui_grid <> id.
      CLEAR: mr_cgui_grid_fieldcat, mr_cgui_grid_layout.
    ENDIF.
    " a copy of the field catalog and the layout - for get_frontend_*( )
    IF fieldcat IS BOUND.
      mr_cgui_grid_fieldcat = grid_copy( fieldcat ).
    ENDIF.
    IF layout IS BOUND.
      mr_cgui_grid_layout = grid_copy( layout ).
    ENDIF.

    IF mv_cgui_grid = id AND mo_cgui_alv IS BOUND.
      " the grid shows: its table anew, the ALV keeps what it has
      lo_alv = mo_cgui_alv.
      IF tab IS BOUND.
        ASSIGN tab->* TO <tab>.
        CREATE DATA mr_cgui_alv LIKE <tab>.
        ASSIGN mr_cgui_alv->* TO <copy>.
        <copy> = <tab>.
        CLEAR: mr_cgui_alv_box, mr_cgui_alv_page, mt_cgui_alv_index, mt_cgui_alv_order.
      ENDIF.
    ELSEIF tab IS BOUND.
      ASSIGN tab->* TO <tab>.
      lo_alv = alv( <tab> )->set_line_selection( ).
      " a new ALV - the functions of the toolbar are added to it anew
      CLEAR <grid>-functions.
    ELSE.
      RETURN.
    ENDIF.
    IF fieldcat IS BOUND.
      ASSIGN fieldcat->* TO <part>.
      lo_alv->set_fieldcat( <part> ).
    ENDIF.
    IF layout IS BOUND.
      ASSIGN layout->* TO <part>.
      lo_alv->set_layout_classic( <part> ).
    ENDIF.
    IF sort IS BOUND.
      ASSIGN sort->* TO <part>.
      lo_alv->set_sort_classic( <part> ).
    ENDIF.
    " the functions of the toolbar - each one once
    IF functions IS BOUND.
      ASSIGN functions->* TO <part>.
      lt_function = <part>.
      LOOP AT lt_function INTO ls_function WHERE fcode IS NOT INITIAL AND type <> 3.
        READ TABLE <grid>-functions WITH KEY fcode = ls_function-fcode TRANSPORTING NO FIELDS.
        temp5 = sy-subrc.
        IF temp5 = 0.
          CONTINUE.
        ENDIF.
        IF ls_function-icon CP `sap-icon://*`.
          temp6 = ls_function-icon.
        ELSE.
          CLEAR temp6.
        ENDIF.
        lo_alv->add_function( name    = ls_function-fcode
                              text    = ls_function-text
                              icon    = temp6
                              tooltip = ls_function-quickinfo ).
        INSERT ls_function INTO TABLE <grid>-functions.
      ENDLOOP.
    ENDIF.
    mv_cgui_grid = id.

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_gui~grid_get.

    READ TABLE mt_cgui_grid INTO result WITH KEY id = id.
    IF id = mv_cgui_grid.
      result-fieldcat = mr_cgui_grid_fieldcat.
      result-layout = mr_cgui_grid_layout.
      result-shown = abap_true.
    ENDIF.

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_gui~grid_selected.

    result = get_selected_rows( ).

  ENDMETHOD.

  METHOD grid_show.

    DATA lo_object TYPE REF TO object.
    DATA temp7 TYPE REF TO /z2ui5/cl_cgui_alv_grid.
    DATA lo_grid LIKE temp7.
    READ TABLE mt_cgui_gui_obj INTO lo_object INDEX id.
    IF sy-subrc <> 0 OR gui_alive( id ) = abap_false.
      RETURN.
    ENDIF.
    temp7 ?= lo_object.
    lo_grid = temp7.
    " the grid shown so far no longer is - this one takes its place
    CLEAR mv_cgui_grid.
    lo_grid->show( ).

  ENDMETHOD.

  METHOD gui_alive.

    DATA lv_id LIKE id.
      DATA ls_control TYPE /z2ui5/if_cgui_gui=>ty_s_control.
    lv_id = id.
    WHILE lv_id IS NOT INITIAL.
      READ TABLE mt_cgui_gui INTO ls_control INDEX lv_id.
      IF sy-subrc <> 0 OR ls_control-freed = abap_true.
        RETURN.
      ENDIF.
      lv_id = ls_control-parent.
    ENDWHILE.
    result = abap_true.

  ENDMETHOD.

  METHOD grid_copy.

    FIELD-SYMBOLS <from> TYPE any.
    FIELD-SYMBOLS <to>   TYPE any.

    ASSIGN val->* TO <from>.
    CREATE DATA result LIKE <from>.
    ASSIGN result->* TO <to>.
    <to> = <from>.

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_gui~tablecontrol_render.

    /z2ui5/cl_cgui_view=>tablecontrol( ctx     = gui_ctx( )
                                          name    = name
                                          title   = title
                                          columns = columns
                                          node    = node ).

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_gui~subscreen_render.

    " the key in a variable: a built-in function is no READ TABLE key operand before 7.40
    DATA lv_key TYPE string.
    DATA ls_sub TYPE /z2ui5/cl_cgui_report=>ty_s_cgui_subscreen.
    DATA lo_sub TYPE REF TO /z2ui5/cl_cgui_selscreen.
    lv_key = to_upper( area ).
    READ TABLE mt_cgui_subscreen INTO ls_sub WITH KEY area = lv_key.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    " the fields of the subscreen, built as those of its dynpro
    lo_sub = /z2ui5/cl_cgui_selscreen=>factory( client          = client
                                                     value_help_auto = abap_true ).
    lo_sub->set_gui( me ).
    cgui_dynpro_screen( dynnr  = ls_sub-dynnr
                   screen = lo_sub ).
    lo_sub->render( node ).

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_gui~tabstrip_active.

    FIELD-SYMBOLS <strip> TYPE any.

    DATA lr_strip TYPE REF TO data.
    FIELD-SYMBOLS <tab> TYPE any.
      DATA temp8 TYPE string.
    lr_strip = attri_assign( to_upper( name ) ).
    IF lr_strip IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_strip->* TO <strip>.
    ASSIGN COMPONENT `ACTIVETAB` OF STRUCTURE <strip> TO <tab>.
    IF sy-subrc = 0.
      temp8 = <tab>.
      result = condense( temp8 ).
    ENDIF.

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_gui~custom_render.

    DATA ls_control LIKE LINE OF mt_cgui_gui.
    LOOP AT mt_cgui_gui INTO ls_control
         WHERE kind = /z2ui5/if_cgui_gui=>cs_kind-container AND parent = 0 AND name = name AND freed = abap_false.
      gui_render( id   = ls_control-id
                  node = node ).
    ENDLOOP.

  ENDMETHOD.

  METHOD gui_event.

    DATA lo_object TYPE REF TO object.
    FIELD-SYMBOLS <temp9> LIKE LINE OF mt_cgui_gui.
    DATA temp10 LIKE sy-tabix.
    DATA temp11 TYPE REF TO /z2ui5/cl_cgui_gui.
    READ TABLE mt_cgui_gui_obj INTO lo_object INDEX id.
    IF NOT ( sy-subrc <> 0 ) AND NOT ( lo_object IS NOT BOUND ).
      temp10 = sy-tabix.
      READ TABLE mt_cgui_gui INDEX id ASSIGNING <temp9>.
      sy-tabix = temp10.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
    ENDIF.
    IF sy-subrc <> 0 OR lo_object IS NOT BOUND OR <temp9>-freed = abap_true.
      RETURN.
    ENDIF.
    cgui_gui_event( ).
    temp11 ?= lo_object.
    temp11->dispatch( event = event
                                                   value = value
                                                   post  = post ).

  ENDMETHOD.

  METHOD gui_docked.

    DATA ls_control LIKE LINE OF mt_cgui_gui.
    LOOP AT mt_cgui_gui INTO ls_control
         WHERE parent = 0 AND name IS INITIAL AND dynnr = dynnr AND freed = abap_false.
      gui_render( id   = ls_control-id
                  node = node ).
    ENDLOOP.

  ENDMETHOD.

  METHOD gui_render.

    DATA ls_control TYPE /z2ui5/if_cgui_gui=>ty_s_control.
        DATA lo_box TYPE REF TO /z2ui5/cl_ui5_view_builder.
        DATA lt_child TYPE /z2ui5/if_cgui_gui=>ty_t_control.
        DATA ls_child LIKE LINE OF lt_child.
    READ TABLE mt_cgui_gui INTO ls_control INDEX id.
    IF sy-subrc <> 0 OR ls_control-freed = abap_true OR ls_control-hidden = abap_true.
      RETURN.
    ENDIF.

    CASE ls_control-kind.
      WHEN /z2ui5/if_cgui_gui=>cs_kind-container.
        lo_box = /z2ui5/cl_cgui_view=>container( ctx  = gui_ctx( )
                                                          id   = id
                                                          node = node ).
        lt_child = /z2ui5/cl_cgui_view=>children( ctx = gui_ctx( )
                                                           id  = id ).
        LOOP AT lt_child INTO ls_child.
          gui_render( id   = ls_child-id
                      node = lo_box ).
        ENDLOOP.
      WHEN /z2ui5/if_cgui_gui=>cs_kind-grid.
        " the grid the ALV shows - another one offers to show it
        IF mv_cgui_grid = id AND mo_cgui_alv IS BOUND.
          alv_render( node ).
        ELSE.
          /z2ui5/cl_cgui_view=>render( ctx  = gui_ctx( )
                                          id   = id
                                          node = node ).
        ENDIF.
      WHEN OTHERS.
        /z2ui5/cl_cgui_view=>render( ctx  = gui_ctx( )
                                        id   = id
                                        node = node ).
    ENDCASE.

  ENDMETHOD.

  METHOD gui_ctx.

    CLEAR result.
    result-client = client.
    GET REFERENCE OF mt_cgui_gui INTO result-gui.
    result-objects = mt_cgui_gui_obj.
    GET REFERENCE OF mv_cgui_html_frame INTO result-html_frame.
    result-tc = mv_cgui_tc.
    GET REFERENCE OF mt_cgui_tc_row INTO result-tc_row.
    GET REFERENCE OF mt_cgui_tc_view INTO result-tc_view.
    GET REFERENCE OF mv_cgui_tc_total INTO result-tc_total.
    result-screen = mv_cgui_screen.
    result-dynpro = mv_cgui_dynpro.
    result-in_run = mv_cgui_in_run.

  ENDMETHOD.

  METHOD on_init.
        DATA temp12 TYPE string_table.

    mv_cgui_screen = cs_cgui_screen-selection.
    mv_cgui_title = cl_abap_typedescr=>describe_by_object_ref( me )->get_relative_name( ).

    IF authority_check( ) = abap_false.
      mv_cgui_denied = abap_true.
      message( text = 'You are not authorized to run this report'(001)
               type = `E` ).
      cgui_view_display( ).
      RETURN.
    ENDIF.

    " a dynpro another class called: no selection screen, its PBO now
    IF mv_cgui_owner_dynnr IS NOT INITIAL.
      mv_cgui_dynpro = mv_cgui_owner_dynnr.
      mv_cgui_screen = cs_cgui_screen-dynpro.
      cgui_view_display( ).
      RETURN.
    ENDIF.

    initialization( ).
    fresh_keep( ).

    " SUBMIT ... WITH: the values of the caller after INITIALIZATION
    IF mt_cgui_submit IS NOT INITIAL.
      /z2ui5/cl_cgui_variant=>values_set( app    = me
                                         values = mt_cgui_submit ).
    ENDIF.

    on_init_memory( ).

    " the fields of the screen - what the URL and MEMORY ID may fill
    mt_cgui_field = screen_fields( ).
    /z2ui5/cl_cgui_memory=>memory_id_apply( cgui_memory_ctx( ) ).
    /z2ui5/cl_cgui_command=>url_values_get( cgui_command_ctx( ) ).
    /z2ui5/cl_cgui_command=>url_values_apply( cgui_command_ctx( ) ).

    IF mv_cgui_skip = abap_true OR to_upper( /z2ui5/cl_cgui_command=>url_param( client = client
                                                                                            name   = cv_cgui_url_skip ) ) = abap_true OR screen_empty( ) = abap_true.
      IF mv_cgui_variant_start IS NOT INITIAL.
        " the variant arrives with the browser's storage - the run waits for
        " it, and a timer runs it when nothing is stored
        mv_cgui_auto_exec = abap_true.
        CLEAR temp12.
        INSERT cs_ucomm-auto_execute INTO TABLE temp12.
        INSERT `700` INTO TABLE temp12.
        client->follow_up_action( val   = client->cs_event-start_timer
                                  t_arg = temp12 ).
      ELSE.
        mv_cgui_skipped = abap_true.
        on_execute( ).
      ENDIF.
    ENDIF.

    cgui_view_display( ).

  ENDMETHOD.

  METHOD on_init_memory.
    DATA lv_variant TYPE string.

    " the default store is the table, unless initialization( ) chose another
    " one or the browser's local storage
    IF mo_cgui_store IS NOT BOUND AND mv_cgui_store_none = abap_false.
      mo_cgui_store = /z2ui5/cl_cgui_variant=>store( ).
    ENDIF.

    " a server store reads the variants now, the browser once it rendered
    IF mo_cgui_store IS BOUND.
      /z2ui5/cl_cgui_memory=>variant_load( cgui_memory_ctx( ) ).
      /z2ui5/cl_cgui_memory=>spa_load( cgui_memory_ctx( ) ).
    ENDIF.

    " a variant in the URL wins over the one initialization( ) set
    lv_variant = variant_from_url( ).
    IF lv_variant IS NOT INITIAL.
      mv_cgui_variant_start = lv_variant.
      mv_cgui_variant_url = abap_true.
    ENDIF.
    " the draft of a server store - a start variant wins over it
    IF mo_cgui_store IS BOUND AND mv_cgui_draft = abap_true AND mv_cgui_variant_start IS INITIAL.
      draft_restore( ).
    ENDIF.
    IF mv_cgui_variant_start IS NOT INITIAL AND mo_cgui_store IS BOUND.
      variant_start_apply( ).
    ENDIF.

  ENDMETHOD.

  METHOD initialization ##NEEDED.
  ENDMETHOD.

  METHOD selection_screen ##NEEDED.
  ENDMETHOD.

  METHOD at_selection_screen_output ##NEEDED.
  ENDMETHOD.

  METHOD at_selection_screen_on ##NEEDED.
  ENDMETHOD.

  METHOD at_selection_screen ##NEEDED.
  ENDMETHOD.

  METHOD start_of_selection ##NEEDED.
  ENDMETHOD.

  METHOD end_of_selection ##NEEDED.
  ENDMETHOD.

  METHOD cgui_end_of_page ##NEEDED.
  ENDMETHOD.

  METHOD cgui_on_block ##NEEDED.
  ENDMETHOD.

  METHOD cgui_on_radio ##NEEDED.
  ENDMETHOD.

  METHOD cgui_on_end_of ##NEEDED.
  ENDMETHOD.

  METHOD at_selection_screen_on_help.

    DATA ls_field TYPE /z2ui5/cl_cgui_selscreen=>ty_s_field.
    DATA lt_text TYPE string_table.
    DATA temp14 TYPE string.
    DATA temp3 TYPE string.
    READ TABLE mt_cgui_field INTO ls_field WITH KEY name = field.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    lt_text = /z2ui5/cl_utk_util_context=>dtel_docu_read( ls_field-dtel ).
    IF lt_text IS INITIAL.
      message( 'No documentation is available'(040) ).
      RETURN.
    ENDIF.
    mv_cgui_nav = abap_true.
    temp14 = 'OK'(041).
    IF ls_field-text IS NOT INITIAL.
      temp3 = ls_field-text.
    ELSE.
      temp3 = 'Help'(042).
    ENDIF.
    client->nav_app_call( /z2ui5/cl_utk_pop_inform=>factory(
        i_text        = concat_lines_of( table = lt_text sep = |\n\n| )
        i_title       = temp3
        i_button_text = temp14 ) ).

  ENDMETHOD.

  METHOD set_line_count.

    mv_cgui_line_count = val.
    IF mo_cgui_list IS BOUND.
      mo_cgui_list->set_line_count( val ).
    ENDIF.

  ENDMETHOD.

  METHOD top_of_page ##NEEDED.
  ENDMETHOD.

  METHOD cgui_top_of_page_line ##NEEDED.
  ENDMETHOD.

  METHOD at_line_selection ##NEEDED.
  ENDMETHOD.

  METHOD at_data_changed ##NEEDED.
  ENDMETHOD.

  METHOD at_link_click.

    at_line_selection( row  = row
                       hide = column ).

  ENDMETHOD.

  METHOD at_user_command ##NEEDED.
  ENDMETHOD.

  METHOD cgui_selscreen_dynnr ##NEEDED.
  ENDMETHOD.

  METHOD cgui_after_call_selscreen ##NEEDED.
  ENDMETHOD.

  METHOD cgui_dynpro_screen ##NEEDED.
  ENDMETHOD.

  METHOD cgui_dynpro_pbo ##NEEDED.
  ENDMETHOD.

  METHOD cgui_dynpro_pai ##NEEDED.
  ENDMETHOD.

  METHOD cgui_gui_event ##NEEDED.
  ENDMETHOD.

  METHOD cgui_roundtrip_start ##NEEDED.
  ENDMETHOD.

  METHOD cgui_statics_keep ##NEEDED.
  ENDMETHOD.

  METHOD cgui_statics_restore ##NEEDED.
  ENDMETHOD.

  METHOD cgui_after_call_screen ##NEEDED.
  ENDMETHOD.

  METHOD on_dynpro_command.

    DATA lv_dynnr LIKE mv_cgui_dynpro.
    DATA lv_next LIKE mv_cgui_dynpro_next.
    lv_dynnr = mv_cgui_dynpro.
    CLEAR: mv_cgui_dynpro_next, mv_cgui_dynpro_left.
    mv_cgui_stop = abap_false.
    " the required fields, but for the functions that leave
    IF ucomm <> `BACK` AND ucomm <> `EXIT` AND ucomm <> `CANC` AND ucomm <> `CANCEL`
        AND check_obligatory( ) = abap_false.
      RETURN.
    ENDIF.
    cgui_dynpro_pai( dynnr = lv_dynnr
                ucomm = ucomm ).
    " an error message keeps the dynpro, as on a classic screen
    IF mv_cgui_stop = abap_true OR mv_cgui_screen <> cs_cgui_screen-dynpro.
      mv_cgui_stop = abap_false.
      RETURN.
    ENDIF.

    lv_next = mv_cgui_dynpro_next.
    IF lv_next IS INITIAL AND mt_cgui_pf IS INITIAL AND ( ucomm = `BACK` OR ucomm = `EXIT` OR ucomm = `CANC` ).
      " no status of the report's own: Back of the runtime leaves
      lv_next = `0000`.
    ENDIF.
    IF lv_next = `0000`.
      dynpro_return( lv_dynnr ).
    ELSEIF lv_next IS NOT INITIAL.
      mv_cgui_dynpro = lv_next.
    ENDIF.
    CLEAR: mv_cgui_dynpro_next, mv_cgui_dynpro_left.

  ENDMETHOD.

  METHOD cgui_dynnr_norm.

    " the digits, right-aligned in four places, written out. The move into a
    " TYPE n field that stood here (lv_dynnr = condense( dynnr )) answered
    " `1000` for `100` on a system (S/4HANA, 2026-12) and `0100` in the
    " transpiled runtime - CALL SCREEN 100 then ran no PBO of the report
    DATA temp15 TYPE string.
    DATA lv_text TYPE string.
    DATA lv_digits TYPE string.
    DATA lv_off TYPE i.
      DATA lv_char TYPE string.
    DATA lv_len TYPE i.
    temp15 = dynnr.
    lv_text = condense( temp15 ).
    lv_digits = ``.
    lv_off = 0.
    WHILE lv_off < strlen( lv_text ).
      lv_char = substring( val = lv_text
                                 off = lv_off
                                 len = 1 ).
      IF lv_char CO `0123456789`.
        lv_digits = lv_digits && lv_char.
      ENDIF.
      lv_off = lv_off + 1.
    ENDWHILE.

    lv_len = strlen( lv_digits ).
    IF lv_len > 4.
      result = substring( val = lv_digits
                          off = lv_len - 4 ).
    ELSE.
      result = repeat( val = `0`
                       occ = 4 - lv_len ) && lv_digits.
    ENDIF.

  ENDMETHOD.

  METHOD dynpro_return.

    DATA lv_called LIKE dynnr.
    DATA lv_top TYPE i.
      DATA ls_call LIKE LINE OF mt_cgui_dynpro_stack.
      FIELD-SYMBOLS <temp4> LIKE LINE OF mt_cgui_dynpro_stack.
      DATA temp5 LIKE sy-tabix.
    lv_called = dynnr.
    lv_top = lines( mt_cgui_dynpro_stack ).
    " the dynpro another class called - back to the caller
    IF lv_top = 0 AND mv_cgui_owner_dynnr IS NOT INITIAL.
      mv_cgui_nav = abap_true.
      client->nav_app_leave( client->get_app_prev( ) ).
      RETURN.
    ENDIF.
    IF lv_top = 0.
      mv_cgui_screen = cs_cgui_screen-selection.
      CLEAR mv_cgui_dynpro.
    ELSE.
      temp5 = sy-tabix.
      READ TABLE mt_cgui_dynpro_stack INDEX lv_top ASSIGNING <temp4>.
      sy-tabix = temp5.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      ls_call = <temp4>.
      DELETE mt_cgui_dynpro_stack INDEX lv_top.
      mv_cgui_screen = ls_call-screen.
      mv_cgui_dynpro = ls_call-dynnr.
      lv_called = ls_call-called.
      " the status of the screen it returns to
      mt_cgui_pf = ls_call-pf.
      mt_cgui_pf_keys = ls_call-pf_keys.
      mt_cgui_excl_out = ls_call-pf_excl.
    ENDIF.
    cgui_after_call_screen( lv_called ).
    CASE mv_cgui_screen.
      WHEN cs_cgui_screen-selection.
        " CALL SCREEN in START-OF-SELECTION: END-OF-SELECTION and the list
        " follow - elsewhere the list written after it shows
        IF mv_cgui_run_wait = abap_true.
          run_answer_output( ).
        ELSEIF mo_cgui_list IS BOUND OR mo_cgui_alv IS BOUND.
          mv_cgui_screen = cs_cgui_screen-output.
        ENDIF.
      WHEN cs_cgui_screen-output.
        " CALL SCREEN in AT LINE-SELECTION: the level it opened, or the
        " list it came from when nothing was written
        level_settle( ).
    ENDCASE.

  ENDMETHOD.

  METHOD view_display_dynpro.

    result = /z2ui5/cl_cgui_selscreen=>factory( client          = client
                                               value_help_auto = abap_true ).
    result->set_gui( me ).
    cgui_dynpro_screen( dynnr  = mv_cgui_dynpro
                   screen = result ).
    mo_cgui_screen = result.
    cgui_dynpro_pbo( mv_cgui_dynpro ).
    CLEAR mo_cgui_screen.
    value_state_set( result ).
    mt_cgui_field = result->get_fields( ).

  ENDMETHOD.

  METHOD authority_check.

    result = abap_true.

  ENDMETHOD.

  METHOD at_alv_value_request ##NEEDED.

    " the value help of the DDIC for the type of the column
    cgui_value_help_ddic( column ).

  ENDMETHOD.

  METHOD value_help_target.

    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.
    DATA lr_tab TYPE REF TO data.
    FIELD-SYMBOLS <row> TYPE data.
    FIELD-SYMBOLS <cell> TYPE any.

    IF mv_cgui_alv_f4_col IS INITIAL OR to_upper( field ) <> mv_cgui_alv_f4_col.
      result = attri_assign( field ).
      RETURN.
    ENDIF.
    " the cell of the ALV
    lr_tab = alv_shown( ).
    IF lr_tab IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_tab->* TO <tab>.
    READ TABLE <tab> ASSIGNING <row> INDEX mv_cgui_alv_f4_row.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    ASSIGN COMPONENT mv_cgui_alv_f4_col OF STRUCTURE <row> TO <cell>.
    IF sy-subrc = 0.
      GET REFERENCE OF <cell> INTO result.
    ENDIF.

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_files~upload_popup.

    " the F4 that opened the dialog runs again - or Execute, while the
    " selection screen is processed; elsewhere the files wait for the user
    " to repeat what needs them
    DATA temp16 TYPE string.
    IF mv_cgui_value_field IS NOT INITIAL.
      temp16 = cs_cgui_pending-f4.
    ELSEIF mv_cgui_screen = cs_cgui_screen-selection.
      temp16 = cs_ucomm-execute.
    ELSE.
      CLEAR temp16.
    ENDIF.
    mv_cgui_file_rerun = temp16.
    IF mv_cgui_file_rerun = cs_ucomm-execute.
      " the run stops here - it starts again with the files
      mv_cgui_stop = abap_true.
      rerun = abap_true.
    ENDIF.
    mv_cgui_pending_field = mv_cgui_value_field.
    mv_cgui_pending_part = mv_cgui_value_part.
    mv_cgui_pending_kind = cs_cgui_pending-file.
    mv_cgui_nav = abap_true.
    client->nav_app_call( /z2ui5/cl_cgui_popup=>file( title    = title
                                                     multiple = multiple
                                                     filter   = filter ) ).

  ENDMETHOD.

  METHOD file_result.

    DATA lo_popup TYPE REF TO /z2ui5/cl_utk_pop_file_ul.
        DATA temp17 TYPE REF TO /z2ui5/cl_utk_pop_file_ul.
    DATA ls_result TYPE /z2ui5/cl_utk_pop_file_ul=>ty_s_result.
    DATA ls_file LIKE LINE OF ls_result-files.
    DATA lv_rerun LIKE mv_cgui_file_rerun.

    TRY.
        temp17 ?= client->get_app_prev( ).
        lo_popup = temp17.
      CATCH cx_root.
        RETURN.
    ENDTRY.
    ls_result = lo_popup->result( ).
    IF ls_result-check_confirmed = abap_false.
      CLEAR mv_cgui_file_rerun.
      RETURN.
    ENDIF.

    CLEAR mt_cgui_file_pick.
    LOOP AT ls_result-files INTO ls_file.
      DELETE mt_cgui_file WHERE name = ls_file-name.
      INSERT ls_file INTO TABLE mt_cgui_file.
      INSERT ls_file-name INTO TABLE mt_cgui_file_pick.
    ENDLOOP.

    lv_rerun = mv_cgui_file_rerun.
    CLEAR mv_cgui_file_rerun.
    CASE lv_rerun.
      WHEN cs_cgui_pending-f4.
        mv_cgui_value_field = field.
        mv_cgui_value_part = mv_cgui_pending_part.
        CLEAR mv_cgui_pending_part.
        at_value_request( field ).
        CLEAR: mv_cgui_value_field, mv_cgui_value_part.
      WHEN cs_ucomm-execute.
        on_execute( ).
      WHEN OTHERS.
        message( replace( val  = 'File &1 uploaded'(045)
                          sub  = `&1`
                          with = concat_lines_of( table = mt_cgui_file_pick
                                                  sep   = `, ` ) ) ).
    ENDCASE.
    " a second dialog of the same run opens the upload again
    CLEAR mt_cgui_file_pick.

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_files~picked.

    result = mt_cgui_file_pick.
    CLEAR mt_cgui_file_pick.

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_files~names.

    DATA ls_file LIKE LINE OF mt_cgui_file.
    LOOP AT mt_cgui_file INTO ls_file.
      INSERT ls_file-name INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_files~content.
    DATA lv_name TYPE string.
    DATA ls_file LIKE LINE OF mt_cgui_file.

    CLEAR: content, found.
    lv_name = to_upper( /z2ui5/cl_cgui_frontend=>file_name( name ) ).
    LOOP AT mt_cgui_file INTO ls_file.
      IF to_upper( ls_file-name ) = lv_name.
        content = ls_file-content.
        found = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_files~download.

    DATA temp18 TYPE string_table.
    DATA temp6 LIKE LINE OF temp18.
    CLEAR temp18.
    temp6 = |data:{ mime };base64,{ /z2ui5/cl_utk_util_context=>conv_encode_x_base64( content ) }|.
    INSERT temp6 INTO TABLE temp18.
    INSERT name INTO TABLE temp18.
    client->follow_up_action( val   = client->cs_event-download_b64_file
                              t_arg = temp18 ).

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_files~open_url.

    DATA temp20 TYPE string_table.
    CLEAR temp20.
    INSERT url INTO TABLE temp20.
    client->follow_up_action( val   = client->cs_event-open_new_tab
                              t_arg = temp20 ).

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_files~clipboard.

    DATA temp22 TYPE string_table.
    CLEAR temp22.
    INSERT text INTO TABLE temp22.
    client->follow_up_action( val   = client->cs_event-clipboard_copy
                              t_arg = temp22 ).

  ENDMETHOD.

  METHOD alv_f4_result.

    FIELD-SYMBOLS <row>   TYPE any.
    FIELD-SYMBOLS <value> TYPE any.
    FIELD-SYMBOLS <cell>  TYPE any.
    DATA lo_popup TYPE REF TO /z2ui5/cl_utk_pop_select.

    DATA lv_row LIKE mv_cgui_alv_f4_row.
    DATA lv_col LIKE mv_cgui_alv_f4_col.
      DATA lr_cell TYPE REF TO data.
      DATA lr_row TYPE REF TO data.
    lv_row = mv_cgui_alv_f4_row.
    lv_col = mv_cgui_alv_f4_col.
    TRY.
        lo_popup ?= client->get_app_prev( ).
      CATCH cx_root.
        CLEAR lo_popup.
    ENDTRY.
    IF lo_popup IS BOUND AND lo_popup->result( )-check_confirmed = abap_true AND lo_popup->result( )-row IS BOUND.
      lr_cell = value_help_target( lv_col ).
      lr_row = lo_popup->result( )-row.
      ASSIGN lr_row->* TO <row>.
      IF col IS INITIAL.
        ASSIGN COMPONENT 1 OF STRUCTURE <row> TO <value>.
      ELSE.
        ASSIGN COMPONENT col OF STRUCTURE <row> TO <value>.
      ENDIF.
      IF lr_cell IS BOUND AND <value> IS ASSIGNED.
        ASSIGN lr_cell->* TO <cell>.
        <cell> = <value>.
        " the copy with the box field into the table, then DATA_CHANGED
        alv_edit_sync( ).
        at_data_changed( row    = lv_row
                         column = lv_col ).
      ENDIF.
    ENDIF.
    CLEAR: mv_cgui_alv_f4_row, mv_cgui_alv_f4_col.

  ENDMETHOD.

  METHOD at_value_request.

    cgui_value_help_ddic( field ).

  ENDMETHOD.

  METHOD cgui_value_help_ddic.

    FIELD-SYMBOLS <field_val> TYPE any.

    DATA lr_val TYPE REF TO data.
    DATA lo_descr TYPE REF TO cl_abap_typedescr.
    DATA lv_pattern TYPE string.
    lr_val = value_help_target( field ).
    IF lr_val IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_val->* TO <field_val>.
    lo_descr = /z2ui5/cl_utk_util_context=>rtti_get_value_descr( <field_val> ).
    " what the user typed with a * or + restricts the hit list, as in SAP GUI
    lv_pattern = ``.
    IF cl_abap_typedescr=>describe_by_data( <field_val> )->kind = cl_abap_typedescr=>kind_elem.
      lv_pattern = |{ <field_val> }|.
    ENDIF.

    " a CDS entity named as the value help comes first, then MATCHCODE
    " OBJECT, then what the type of the field knows
    IF value_help_entity( field   = field
                          pattern = lv_pattern ) = abap_true.
      RETURN.
    ENDIF.
    IF value_help_matchcode( field ) = abap_true.
      RETURN.
    ENDIF.
    IF value_help_descr( field   = field
                         descr   = lo_descr
                         pattern = lv_pattern ) = abap_true.
      RETURN.
    ENDIF.

    message( 'No input help is available'(003) ).

  ENDMETHOD.

  METHOD value_help_entity.

    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.

    " the key in a variable: a built-in function is no READ TABLE key operand before 7.40
    DATA lv_key TYPE string.
    DATA lr_mc TYPE REF TO /z2ui5/cl_cgui_selscreen=>ty_s_field.
    DATA lr_entity TYPE REF TO data.
    DATA lv_elem LIKE lr_mc->entity_elem.
      DATA temp24 TYPE REF TO cl_abap_structdescr.
      DATA temp7 TYPE REF TO cl_abap_tabledescr.
      DATA lo_row LIKE temp24.
      DATA ls_first TYPE abap_compdescr.
    lv_key = to_upper( field ).
    READ TABLE mt_cgui_field REFERENCE INTO lr_mc WITH KEY name = lv_key.
    " a CDS entity named as the value help comes first - its rows, the
    " element named the value (else its first column)
    IF sy-subrc <> 0 OR lr_mc->entity IS INITIAL.
      RETURN.
    ENDIF.
    lr_entity = /z2ui5/cl_utk_util_context=>entity_select( entity  = lr_mc->entity
                                                            column  = lr_mc->entity_elem
                                                            pattern = pattern ).
    IF lr_entity IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_entity->* TO <tab>.
    IF <tab> IS INITIAL.
      RETURN.
    ENDIF.
    lv_elem = lr_mc->entity_elem.
    IF lv_elem IS INITIAL.
      temp7 ?= cl_abap_typedescr=>describe_by_data( <tab> ).
      temp24 ?= temp7->get_table_line_type( ).
      lo_row = temp24.
      READ TABLE lo_row->components INTO ls_first INDEX 1.
      lv_elem = ls_first-name.
    ENDIF.
    value_help_popup( tab   = <tab>
                      col   = lv_elem
                      title = value_help_title( field ) ).
    result = abap_true.


  ENDMETHOD.

  METHOD value_help_matchcode.

    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.

    " MATCHCODE OBJECT - the search help named at the field
    " the key in a variable: a built-in function is no READ TABLE key operand before 7.40
    DATA lv_key TYPE string.
    DATA lr_mc TYPE REF TO /z2ui5/cl_cgui_selscreen=>ty_s_field.
      DATA temp25 TYPE /z2ui5/cl_utk_util_context=>ty_s_search_help.
      DATA ls_mc LIKE temp25.
        DATA lr_mc_hits TYPE REF TO data.
    lv_key = to_upper( field ).
    READ TABLE mt_cgui_field REFERENCE INTO lr_mc WITH KEY name = lv_key.
    IF sy-subrc = 0 AND lr_mc->matchcode IS NOT INITIAL.
      CLEAR temp25.
      temp25-name = lr_mc->matchcode.
      temp25-field = matchcode_field( lr_mc->matchcode ).
      ls_mc = temp25.
      IF ls_mc-field IS NOT INITIAL.
        lr_mc_hits = /z2ui5/cl_utk_util_context=>search_help_select( ls_mc ).
        IF lr_mc_hits IS BOUND.
          ASSIGN lr_mc_hits->* TO <tab>.
          IF <tab> IS NOT INITIAL.
            value_help_popup( tab   = <tab>
                              col   = ls_mc-field
                              title = value_help_title( field ) ).
            result = abap_true.
            RETURN.
          ENDIF.
        ENDIF.
      ENDIF.
    ENDIF.


  ENDMETHOD.

  METHOD value_help_descr.

    DATA lt_value TYPE ty_t_cgui_value.
    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.

    DATA lt_fix TYPE /z2ui5/cl_utk_util_context=>ty_t_fix_value.
      DATA temp26 LIKE LINE OF lt_fix.
      DATA lr_fix LIKE REF TO temp26.
        DATA temp27 TYPE /z2ui5/cl_cgui_report=>ty_s_cgui_value.
    DATA ls_help TYPE /z2ui5/cl_utk_util_context=>ty_s_search_help.
      DATA lr_hits TYPE REF TO data.
    DATA ls_table TYPE /z2ui5/cl_utk_util_context=>ty_s_value_table.
      DATA lr_rows TYPE REF TO data.
    lt_fix = /z2ui5/cl_utk_util_context=>rtti_get_fixed_values( descr ).
    IF lt_fix IS NOT INITIAL.
      LOOP AT lt_fix REFERENCE INTO lr_fix.
        CLEAR temp27.
        temp27-value = lr_fix->low.
        temp27-text = lr_fix->text.
        INSERT temp27 INTO TABLE lt_value.
      ENDLOOP.
      value_help_popup( tab   = lt_value
                        col   = `VALUE`
                        title = value_help_title( field ) ).
      result = abap_true.
      RETURN.
    ENDIF.

    " the search help of the data element - its hit list without a dialog
    ls_help = /z2ui5/cl_utk_util_context=>rtti_get_search_help( descr ).
    IF ls_help-name IS NOT INITIAL.
      lr_hits = /z2ui5/cl_utk_util_context=>search_help_select( ls_help ).
      IF lr_hits IS BOUND.
        ASSIGN lr_hits->* TO <tab>.
        IF <tab> IS NOT INITIAL.
          value_help_popup( tab   = <tab>
                            col   = ls_help-field
                            title = value_help_title( field ) ).
          result = abap_true.
          RETURN.
        ENDIF.
      ENDIF.
    ENDIF.

    " the value table with the texts of its text table
    ls_table = /z2ui5/cl_utk_util_context=>rtti_get_value_table( descr ).
    IF ls_table-table IS NOT INITIAL.
      lr_rows = /z2ui5/cl_utk_util_context=>value_table_select( table   = ls_table
                                                                 pattern = pattern ).
      IF lr_rows IS BOUND.
        ASSIGN lr_rows->* TO <tab>.
        IF <tab> IS NOT INITIAL.
          value_help_popup( tab   = <tab>
                            col   = ls_table-field
                            title = value_help_title( field ) ).
          result = abap_true.
          RETURN.
        ENDIF.
      ENDIF.
    ENDIF.


  ENDMETHOD.

  METHOD value_help_preselect.

    DATA lt_comp  TYPE cl_abap_structdescr=>component_table.
    DATA lv_flag  TYPE abap_bool.
    DATA lr_row   TYPE REF TO data.
    FIELD-SYMBOLS <tab>   TYPE STANDARD TABLE.
    FIELD-SYMBOLS <src>   TYPE any.
    FIELD-SYMBOLS <row>   TYPE any.
    FIELD-SYMBOLS <value> TYPE any.
    FIELD-SYMBOLS <selkz> TYPE any.
    FIELD-SYMBOLS <line>  TYPE any.
    FIELD-SYMBOLS <comp>  TYPE any.
        DATA temp28 TYPE REF TO cl_abap_tabledescr.
        DATA lo_table LIKE temp28.
        DATA temp29 TYPE REF TO cl_abap_structdescr.
        DATA lo_line LIKE temp29.
        DATA temp30 LIKE sy-subrc.
        DATA temp31 TYPE abap_componentdescr.
        DATA temp8 TYPE REF TO cl_abap_datadescr.
        DATA lo_new TYPE REF TO cl_abap_tabledescr.

    TRY.
        temp28 ?= cl_abap_typedescr=>describe_by_data( tab ).
        lo_table = temp28.
        temp29 ?= lo_table->get_table_line_type( ).
        lo_line = temp29.
        lt_comp = lo_line->get_components( ).
        READ TABLE lt_comp WITH KEY name = `ZZSELKZ` TRANSPORTING NO FIELDS.
        temp30 = sy-subrc.
        IF temp30 = 0.
          RETURN.
        ENDIF.
        CLEAR temp31.
        temp31-name = `ZZSELKZ`.
        temp8 ?= cl_abap_typedescr=>describe_by_data( lv_flag ).
        temp31-type = temp8.
        INSERT temp31 INTO TABLE lt_comp.

        lo_new = cl_abap_tabledescr=>create( cl_abap_structdescr=>create( lt_comp ) ).
        CREATE DATA result TYPE HANDLE lo_new.
        ASSIGN result->* TO <tab>.
      CATCH cx_root.
        CLEAR result.
        RETURN.
    ENDTRY.

    LOOP AT tab ASSIGNING <src>.
      CREATE DATA lr_row LIKE LINE OF <tab>.
      ASSIGN lr_row->* TO <row>.
      MOVE-CORRESPONDING <src> TO <row>.

      UNASSIGN <value>.
      IF col IS INITIAL.
        ASSIGN COMPONENT 1 OF STRUCTURE <row> TO <value>.
      ELSE.
        ASSIGN COMPONENT col OF STRUCTURE <row> TO <value>.
      ENDIF.
      IF <value> IS ASSIGNED.
        LOOP AT range ASSIGNING <line>.
          ASSIGN COMPONENT `SIGN` OF STRUCTURE <line> TO <comp>.
          IF <comp> <> `I`.
            CONTINUE.
          ENDIF.
          ASSIGN COMPONENT `OPTION` OF STRUCTURE <line> TO <comp>.
          IF <comp> <> `EQ`.
            CONTINUE.
          ENDIF.
          ASSIGN COMPONENT `LOW` OF STRUCTURE <line> TO <comp>.
          IF <comp> = <value>.
            ASSIGN COMPONENT `ZZSELKZ` OF STRUCTURE <row> TO <selkz>.
            <selkz> = abap_true.
            EXIT.
          ENDIF.
        ENDLOOP.
      ENDIF.

      INSERT <row> INTO TABLE <tab>.
    ENDLOOP.

  ENDMETHOD.

  METHOD value_help_title.

    DATA lr_field TYPE REF TO /z2ui5/cl_cgui_selscreen=>ty_s_field.
    READ TABLE mt_cgui_field REFERENCE INTO lr_field WITH KEY name = field.
    IF sy-subrc = 0.
      result = lr_field->text.
    ENDIF.

  ENDMETHOD.

  METHOD on_event.

    DATA lv_event TYPE string.
    lv_event = client->get_event( ).
    " a tab of the tabstrip of a dynpro: its function code, as a push button
    IF lv_event = /z2ui5/cl_cgui_selscreen=>cs_event-tab.
      lv_event = to_upper( client->get_event_arg( ) ).
    ENDIF.

    on_event_sync( ).
    IF on_alv_event( ) = abap_true.
      RETURN.
    ENDIF.
    IF on_event_tree( lv_event ) = abap_true.
      RETURN.
    ENDIF.
    IF on_event_selection( lv_event ) = abap_true.
      RETURN.
    ENDIF.
    IF on_event_popup( lv_event ) = abap_true.
      RETURN.
    ENDIF.
    IF on_event_output( lv_event ) = abap_true.
      RETURN.
    ENDIF.
    IF on_event_gui( lv_event ) = abap_true.
      RETURN.
    ENDIF.
    user_command( lv_event ).

  ENDMETHOD.

  METHOD on_event_sync.

    alv_page_sync( ).
    alv_single_sync( ).
    alv_edit_sync( ).
    " the input in the lines of the table control the browser holds
    IF mv_cgui_tc IS NOT INITIAL.
      /z2ui5/cl_cgui_view=>tablecontrol_sync( gui_ctx( ) ).
    ENDIF.
    " the ticks of the tree, before the event reads them
    IF mo_cgui_tree IS BOUND.
      mo_cgui_tree->sync( mt_cgui_tree_view ).
    ENDIF.
    IF mo_cgui_list IS BOUND AND mt_cgui_list_input IS NOT INITIAL.
      mo_cgui_list->set_inputs( mt_cgui_list_input ).
    ENDIF.
  ENDMETHOD.

  METHOD tree_expand.
        DATA temp32 TYPE REF TO /z2ui5/cl_cgui_salv_tree.
        DATA lo_salv LIKE temp32.

    at_tree_expand_no_children( key ).
    IF mo_cgui_tree_handler IS NOT BOUND.
      RETURN.
    ENDIF.
    TRY.
        temp32 ?= mo_cgui_tree_handler.
        lo_salv = temp32.
      CATCH cx_sy_move_cast_error.
        RETURN.
    ENDTRY.
    " the handlers of the stand-in of cl_salv_tree - an event of a control
    cgui_gui_event( ).
    lo_salv->on_expand( key ).

  ENDMETHOD.

  METHOD on_event_tree.
        DATA lv_lazy TYPE i.
        DATA lv_tick TYPE i.

    IF mo_cgui_tree IS BOUND.
      IF event = /z2ui5/cl_cgui_tree=>cs_event-node.
        on_tree_node( /z2ui5/cl_cgui_tree=>get_node_by_event( client ) ).
        result = abap_true.
        RETURN.
      ELSEIF mo_cgui_tree->handle_event( client ) = abap_true.
        lv_lazy = mo_cgui_tree->take_expand_request( ).
        IF lv_lazy IS NOT INITIAL.
          tree_expand( lv_lazy ).
        ENDIF.
        result = abap_true.
        RETURN.
      ELSEIF event = /z2ui5/cl_cgui_tree=>cs_event-checkbox.
        lv_tick = /z2ui5/cl_cgui_tree=>get_node_by_event( client ).
        at_tree_checkbox( key     = lv_tick
                          checked = mo_cgui_tree->get_node( lv_tick )-checked ).
        IF mo_cgui_tree_handler IS BOUND.
          cgui_gui_event( ).
          mo_cgui_tree_handler->on_checkbox( key     = lv_tick
                                             checked = mo_cgui_tree->get_node( lv_tick )-checked ).
        ENDIF.
        result = abap_true.
        RETURN.
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD on_event_selection.
        DATA temp33 LIKE sy-subrc.
        DATA temp34 TYPE string_table.
        DATA lv_dynnr LIKE mv_cgui_dynnr.

    result = abap_true.
    CASE event.

      WHEN cs_ucomm-execute.
        " F8 is registered for the whole app - on the output it does nothing
        IF mv_cgui_screen = cs_cgui_screen-selection AND mv_cgui_denied = abap_false.
          READ TABLE mt_cgui_excl_sel WITH KEY table_line = cs_ucomm-execute TRANSPORTING NO FIELDS.
          temp33 = sy-subrc.
        ENDIF.
        IF mv_cgui_screen = cs_cgui_screen-selection AND mv_cgui_denied = abap_false
            AND NOT temp33 = 0.
          on_execute( ).
        ENDIF.

      WHEN cs_ucomm-back.
        on_back( ).

      WHEN cs_ucomm-draft_discard.
        draft_discard( ).

      WHEN cs_ucomm-cancel.
        CLEAR: mv_cgui_pending_field, mv_cgui_pending_kind.
        " the popup the run waited for is cancelled - the run ends there
        IF mv_cgui_run_wait = abap_true AND mv_cgui_screen = cs_cgui_screen-selection.
          CLEAR: mv_cgui_pending_ucomm, mv_cgui_run_wait.
          mv_cgui_restart = abap_true.
        ENDIF.

      WHEN cs_ucomm-variants_loaded.
        on_storage_loaded( ).

      WHEN cs_ucomm-auto_execute.
        auto_execute( ).

      WHEN cs_ucomm-link_copy.
        CLEAR temp34.
        INSERT get_link( ) INTO TABLE temp34.
        client->follow_up_action( val   = client->cs_event-clipboard_copy
                                  t_arg = temp34 ).
        message( 'Link copied to the clipboard'(004) ).

      WHEN cs_ucomm-screen_ok.
        on_screen_ok( ).

      WHEN cs_ucomm-screen_cancel.
        " ON EXIT-COMMAND - an error keeps the popup screen
        mv_cgui_stop = abap_false.
        cgui_on_exit( cs_ucomm-cancel ).
        IF mv_cgui_stop = abap_true.
          mv_cgui_stop = abap_false.
          RETURN.
        ENDIF.
        lv_dynnr = mv_cgui_dynnr.
        CLEAR mv_cgui_dynnr.
        client->popup_destroy( ).
        cgui_after_call_selscreen( dynnr = lv_dynnr
                                     subrc = 4 ).

      " the argument names the attribute - from the browser, so only a field
      " of the screen, never another attribute of the class
      WHEN /z2ui5/cl_cgui_selscreen=>cs_event-select_option.
        IF screen_field_check( field = client->get_event_arg( )
                               kind  = /z2ui5/cl_cgui_selscreen=>cs_field_kind-select_option ) = abap_true.
          on_range_popup( client->get_event_arg( ) ).
        ENDIF.

      WHEN /z2ui5/cl_cgui_selscreen=>cs_event-help_request.
        at_selection_screen_on_help( client->get_event_arg( ) ).

      WHEN cs_ucomm-background.
        IF mv_cgui_screen = cs_cgui_screen-selection AND mo_cgui_job IS BOUND.
          on_background( ).
        ENDIF.

      WHEN /z2ui5/cl_cgui_selscreen=>cs_event-value_request.
        IF screen_field_check( client->get_event_arg( ) ) = abap_true.
          mv_cgui_value_field = client->get_event_arg( ).
          mv_cgui_value_part = to_upper( client->get_event_arg( 2 ) ).
          at_value_request( mv_cgui_value_field ).
          CLEAR: mv_cgui_value_field, mv_cgui_value_part.
        ENDIF.

      WHEN OTHERS.
        result = abap_false.

    ENDCASE.

  ENDMETHOD.

  METHOD on_event_popup.
        DATA temp36 TYPE string_table.

    result = abap_true.
    CASE event.

      WHEN cs_ucomm-messages_open.
        " the screen stays as it is - the popover opens on it
        mv_cgui_nav = abap_true.
        CLEAR temp36.
        INSERT cv_cgui_popover_id INTO TABLE temp36.
        INSERT `openBy` INTO TABLE temp36.
        INSERT cv_cgui_messages_id INTO TABLE temp36.
        client->follow_up_action( val   = client->cs_event-control_by_id
                                  t_arg = temp36 ).

      WHEN cs_ucomm-message_focus.
        mv_cgui_nav = abap_true.
        message_focus( client->get_event_arg( ) ).

      WHEN cs_ucomm-variant_get.
        variant_popup( cs_cgui_pending-variant_get ).

      WHEN cs_ucomm-variant_save.
        variant_popup( cs_cgui_pending-variant_save ).

      WHEN cs_ucomm-variant_delete.
        variant_popup( cs_cgui_pending-variant_delete ).

      WHEN cs_ucomm-variant_delete_ok.
        variant_delete( mv_cgui_pending_field ).
        CLEAR mv_cgui_pending_field.

      WHEN cs_ucomm-variant_saved.
        " handled in on_navigated( ), which read the popup
        CLEAR mv_cgui_pending_ucomm.

      WHEN OTHERS.
        result = abap_false.

    ENDCASE.

  ENDMETHOD.

  METHOD on_event_output.
        DATA temp38 TYPE i.
        DATA temp9 TYPE i.
        DATA temp39 TYPE i.
        DATA ls_change TYPE /z2ui5/cl_cgui_alv=>ty_s_hotspot.
        DATA lv_alv_row TYPE i.
        DATA ls_hotspot TYPE /z2ui5/cl_cgui_alv=>ty_s_hotspot.

    result = abap_true.
    CASE event.

      WHEN cs_ucomm-print.
        on_print( ).

      WHEN cs_ucomm-okcode.
        cgui_okcode_execute( mv_cgui_okcode ).

      WHEN cs_ucomm-palette.
        palette_open( ).

      WHEN /z2ui5/cl_cgui_list=>cs_event-line_selection.
        temp38 = client->get_event_arg( ).
        temp9 = client->get_event_arg( 3 ).
        cursor_from_list( line = temp38
                          id   = temp9 ).
        temp39 = client->get_event_arg( ).
        on_line_selection( row  = temp39
                           hide = client->get_event_arg( 2 ) ).

      WHEN /z2ui5/cl_cgui_alv=>cs_event-data_changed.
        ls_change = /z2ui5/cl_cgui_alv=>get_hotspot_by_event( client ).
        at_data_changed( row    = alv_row( ls_change-row )
                         column = ls_change-column ).

      WHEN /z2ui5/cl_cgui_alv=>cs_event-line_selection.
        lv_alv_row = alv_row( /z2ui5/cl_cgui_alv=>get_row_by_event( client ) ).
        CLEAR ms_cgui_cursor.
        ms_cgui_cursor-line = lv_alv_row.
        CLEAR mv_cgui_lisel.
        " the ALV of a grid: its event double_click
        IF mv_cgui_grid IS NOT INITIAL.
          gui_event( id    = mv_cgui_grid
                     event = `DOUBLE_CLICK`
                     value = |{ lv_alv_row }| ).
        ELSE.
          on_line_selection( row  = lv_alv_row
                             hide = `` ).
        ENDIF.

      WHEN /z2ui5/cl_cgui_alv=>cs_event-hotspot.
        ls_hotspot = /z2ui5/cl_cgui_alv=>get_hotspot_by_event( client ).
        CLEAR ms_cgui_cursor.
        ms_cgui_cursor-field = ls_hotspot-column.
        ms_cgui_cursor-line = alv_row( ls_hotspot-row ).
        CLEAR mv_cgui_lisel.
        IF mv_cgui_grid IS NOT INITIAL.
          gui_event( id    = mv_cgui_grid
                     event = `HOTSPOT_CLICK`
                     value = |{ alv_row( ls_hotspot-row ) }{ cl_abap_char_utilities=>horizontal_tab }{ ls_hotspot-column }| ).
        ELSE.
          on_line_selection( row    = alv_row( ls_hotspot-row )
                             hide   = ls_hotspot-column
                             column = ls_hotspot-column
                             link   = abap_true ).
        ENDIF.

      WHEN OTHERS.
        result = abap_false.

    ENDCASE.

  ENDMETHOD.

  METHOD on_event_gui.
        DATA temp40 TYPE string.
        DATA lv_key LIKE temp40.
        DATA lv_editor TYPE i.
          DATA temp41 TYPE i.
          DATA lv_value TYPE string.
          DATA temp42 TYPE i.

    result = abap_true.
    CASE event.

      WHEN cs_ucomm-gui_f1 OR cs_ucomm-gui_f4.
        IF event = cs_ucomm-gui_f1.
          temp40 = `F1`.
        ELSE.
          temp40 = `F4`.
        ENDIF.
        lv_key = temp40.
        lv_editor = /z2ui5/cl_cgui_view=>key_target( ctx = gui_ctx( )
                                                              key = lv_key ).
        IF lv_editor > 0.
          gui_event( id    = lv_editor
                     event = lv_key
                     value = `` ).
        ENDIF.

      WHEN cs_ucomm-gui.
        " an event of a SAP GUI control: id, event, value - or the switch to
        " a grid that does not show
        IF client->get_event_arg( 2 ) = /z2ui5/cl_cgui_view=>cv_show.
          temp41 = client->get_event_arg( 1 ).
          grid_show( temp41 ).
        ELSE.
          " the SAPEVENT of an HTMLFrame: action, query and posted fields
          " apart - the value is action?query, as a link of the document has it
          lv_value = client->get_event_arg( 3 ).
          IF client->get_event_arg( 4 ) IS NOT INITIAL.
            lv_value = |{ lv_value }?{ client->get_event_arg( 4 ) }|.
          ENDIF.
          temp42 = client->get_event_arg( 1 ).
          gui_event( id    = temp42
                     event = client->get_event_arg( 2 )
                     value = lv_value
                     post  = client->get_event_arg( 5 ) ).
        ENDIF.

      WHEN cs_ucomm-enter.
        IF mv_cgui_screen = cs_cgui_screen-dynpro.
          on_dynpro_command( `` ).
        ENDIF.

      WHEN OTHERS.
        result = abap_false.

    ENDCASE.

  ENDMETHOD.

  METHOD on_alv_event.

    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.

    DATA lv_event TYPE string.
    DATA lr_full TYPE REF TO data.
          DATA temp1 TYPE xsdboolean.
    lv_event = client->get_event( ).
    IF mo_cgui_alv IS NOT BOUND OR /z2ui5/cl_cgui_alv=>is_grid_event( lv_event ) = abap_false.
      RETURN.
    ENDIF.

    result = abap_true.
    lr_full = alv_shown( ).
    CASE lv_event.
      WHEN /z2ui5/cl_cgui_alv=>cs_event-filter.
        alv_filter_popup( ).
      WHEN /z2ui5/cl_cgui_alv=>cs_event-filter_clear.
        mo_cgui_alv->clear_filter( ).
        mo_cgui_alv->set_search( `` ).
      WHEN /z2ui5/cl_cgui_alv=>cs_event-search.
        mo_cgui_alv->set_search( client->get_event_arg( ) ).
      WHEN /z2ui5/cl_cgui_alv=>cs_event-f4.
        alv_event_f4( ).
      WHEN /z2ui5/cl_cgui_alv=>cs_event-page.
        " the next render cuts the page out of the order
        mo_cgui_alv->page_turn( direction = client->get_event_arg( )
                                lines     = mv_cgui_alv_total ).
      WHEN /z2ui5/cl_cgui_alv=>cs_event-details.
        alv_event_details( lr_full ).
      WHEN /z2ui5/cl_cgui_alv=>cs_event-layout.
        layout_popup( ).
      WHEN /z2ui5/cl_cgui_alv=>cs_event-select_all OR /z2ui5/cl_cgui_alv=>cs_event-deselect_all.
        " filtered: the rows that pass, as the classic ALV does
        IF lr_full IS BOUND AND mo_cgui_alv->is_filtered( ) = abap_true.
          ASSIGN lr_full->* TO <tab>.
          temp1 = boolc( lv_event = /z2ui5/cl_cgui_alv=>cs_event-select_all ).
          mo_cgui_alv->select_filtered( EXPORTING selected = temp1
                                        CHANGING  tab      = <tab> ).
        ELSE.
          alv_event_forward( lv_event ).
        ENDIF.
      WHEN OTHERS.
        alv_event_forward( lv_event ).
    ENDCASE.

  ENDMETHOD.

  METHOD alv_event_f4.

    DATA ls_f4 TYPE /z2ui5/cl_cgui_alv=>ty_s_hotspot.
    ls_f4 = /z2ui5/cl_cgui_alv=>get_hotspot_by_event( client ).
    mv_cgui_alv_f4_row = alv_row( ls_f4-row ).
    mv_cgui_alv_f4_col = to_upper( ls_f4-column ).
    mv_cgui_value_field = mv_cgui_alv_f4_col.
    at_alv_value_request( row    = mv_cgui_alv_f4_row
                          column = mv_cgui_alv_f4_col ).
    CLEAR mv_cgui_value_field.
    IF mv_cgui_nav = abap_false.
      CLEAR: mv_cgui_alv_f4_row, mv_cgui_alv_f4_col.
    ENDIF.

  ENDMETHOD.

  METHOD alv_event_details.

    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.
    DATA lt_selected TYPE /z2ui5/cl_cgui_alv=>ty_t_row.
      FIELD-SYMBOLS <temp43> LIKE LINE OF lt_selected.
      DATA temp44 LIKE sy-tabix.

    IF full IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN full->* TO <tab>.
    lt_selected = mo_cgui_alv->get_selected_rows( <tab> ).
    IF lt_selected IS INITIAL.
      message( text = 'Select a row'(044)
               type = `W` ).
    ELSE.
      temp44 = sy-tabix.
      READ TABLE lt_selected INDEX 1 ASSIGNING <temp43>.
      sy-tabix = temp44.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      mo_cgui_alv->details_popup( client = client
                                  tab    = <tab>
                                  row    = <temp43> ).
    ENDIF.

  ENDMETHOD.

  METHOD alv_event_forward.

    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.
    DATA lr_tab TYPE REF TO data.

    IF event = /z2ui5/cl_cgui_alv=>cs_event-export OR event = /z2ui5/cl_cgui_alv=>cs_event-export_xlsx
        OR event = /z2ui5/cl_cgui_alv=>cs_event-chart.
      lr_tab = alv_visible_source( ).
    ELSE.
      lr_tab = alv_shown( ).
    ENDIF.
    IF lr_tab IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_tab->* TO <tab>.
    mo_cgui_alv->handle_event( EXPORTING client = client
                               CHANGING  tab    = <tab> ).

  ENDMETHOD.

  METHOD on_back.

    " Back on a dynpro is the function BACK of its PAI
    IF mv_cgui_screen = cs_cgui_screen-dynpro.
      on_dynpro_command( `BACK` ).
      RETURN.
    ENDIF.

    " ON EXIT-COMMAND - an error keeps the selection screen
    IF mv_cgui_screen = cs_cgui_screen-selection.
      mv_cgui_stop = abap_false.
      cgui_on_exit( cs_ucomm-back ).
      IF mv_cgui_stop = abap_true.
        mv_cgui_stop = abap_false.
        RETURN.
      ENDIF.
    ENDIF.

    IF mv_cgui_screen = cs_cgui_screen-output AND mt_cgui_level IS NOT INITIAL.
      cgui_level_pop( ).
      RETURN.
    ENDIF.

    " a called report returns to its caller: from the selection screen, or
    " from the output when it ran without one
    IF mv_cgui_called = abap_true
        AND ( mv_cgui_screen = cs_cgui_screen-selection OR mv_cgui_skipped = abap_true ).
      IF mv_cgui_as_window_on = abap_true.
        client->popup_destroy( ).
        mv_cgui_as_window_on = abap_false.
      ENDIF.
      mv_cgui_nav = abap_true.
      client->nav_app_leave( client->get_app_prev( ) ).
      RETURN.
    ENDIF.

    IF mv_cgui_screen = cs_cgui_screen-output.
      leave_to_selection_screen( ).
    ENDIF.

  ENDMETHOD.

  METHOD on_line_selection.

    " what the event block writes is a secondary list; nothing written, the
    " list stays as it is
    cgui_level_push( ).
    mv_cgui_on_line = abap_true.
    IF link = abap_true.
      at_link_click( row    = row
                     column = column ).
    ELSE.
      hide_fields_restore( hide ).
      at_line_selection( row  = row
                         hide = hide ).
    ENDIF.
    mv_cgui_on_line = abap_false.
    level_settle( ).

  ENDMETHOD.

  METHOD hide_fields_restore.

    DATA lo_me TYPE REF TO object.
    FIELD-SYMBOLS <field> TYPE any.
    FIELD-SYMBOLS <comp>  TYPE any.
    DATA temp45 TYPE /z2ui5/cl_cgui_list=>ty_t_hide_field.
    DATA ls_field LIKE LINE OF temp45.
      TYPES temp4 TYPE STANDARD TABLE OF string WITH DEFAULT KEY.
DATA lt_path TYPE temp4.
      DATA lv_part LIKE LINE OF lt_path.

    lo_me = me.
    temp45 = /z2ui5/cl_cgui_list=>hide_fields( hide ).
    LOOP AT temp45 INTO ls_field.
      SPLIT ls_field-name AT `-` INTO TABLE lt_path.
      UNASSIGN <field>.
      LOOP AT lt_path INTO lv_part.
        IF sy-tabix = 1.
          " an attribute that is not PUBLIC, or not there: nothing to restore
          TRY.
              ASSIGN lo_me->(lv_part) TO <field>.
            CATCH cx_root.
              UNASSIGN <field>.
          ENDTRY.
        ELSE.
          ASSIGN COMPONENT lv_part OF STRUCTURE <field> TO <comp>.
          IF sy-subrc <> 0.
            UNASSIGN <field>.
          ELSE.
            ASSIGN <comp> TO <field>.
          ENDIF.
        ENDIF.
        IF <field> IS NOT ASSIGNED.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF <field> IS ASSIGNED.
        /z2ui5/cl_cgui_list=>hide_restore( EXPORTING hide = ls_field-value
                                          CHANGING  val  = <field> ).
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD cgui_level_push.

    DATA temp46 TYPE /z2ui5/cl_cgui_report=>ty_s_cgui_level.
    CLEAR temp46.
    temp46-list = mo_cgui_list.
    temp46-alv = mo_cgui_alv.
    temp46-tree = mo_cgui_tree.
    temp46-alv_name = mv_cgui_alv_name.
    temp46-alv_data = mr_cgui_alv.
    temp46-alv_box = mr_cgui_alv_box.
    temp46-window = mv_cgui_window.
    temp46-w_title = mv_cgui_window_title.
    temp46-w_cols = mv_cgui_window_cols.
    temp46-w_lines = mv_cgui_window_lines.
    temp46-grid = mv_cgui_grid.
    temp46-grid_cat = mr_cgui_grid_fieldcat.
    temp46-grid_lay = mr_cgui_grid_layout.
    temp46-gui = lines( mt_cgui_gui ).
    temp46-pf = mt_cgui_pf.
    temp46-pf_keys = mt_cgui_pf_keys.
    temp46-pf_excl = mt_cgui_excl_out.
    INSERT temp46 INTO TABLE mt_cgui_level.
    " the status stays until the level sets its own, as in SAP GUI
    CLEAR: mo_cgui_list, mo_cgui_alv, mv_cgui_alv_name, mr_cgui_alv, mr_cgui_alv_box,
           mr_cgui_alv_page, mt_cgui_alv_index, mt_cgui_alv_order, mo_cgui_tree, mt_cgui_tree_view,
           mv_cgui_window, mv_cgui_window_title, mv_cgui_window_cols, mv_cgui_window_lines,
           mv_cgui_grid, mr_cgui_grid_fieldcat, mr_cgui_grid_layout.

  ENDMETHOD.

  METHOD cgui_level_pop.

    DATA lv_lines TYPE i.
    DATA ls_level LIKE LINE OF mt_cgui_level.
    FIELD-SYMBOLS <temp10> LIKE LINE OF mt_cgui_level.
    DATA temp11 LIKE sy-tabix.
    lv_lines = lines( mt_cgui_level ).
    IF lv_lines = 0.
      RETURN.
    ENDIF.
    temp11 = sy-tabix.
    READ TABLE mt_cgui_level INDEX lv_lines ASSIGNING <temp10>.
    sy-tabix = temp11.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    ls_level = <temp10>.
    DELETE mt_cgui_level INDEX lv_lines.

    " the controls of the level dropped - a grid of it no longer takes the
    " events of the list below
    level_free( ls_level-gui ).
    mo_cgui_list     = ls_level-list.
    mo_cgui_alv      = ls_level-alv.
    mo_cgui_tree     = ls_level-tree.
    mv_cgui_alv_name = ls_level-alv_name.
    mr_cgui_alv      = ls_level-alv_data.
    " the selection of the ALV stays as it was before the line selection
    mr_cgui_alv_box  = ls_level-alv_box.
    mv_cgui_window       = ls_level-window.
    mv_cgui_window_title = ls_level-w_title.
    mv_cgui_window_cols  = ls_level-w_cols.
    mv_cgui_window_lines = ls_level-w_lines.
    mv_cgui_grid           = ls_level-grid.
    mr_cgui_grid_fieldcat  = ls_level-grid_cat.
    mr_cgui_grid_layout    = ls_level-grid_lay.
    mt_cgui_pf       = ls_level-pf.
    mt_cgui_pf_keys  = ls_level-pf_keys.
    mt_cgui_excl_out = ls_level-pf_excl.
    CLEAR: mr_cgui_alv_page, mt_cgui_alv_index, mt_cgui_alv_order, mt_cgui_tree_view.

  ENDMETHOD.

  METHOD cgui_level_open.

    IF mv_cgui_level_new = abap_false.
      RETURN.
    ENDIF.
    mv_cgui_level_new = abap_false.
    cgui_level_push( ).

  ENDMETHOD.

  METHOD level_settle.
          DATA lt_pf LIKE mt_cgui_pf.
          DATA lt_pf_keys LIKE mt_cgui_pf_keys.
          DATA lt_pf_excl LIKE mt_cgui_excl_out.

    CASE mv_cgui_screen.
      WHEN cs_cgui_screen-output.
        IF mt_cgui_level IS NOT INITIAL AND level_empty( ) = abap_true.
          " SET PF-STATUS without a list: the status of the list that shows
          lt_pf = mt_cgui_pf.
          lt_pf_keys = mt_cgui_pf_keys.
          lt_pf_excl = mt_cgui_excl_out.
          cgui_level_pop( ).
          mt_cgui_pf = lt_pf.
          mt_cgui_pf_keys = lt_pf_keys.
          mt_cgui_excl_out = lt_pf_excl.
        ENDIF.
      WHEN cs_cgui_screen-dynpro.
        " CALL SCREEN: the level stays - what follows the call writes into
        " it, dynpro_return( ) drops it when it stays empty
        RETURN.
      WHEN OTHERS.
        " leave_to_selection_screen( ) - the levels are gone
        CLEAR mt_cgui_level.
    ENDCASE.

  ENDMETHOD.

  METHOD level_empty.
    DATA temp47 TYPE i.
      FIELD-SYMBOLS <temp12> LIKE LINE OF mt_cgui_level.
      DATA temp13 LIKE sy-tabix.
    DATA lv_from LIKE temp47.

    IF mo_cgui_alv IS BOUND OR mo_cgui_tree IS BOUND
        OR ( mo_cgui_list IS BOUND AND mo_cgui_list->has_content( ) = abap_true ).
      RETURN.
    ENDIF.
    " a control the level put on the list, a grid on cl_gui_container=>default_screen
    IF mt_cgui_level IS NOT INITIAL.
      temp13 = sy-tabix.
      READ TABLE mt_cgui_level INDEX lines( mt_cgui_level ) ASSIGNING <temp12>.
      sy-tabix = temp13.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      temp47 = <temp12>-gui.
    ELSE.
      CLEAR temp47.
    ENDIF.
    lv_from = temp47.
    LOOP AT mt_cgui_gui TRANSPORTING NO FIELDS FROM lv_from + 1
         WHERE parent = 0 AND dynnr = `LIST` AND freed = abap_false.
      RETURN.
    ENDLOOP.
    result = abap_true.

  ENDMETHOD.

  METHOD level_free.

    FIELD-SYMBOLS <control> LIKE LINE OF mt_cgui_gui.
    LOOP AT mt_cgui_gui ASSIGNING <control> FROM from + 1 WHERE parent = 0 AND dynnr = `LIST`.
      <control>-freed = abap_true.
    ENDLOOP.

  ENDMETHOD.

  METHOD cgui_lsind.

    " at_user_command( ): the list it writes, as sy-lsind - before it wrote
    DATA temp48 TYPE i.
    IF mv_cgui_level_new = abap_true.
      temp48 = 1.
    ELSE.
      CLEAR temp48.
    ENDIF.
    result = lines( mt_cgui_level ) + temp48.

  ENDMETHOD.

  METHOD on_navigated.
    DATA lv_field LIKE mv_cgui_pending_field.
    DATA lv_kind LIKE mv_cgui_pending_kind.
    DATA lv_col LIKE mv_cgui_pending_col.
        DATA temp49 TYPE string.

    " at_value_request( ) of the multiple selection opened another popup
    IF mv_cgui_pending_kind <> cs_cgui_pending-f4.
      mv_cgui_range_f4 = abap_false.
    ENDIF.

    IF mv_cgui_pending_kind IS INITIAL.
      RETURN.
    ENDIF.

    lv_field = mv_cgui_pending_field.
    lv_kind = mv_cgui_pending_kind.
    lv_col = mv_cgui_pending_col.
    CLEAR: mv_cgui_pending_field, mv_cgui_pending_kind, mv_cgui_pending_col.

    CASE lv_kind.
      WHEN cs_cgui_pending-palette.
        palette_result( ).

      WHEN cs_cgui_pending-su3.
        su3_result( ).
      WHEN cs_cgui_pending-spro.
        spro_result( ).

      WHEN cs_cgui_pending-screen.
        " what followed CALL SCREEN in the caller
        cgui_after_call_screen( lv_field ).
        IF mv_cgui_run_wait = abap_true.
          run_answer_output( ).
        ELSEIF mv_cgui_screen = cs_cgui_screen-selection AND ( mo_cgui_list IS BOUND OR mo_cgui_alv IS BOUND ).
          mv_cgui_screen = cs_cgui_screen-output.
        ENDIF.

      WHEN cs_cgui_pending-transport.
        TRY.
            ms_cgui_transport = /z2ui5/cl_cgui_popup=>transport_result( client->get_app_prev( ) ).
          CATCH cx_root.
            CLEAR ms_cgui_transport.
        ENDTRY.
        IF ms_cgui_transport-confirmed = abap_true.
          temp49 = /z2ui5/cl_cgui_popup=>cs_answer-ok.
        ELSE.
          temp49 = /z2ui5/cl_cgui_popup=>cs_answer-cancel.
        ENDIF.
        mv_cgui_answer = temp49.

      WHEN cs_cgui_pending-range.
        on_range_result( lv_field ).

      WHEN cs_cgui_pending-f4.
        cgui_on_f4_result( field = lv_field
                      col   = lv_col ).

      WHEN cs_cgui_pending-variant_get OR cs_cgui_pending-variant_save OR cs_cgui_pending-variant_delete.
        on_navigated_variant( lv_kind ).

      WHEN cs_cgui_pending-layout.
        layout_result( ).

      WHEN cs_cgui_pending-filter_col.
        alv_filter_column_result( ).

      WHEN cs_cgui_pending-filter.
        alv_filter_result( ).

      WHEN cs_cgui_pending-alv_f4.
        alv_f4_result( lv_col ).

      WHEN cs_cgui_pending-file.
        file_result( lv_field ).

      WHEN cs_cgui_pending-decide OR cs_cgui_pending-values.
        popup_answer_take( ).

    ENDCASE.

  ENDMETHOD.

  METHOD on_navigated_variant.
        DATA lv_name TYPE string.
            DATA temp50 TYPE REF TO /z2ui5/cl_utk_pop_values.
            DATA lo_popup LIKE temp50.

    CASE kind.
      WHEN cs_cgui_pending-variant_get.
        lv_name = variant_selected( ).
        IF lv_name IS NOT INITIAL AND /z2ui5/cl_cgui_memory=>variant_apply( ctx    = cgui_memory_ctx( )
                                                                            fields = screen_fields( )
                                                                            name   = lv_name ) = abap_true.
          message( replace( val  = 'Variant &1 loaded'(005)
                            sub  = `&1`
                            with = lv_name ) ).
        ENDIF.

      WHEN cs_cgui_pending-variant_save.
        TRY.
            temp50 ?= client->get_app_prev( ).
            lo_popup = temp50.
          CATCH cx_root.
            RETURN.
        ENDTRY.
        IF lo_popup->result( )-check_confirmed = abap_true.
          cgui_variant_save( lo_popup ).
        ENDIF.

      WHEN cs_cgui_pending-variant_delete.
        lv_name = variant_selected( ).
        IF lv_name IS NOT INITIAL.
          " the name waits in mv_cgui_pending_field for the confirmation
          mv_cgui_pending_field = lv_name.
          popup_to_confirm( question = replace( val  = 'Delete the variant &1?'(006)
                                                sub  = `&1`
                                                with = lv_name )
                            ucomm    = cs_ucomm-variant_delete_ok
                            title    = 'Delete Variant'(007) ).
        ENDIF.

    ENDCASE.

  ENDMETHOD.

  METHOD popup_answer_take.

    DATA lo_values TYPE REF TO /z2ui5/cl_utk_pop_values.
        DATA lo_popup TYPE REF TO /z2ui5/if_app.
      DATA temp51 TYPE i.
      DATA lv_line TYPE i.

    TRY.
        lo_popup = client->get_app_prev( ).
      CATCH cx_root.
        RETURN.
    ENDTRY.
    mv_cgui_answer = /z2ui5/cl_cgui_popup=>answer( lo_popup ).
    TRY.
        lo_values ?= lo_popup.
        mt_cgui_popup_values = lo_values->result( )-fields.
      CATCH cx_sy_move_cast_error.
        CLEAR mt_cgui_popup_values.
    ENDTRY.
    " POPUP_TO_DECIDE_LIST answers the line of its table
    IF mt_cgui_decide_line IS NOT INITIAL AND mv_cgui_answer CO `0123456789` AND mv_cgui_answer IS NOT INITIAL.
      temp51 = mv_cgui_answer.
      READ TABLE mt_cgui_decide_line INTO lv_line INDEX temp51.
      IF sy-subrc = 0.
        mv_cgui_answer = |{ lv_line }|.
      ENDIF.
    ENDIF.
    CLEAR mt_cgui_decide_line.


  ENDMETHOD.

  METHOD screen_fields.

    " the layout without rendering - which fields the report has
    DATA screen TYPE REF TO /z2ui5/cl_cgui_selscreen.
    screen = /z2ui5/cl_cgui_selscreen=>factory( client = client
                                                     app    = me ).
    cgui_selscreen_layout( screen ).
    result = screen->get_fields( ).

  ENDMETHOD.

  METHOD screen_empty.

    DATA screen TYPE REF TO /z2ui5/cl_cgui_selscreen.
    DATA temp2 TYPE xsdboolean.
    screen = /z2ui5/cl_cgui_selscreen=>factory( client = client
                                                     app    = me ).
    cgui_selscreen_layout( screen ).
    temp2 = boolc( screen->loop_at_screen( ) IS INITIAL ).
    result = temp2.

  ENDMETHOD.

  METHOD screen_field_check.

    " a NO-DISPLAY field (a switch SUBMIT sets), a field not ready for input
    " or a parameter named as a select-option is no target of the browser
    DATA lv_name TYPE string.
    DATA ls_field TYPE /z2ui5/cl_cgui_selscreen=>ty_s_field.
    DATA temp3 TYPE xsdboolean.
    lv_name = to_upper( field ).
    IF lv_name IS INITIAL.
      RETURN.
    ENDIF.
    READ TABLE mt_cgui_field INTO ls_field WITH KEY name = lv_name.
    IF sy-subrc <> 0.
      READ TABLE mt_cgui_dynnr_field INTO ls_field WITH KEY name = lv_name.
      IF sy-subrc <> 0.
        RETURN.
      ENDIF.
    ENDIF.
    temp3 = boolc( ls_field-shown = abap_true AND ls_field-no_display = abap_false
AND ls_field-read_only = abap_false
AND ( kind IS INITIAL OR ls_field-kind = kind ) ).
    result = temp3.

  ENDMETHOD.

  METHOD input_sync.

    FIELD-SYMBOLS <range> TYPE STANDARD TABLE.
    DATA temp52 LIKE LINE OF mt_cgui_so.
    DATA lr_so LIKE REF TO temp52.
      DATA lr_range TYPE REF TO data.
      DATA lr_field TYPE REF TO /z2ui5/cl_cgui_selscreen=>ty_s_field.
          DATA temp53 TYPE string.

    IF mv_cgui_screen <> cs_cgui_screen-selection.
      RETURN.
    ENDIF.

    " the inputs from and to - the first line of a range, as the classic
    " select-option shows it. A pattern (* or +) is CP
    LOOP AT mt_cgui_so REFERENCE INTO lr_so.
      lr_range = attri_assign( lr_so->name ).
      IF lr_range IS NOT BOUND.
        CONTINUE.
      ENDIF.
      ASSIGN lr_range->* TO <range>.

      READ TABLE mt_cgui_field REFERENCE INTO lr_field WITH KEY name = lr_so->name.
      IF sy-subrc = 0 AND lr_field->upper = abap_true.
        lr_so->low  = to_upper( lr_so->low ).
        lr_so->high = to_upper( lr_so->high ).
      ENDIF.

      CLEAR <range>.
      IF lr_so->low IS INITIAL AND lr_so->high IS INITIAL.
        CONTINUE.
      ENDIF.
      TRY.
          IF lr_so->high IS NOT INITIAL.
            temp53 = `BT`.
          ELSEIF lr_so->low CA `*+`.
            temp53 = `CP`.
          ELSE.
            temp53 = `EQ`.
          ENDIF.
          /z2ui5/cl_utk_pop_range=>line_append( EXPORTING option = temp53
                                                      low    = lr_so->low
                                                      high   = lr_so->high
                                            CHANGING  range  = <range> ).
        CATCH cx_sy_conversion_error.
          message( text  = replace( val  = 'Enter a valid value for &1'(008)
                                    sub  = `&1`
                                    with = message_field_text( lr_so->name ) )
                   type  = `E`
                   field = lr_so->name ).
      ENDTRY.
    ENDLOOP.

    input_convert( mt_cgui_field ).

  ENDMETHOD.

  METHOD input_convert.

    FIELD-SYMBOLS <field_val> TYPE clike.
    FIELD-SYMBOLS <alpha_val> TYPE any.
    DATA lr_val TYPE REF TO data.

    " PARAMETERS without LOWER CASE
    DATA temp54 LIKE LINE OF fields.
    DATA lr_field LIKE REF TO temp54.
    LOOP AT fields REFERENCE INTO lr_field
         WHERE upper = abap_true AND kind = /z2ui5/cl_cgui_selscreen=>cs_field_kind-parameter.
      lr_val = attri_assign( lr_field->name ).
      IF lr_val IS NOT BOUND.
        CONTINUE.
      ENDIF.
      ASSIGN lr_val->* TO <field_val>.
      <field_val> = to_upper( <field_val> ).
    ENDLOOP.

    " the conversion exit ALPHA of a parameter's data element - 4711 into a
    " KUNNR is 0000004711, as SAP GUI stores it
    LOOP AT fields REFERENCE INTO lr_field
         WHERE kind = /z2ui5/cl_cgui_selscreen=>cs_field_kind-parameter.
      lr_val = attri_assign( lr_field->name ).
      IF lr_val IS NOT BOUND.
        CONTINUE.
      ENDIF.
      ASSIGN lr_val->* TO <alpha_val>.
      /z2ui5/cl_utk_util_context=>conv_alpha_in_by_type( CHANGING val = <alpha_val> ).
    ENDLOOP.

  ENDMETHOD.

  METHOD so_buffer_prepare.

    FIELD-SYMBOLS <range> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <line>  TYPE any.
    FIELD-SYMBOLS <sign>  TYPE any.
    FIELD-SYMBOLS <opt>   TYPE any.
    FIELD-SYMBOLS <low>   TYPE any.
    FIELD-SYMBOLS <high>  TYPE any.
    FIELD-SYMBOLS <so>    TYPE ty_s_cgui_so.
    DATA temp55 LIKE LINE OF mt_cgui_field.
    DATA lr_field LIKE REF TO temp55.
      DATA lr_range TYPE REF TO data.
      DATA temp56 TYPE ty_s_cgui_so.
      DATA ls_so LIKE temp56.
      DATA lv_index TYPE i.

    CLEAR mt_cgui_so.

    " a range of no line or one simple line shows it in from and to; any
    " other range is shown as text, changed with the multiple selection
    LOOP AT mt_cgui_field REFERENCE INTO lr_field
         WHERE kind = /z2ui5/cl_cgui_selscreen=>cs_field_kind-select_option AND no_display = abap_false.
      lr_range = attri_assign( lr_field->name ).
      IF lr_range IS NOT BOUND.
        CONTINUE.
      ENDIF.
      ASSIGN lr_range->* TO <range>.

      CLEAR temp56.
      temp56-name = lr_field->name.
      ls_so = temp56.
      IF lines( <range> ) > 1.
        CONTINUE.
      ELSEIF lines( <range> ) = 1.
        READ TABLE <range> ASSIGNING <line> INDEX 1.
        ASSIGN COMPONENT `SIGN` OF STRUCTURE <line> TO <sign>.
        ASSIGN COMPONENT `OPTION` OF STRUCTURE <line> TO <opt>.
        ASSIGN COMPONENT `LOW` OF STRUCTURE <line> TO <low>.
        ASSIGN COMPONENT `HIGH` OF STRUCTURE <line> TO <high>.
        IF <sign> <> `I` OR ( <opt> <> `EQ` AND <opt> <> `BT` AND <opt> <> `CP` )
            OR ( <low> IS INITIAL AND <high> IS INITIAL )
            OR ( <opt> = `CP` AND |{ <low> }| NA `*+` )
            OR ( <opt> = `EQ` AND |{ <low> }| CA `*+` ).
          CONTINUE.
        ENDIF.
        ls_so-low = |{ <low> }|.
        IF <opt> = `BT`.
          ls_so-high = |{ <high> }|.
        ENDIF.
        IF /z2ui5/cl_utk_util_context=>rtti_get_type_kind( <low> ) = cl_abap_typedescr=>typekind_date AND <low> IS INITIAL.
          CLEAR ls_so-low.
        ENDIF.
      ENDIF.

      INSERT ls_so INTO TABLE mt_cgui_so.
      lv_index = lines( mt_cgui_so ).
      READ TABLE mt_cgui_so INDEX lv_index ASSIGNING <so>.
      screen->set_select_option_input( name      = lr_field->name
                                       low_bind  = client->_bind( val       = <so>-low
                                                                  tab       = mt_cgui_so
                                                                  tab_index = lv_index )
                                       high_bind = client->_bind( val       = <so>-high
                                                                  tab       = mt_cgui_so
                                                                  tab_index = lv_index ) ).
    ENDLOOP.

  ENDMETHOD.

  METHOD tab_binding_prepare.

    FIELD-SYMBOLS <tab> TYPE ty_s_cgui_tab.

    DATA lv_count TYPE i.
      DATA temp57 TYPE /z2ui5/cl_cgui_report=>ty_s_cgui_tab.
      DATA lv_index LIKE sy-index.
    lv_count = screen->get_tabbed_block_count( ).
    WHILE lines( mt_cgui_tab ) < lv_count.
      CLEAR temp57.
      temp57-key = `TAB1`.
      INSERT temp57 INTO TABLE mt_cgui_tab.
    ENDWHILE.

    DO lv_count TIMES.
      lv_index = sy-index.
      READ TABLE mt_cgui_tab INDEX lv_index ASSIGNING <tab>.
      screen->set_tabbed_block_binding( index = lv_index
                                        bind  = client->_bind( val       = <tab>-key
                                                               tab       = mt_cgui_tab
                                                               tab_index = lv_index ) ).
    ENDDO.

  ENDMETHOD.

  METHOD get_link.

    result = /z2ui5/cl_cgui_command=>link( ctx         = cgui_command_ctx( )
                                          skip_screen = skip_screen ).

  ENDMETHOD.

  METHOD memory_id_store.
        DATA lx_error TYPE REF TO /z2ui5/cx_utk_util_error.

    TRY.
        /z2ui5/cl_cgui_memory=>memory_id_store( cgui_memory_ctx( ) ).
      CATCH /z2ui5/cx_utk_util_error INTO lx_error.
        message( text = lx_error->get_text( )
                 type = `W` ).
    ENDTRY.

  ENDMETHOD.

  METHOD su3_open.

    DATA lt_field TYPE /z2ui5/cl_cgui_popup=>ty_t_field.

    DATA temp58 TYPE /z2ui5/if_client=>ty_t_name_value.
    DATA ls_spa LIKE LINE OF temp58.
      DATA temp59 TYPE /z2ui5/cl_utk_pop_values=>ty_s_field.
    DATA temp60 TYPE /z2ui5/cl_utk_pop_values=>ty_s_field.
    DATA temp61 TYPE /z2ui5/cl_utk_pop_values=>ty_s_field.
    temp58 = /z2ui5/cl_cgui_memory=>spa_get( cgui_memory_ctx( ) ).
    LOOP AT temp58 INTO ls_spa.
      CLEAR temp59.
      temp59-name = ls_spa-n.
      temp59-text = ls_spa-n.
      temp59-value = ls_spa-v.
      INSERT temp59 INTO TABLE lt_field.
    ENDLOOP.
    " a parameter of its own - the ID and the value
    CLEAR temp60.
    temp60-name = `%NEW_ID`.
    temp60-text = 'New parameter ID'(056).
    INSERT temp60 INTO TABLE lt_field.
    CLEAR temp61.
    temp61-name = `%NEW_VALUE`.
    temp61-text = 'Value'(057).
    INSERT temp61 INTO TABLE lt_field.

    mv_cgui_pending_kind = cs_cgui_pending-su3.
    mv_cgui_nav = abap_true.
    client->nav_app_call( /z2ui5/cl_cgui_popup=>get_values(
        fields = lt_field
        title  = 'User parameters'(055)
        text   = 'An empty value deletes the parameter'(058) ) ).

  ENDMETHOD.

  METHOD su3_result.

    DATA lo_popup TYPE REF TO /z2ui5/cl_utk_pop_values.
        DATA lx_error TYPE REF TO /z2ui5/cx_utk_util_error.

    TRY.
        lo_popup ?= client->get_app_prev( ).
      CATCH cx_root.
        RETURN.
    ENDTRY.
    TRY.
        IF /z2ui5/cl_cgui_memory=>su3_result( ctx   = cgui_memory_ctx( )
                                             popup = lo_popup ) = abap_true.
          message( text = 'User parameters saved'(059)
                   type = `S` ).
        ENDIF.
      CATCH /z2ui5/cx_utk_util_error INTO lx_error.
        message( text = lx_error->get_text( )
                 type = `W` ).
    ENDTRY.

  ENDMETHOD.

  METHOD authority_check_customizing.

    result = abap_false.

  ENDMETHOD.

  METHOD spro_open.

    DATA lt_field TYPE /z2ui5/cl_cgui_popup=>ty_t_field.
    DATA temp62 TYPE /z2ui5/if_client=>ty_t_name_value.
    DATA ls_pair LIKE LINE OF temp62.
      DATA temp63 TYPE /z2ui5/cl_utk_pop_values=>ty_s_field.
    DATA temp64 TYPE /z2ui5/cl_utk_pop_values=>ty_s_field.
    DATA temp65 TYPE /z2ui5/cl_utk_pop_values=>ty_s_field.

    IF authority_check_customizing( ) = abap_false.
      message( text = 'You are not authorized to maintain the customizing'(063)
               type = `E` ).
      RETURN.
    ENDIF.
    " customizing is the installation's, not a browser's
    IF mo_cgui_store IS NOT BOUND.
      message( text = 'The customizing parameters need the variant table on the server'(064)
               type = `E` ).
      RETURN.
    ENDIF.

    temp62 = /z2ui5/cl_cgui_memory=>spa_pairs( mv_cgui_spa_cust ).
    LOOP AT temp62 INTO ls_pair.
      CLEAR temp63.
      temp63-name = ls_pair-n.
      temp63-text = ls_pair-n.
      temp63-value = ls_pair-v.
      INSERT temp63 INTO TABLE lt_field.
    ENDLOOP.
    CLEAR temp64.
    temp64-name = `%NEW_ID`.
    temp64-text = 'New parameter ID'(056).
    INSERT temp64 INTO TABLE lt_field.
    CLEAR temp65.
    temp65-name = `%NEW_VALUE`.
    temp65-text = 'Value'(057).
    INSERT temp65 INTO TABLE lt_field.

    mv_cgui_pending_kind = cs_cgui_pending-spro.
    mv_cgui_nav = abap_true.
    client->nav_app_call( /z2ui5/cl_cgui_popup=>get_values(
        fields = lt_field
        title  = 'Customizing parameters'(065)
        text   = 'For every user without a parameter of their own; an empty value deletes it'(066) ) ).

  ENDMETHOD.

  METHOD spro_result.

    DATA lo_popup TYPE REF TO /z2ui5/cl_utk_pop_values.
        DATA lx_error TYPE REF TO /z2ui5/cx_utk_util_error.

    TRY.
        lo_popup ?= client->get_app_prev( ).
      CATCH cx_root.
        RETURN.
    ENDTRY.
    IF authority_check_customizing( ) = abap_false.
      RETURN.
    ENDIF.
    TRY.
        IF /z2ui5/cl_cgui_memory=>spro_result( ctx   = cgui_memory_ctx( )
                                              popup = lo_popup ) = abap_true.
          message( text = 'Customizing parameters saved'(067)
                   type = `S` ).
        ENDIF.
      CATCH /z2ui5/cx_utk_util_error INTO lx_error.
        message( text = lx_error->get_text( )
                 type = `E` ).
    ENDTRY.

  ENDMETHOD.

  METHOD user_command.

    " the answer of a popup the run opened on the selection screen: the
    " rest of START-OF-SELECTION follows in at_user_command( )
    DATA lv_run_answer TYPE abap_bool.
    DATA temp4 TYPE xsdboolean.
      DATA lv_then LIKE mv_cgui_then.
    DATA ls_grid TYPE /z2ui5/if_cgui_gui=>ty_s_grid.
    DATA temp66 LIKE sy-subrc.
    DATA temp67 LIKE sy-subrc.
      DATA lv_opened TYPE abap_bool.
      DATA temp5 TYPE xsdboolean.
    temp4 = boolc( mv_cgui_pending_ucomm IS NOT INITIAL AND ucomm = mv_cgui_pending_ucomm
AND mv_cgui_screen = cs_cgui_screen-selection ).
    lv_run_answer = temp4.
    IF mv_cgui_pending_ucomm IS NOT INITIAL AND ucomm = mv_cgui_pending_ucomm.
      CLEAR mv_cgui_pending_ucomm.
    ENDIF.

    " the answer of a popup with then: its method, not at_user_command( )
    IF ucomm = cs_ucomm-popup_answer AND mv_cgui_then IS NOT INITIAL.
      lv_then = mv_cgui_then.
      CLEAR mv_cgui_then.
      TRY.
          CALL METHOD (lv_then)
            EXPORTING
              answer = popup_answer( ).
        CATCH cx_sy_dyn_call_error.
          message( text = replace( val  = 'No public method &1( answer ) for the popup'(061)
                                   sub  = `&1`
                                   with = lv_then )
                   type = `E` ).
          RETURN.
      ENDTRY.
      IF lv_run_answer = abap_true.
        run_answer_output( ).
      ENDIF.
      RETURN.
    ENDIF.

    " a function of the toolbar of a grid: its event user_command
    READ TABLE mt_cgui_grid INTO ls_grid WITH KEY id = mv_cgui_grid.
    IF sy-subrc = 0.
      temp67 = sy-subrc.
      READ TABLE ls_grid-functions WITH KEY fcode = ucomm TRANSPORTING NO FIELDS.
      temp66 = sy-subrc.
      sy-subrc = temp67.
    ENDIF.
    IF sy-subrc = 0 AND temp66 = 0.
      gui_event( id    = mv_cgui_grid
                 event = `USER_COMMAND`
                 value = ucomm ).
    " a function on a dynpro is its PAI
    ELSEIF mv_cgui_screen = cs_cgui_screen-dynpro.
      on_dynpro_command( ucomm ).
    " AT USER-COMMAND on a list: what it writes is the next list level,
    " opened by its first output - Back returns to the list shown now
    ELSEIF mv_cgui_screen = cs_cgui_screen-output.
      mv_cgui_level_new = abap_true.
      mv_cgui_on_command = abap_true.
      at_user_command( ucomm ).
      mv_cgui_on_command = abap_false.
      temp5 = boolc( mv_cgui_level_new = abap_false ).
      lv_opened = temp5.
      mv_cgui_level_new = abap_false.
      IF lv_opened = abap_true OR mv_cgui_screen <> cs_cgui_screen-output.
        level_settle( ).
      ENDIF.
    ELSE.
      at_user_command( ucomm ).
      IF lv_run_answer = abap_true.
        run_answer_output( ).
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD run_answer_output.

    " the rest of START-OF-SELECTION ran after the answer or the dynpro:
    " END-OF-SELECTION and the list - unless it waits for the next one
    IF mv_cgui_run_wait = abap_true.
      IF mv_cgui_screen <> cs_cgui_screen-selection OR run_waits( ) = abap_true.
        RETURN.
      ENDIF.
      mv_cgui_run_wait = abap_false.
      run_done( run( end = abap_true ) ).
      RETURN.
    ENDIF.

    IF mv_cgui_nav = abap_false
        AND ( mo_cgui_alv IS BOUND OR mo_cgui_tree IS BOUND OR /z2ui5/cl_cgui_view=>on_list( gui_ctx( ) ) = abap_true
           OR ( mo_cgui_list IS BOUND AND mo_cgui_list->has_content( ) = abap_true ) ).
      mv_cgui_screen = cs_cgui_screen-output.
    ENDIF.

  ENDMETHOD.

  METHOD cgui_popup_event.
    DATA temp68 TYPE string.

    CLEAR mv_cgui_then.
    IF then IS INITIAL.
      result = ucomm.
      RETURN.
    ENDIF.
    temp68 = then.
    mv_cgui_then = to_upper( condense( temp68 ) ).
    result = cs_ucomm-popup_answer.

  ENDMETHOD.

  METHOD set_catalog.

    mo_cgui_catalog = val.

  ENDMETHOD.

  METHOD cgui_okcode_execute.

    DATA temp69 TYPE string.
    DATA lv_code TYPE string.
    DATA ls_okcode TYPE /z2ui5/cl_cgui_command=>ty_s_okcode.
    temp69 = val.
    lv_code = condense( temp69 ).
    CLEAR mv_cgui_okcode.
    IF lv_code IS INITIAL.
      RETURN.
    ENDIF.
    ls_okcode = /z2ui5/cl_cgui_command=>okcode_parse( code    = lv_code
                                                           key     = cgui_variant_key( )
                                                           catalog = mo_cgui_catalog ).

    CASE ls_okcode-kind.
      WHEN /z2ui5/cl_cgui_command=>cs_okcode-start.
        " /nSU3 and /nSPRO are popups of this report
        IF ls_okcode-code(1) = `/` AND ls_okcode-target = `SU3`.
          su3_open( ).
        ELSEIF ls_okcode-code(1) = `/` AND ls_okcode-target = `SPRO`.
          spro_open( ).
        ELSE.
          okcode_start( code       = ls_okcode-target
                        new_window = abap_false ).
        ENDIF.
        RETURN.
      WHEN /z2ui5/cl_cgui_command=>cs_okcode-start_new.
        okcode_start( code       = ls_okcode-target
                      new_window = abap_true ).
        RETURN.
      WHEN /z2ui5/cl_cgui_command=>cs_okcode-unknown.
        message( text = replace( val  = 'Command &1 is not supported'(050)
                                 sub  = `&1`
                                 with = lv_code )
                 type = `E` ).
        RETURN.
    ENDCASE.

    " an OK code of the screen - the standard ones of the SAP GUI first
    CASE ls_okcode-code.
      WHEN `ONLI` OR `F8`.
        IF mv_cgui_screen = cs_cgui_screen-selection.
          on_execute( ).
        ENDIF.
      WHEN `BACK` OR `%EX` OR `RW` OR `F3`.
        on_back( ).
      WHEN `PRI`.
        IF mv_cgui_screen = cs_cgui_screen-output.
          on_print( ).
        ENDIF.
      WHEN `SU3`.
        su3_open( ).
      WHEN `SPRO`.
        spro_open( ).
      WHEN OTHERS.
        user_command( ls_okcode-code ).
    ENDCASE.

  ENDMETHOD.

  METHOD okcode_start.

    DATA lo_app TYPE REF TO /z2ui5/cl_cgui_report.

    " a report class - nothing else starts from the command field; created
    " also for a new tab: what is no report fails here, not there
    DATA ls_start TYPE /z2ui5/cl_cgui_command=>ty_s_start.
    DATA temp70 TYPE string_table.
    ls_start = /z2ui5/cl_cgui_command=>start_resolve( code    = code
                                                           catalog = mo_cgui_catalog ).
    lo_app ?= ls_start-app.
    IF lo_app IS NOT BOUND.
      message( text = replace( val  = 'Transaction &1 does not exist'(051)
                               sub  = `&1`
                               with = code )
               type = `E` ).
      RETURN.
    ENDIF.

    IF new_window = abap_false.
      IF ls_start-variant IS NOT INITIAL.
        lo_app->mv_cgui_variant_start = ls_start-variant.
      ENDIF.
      lo_app->mv_cgui_called = abap_true.
      mv_cgui_nav = abap_true.
      client->nav_app_call( lo_app ).
      RETURN.
    ENDIF.

    " a new browser tab: the URL of this one with the other app to start
    CLEAR temp70.
    INSERT /z2ui5/cl_cgui_command=>start_url( client = client
report = ls_start-report
variant = ls_start-variant ) INTO TABLE temp70.
    client->follow_up_action( val   = client->cs_event-open_new_tab
                              t_arg = temp70 ).

  ENDMETHOD.

  METHOD palette_open.

    DATA lt_row TYPE /z2ui5/cl_cgui_command=>ty_t_palette.
    lt_row = /z2ui5/cl_cgui_command=>palette_rows( cgui_command_ctx( ) ).
    mv_cgui_pending_kind = cs_cgui_pending-palette.
    mv_cgui_nav = abap_true.
    client->nav_app_call( /z2ui5/cl_cgui_popup=>select( tab   = lt_row
                                                         title = 'Commands'(053) ) ).

  ENDMETHOD.

  METHOD palette_result.

    FIELD-SYMBOLS <row> TYPE /z2ui5/cl_cgui_command=>ty_s_palette.
    DATA lo_popup TYPE REF TO /z2ui5/cl_utk_pop_select.
    DATA lr_row TYPE REF TO data.

    TRY.
        lo_popup ?= client->get_app_prev( ).
      CATCH cx_root.
        RETURN.
    ENDTRY.
    IF lo_popup->result( )-check_confirmed = abap_false OR lo_popup->result( )-row IS NOT BOUND.
      RETURN.
    ENDIF.
    lr_row = lo_popup->result( )-row.
    ASSIGN lr_row->* TO <row>.
    cgui_okcode_execute( <row>-command ).

  ENDMETHOD.

  METHOD set_job.

    mo_cgui_job = val.

  ENDMETHOD.

  METHOD on_background.

    DATA lt_name TYPE string_table.
    DATA temp72 LIKE LINE OF mt_cgui_field.
    DATA lr_field LIKE REF TO temp72.
    DATA lv_job TYPE string.
    DATA lv_error TYPE string.

    CLEAR mt_cgui_run_msg.
    IF check_screen( ) = abap_false.
      RETURN.
    ENDIF.
    memory_id_store( ).
    /z2ui5/cl_cgui_memory=>history_store( cgui_memory_ctx( ) ).

    LOOP AT mt_cgui_field REFERENCE INTO lr_field.
      INSERT lr_field->name INTO TABLE lt_name.
    ENDLOOP.
    mo_cgui_job->schedule( EXPORTING report = cl_abap_typedescr=>describe_by_object_ref( me )->get_relative_name( )
                                     title  = mv_cgui_title
                                     values = /z2ui5/cl_cgui_variant=>values_get( app   = me
                                                                                 names = lt_name )
                           IMPORTING job    = lv_job
                                     error  = lv_error ).
    IF lv_error IS NOT INITIAL.
      message( text = lv_error
               type = `E` ).
      RETURN.
    ENDIF.
    message( text = replace( val  = 'Background job &1 scheduled'(048)
                             sub  = `&1`
                             with = lv_job )
             type = `S` ).

  ENDMETHOD.

  METHOD fresh_keep.

    DATA lr_copy TYPE REF TO data.
    DATA lo_me   TYPE REF TO object.
    " unbound - only its type is read: a namespace rename rewrites the
    " reference, never a literal naming the class
    DATA lo_report TYPE REF TO /z2ui5/cl_cgui_report.
    FIELD-SYMBOLS <attri> TYPE any.
    FIELD-SYMBOLS <copy>  TYPE any.
    DATA temp73 TYPE REF TO cl_abap_classdescr.
    DATA temp14 TYPE REF TO cl_abap_refdescr.
    DATA lo_base LIKE temp73.
    DATA temp74 TYPE REF TO cl_abap_classdescr.
    DATA lo_class LIKE temp74.
    DATA temp75 LIKE LINE OF lo_class->attributes.
    DATA lr_attri LIKE REF TO temp75.
      DATA temp76 LIKE sy-subrc.
      DATA temp77 TYPE ty_s_cgui_fresh.
      DATA ls_fresh LIKE temp77.

    CLEAR mt_cgui_fresh.
    IF mv_cgui_fresh_off = abap_true.
      RETURN.
    ENDIF.
    " the attributes of the runtime are not the report's data
    temp14 ?= cl_abap_typedescr=>describe_by_data( lo_report ).
    temp73 ?= temp14->get_referenced_type( ).
    lo_base = temp73.
    temp74 ?= cl_abap_typedescr=>describe_by_object_ref( me ).
    lo_class = temp74.
    lo_me = me.
    LOOP AT lo_class->attributes REFERENCE INTO lr_attri
         WHERE visibility = cl_abap_classdescr=>public AND is_constant = abap_false AND is_class = abap_false.
      READ TABLE lo_base->attributes WITH KEY name = lr_attri->name TRANSPORTING NO FIELDS.
      temp76 = sy-subrc.
      IF temp76 = 0.
        CONTINUE.
      ENDIF.
      " a READ-ONLY attribute of the report is the report's to write: this
      " class is not the one that declares it, and the restore that wrote
      " it by name ended in MOVE_TO_LIT_NOTALLOWED_NODATA on a system (the
      " transpiled runtime knows no write protection)
      IF lr_attri->is_read_only = abap_true.
        CONTINUE.
      ENDIF.
      UNASSIGN <attri>.
      ASSIGN lo_me->(lr_attri->name) TO <attri>.
      IF <attri> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.
      " a reference as the reference it is - an object of the report stays
      " that object; CREATE DATA LIKE does not take a bound one everywhere
      CLEAR temp77.
      temp77-name = lr_attri->name.
      temp77-kind = lr_attri->type_kind.
      ls_fresh = temp77.
      CASE lr_attri->type_kind.
        WHEN cl_abap_typedescr=>typekind_oref.
          ls_fresh-obj = <attri>.
        WHEN cl_abap_typedescr=>typekind_dref.
          ls_fresh-dref = <attri>.
        WHEN OTHERS.
          " as text: the attribute gives the type back when it is restored.
          " What does not serialize - a structure with an object in it -
          " stays a copy behind a reference, as far as that goes
          TRY.
              ls_fresh-xml = /z2ui5/cl_utk_util_context=>xml_stringify( <attri> ).
              ls_fresh-as_xml = abap_true.
            CATCH cx_root.
              CREATE DATA lr_copy LIKE <attri>.
              ASSIGN lr_copy->* TO <copy>.
              <copy> = <attri>.
              ls_fresh-value = lr_copy.
          ENDTRY.
      ENDCASE.
      INSERT ls_fresh INTO TABLE mt_cgui_fresh.
    ENDLOOP.

  ENDMETHOD.

  METHOD fresh_restart.

    DATA lt_screen TYPE ty_t_cgui_fresh.
    DATA lr_copy   TYPE REF TO data.
    DATA lo_me     TYPE REF TO object.
    FIELD-SYMBOLS <attri> TYPE any.
    FIELD-SYMBOLS <copy>  TYPE any.
    DATA lt_field TYPE /z2ui5/cl_cgui_selscreen=>ty_t_field.
    DATA temp78 LIKE LINE OF lt_field.
    DATA lr_field LIKE REF TO temp78.
      DATA temp79 TYPE /z2ui5/cl_cgui_report=>ty_s_cgui_fresh.
    DATA ls_fresh LIKE LINE OF mt_cgui_fresh.
    DATA ls_screen LIKE LINE OF lt_screen.

    IF mv_cgui_fresh_off = abap_true OR mt_cgui_fresh IS INITIAL.
      RETURN.
    ENDIF.
    lo_me = me.
    " the input of the selection screen survives the restart - its fields,
    " not those of a dynpro shown last
    lt_field = screen_fields( ).
    LOOP AT lt_field REFERENCE INTO lr_field.
      UNASSIGN <attri>.
      ASSIGN lo_me->(lr_field->name) TO <attri>.
      IF <attri> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.
      CREATE DATA lr_copy LIKE <attri>.
      ASSIGN lr_copy->* TO <copy>.
      <copy> = <attri>.
      CLEAR temp79.
      temp79-name = lr_field->name.
      temp79-value = lr_copy.
      INSERT temp79 INTO TABLE lt_screen.
    ENDLOOP.
    " the data as initialization( ) left it, then initialization( ) again
    LOOP AT mt_cgui_fresh INTO ls_fresh.
      UNASSIGN <attri>.
      ASSIGN lo_me->(ls_fresh-name) TO <attri>.
      IF <attri> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.
      CASE ls_fresh-kind.
        WHEN cl_abap_typedescr=>typekind_oref.
          <attri> ?= ls_fresh-obj.
        WHEN cl_abap_typedescr=>typekind_dref.
          <attri> = ls_fresh-dref.
        WHEN OTHERS.
          IF ls_fresh-as_xml = abap_true.
            " cleared first: what the document leaves out - an empty table -
            " is not written by every runtime
            CLEAR <attri>.
            TRY.
                /z2ui5/cl_utk_util_context=>xml_parse( EXPORTING xml = ls_fresh-xml
                                                      IMPORTING any = <attri> ).
              CATCH cx_root ##NO_HANDLER.
                " a copy that no longer fits its attribute - the value stays
            ENDTRY.
          ELSEIF ls_fresh-value IS BOUND.
            ASSIGN ls_fresh-value->* TO <copy>.
            <attri> = <copy>.
          ENDIF.
      ENDCASE.
    ENDLOOP.
    initialization( ).
    LOOP AT lt_screen INTO ls_screen.
      ASSIGN lo_me->(ls_screen-name) TO <attri>.
      ASSIGN ls_screen-value->* TO <copy>.
      <attri> = <copy>.
    ENDLOOP.

  ENDMETHOD.

  METHOD set_draft.

    mv_cgui_draft = val.

  ENDMETHOD.

  METHOD draft_keep.
        DATA lx_error TYPE REF TO /z2ui5/cx_utk_util_error.

    TRY.
        /z2ui5/cl_cgui_memory=>draft_keep( cgui_memory_ctx( ) ).
      CATCH /z2ui5/cx_utk_util_error INTO lx_error.
        message( text = lx_error->get_text( )
                 type = `E` ).
    ENDTRY.

  ENDMETHOD.

  METHOD draft_restore.

    IF /z2ui5/cl_cgui_memory=>draft_restore( ctx    = cgui_memory_ctx( )
                                            fields = screen_fields( ) ) = abap_true.
      message( 'Your entries that were not executed are back as a draft'(070) ).
    ENDIF.

  ENDMETHOD.

  METHOD draft_drop.
        DATA lx_error TYPE REF TO /z2ui5/cx_utk_util_error.

    TRY.
        /z2ui5/cl_cgui_memory=>draft_drop( cgui_memory_ctx( ) ).
      CATCH /z2ui5/cx_utk_util_error INTO lx_error.
        message( text = lx_error->get_text( )
                 type = `E` ).
    ENDTRY.

  ENDMETHOD.

  METHOD draft_discard.

    FIELD-SYMBOLS <field_val> TYPE any.
    DATA temp80 LIKE LINE OF mt_cgui_field.
    DATA lr_field LIKE REF TO temp80.
      DATA lr_val TYPE REF TO data.

    draft_drop( ).
    LOOP AT mt_cgui_field REFERENCE INTO lr_field.
      lr_val = attri_assign( lr_field->name ).
      IF lr_val IS BOUND.
        ASSIGN lr_val->* TO <field_val>.
        CLEAR <field_val>.
      ENDIF.
    ENDLOOP.
    initialization( ).
    " what initialization( ) set is no draft
    draft_keep( ).
    draft_drop( ).

  ENDMETHOD.

  METHOD set_prefill_last.

    mv_cgui_prefill = val.

  ENDMETHOD.

  METHOD on_storage_loaded.

    " the storage controls have put what the browser holds into
    " mv_cgui_variants and mv_cgui_spa: the parameter IDs fill empty fields,
    " then the last entries (set_prefill_last( )), the start variant
    " overwrites them, the URL wins over both
    /z2ui5/cl_cgui_memory=>memory_id_apply( cgui_memory_ctx( ) ).
    IF mv_cgui_prefill = abap_true.
      /z2ui5/cl_cgui_memory=>history_apply( cgui_memory_ctx( ) ).
    ENDIF.
    " a draft wins over the last entries, the start variant over the draft
    " (a server store has it from on_init( ))
    IF mv_cgui_draft = abap_true AND mo_cgui_store IS NOT BOUND AND mv_cgui_variant_start IS INITIAL.
      draft_restore( ).
    ENDIF.

    IF mv_cgui_variant_start IS NOT INITIAL.
      variant_start_apply( ).
      /z2ui5/cl_cgui_command=>url_values_apply( cgui_command_ctx( ) ).
    ENDIF.

    auto_execute( ).

  ENDMETHOD.

  METHOD variant_start_apply.

    DATA lv_start LIKE mv_cgui_variant_start.
    lv_start = mv_cgui_variant_start.
    CLEAR mv_cgui_variant_start.
    IF /z2ui5/cl_cgui_memory=>variant_apply( ctx    = cgui_memory_ctx( )
                                            fields = screen_fields( )
                                            name   = lv_start ) = abap_false AND mv_cgui_variant_url = abap_true.
      message( text = replace( val  = 'Variant &1 does not exist'(002)
                               sub  = `&1`
                               with = lv_start )
               type = `W` ).
    ENDIF.

  ENDMETHOD.

  METHOD auto_execute.

    IF mv_cgui_auto_exec = abap_false.
      RETURN.
    ENDIF.
    CLEAR: mv_cgui_auto_exec, mv_cgui_variant_start.
    mv_cgui_skipped = abap_true.
    on_execute( ).

  ENDMETHOD.

  METHOD variant_popup.

    DATA lt_row TYPE ty_t_variant_row.

    DATA lt_variant TYPE /z2ui5/cl_cgui_variant=>ty_t_variant.
      DATA temp81 TYPE /z2ui5/cl_cgui_variant=>ty_s_variant.
      DATA temp82 TYPE /z2ui5/cl_utk_var_store=>ty_s_variant.
    DATA temp83 LIKE LINE OF lt_variant.
    DATA lr_variant LIKE REF TO temp83.
      DATA temp84 TYPE /z2ui5/cl_cgui_report=>ty_s_variant_row.
      DATA temp15 TYPE /z2ui5/cl_cgui_report=>ty_s_variant_row-values.
    DATA temp85 TYPE string.
    lt_variant = /z2ui5/cl_cgui_memory=>variant_catalog( cgui_memory_ctx( ) ).
    " a draft is no variant to pick or save over
    DELETE lt_variant WHERE name CP `%DRAFT_*`.

    IF kind = cs_cgui_pending-variant_save.
      CLEAR temp81.
      READ TABLE lt_variant INTO temp82 WITH KEY name = mv_cgui_variant.
      IF sy-subrc = 0.
        temp81 = temp82.
      ENDIF.
      variant_popup_save( temp81 ).
      RETURN.
    ENDIF.

    " the layouts of the ALV are kept as variants too - they are none
    DELETE lt_variant WHERE name CP '##*'.
    IF lt_variant IS INITIAL.
      message( text = 'No variants saved for this report yet'(015)
               type = `I` ).
      RETURN.
    ENDIF.

    LOOP AT lt_variant REFERENCE INTO lr_variant.
      CLEAR temp84.
      temp84-variant = lr_variant->name.
      IF lr_variant->owner IS NOT INITIAL.
        temp15 = |{ lr_variant->text } ({ lr_variant->owner })|.
      ELSE.
        temp15 = lr_variant->text.
      ENDIF.
      temp84-values = temp15.
      INSERT temp84 INTO TABLE lt_row.
    ENDLOOP.

    mv_cgui_pending_kind = kind.
    mv_cgui_nav = abap_true.
    IF kind = cs_cgui_pending-variant_delete.
      temp85 = 'Delete Variant'(007).
    ELSE.
      temp85 = 'Get Variant'(016).
    ENDIF.
    client->nav_app_call( /z2ui5/cl_cgui_popup=>select(
        tab   = lt_row
        title = temp85 ) ).

  ENDMETHOD.

  METHOD variant_popup_save.

    DATA lt_field TYPE /z2ui5/cl_cgui_popup=>ty_t_field.
    DATA lt_listbox TYPE /z2ui5/cl_cgui_popup=>ty_t_listbox.

    " the name, the sharing of a server store, and a dynamic date for
    " every date of the screen
    DATA temp86 TYPE /z2ui5/cl_utk_pop_values=>ty_s_field.
    DATA temp16 TYPE /z2ui5/cl_utk_pop_values=>ty_s_field-text.
      DATA temp87 TYPE /z2ui5/cl_utk_pop_values=>ty_s_field.
      DATA temp17 TYPE /z2ui5/cl_utk_pop_values=>ty_s_field-text.
      DATA temp88 TYPE /z2ui5/cl_utk_pop_values=>ty_s_field.
      DATA temp18 TYPE /z2ui5/cl_utk_pop_values=>ty_s_field-text.
    DATA temp89 TYPE /z2ui5/cl_utk_pop_values=>ty_s_field.
    DATA temp19 TYPE /z2ui5/cl_utk_pop_values=>ty_s_field-text.
    DATA temp90 TYPE /z2ui5/cl_utk_pop_values=>ty_s_field.
    DATA temp20 TYPE /z2ui5/cl_utk_pop_values=>ty_s_field-text.
    DATA temp91 LIKE LINE OF mt_cgui_field.
    DATA lr_attr LIKE REF TO temp91.
      DATA temp92 TYPE /z2ui5/cl_utk_pop_values=>ty_s_listbox.
      DATA temp21 TYPE /z2ui5/cl_utk_pop_values=>ty_s_listbox-text.
      DATA temp93 TYPE /z2ui5/cl_utk_pop_values=>ty_s_listbox.
      DATA temp22 TYPE /z2ui5/cl_utk_pop_values=>ty_s_listbox-text.
    DATA temp94 TYPE string.
    CLEAR temp86.
    temp86-name = `NAME`.
    temp16 = 'Variant name'(009).
    temp86-text = temp16.
    temp86-value = mv_cgui_variant.
    temp86-required = abap_true.
    INSERT temp86 INTO TABLE lt_field.
    IF mo_cgui_store IS BOUND AND mo_cgui_store->check_sharing( ) = abap_true.
      CLEAR temp87.
      temp87-name = `SHARED`.
      temp17 = 'Shared with all users'(010).
      temp87-text = temp17.
      temp87-kind = /z2ui5/cl_cgui_popup=>cs_kind-checkbox.
      temp87-flag = current-shared.
      INSERT temp87 INTO TABLE lt_field.
      CLEAR temp88.
      temp88-name = `PROTECTED`.
      temp18 = 'Protected - only I change it'(011).
      temp88-text = temp18.
      temp88-kind = /z2ui5/cl_cgui_popup=>cs_kind-checkbox.
      temp88-flag = current-protected.
      INSERT temp88 INTO TABLE lt_field.
    ENDIF.
    " the variant attributes: fields protected or hidden
    CLEAR temp89.
    temp89-name = `PROTECT`.
    temp19 = 'Protected fields'(038).
    temp89-text = temp19.
    temp89-kind = /z2ui5/cl_cgui_popup=>cs_kind-multi.
    temp89-keys = current-protect.
    INSERT temp89 INTO TABLE lt_field.
    CLEAR temp90.
    temp90-name = `HIDE`.
    temp20 = 'Hidden fields'(039).
    temp90-text = temp20.
    temp90-kind = /z2ui5/cl_cgui_popup=>cs_kind-multi.
    temp90-keys = current-hide.
    INSERT temp90 INTO TABLE lt_field.
    LOOP AT mt_cgui_field REFERENCE INTO lr_attr WHERE no_display = abap_false AND name IS NOT INITIAL.
      CLEAR temp92.
      temp92-name = `PROTECT`.
      temp92-key = lr_attr->name.
      IF lr_attr->text IS NOT INITIAL.
        temp21 = lr_attr->text.
      ELSE.
        temp21 = lr_attr->name.
      ENDIF.
      temp92-text = temp21.
      INSERT temp92 INTO TABLE lt_listbox.
      CLEAR temp93.
      temp93-name = `HIDE`.
      temp93-key = lr_attr->name.
      IF lr_attr->text IS NOT INITIAL.
        temp22 = lr_attr->text.
      ELSE.
        temp22 = lr_attr->name.
      ENDIF.
      temp93-text = temp22.
      INSERT temp93 INTO TABLE lt_listbox.
    ENDLOOP.
    variant_popup_dynamic( EXPORTING current = current
                           CHANGING  fields  = lt_field
                                     listbox = lt_listbox ).

    mv_cgui_pending_kind = cs_cgui_pending-variant_save.
    mv_cgui_nav = abap_true.
    temp94 = 'Save as Variant'(014).
    client->nav_app_call( /z2ui5/cl_cgui_popup=>get_values( fields  = lt_field
                                                           listbox = lt_listbox
                                                           title   = temp94
                                                           event   = cs_ucomm-variant_saved ) ).

  ENDMETHOD.

  METHOD variant_popup_dynamic.

    DATA ls_old TYPE /z2ui5/cl_cgui_variant=>ty_s_value.
    FIELD-SYMBOLS <field_val> TYPE any.

    DATA lt_dynamic TYPE /z2ui5/cl_cgui_selscreen=>ty_t_value.
    DATA temp95 LIKE LINE OF mt_cgui_field.
    DATA lr_field LIKE REF TO temp95.
      DATA lr_val TYPE REF TO data.
      DATA lo_descr TYPE REF TO cl_abap_typedescr.
      DATA temp96 TYPE /z2ui5/cl_cgui_variant=>ty_s_value.
      DATA temp97 TYPE /z2ui5/cl_utk_var_store=>ty_s_value.
      DATA temp98 TYPE /z2ui5/cl_utk_pop_values=>ty_s_field.
        DATA temp99 TYPE /z2ui5/cl_utk_pop_values=>ty_s_field.
      DATA ls_dynamic LIKE LINE OF lt_dynamic.
        DATA temp100 TYPE /z2ui5/cl_utk_pop_values=>ty_s_listbox.
        DATA temp101 TYPE /z2ui5/cl_utk_pop_values=>ty_s_listbox.
    lt_dynamic = /z2ui5/cl_cgui_variant=>dynamic_values( ).
    LOOP AT mt_cgui_field REFERENCE INTO lr_field WHERE no_display = abap_false.
      lr_val = attri_assign( lr_field->name ).
      IF lr_val IS NOT BOUND.
        CONTINUE.
      ENDIF.
      ASSIGN lr_val->* TO <field_val>.
      lo_descr = /z2ui5/cl_utk_util_context=>rtti_get_value_descr( <field_val> ).
      IF lo_descr IS NOT BOUND OR lo_descr->type_kind <> cl_abap_typedescr=>typekind_date.
        CONTINUE.
      ENDIF.
      CLEAR temp96.
      READ TABLE current-values INTO temp97 WITH KEY name = lr_field->name.
      IF sy-subrc = 0.
        temp96 = temp97.
      ENDIF.
      ls_old = temp96.
      CLEAR temp98.
      temp98-name = |DYN_{ lr_field->name }|.
      temp98-text = replace( val = 'Dynamic date &1'(012) sub = `&1` with = lr_field->text ).
      temp98-kind = /z2ui5/cl_cgui_popup=>cs_kind-listbox.
      temp98-value = ls_old-dynamic.
      INSERT temp98 INTO TABLE fields.
      IF lr_field->kind = /z2ui5/cl_cgui_selscreen=>cs_field_kind-select_option.
        CLEAR temp99.
        temp99-name = |DYNH_{ lr_field->name }|.
        temp99-text = replace( val = 'Dynamic date &1 (to)'(013) sub = `&1` with = lr_field->text ).
        temp99-kind = /z2ui5/cl_cgui_popup=>cs_kind-listbox.
        temp99-value = ls_old-dynamic_high.
        INSERT temp99 INTO TABLE fields.
      ENDIF.
      LOOP AT lt_dynamic INTO ls_dynamic.
        CLEAR temp100.
        temp100-name = |DYN_{ lr_field->name }|.
        temp100-key = ls_dynamic-key.
        temp100-text = ls_dynamic-text.
        INSERT temp100 INTO TABLE listbox.
        CLEAR temp101.
        temp101-name = |DYNH_{ lr_field->name }|.
        temp101-key = ls_dynamic-key.
        temp101-text = ls_dynamic-text.
        INSERT temp101 INTO TABLE listbox.
      ENDLOOP.
    ENDLOOP.


  ENDMETHOD.

  METHOD variant_selected.

    FIELD-SYMBOLS <row> TYPE ty_s_variant_row.
    DATA lo_popup TYPE REF TO /z2ui5/cl_utk_pop_select.
    DATA ls_result TYPE /z2ui5/cl_utk_pop_select=>ty_s_result.

    TRY.
        lo_popup ?= client->get_app_prev( ).
      CATCH cx_root.
        RETURN.
    ENDTRY.

    ls_result = lo_popup->result( ).
    IF ls_result-check_confirmed = abap_false OR ls_result-row IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN ls_result-row->* TO <row>.
    result = condense( <row>-variant ).

  ENDMETHOD.

  METHOD cgui_variant_save.
        DATA lv_name TYPE string.
        DATA lx_error TYPE REF TO /z2ui5/cx_utk_util_error.

    TRY.
        lv_name = /z2ui5/cl_cgui_memory=>variant_save( ctx   = cgui_memory_ctx( )
                                                            popup = popup ).
      CATCH /z2ui5/cx_utk_util_error INTO lx_error.
        message( text = lx_error->get_text( )
                 type = `E` ).
        RETURN.
    ENDTRY.
    message( replace( val  = 'Variant &1 saved'(018)
                      sub  = `&1`
                      with = lv_name ) ).

  ENDMETHOD.

  METHOD variant_delete.
        DATA lx_error TYPE REF TO /z2ui5/cx_utk_util_error.

    TRY.
        /z2ui5/cl_cgui_memory=>variant_delete( ctx  = cgui_memory_ctx( )
                                              name = name ).
      CATCH /z2ui5/cx_utk_util_error INTO lx_error.
        message( text = lx_error->get_text( )
                 type = `E` ).
        RETURN.
    ENDTRY.
    message( replace( val  = 'Variant &1 deleted'(019)
                      sub  = `&1`
                      with = name ) ).

  ENDMETHOD.

  METHOD cgui_variant_key.

    result = cl_abap_typedescr=>describe_by_object_ref( me )->get_relative_name( ).

  ENDMETHOD.

  METHOD cgui_memory_ctx.

    CLEAR result.
    result-app = me.
    result-client = client.
    result-store = mo_cgui_store.
    result-key = cgui_variant_key( ).
    result-batch = mv_cgui_batch.
    GET REFERENCE OF mt_cgui_field INTO result-fields.
    GET REFERENCE OF mv_cgui_variants INTO result-variants.
    GET REFERENCE OF mv_cgui_variant INTO result-variant.
    GET REFERENCE OF mv_cgui_variant_start INTO result-variant_start.
    GET REFERENCE OF mv_cgui_variant_url INTO result-variant_url.
    GET REFERENCE OF mt_cgui_var_protect INTO result-protect.
    GET REFERENCE OF mt_cgui_var_hide INTO result-hide.
    GET REFERENCE OF mv_cgui_spa INTO result-spa.
    GET REFERENCE OF mv_cgui_spa_cust INTO result-spa_cust.
    GET REFERENCE OF mt_cgui_spa_system INTO result-spa_system.
    GET REFERENCE OF mv_cgui_history INTO result-history.
    GET REFERENCE OF mv_cgui_draft_last INTO result-draft_last.
    GET REFERENCE OF mv_cgui_draft_restored INTO result-draft_restore.

  ENDMETHOD.

  METHOD cgui_command_ctx.
    DATA temp6 TYPE xsdboolean.
    DATA temp7 TYPE xsdboolean.

    CLEAR result.
    result-app = me.
    result-client = client.
    result-key = cgui_variant_key( ).
    result-catalog = mo_cgui_catalog.
    temp6 = boolc( mv_cgui_screen = cs_cgui_screen-selection ).
    result-selection = temp6.
    temp7 = boolc( mv_cgui_screen = cs_cgui_screen-output ).
    result-output = temp7.
    result-cmd_on = mv_cgui_cmd_on.
    GET REFERENCE OF mt_cgui_field INTO result-fields.
    GET REFERENCE OF mt_cgui_url INTO result-url.
    result-fkeys = mt_cgui_fkey.
    GET REFERENCE OF mt_cgui_gui INTO result-gui.
    result-pf_keys = mt_cgui_pf_keys.
    result-excl_out = mt_cgui_excl_out.

  ENDMETHOD.

  METHOD variant_from_url.

    result = /z2ui5/cl_cgui_command=>url_param( client = client
                                               name   = `VARIANT` ).

  ENDMETHOD.

  METHOD set_variant.

    DATA lv_name TYPE string.

    lv_name = name.
    mv_cgui_variant_url = abap_false.
    IF mv_cgui_variants IS INITIAL OR /z2ui5/cl_cgui_memory=>variant_apply( ctx    = cgui_memory_ctx( )
                                                                           fields = screen_fields( )
                                                                           name   = lv_name ) = abap_false.
      mv_cgui_variant_start = lv_name.
    ENDIF.

  ENDMETHOD.

  METHOD set_variant_store.
    DATA temp8 TYPE xsdboolean.

    mo_cgui_store = store.
    temp8 = boolc( store IS NOT BOUND ).
    mv_cgui_store_none = temp8.

  ENDMETHOD.

  METHOD set_layout_store.
    DATA temp9 TYPE xsdboolean.

    mo_cgui_lay_store = store.
    temp9 = boolc( store IS NOT BOUND ).
    mv_cgui_lay_none = temp9.

  ENDMETHOD.

  METHOD layout_store.

    IF mo_cgui_lay_store IS NOT BOUND AND mv_cgui_lay_none = abap_false.
      mo_cgui_lay_store = /z2ui5/cl_cgui_layout=>store( ).
    ENDIF.
    result = mo_cgui_lay_store.

  ENDMETHOD.

  METHOD cgui_layout_handle.

    DATA temp102 TYPE string.
    IF mv_cgui_alv_name IS NOT INITIAL.
      temp102 = to_upper( mv_cgui_alv_name ).
    ELSE.
      temp102 = `ALV`.
    ENDIF.
    result = temp102.

  ENDMETHOD.

  METHOD layout_store_change.
        DATA lx_error TYPE REF TO /z2ui5/cx_utk_util_error.

    TRY.
        IF delete = abap_true.
          layout_store( )->delete( app    = cgui_variant_key( )
                                   handle = cgui_layout_handle( )
                                   name   = layout-name ).
        ELSE.
          layout_store( )->save( app    = cgui_variant_key( )
                                 handle = cgui_layout_handle( )
                                 layout = layout ).
        ENDIF.
        result = abap_true.
      CATCH /z2ui5/cx_utk_util_error INTO lx_error.
        message( text = lx_error->get_text( )
                 type = `E` ).
    ENDTRY.

  ENDMETHOD.

  METHOD on_execute.

    run_done( run( ) ).

  ENDMETHOD.

  METHOD run_waits.

    DATA temp10 TYPE xsdboolean.
    temp10 = boolc( mv_cgui_screen = cs_cgui_screen-dynpro
OR ( mv_cgui_nav = abap_true
AND ( mv_cgui_pending_ucomm IS NOT INITIAL OR mv_cgui_pending_kind = cs_cgui_pending-screen ) ) ).
    result = temp10.

  ENDMETHOD.

  METHOD run_done.

    IF ok = abap_true.
      CLEAR mv_cgui_restart.
      mv_cgui_screen = cs_cgui_screen-output.
      IF mv_cgui_draft = abap_true.
        draft_drop( ).
      ENDIF.
    ELSEIF mv_cgui_skipped = abap_true.
      " a run without selection screen that stopped shows the screen
      mv_cgui_skipped = abap_false.
    ENDIF.
    restart_pending( ).

  ENDMETHOD.

  METHOD gui_release.

    TYPES temp5 TYPE STANDARD TABLE OF i WITH DEFAULT KEY.
DATA lt_dead TYPE temp5.

    FIELD-SYMBOLS <control> LIKE LINE OF mt_cgui_gui.
      DATA lv_id LIKE sy-tabix.
      FIELD-SYMBOLS <object> TYPE REF TO object.
    DATA lt_handler TYPE /z2ui5/if_cgui_gui=>ty_t_handler.
    DATA lv_before TYPE i.
    LOOP AT mt_cgui_gui ASSIGNING <control>.
      lv_id = sy-tabix.
      IF gui_alive( lv_id ) = abap_true.
        CONTINUE.
      ENDIF.
      READ TABLE mt_cgui_gui_obj ASSIGNING <object> INDEX lv_id.
      IF sy-subrc = 0 AND <object> IS BOUND.
        CLEAR <object>.
        INSERT lv_id INTO TABLE lt_dead.
      ENDIF.
      CLEAR: <control>-text, <control>-html, <control>-url, <control>-buttons.
    ENDLOOP.
    IF lt_dead IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT lt_dead INTO lv_id.
      DELETE mt_cgui_grid WHERE id = lv_id.
    ENDLOOP.
    " the handlers of the controls left - their objects once each again
    lt_handler = /z2ui5/if_cgui_gui~handlers_get( ).
    lv_before = lines( lt_handler ).
    LOOP AT lt_dead INTO lv_id.
      DELETE lt_handler WHERE id = lv_id.
    ENDLOOP.
    IF lines( lt_handler ) < lv_before.
      /z2ui5/if_cgui_gui~handlers_set( lt_handler ).
    ENDIF.

  ENDMETHOD.

  METHOD restart_pending.

    IF mv_cgui_restart = abap_false.
      RETURN.
    ENDIF.
    CLEAR: mv_cgui_restart, mv_cgui_run_wait.
    IF mv_cgui_screen <> cs_cgui_screen-selection.
      RETURN.
    ENDIF.
    " the classic report starts anew after its run: an E message, LEAVE
    " LIST-PROCESSING, an empty list, Back - what the run collected is gone
    output_clear( ).
    fresh_restart( ).

  ENDMETHOD.

  METHOD output_clear.
    FIELD-SYMBOLS <control> LIKE LINE OF mt_cgui_gui.

    CLEAR: mo_cgui_list, mo_cgui_tree, mt_cgui_tree_view, mt_cgui_list_input, mt_cgui_level,
           mr_cgui_alv_page, mt_cgui_alv_index, mt_cgui_alv_order,
           mv_cgui_window, mv_cgui_window_title, mv_cgui_window_cols, mv_cgui_window_lines,
           mt_cgui_pf, mt_cgui_pf_keys, mt_cgui_excl_out.
    " the controls of the list of the run before - the run creates its own
    LOOP AT mt_cgui_gui ASSIGNING <control> WHERE parent = 0 AND dynnr = `LIST`.
      <control>-freed = abap_true.
    ENDLOOP.
    " the ALV - unless a grid on a screen of the report shows it
    IF mv_cgui_grid IS INITIAL OR gui_alive( mv_cgui_grid ) = abap_false.
      CLEAR: mo_cgui_alv, mr_cgui_alv, mr_cgui_alv_box, mv_cgui_alv_name,
             mv_cgui_grid, mr_cgui_grid_fieldcat, mr_cgui_grid_layout.
    ENDIF.

  ENDMETHOD.

  METHOD check_screen.
    DATA temp11 TYPE xsdboolean.

    " the checks of the selection screen after Execute: required fields,
    " AT SELECTION-SCREEN ON field, AT SELECTION-SCREEN
    mv_cgui_stop = abap_false.

    IF authority_check( ) = abap_false.
      message( text = 'You are not authorized to run this report'(001)
               type = `E` ).
      RETURN.
    ENDIF.

    IF check_obligatory( ) = abap_false.
      RETURN.
    ENDIF.

    IF check_values( ) = abap_false.
      RETURN.
    ENDIF.

    IF check_events( ) = abap_false.
      RETURN.
    ENDIF.

    at_selection_screen( ).
    temp11 = boolc( mv_cgui_stop = abap_false ).
    result = temp11.

  ENDMETHOD.

  METHOD run.

    " a run that stops for a dialog (z2ui5_cx_cgui_stop) starts again from it
    mv_cgui_in_run = abap_true.
    TRY.
        IF end = abap_true.
          result = run_end( ).
        ELSE.
          result = run_steps( ).
        ENDIF.
      CATCH /z2ui5/cx_cgui_stop.
        mv_cgui_stop = abap_true.
    ENDTRY.
    mv_cgui_in_run = abap_false.

  ENDMETHOD.

  METHOD run_steps.

    CLEAR mt_cgui_run_msg.
    IF check_screen( ) = abap_false.
      RETURN.
    ENDIF.

    memory_id_store( ).
    /z2ui5/cl_cgui_memory=>history_store( cgui_memory_ctx( ) ).

    output_clear( ).
    CLEAR: mo_cgui_alv, mr_cgui_alv, mr_cgui_alv_box, mv_cgui_alv_name,
           mt_cgui_grid, mv_cgui_grid, mr_cgui_grid_fieldcat, mr_cgui_grid_layout,
           mv_cgui_pending_ucomm, mv_cgui_run_wait.
    mv_cgui_left = abap_false.
    " from here on a run that ends on the selection screen restarts the report
    mv_cgui_restart = abap_true.
    start_of_selection( ).
    " CALL SCREEN, a popup that answers with a user command: the dynpro or
    " the popup shows, the rest of the run follows when it returns
    IF mv_cgui_stop = abap_false AND mv_cgui_left = abap_false AND run_waits( ) = abap_true.
      mv_cgui_run_wait = abap_true.
      mv_cgui_restart = abap_false.
      RETURN.
    ENDIF.
    result = run_end( ).

  ENDMETHOD.

  METHOD run_end.

    mv_cgui_restart = abap_true.
    IF mv_cgui_stop = abap_true OR mv_cgui_left = abap_true.
      RETURN.
    ENDIF.
    end_of_selection( ).
    IF mv_cgui_stop = abap_true OR mv_cgui_left = abap_true.
      RETURN.
    ENDIF.
    IF mo_cgui_list IS BOUND.
      mo_cgui_list->footer_begin( ).
      cgui_end_of_page( ).
      mo_cgui_list->footer_end( ).
    ENDIF.

    IF mo_cgui_alv IS NOT BOUND AND mo_cgui_tree IS NOT BOUND AND /z2ui5/cl_cgui_view=>on_list( gui_ctx( ) ) = abap_false
        AND ( mo_cgui_list IS NOT BOUND OR mo_cgui_list->has_content( ) = abap_false ).
      message( 'List contains no data'(020) ).
      RETURN.
    ENDIF.

    result = abap_true.

  ENDMETHOD.

  METHOD cgui_run_in_background.

    FIELD-SYMBOLS <src> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.
    DATA temp103 LIKE LINE OF mt_cgui_field.
    DATA lr_field LIKE REF TO temp103.
      DATA temp12 TYPE xsdboolean.
    DATA lv_ok TYPE abap_bool.
    DATA temp104 LIKE LINE OF mt_cgui_run_msg.
    DATA lr_msg LIKE REF TO temp104.
      DATA temp105 TYPE /z2ui5/cl_cgui_report=>ty_s_cgui_message.
        DATA lt_lazy TYPE /z2ui5/cl_cgui_tree=>ty_t_key.
        DATA lv_lazy LIKE LINE OF lt_lazy.
      DATA lo_tree_list TYPE REF TO /z2ui5/cl_cgui_list.
      DATA temp106 TYPE string_table.
      DATA lv_tree_line LIKE LINE OF temp106.
        DATA temp107 TYPE string_table.
        DATA lv_list_line LIKE LINE OF temp107.
    DATA lr_src TYPE REF TO data.

    CLEAR: list, alv, alv_data, pdf, messages.
    cgui_roundtrip_start( ).
    mv_cgui_batch = abap_true.
    mv_cgui_screen = cs_cgui_screen-selection.
    mv_cgui_title = cl_abap_typedescr=>describe_by_object_ref( me )->get_relative_name( ).

    initialization( ).
    /z2ui5/cl_cgui_variant=>values_set( app    = me
                                       values = values ).
    mt_cgui_field = screen_fields( ).
    LOOP AT mt_cgui_field REFERENCE INTO lr_field.
      temp12 = boolc( lr_field->no_display = abap_false ).
      lr_field->shown = temp12.
    ENDLOOP.

    lv_ok = run( ).

    LOOP AT mt_cgui_run_msg REFERENCE INTO lr_msg.
      CLEAR temp105.
      temp105-type = lr_msg->type.
      temp105-text = lr_msg->text.
      INSERT temp105 INTO TABLE messages.
    ENDLOOP.
    IF lv_ok = abap_false.
      RETURN.
    ENDIF.

    " the tree as text in front of the list - the spool has no hierarchy
    IF mo_cgui_tree IS BOUND.
      " nobody opens a node in the background: the lazy ones are loaded
      " here, level by level - at most 50 levels deep
      DO 50 TIMES.
        lt_lazy = mo_cgui_tree->get_lazy_nodes( ).
        IF lt_lazy IS INITIAL.
          EXIT.
        ENDIF.
        LOOP AT lt_lazy INTO lv_lazy.
          mo_cgui_tree->set_loaded( lv_lazy ).
          tree_expand( lv_lazy ).
        ENDLOOP.
      ENDDO.
      mo_cgui_tree->expand_all( ).
      lo_tree_list = /z2ui5/cl_cgui_list=>factory( ).
      temp106 = mo_cgui_tree->to_text( ).
      LOOP AT temp106 INTO lv_tree_line.
        lo_tree_list->write( lv_tree_line )->new_line( ).
      ENDLOOP.
      IF mo_cgui_list IS BOUND.
        temp107 = mo_cgui_list->to_text( ).
        LOOP AT temp107 INTO lv_list_line.
          lo_tree_list->write( lv_list_line )->new_line( ).
        ENDLOOP.
      ENDIF.
      mo_cgui_list = lo_tree_list.
    ENDIF.
    list = mo_cgui_list.
    alv = mo_cgui_alv.
    pdf = /z2ui5/cl_cgui_pdf=>from_lines( lines = cgui_print_lines( )
                                         title = mv_cgui_title ).
    lr_src = cgui_alv_source( ).
    IF alv IS BOUND AND lr_src IS BOUND.
      ASSIGN lr_src->* TO <src>.
      CREATE DATA alv_data LIKE <src>.
      ASSIGN alv_data->* TO <tab>.
      <tab> = <src>.
    ENDIF.

  ENDMETHOD.

  METHOD check_values.

    FIELD-SYMBOLS <field_val> TYPE any.
    DATA temp108 LIKE LINE OF mt_cgui_field.
    DATA lr_field LIKE REF TO temp108.
      DATA lr_val TYPE REF TO data.

    result = abap_true.

    " VALUE CHECK - one message per field with a value that is not allowed
    LOOP AT mt_cgui_field REFERENCE INTO lr_field WHERE value_check = abap_true AND shown = abap_true.
      lr_val = attri_assign( lr_field->name ).
      IF lr_val IS NOT BOUND.
        CONTINUE.
      ENDIF.
      ASSIGN lr_val->* TO <field_val>.
      IF /z2ui5/cl_utk_util_context=>value_check( <field_val> ) = abap_false.
        message( text  = replace( val  = 'Enter an allowed value for &1'(035)
                                  sub  = `&1`
                                  with = lr_field->text )
                 type  = `E`
                 field = lr_field->name ).
        result = abap_false.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD check_events.

    DATA lt_shown TYPE /z2ui5/cl_cgui_selscreen=>ty_t_field.
    DATA ls_next  TYPE /z2ui5/cl_cgui_selscreen=>ty_s_field.

    DATA ls_shown LIKE LINE OF mt_cgui_field.
    DATA ls_field LIKE LINE OF lt_shown.
      DATA lv_index LIKE sy-tabix.
      DATA lv_block TYPE i.
        DATA lv_name TYPE string.
        FIELD-SYMBOLS <temp23> LIKE LINE OF ls_field-blocks.
        DATA temp24 LIKE sy-tabix.
        DATA temp109 LIKE sy-subrc.
        DATA temp110 LIKE sy-tabix.
        DATA ls_first LIKE LINE OF lt_shown.
          DATA temp111 LIKE sy-subrc.
          DATA temp112 LIKE sy-tabix.
    LOOP AT mt_cgui_field INTO ls_shown WHERE shown = abap_true.
      INSERT ls_shown INTO TABLE lt_shown.
    ENDLOOP.

    LOOP AT lt_shown INTO ls_field.
      lv_index = sy-tabix.
      mv_cgui_on_field = ls_field-name.
      at_selection_screen_on( ls_field-name ).
      CLEAR mv_cgui_on_field.
      IF mv_cgui_stop = abap_true.
        RETURN.
      ENDIF.

      CLEAR ls_next.
      READ TABLE lt_shown INTO ls_next INDEX lv_index + 1.

      " the blocks the field closes, the inner one first - a message belongs
      " to the first field of the block
      lv_block = lines( ls_field-blocks ).
      WHILE lv_block > 0.
        temp24 = sy-tabix.
        READ TABLE ls_field-blocks INDEX lv_block ASSIGNING <temp23>.
        sy-tabix = temp24.
        IF sy-subrc <> 0.
          ASSERT 1 = 0.
        ENDIF.
        lv_name = <temp23>.
        lv_block = lv_block - 1.
        temp110 = sy-tabix.
        READ TABLE ls_next-blocks WITH KEY table_line = lv_name TRANSPORTING NO FIELDS.
        temp109 = sy-subrc.
        sy-tabix = temp110.
        IF temp109 = 0.
          CONTINUE.
        ENDIF.
        LOOP AT lt_shown INTO ls_first.
          temp112 = sy-tabix.
          READ TABLE ls_first-blocks WITH KEY table_line = lv_name TRANSPORTING NO FIELDS.
          temp111 = sy-subrc.
          sy-tabix = temp112.
          IF temp111 = 0.
            EXIT.
          ENDIF.
        ENDLOOP.
        mv_cgui_on_field = ls_first-name.
        cgui_on_block( lv_name ).
        CLEAR mv_cgui_on_field.
        IF mv_cgui_stop = abap_true.
          RETURN.
        ENDIF.
      ENDWHILE.

      " the group the button closes - a message belongs to its first button
      IF ls_field-group IS NOT INITIAL AND ls_next-group <> ls_field-group.
        READ TABLE lt_shown INTO ls_first WITH KEY group = ls_field-group.
        mv_cgui_on_field = ls_first-name.
        cgui_on_radio( ls_field-group ).
        CLEAR mv_cgui_on_field.
        IF mv_cgui_stop = abap_true.
          RETURN.
        ENDIF.
      ENDIF.
    ENDLOOP.

    result = abap_true.

  ENDMETHOD.

  METHOD check_obligatory.

    " one message per empty required field, each at its field
    FIELD-SYMBOLS <field_val> TYPE any.
    DATA temp113 TYPE /z2ui5/cl_cgui_selscreen=>ty_t_field.
    DATA lt_field LIKE temp113.
    DATA temp114 LIKE LINE OF lt_field.
    DATA lr_field LIKE REF TO temp114.
      DATA lr_val TYPE REF TO data.

    result = abap_true.
    IF fields IS SUPPLIED.
      temp113 = fields.
    ELSE.
      temp113 = mt_cgui_field.
    ENDIF.
    lt_field = temp113.
    LOOP AT lt_field REFERENCE INTO lr_field WHERE obligatory = abap_true.
      lr_val = attri_assign( lr_field->name ).
      IF lr_val IS NOT BOUND.
        CONTINUE.
      ENDIF.
      ASSIGN lr_val->* TO <field_val>.
      IF <field_val> IS NOT INITIAL.
        CONTINUE.
      ENDIF.
      message( text  = replace( val  = 'Fill in the required field &1'(023)
                                sub  = `&1`
                                with = lr_field->text )
               type  = `E`
               field = lr_field->name ).
      result = abap_false.
    ENDLOOP.

  ENDMETHOD.

  METHOD on_range_popup.

    FIELD-SYMBOLS <range> TYPE STANDARD TABLE.

    DATA lr_range TYPE REF TO data.
    lr_range = attri_assign( field ).
    IF lr_range IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_range->* TO <range>.

    mv_cgui_range_field = field.
    range_popup_open( /z2ui5/cl_utk_pop_range=>rows_from_range( range   = <range>
                                                             control = range_setting( field )-control ) ).

  ENDMETHOD.

  METHOD range_popup_open.

    mv_cgui_pending_field = mv_cgui_range_field.
    mv_cgui_pending_kind = cs_cgui_pending-range.
    mv_cgui_nav = abap_true.
    client->nav_app_call( /z2ui5/cl_cgui_popup=>range( rows    = rows
                                                         setting = range_setting( mv_cgui_range_field )
                                                         error   = error ) ).

  ENDMETHOD.

  METHOD range_setting.

    FIELD-SYMBOLS <range> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <line>  TYPE any.
    FIELD-SYMBOLS <low>   TYPE any.
    DATA lr_line TYPE REF TO data.
    DATA lr_field TYPE REF TO /z2ui5/cl_cgui_selscreen=>ty_s_field.
    DATA lr_range TYPE REF TO data.

    result-control = /z2ui5/cl_utk_pop_range=>cs_control-input.
    READ TABLE mt_cgui_field REFERENCE INTO lr_field WITH KEY name = field.
    IF sy-subrc = 0.
      result-title        = lr_field->text.
      result-value_help   = lr_field->value_help.
      result-upper        = lr_field->upper.
      result-no_intervals = lr_field->no_intervals.
      result-max_length   = lr_field->max_length.
    ENDIF.

    " a date or a time gets its picker, as on the selection screen
    lr_range = attri_assign( field ).
    IF lr_range IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_range->* TO <range>.
    CREATE DATA lr_line LIKE LINE OF <range>.
    ASSIGN lr_line->* TO <line>.
    ASSIGN COMPONENT `LOW` OF STRUCTURE <line> TO <low>.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    CASE /z2ui5/cl_utk_util_context=>rtti_get_type_kind( <low> ).
      WHEN cl_abap_typedescr=>typekind_date.
        result-control = /z2ui5/cl_utk_pop_range=>cs_control-date.
      WHEN cl_abap_typedescr=>typekind_time.
        result-control = /z2ui5/cl_utk_pop_range=>cs_control-time.
    ENDCASE.

  ENDMETHOD.

  METHOD on_range_result.

    FIELD-SYMBOLS <range> TYPE STANDARD TABLE.
    DATA lo_popup TYPE REF TO /z2ui5/cl_utk_pop_range.
    DATA ls_result TYPE /z2ui5/cl_utk_pop_range=>ty_s_result.
    DATA lr_range TYPE REF TO data.
    DATA lr_before TYPE REF TO data.
    FIELD-SYMBOLS <before> TYPE STANDARD TABLE.
    DATA lv_error TYPE string.
      DATA ls_msg LIKE LINE OF mt_cgui_msg.

    TRY.
        lo_popup ?= client->get_app_prev( ).
      CATCH cx_root.
        RETURN.
    ENDTRY.

    ls_result = lo_popup->result( ).
    mv_cgui_range_field = field.

    IF ls_result-f4 = abap_true.
      mt_cgui_range_row  = ls_result-rows.
      mv_cgui_range_key  = ls_result-f4_key.
      mv_cgui_range_part = ls_result-f4_part.
      range_value_request( ).
      RETURN.
    ENDIF.

    IF ls_result-check_confirmed = abap_false.
      RETURN.
    ENDIF.

    lr_range = attri_assign( field ).
    IF lr_range IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_range->* TO <range>.

    CREATE DATA lr_before LIKE <range>.
    ASSIGN lr_before->* TO <before>.
    <before> = <range>.

    /z2ui5/cl_utk_pop_range=>rows_to_range( EXPORTING rows  = ls_result-rows
                                                     upper = range_setting( field )-upper
                                                     texts = /z2ui5/cl_cgui_popup=>range_texts( )
                                           IMPORTING error = lv_error
                                           CHANGING  range = <range> ).
    IF lv_error IS NOT INITIAL.
      " the user stays in the popup with what was entered
      range_popup_open( rows  = ls_result-rows
                        error = lv_error ).
      RETURN.
    ENDIF.

    " AT SELECTION-SCREEN ON END OF - an error opens the popup again
    mv_cgui_stop = abap_false.
    mv_cgui_on_field = field.
    cgui_on_end_of( field ).
    CLEAR mv_cgui_on_field.
    IF mv_cgui_stop = abap_true.
      mv_cgui_stop = abap_false.
      <range> = <before>.
      LOOP AT mt_cgui_msg INTO ls_msg WHERE type = `E` OR type = `A`.
        lv_error = ls_msg-text.
      ENDLOOP.
      range_popup_open( rows  = ls_result-rows
                        error = lv_error ).
    ENDIF.

  ENDMETHOD.

  METHOD range_value_request.

    FIELD-SYMBOLS <range>  TYPE STANDARD TABLE.
    FIELD-SYMBOLS <before> TYPE STANDARD TABLE.
    DATA lr_before TYPE REF TO data.

    DATA lr_range TYPE REF TO data.
      DATA lt_old TYPE /z2ui5/cl_utk_pop_range=>ty_t_row.
      DATA temp115 TYPE /z2ui5/cl_utk_pop_range=>ty_t_row.
      DATA ls_row LIKE LINE OF temp115.
        DATA temp116 LIKE sy-subrc.
    lr_range = attri_assign( mv_cgui_range_field ).
    IF lr_range IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_range->* TO <range>.
    CREATE DATA lr_before LIKE <range>.
    ASSIGN lr_before->* TO <before>.
    <before> = <range>.

    mv_cgui_range_f4 = abap_true.
    mv_cgui_value_field = mv_cgui_range_field.
    at_value_request( mv_cgui_range_field ).
    CLEAR mv_cgui_value_field.
    IF mv_cgui_nav = abap_true.
      " the value help is open - cgui_on_f4_result( ) goes on when it is back
      RETURN.
    ENDIF.
    mv_cgui_range_f4 = abap_false.

    " an at_value_request( ) that set the select-option itself: its new
    " lines become lines of the popup, the select-option stays as it was
    IF <range> <> <before>.
      lt_old = /z2ui5/cl_utk_pop_range=>rows_from_range( <before> ).
      temp115 = /z2ui5/cl_utk_pop_range=>rows_from_range( <range> ).
      LOOP AT temp115 INTO ls_row.
        READ TABLE lt_old WITH KEY sign = ls_row-sign option = ls_row-option low = ls_row-low high = ls_row-high TRANSPORTING NO FIELDS.
        temp116 = sy-subrc.
        IF NOT temp116 = 0.
          INSERT ls_row INTO TABLE mt_cgui_range_row.
        ENDIF.
      ENDLOOP.
      <range> = <before>.
    ENDIF.

    range_popup_open( mt_cgui_range_row ).

  ENDMETHOD.

  METHOD range_f4_values.

    FIELD-SYMBOLS <row>   TYPE any.
    FIELD-SYMBOLS <rows>  TYPE STANDARD TABLE.
    FIELD-SYMBOLS <value> TYPE any.
    DATA lt_value TYPE string_table.

    DATA ls_result TYPE /z2ui5/cl_utk_pop_select=>ty_s_result.
        DATA temp117 LIKE LINE OF lt_value.
    ls_result = popup->result( ).

    IF mv_cgui_range_key IS NOT INITIAL.
      IF ls_result-row IS NOT BOUND.
        RETURN.
      ENDIF.
      ASSIGN ls_result-row->* TO <row>.
      IF col IS INITIAL.
        ASSIGN COMPONENT 1 OF STRUCTURE <row> TO <value>.
      ELSE.
        ASSIGN COMPONENT col OF STRUCTURE <row> TO <value>.
      ENDIF.
      IF <value> IS ASSIGNED.
        /z2ui5/cl_utk_pop_range=>row_set_value( EXPORTING row_key = mv_cgui_range_key
                                                      part    = mv_cgui_range_part
                                                      value   = |{ <value> }|
                                            CHANGING  rows    = mt_cgui_range_row ).
      ENDIF.
      RETURN.
    ENDIF.

    IF ls_result-table IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN ls_result-table->* TO <rows>.
    LOOP AT <rows> ASSIGNING <row>.
      UNASSIGN <value>.
      IF col IS INITIAL.
        ASSIGN COMPONENT 1 OF STRUCTURE <row> TO <value>.
      ELSE.
        ASSIGN COMPONENT col OF STRUCTURE <row> TO <value>.
      ENDIF.
      IF <value> IS ASSIGNED.
        temp117 = |{ <value> }|.
        INSERT temp117 INTO TABLE lt_value.
      ENDIF.
    ENDLOOP.
    /z2ui5/cl_utk_pop_range=>rows_add_values( EXPORTING values = lt_value
                                          CHANGING  rows   = mt_cgui_range_row ).

  ENDMETHOD.

  METHOD cgui_on_f4_result.

    DATA lo_popup TYPE REF TO /z2ui5/cl_utk_pop_select.
    DATA ls_result TYPE /z2ui5/cl_utk_pop_select=>ty_s_result.
    DATA lr_field TYPE REF TO data.

    TRY.
        lo_popup ?= client->get_app_prev( ).
      CATCH cx_root.
        CLEAR lo_popup.
    ENDTRY.

    " F4 of the multiple selection - back into the popup, picked or not
    IF mv_cgui_range_f4 = abap_true.
      mv_cgui_range_f4 = abap_false.
      IF lo_popup IS BOUND AND lo_popup->result( )-check_confirmed = abap_true.
        range_f4_values( popup = lo_popup
                         col   = col ).
      ENDIF.
      range_popup_open( mt_cgui_range_row ).
      RETURN.
    ENDIF.

    IF lo_popup IS NOT BOUND.
      RETURN.
    ENDIF.
    ls_result = lo_popup->result( ).
    IF ls_result-check_confirmed = abap_false.
      RETURN.
    ENDIF.

    lr_field = attri_assign( field ).
    IF lr_field IS NOT BOUND.
      RETURN.
    ENDIF.

    IF cl_abap_typedescr=>describe_by_data_ref( lr_field )->kind <> cl_abap_typedescr=>kind_table.
      f4_result_value( field = lr_field
                       row   = ls_result-row
                       col   = col ).
    ELSEIF mv_cgui_pending_part = /z2ui5/cl_cgui_selscreen=>cs_part-high.
      " the upper limit: the first line becomes an interval up to the value
      CLEAR mv_cgui_pending_part.
      f4_result_high( range = lr_field
                      row   = ls_result-row
                      col   = col ).
    ELSE.
      f4_result_rows( range = lr_field
                      rows  = ls_result-table
                      col   = col ).
    ENDIF.

  ENDMETHOD.

  METHOD f4_row_value.

    FIELD-SYMBOLS <row>   TYPE any.
    FIELD-SYMBOLS <value> TYPE any.

    IF row IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN row->* TO <row>.
    IF col IS INITIAL.
      ASSIGN COMPONENT 1 OF STRUCTURE <row> TO <value>.
    ELSE.
      ASSIGN COMPONENT col OF STRUCTURE <row> TO <value>.
    ENDIF.
    IF <value> IS ASSIGNED.
      GET REFERENCE OF <value> INTO result.
    ENDIF.

  ENDMETHOD.

  METHOD f4_result_value.

    FIELD-SYMBOLS <value> TYPE any.
    FIELD-SYMBOLS <field> TYPE any.

    DATA lr_value TYPE REF TO data.
    lr_value = f4_row_value( row = row
                                   col = col ).
    IF lr_value IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_value->* TO <value>.
    ASSIGN field->* TO <field>.
    <field> = <value>.

  ENDMETHOD.

  METHOD f4_result_high.

    FIELD-SYMBOLS <value> TYPE any.
    FIELD-SYMBOLS <range> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <line>  TYPE any.
    FIELD-SYMBOLS <comp>  TYPE any.
    DATA lr_line TYPE REF TO data.

    DATA lr_value TYPE REF TO data.
    lr_value = f4_row_value( row = row
                                   col = col ).
    IF lr_value IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_value->* TO <value>.
    ASSIGN range->* TO <range>.
    READ TABLE <range> ASSIGNING <line> INDEX 1.
    IF sy-subrc <> 0.
      CREATE DATA lr_line LIKE LINE OF <range>.
      ASSIGN lr_line->* TO <line>.
      ASSIGN COMPONENT `SIGN` OF STRUCTURE <line> TO <comp>.
      <comp> = `I`.
      INSERT <line> INTO TABLE <range> ASSIGNING <line>.
    ENDIF.
    ASSIGN COMPONENT `OPTION` OF STRUCTURE <line> TO <comp>.
    <comp> = `BT`.
    ASSIGN COMPONENT `HIGH` OF STRUCTURE <line> TO <comp>.
    <comp> = <value>.

  ENDMETHOD.

  METHOD f4_result_rows.

    FIELD-SYMBOLS <row>   TYPE any.
    FIELD-SYMBOLS <rows>  TYPE STANDARD TABLE.
    FIELD-SYMBOLS <value> TYPE any.
    FIELD-SYMBOLS <range> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <line>  TYPE any.
    FIELD-SYMBOLS <keep>  TYPE STANDARD TABLE.
    FIELD-SYMBOLS <sign>  TYPE any.
    FIELD-SYMBOLS <opt>   TYPE any.
    DATA lr_keep TYPE REF TO data.
    DATA lr_row  TYPE REF TO data.
      DATA lr_value TYPE REF TO data.

    " a select-option - every row picked becomes a line I EQ. The value
    " help showed the lines I EQ as picked, so only they are replaced:
    " intervals, patterns and excluding lines stay
    IF rows IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN rows->* TO <rows>.
    ASSIGN range->* TO <range>.
    CREATE DATA lr_keep LIKE <range>.
    ASSIGN lr_keep->* TO <keep>.
    " empty - the transpiled runtime copies the rows along with LIKE
    CLEAR <keep>.
    LOOP AT <range> ASSIGNING <line>.
      UNASSIGN <sign>.
      ASSIGN COMPONENT `SIGN` OF STRUCTURE <line> TO <sign>.
      UNASSIGN <opt>.
      ASSIGN COMPONENT `OPTION` OF STRUCTURE <line> TO <opt>.
      IF <sign> IS ASSIGNED AND <opt> IS ASSIGNED AND <sign> = `I` AND <opt> = `EQ`.
        CONTINUE.
      ENDIF.
      INSERT <line> INTO TABLE <keep>.
    ENDLOOP.
    <range> = <keep>.

    LOOP AT <rows> ASSIGNING <row>.
      GET REFERENCE OF <row> INTO lr_row.
      lr_value = f4_row_value( row = lr_row
                                     col = col ).
      IF lr_value IS NOT BOUND.
        CONTINUE.
      ENDIF.
      ASSIGN lr_value->* TO <value>.
      /z2ui5/cl_utk_pop_range=>line_append( EXPORTING low   = <value>
                                        CHANGING  range = <range> ).
    ENDLOOP.

  ENDMETHOD.

  METHOD attri_assign.

    DATA lo_me TYPE REF TO object.
    FIELD-SYMBOLS <attri> TYPE any.

    lo_me = me.
    ASSIGN lo_me->(name) TO <attri>.
    IF <attri> IS ASSIGNED.
      GET REFERENCE OF <attri> INTO result.
    ENDIF.

  ENDMETHOD.

  METHOD write.

    " only what is passed goes on - the list takes FORMAT for the rest
    DATA lt_param TYPE abap_parmbind_tab.

    DATA temp118 TYPE REF TO data.
DATA temp25 TYPE abap_parmbind.
      DATA temp119 TYPE REF TO data.
DATA temp26 TYPE abap_parmbind.
      DATA temp120 TYPE REF TO data.
DATA temp27 TYPE abap_parmbind.
      DATA temp121 LIKE REF TO hotspot.
DATA temp28 TYPE abap_parmbind.
      DATA temp122 LIKE REF TO pos.
DATA temp29 TYPE abap_parmbind.
      DATA temp123 LIKE REF TO len.
DATA temp30 TYPE abap_parmbind.
      DATA temp124 LIKE REF TO intensified.
DATA temp31 TYPE abap_parmbind.
      DATA temp125 LIKE REF TO inverse.
DATA temp32 TYPE abap_parmbind.
      DATA temp126 LIKE REF TO input.
DATA temp33 TYPE abap_parmbind.
      DATA temp127 LIKE REF TO no_zero.
DATA temp34 TYPE abap_parmbind.
      DATA temp128 LIKE REF TO no_sign.
DATA temp35 TYPE abap_parmbind.
      DATA temp129 TYPE REF TO data.
DATA temp36 TYPE abap_parmbind.
      DATA temp130 TYPE REF TO data.
DATA temp37 TYPE abap_parmbind.
      DATA temp131 LIKE REF TO decimals.
DATA temp38 TYPE abap_parmbind.
      DATA temp132 TYPE REF TO data.
DATA temp39 TYPE abap_parmbind.
      DATA temp133 LIKE REF TO no_gap.
DATA temp40 TYPE abap_parmbind.
      DATA temp134 TYPE REF TO data.
DATA temp41 TYPE abap_parmbind.
      DATA temp135 LIKE REF TO no_grouping.
DATA temp42 TYPE abap_parmbind.
      DATA temp136 LIKE REF TO round.
DATA temp43 TYPE abap_parmbind.
      DATA temp137 TYPE REF TO data.
DATA temp44 TYPE abap_parmbind.
      DATA temp138 TYPE REF TO data.
DATA temp45 TYPE abap_parmbind.
      DATA temp139 TYPE REF TO data.
DATA temp46 TYPE abap_parmbind.
      DATA temp140 TYPE REF TO data.
DATA temp47 TYPE abap_parmbind.
      DATA temp141 TYPE REF TO data.
DATA temp48 TYPE abap_parmbind.
    DATA temp142 LIKE REF TO result.
DATA temp49 TYPE abap_parmbind.
    DATA lo_list TYPE REF TO /z2ui5/cl_cgui_list.
GET REFERENCE OF val INTO temp118.
CLEAR temp25.
temp25-name = `VAL`.
temp25-kind = cl_abap_objectdescr=>exporting.
temp25-value = temp118.
INSERT temp25 INTO TABLE lt_param.
    IF hide IS SUPPLIED.
GET REFERENCE OF hide INTO temp119.
CLEAR temp26.
temp26-name = `HIDE`.
temp26-kind = cl_abap_objectdescr=>exporting.
temp26-value = temp119.
INSERT temp26 INTO TABLE lt_param.
    ENDIF.
    IF color IS SUPPLIED.
      GET REFERENCE OF color INTO temp120.
CLEAR temp27.
temp27-name = `COLOR`.
temp27-kind = cl_abap_objectdescr=>exporting.
temp27-value = temp120.
INSERT temp27 INTO TABLE lt_param.
    ENDIF.
    IF hotspot IS SUPPLIED.
      GET REFERENCE OF hotspot INTO temp121.
CLEAR temp28.
temp28-name = `HOTSPOT`.
temp28-kind = cl_abap_objectdescr=>exporting.
temp28-value = temp121.
INSERT temp28 INTO TABLE lt_param.
    ENDIF.
    IF pos IS SUPPLIED.
      GET REFERENCE OF pos INTO temp122.
CLEAR temp29.
temp29-name = `POS`.
temp29-kind = cl_abap_objectdescr=>exporting.
temp29-value = temp122.
INSERT temp29 INTO TABLE lt_param.
    ENDIF.
    IF len IS SUPPLIED.
      GET REFERENCE OF len INTO temp123.
CLEAR temp30.
temp30-name = `LEN`.
temp30-kind = cl_abap_objectdescr=>exporting.
temp30-value = temp123.
INSERT temp30 INTO TABLE lt_param.
    ENDIF.
    IF intensified IS SUPPLIED.
      GET REFERENCE OF intensified INTO temp124.
CLEAR temp31.
temp31-name = `INTENSIFIED`.
temp31-kind = cl_abap_objectdescr=>exporting.
temp31-value = temp124.
INSERT temp31 INTO TABLE lt_param.
    ENDIF.
    IF inverse IS SUPPLIED.
      GET REFERENCE OF inverse INTO temp125.
CLEAR temp32.
temp32-name = `INVERSE`.
temp32-kind = cl_abap_objectdescr=>exporting.
temp32-value = temp125.
INSERT temp32 INTO TABLE lt_param.
    ENDIF.
    IF input IS SUPPLIED.
      GET REFERENCE OF input INTO temp126.
CLEAR temp33.
temp33-name = `INPUT`.
temp33-kind = cl_abap_objectdescr=>exporting.
temp33-value = temp126.
INSERT temp33 INTO TABLE lt_param.
    ENDIF.
    IF no_zero IS SUPPLIED.
      GET REFERENCE OF no_zero INTO temp127.
CLEAR temp34.
temp34-name = `NO_ZERO`.
temp34-kind = cl_abap_objectdescr=>exporting.
temp34-value = temp127.
INSERT temp34 INTO TABLE lt_param.
    ENDIF.
    IF no_sign IS SUPPLIED.
      GET REFERENCE OF no_sign INTO temp128.
CLEAR temp35.
temp35-name = `NO_SIGN`.
temp35-kind = cl_abap_objectdescr=>exporting.
temp35-value = temp128.
INSERT temp35 INTO TABLE lt_param.
    ENDIF.
    IF currency IS SUPPLIED.
      GET REFERENCE OF currency INTO temp129.
CLEAR temp36.
temp36-name = `CURRENCY`.
temp36-kind = cl_abap_objectdescr=>exporting.
temp36-value = temp129.
INSERT temp36 INTO TABLE lt_param.
    ENDIF.
    IF unit IS SUPPLIED.
      GET REFERENCE OF unit INTO temp130.
CLEAR temp37.
temp37-name = `UNIT`.
temp37-kind = cl_abap_objectdescr=>exporting.
temp37-value = temp130.
INSERT temp37 INTO TABLE lt_param.
    ENDIF.
    IF decimals IS SUPPLIED.
      GET REFERENCE OF decimals INTO temp131.
CLEAR temp38.
temp38-name = `DECIMALS`.
temp38-kind = cl_abap_objectdescr=>exporting.
temp38-value = temp131.
INSERT temp38 INTO TABLE lt_param.
    ENDIF.
    IF justify IS SUPPLIED.
      GET REFERENCE OF justify INTO temp132.
CLEAR temp39.
temp39-name = `JUSTIFY`.
temp39-kind = cl_abap_objectdescr=>exporting.
temp39-value = temp132.
INSERT temp39 INTO TABLE lt_param.
    ENDIF.
    IF no_gap IS SUPPLIED.
      GET REFERENCE OF no_gap INTO temp133.
CLEAR temp40.
temp40-name = `NO_GAP`.
temp40-kind = cl_abap_objectdescr=>exporting.
temp40-value = temp133.
INSERT temp40 INTO TABLE lt_param.
    ENDIF.
    IF edit_mask IS SUPPLIED.
      GET REFERENCE OF edit_mask INTO temp134.
CLEAR temp41.
temp41-name = `EDIT_MASK`.
temp41-kind = cl_abap_objectdescr=>exporting.
temp41-value = temp134.
INSERT temp41 INTO TABLE lt_param.
    ENDIF.
    IF no_grouping IS SUPPLIED.
      GET REFERENCE OF no_grouping INTO temp135.
CLEAR temp42.
temp42-name = `NO_GROUPING`.
temp42-kind = cl_abap_objectdescr=>exporting.
temp42-value = temp135.
INSERT temp42 INTO TABLE lt_param.
    ENDIF.
    IF round IS SUPPLIED.
      GET REFERENCE OF round INTO temp136.
CLEAR temp43.
temp43-name = `ROUND`.
temp43-kind = cl_abap_objectdescr=>exporting.
temp43-value = temp136.
INSERT temp43 INTO TABLE lt_param.
    ENDIF.
    IF date_format IS SUPPLIED.
      GET REFERENCE OF date_format INTO temp137.
CLEAR temp44.
temp44-name = `DATE_FORMAT`.
temp44-kind = cl_abap_objectdescr=>exporting.
temp44-value = temp137.
INSERT temp44 INTO TABLE lt_param.
    ENDIF.
    IF time_zone IS SUPPLIED.
      GET REFERENCE OF time_zone INTO temp138.
CLEAR temp45.
temp45-name = `TIME_ZONE`.
temp45-kind = cl_abap_objectdescr=>exporting.
temp45-value = temp138.
INSERT temp45 INTO TABLE lt_param.
    ENDIF.
    IF quickinfo IS SUPPLIED.
      GET REFERENCE OF quickinfo INTO temp139.
CLEAR temp46.
temp46-name = `QUICKINFO`.
temp46-kind = cl_abap_objectdescr=>exporting.
temp46-value = temp139.
INSERT temp46 INTO TABLE lt_param.
    ENDIF.
    IF name IS SUPPLIED.
      GET REFERENCE OF name INTO temp140.
CLEAR temp47.
temp47-name = `NAME`.
temp47-kind = cl_abap_objectdescr=>exporting.
temp47-value = temp140.
INSERT temp47 INTO TABLE lt_param.
    ENDIF.
    IF under IS SUPPLIED.
      GET REFERENCE OF under INTO temp141.
CLEAR temp48.
temp48-name = `UNDER`.
temp48-kind = cl_abap_objectdescr=>exporting.
temp48-value = temp141.
INSERT temp48 INTO TABLE lt_param.
    ENDIF.
    GET REFERENCE OF result INTO temp142.
CLEAR temp49.
temp49-name = `RESULT`.
temp49-kind = cl_abap_objectdescr=>receiving.
temp49-value = temp142.
INSERT temp49 INTO TABLE lt_param.

    lo_list = list( ).
    CALL METHOD lo_list->(`WRITE`)
      PARAMETER-TABLE lt_param.

  ENDMETHOD.

  METHOD cgui_get_cursor.

    result = ms_cgui_cursor.

  ENDMETHOD.

  METHOD cursor_from_list.
    DATA ls_item TYPE /z2ui5/cl_cgui_list=>ty_s_item.
    DATA temp50 TYPE /z2ui5/cl_cgui_report=>ty_s_cgui_cursor-offset.

    CLEAR: ms_cgui_cursor, mv_cgui_lisel.
    IF mo_cgui_list IS NOT BOUND.
      RETURN.
    ENDIF.
    mv_cgui_lisel = mo_cgui_list->line_text( line ).
    ls_item = mo_cgui_list->get_item_by_id( id ).
    CLEAR ms_cgui_cursor.
    ms_cgui_cursor-field = ls_item-name.
    ms_cgui_cursor-value = ls_item-text.
    ms_cgui_cursor-line = line.
    IF ls_item-col > 0.
      temp50 = ls_item-col - 1.
    ELSE.
      CLEAR temp50.
    ENDIF.
    ms_cgui_cursor-offset = temp50.

  ENDMETHOD.

  METHOD matchcode_field.

    DATA lv_shlp  TYPE c LENGTH 30.
    DATA lv_field TYPE c LENGTH 30.
        DATA lv_table TYPE string.

    " DD32S is named as a string - not released on ABAP Cloud, there the
    " select raises and the field keeps its other F4
    lv_shlp = name.
    TRY.
        lv_table = `DD32S`.
        SELECT fieldname FROM (lv_table) UP TO 1 ROWS INTO lv_field
          WHERE shlpname = lv_shlp AND as4local = 'A' AND shlpoutput = 'X'
          ORDER BY flposition.
        ENDSELECT.
        result = lv_field.
      CATCH cx_root.
        CLEAR result.
    ENDTRY.

  ENDMETHOD.

  METHOD new_line.

    result = list( )->new_line( ).

  ENDMETHOD.

  METHOD skip.

    result = list( )->skip( val ).

  ENDMETHOD.

  METHOD uline.

    result = list( )->uline( pos = pos
                             len = len ).

  ENDMETHOD.

  METHOD list.

    " the first output of at_user_command( ) is a secondary list
    cgui_level_open( ).
    " a new list starts with its page header - TOP-OF-PAGE
    IF mo_cgui_list IS NOT BOUND.
      mo_cgui_list = /z2ui5/cl_cgui_list=>factory( ).
      mo_cgui_list->set_line_count( mv_cgui_line_count ).
      mo_cgui_list->header_begin( ).
      IF cgui_lsind( ) = 0.
        top_of_page( ).
      ELSE.
        cgui_top_of_page_line( ).
      ENDIF.
      mo_cgui_list->header_end( ).
    ENDIF.
    result = mo_cgui_list.

  ENDMETHOD.

  METHOD alv.

    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.

    cgui_level_open( ).
    CLEAR: mr_cgui_alv, mr_cgui_alv_box, mr_cgui_alv_page, mt_cgui_alv_index, mt_cgui_alv_order.
    mv_cgui_alv_name = /z2ui5/cl_utk_util_context=>attri_name_by_ref( app = me
                                                                 val = tab ).
    IF mv_cgui_alv_name IS INITIAL.
      CREATE DATA mr_cgui_alv LIKE tab.
      ASSIGN mr_cgui_alv->* TO <tab>.
      <tab> = tab.
    ENDIF.

    mo_cgui_alv = /z2ui5/cl_cgui_alv=>factory( )->set_title( mv_cgui_title ).
    CLEAR mv_cgui_layout_done.
    result = mo_cgui_alv.

  ENDMETHOD.

  METHOD tree.

    cgui_level_open( ).
    mo_cgui_tree = /z2ui5/cl_cgui_tree=>factory( )->set_title( mv_cgui_title ).
    CLEAR: mt_cgui_tree_view, mo_cgui_tree_handler.
    result = mo_cgui_tree.

  ENDMETHOD.

  METHOD at_tree_node ##NEEDED.
  ENDMETHOD.

  METHOD at_tree_checkbox ##NEEDED.
  ENDMETHOD.

  METHOD at_tree_expand_no_children ##NEEDED.
  ENDMETHOD.

  METHOD on_tree_node.
    DATA lo_tree LIKE mo_cgui_tree.
    DATA ls_node TYPE /z2ui5/cl_cgui_tree=>ty_s_node.

    IF key IS INITIAL.
      RETURN.
    ENDIF.
    " the tree stays as it is - what the event block shows is a new level
    lo_tree = mo_cgui_tree.
    ls_node = lo_tree->get_node( key ).
    cgui_level_push( ).
    at_tree_node( key   = key
                  value = ls_node-value ).
    IF mo_cgui_tree_handler IS BOUND.
      " the handlers of the stand-in of cl_salv_tree - an event of a control
      cgui_gui_event( ).
      mo_cgui_tree_handler->on_node( key ).
    ENDIF.
    level_settle( ).

  ENDMETHOD.

  METHOD cgui_alv_source.

    IF mv_cgui_alv_name IS NOT INITIAL.
      result = attri_assign( mv_cgui_alv_name ).
    ELSE.
      result = mr_cgui_alv.
    ENDIF.

  ENDMETHOD.

  METHOD alv_shown.

    FIELD-SYMBOLS <src> TYPE STANDARD TABLE.

    result = cgui_alv_source( ).
    IF result IS NOT BOUND OR mo_cgui_alv IS NOT BOUND
        OR mo_cgui_alv->has_selection( ) = abap_false.
      RETURN.
    ENDIF.
    ASSIGN result->* TO <src>.
    IF mo_cgui_alv->has_box_field( <src> ) = abap_true.
      RETURN.
    ENDIF.
    IF mr_cgui_alv_box IS NOT BOUND.
      alv_box_refresh( result ).
    ENDIF.
    result = mr_cgui_alv_box.

  ENDMETHOD.

  METHOD alv_box_refresh.

    " a copy of the table with the box field - the selection is kept as
    " long as the table keeps its number of rows
    mr_cgui_alv_box = mo_cgui_alv->box_copy( source = source
                                             old    = mr_cgui_alv_box ).

  ENDMETHOD.

  METHOD get_selected_rows.

    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.
    DATA lr_tab TYPE REF TO data.

    IF mo_cgui_alv IS NOT BOUND.
      RETURN.
    ENDIF.
    lr_tab = alv_shown( ).
    IF lr_tab IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_tab->* TO <tab>.
    result = mo_cgui_alv->get_selected_rows( <tab> ).

  ENDMETHOD.

  METHOD _msg.

    CREATE OBJECT result EXPORTING REPORT = me.

  ENDMETHOD.

  METHOD _msg_box.

    CREATE OBJECT result EXPORTING report = me box = abap_true.

  ENDMETHOD.

  METHOD _popup.

    CREATE OBJECT result EXPORTING REPORT = me.

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_dialogs~message.

    message( text  = text
             type  = type
             field = field ).

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_dialogs~message_box.

    DATA temp143 TYPE /z2ui5/cl_cgui_report=>ty_s_cgui_msg.
    CLEAR temp143.
    temp143-type = to_upper( type ).
    temp143-text = text.
    INSERT temp143 INTO TABLE mt_cgui_box.

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_dialogs~popup_to_confirm.

    DATA temp144 TYPE string.
    IF title IS INITIAL.
      temp144 = `Confirm`.
    ELSE.
      temp144 = title.
    ENDIF.
    popup_to_confirm( question = question
                      ucomm    = ucomm
                      title    = temp144
                      then     = then ).

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_dialogs~popup_to_decide.

    popup_to_decide( question = question
                     options  = options
                     ucomm    = ucomm
                     title    = title
                     then     = then ).

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_dialogs~popup_transport.

    popup_transport( ucomm = ucomm
                     title = title
                     then  = then ).

  ENDMETHOD.

  METHOD popup_transport.
    DATA lv_event TYPE string.

    CLEAR: ms_cgui_transport, mv_cgui_answer.
    lv_event = cgui_popup_event( ucomm = ucomm
                                  then  = then ).
    mv_cgui_pending_kind = cs_cgui_pending-transport.
    mv_cgui_pending_ucomm = lv_event.
    mv_cgui_nav = abap_true.
    client->nav_app_call( /z2ui5/cl_cgui_popup=>transport( event = lv_event
                                                          title = title ) ).

  ENDMETHOD.

  METHOD get_transport.

    result = ms_cgui_transport.

  ENDMETHOD.

  METHOD /z2ui5/if_cgui_dialogs~popup_get_values.

    popup_get_values( fields = fields
                      ucomm  = ucomm
                      title  = title
                      text   = text
                      then   = then ).

  ENDMETHOD.

  METHOD message.

    DATA lv_field TYPE string.
    DATA temp145 TYPE ty_s_cgui_msg.
    DATA ls_msg LIKE temp145.

    lv_field = to_upper( field ).
    IF lv_field IS INITIAL.
      lv_field = mv_cgui_on_field.
    ENDIF.

    CLEAR temp145.
    temp145-type = to_upper( type ).
    temp145-text = text.
    temp145-field = lv_field.
    ls_msg = temp145.
    INSERT ls_msg INTO TABLE mt_cgui_msg.
    INSERT ls_msg INTO TABLE mt_cgui_run_msg.
    IF mo_cgui_app_log IS BOUND.
      mo_cgui_app_log->add( type = ls_msg-type
                            text = ls_msg-text ).
    ENDIF.
    IF ls_msg-type <> `S`.
      INSERT ls_msg INTO TABLE mt_cgui_log.
    ENDIF.
    IF ls_msg-type = `E` OR ls_msg-type = `A`.
      mv_cgui_stop = abap_true.
    ENDIF.

  ENDMETHOD.

  METHOD message_t100.

    DATA lv_id     TYPE c LENGTH 20.
    DATA lv_number TYPE n LENGTH 3.
    DATA lv_v1     TYPE c LENGTH 50.
    DATA lv_v2     TYPE c LENGTH 50.
    DATA lv_v3     TYPE c LENGTH 50.
    DATA lv_v4     TYPE c LENGTH 50.
    DATA lv_text   TYPE string.

    lv_id = to_upper( id ).
    lv_number = number.
    lv_v1 = v1.
    lv_v2 = v2.
    lv_v3 = v3.
    lv_v4 = v4.
    MESSAGE ID lv_id TYPE 'S' NUMBER lv_number WITH lv_v1 lv_v2 lv_v3 lv_v4 INTO lv_text.

    message( text  = lv_text
             type  = type
             field = field ).

  ENDMETHOD.

  METHOD messages_from_bapiret.

    FIELD-SYMBOLS <ret>  TYPE any.
    FIELD-SYMBOLS <comp> TYPE any.
      DATA temp146 TYPE string.
      DATA lv_text LIKE temp146.
      DATA temp147 TYPE string.
      DATA lv_type LIKE temp147.
      DATA temp148 TYPE string.
      DATA lv_field LIKE temp148.
      DATA temp149 TYPE string.
      DATA temp51 LIKE sy-subrc.
      DATA temp52 LIKE sy-subrc.

    LOOP AT tab ASSIGNING <ret>.
      ASSIGN COMPONENT `MESSAGE` OF STRUCTURE <ret> TO <comp>.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      temp146 = <comp>.
      lv_text = temp146.
      ASSIGN COMPONENT `TYPE` OF STRUCTURE <ret> TO <comp>.
      IF sy-subrc = 0 AND <comp> IS NOT INITIAL.
        temp147 = <comp>.
      ELSE.
        temp147 = `I`.
      ENDIF.
      lv_type = temp147.
      ASSIGN COMPONENT `FIELD` OF STRUCTURE <ret> TO <comp>.
      IF sy-subrc = 0.
        temp148 = <comp>.
      ELSE.
        CLEAR temp148.
      ENDIF.
      lv_field = temp148.
      temp149 = to_upper( lv_field ).
      IF lv_field IS NOT INITIAL.
        temp52 = sy-subrc.
        READ TABLE mt_cgui_field WITH KEY name = temp149 TRANSPORTING NO FIELDS.
        temp51 = sy-subrc.
        sy-subrc = temp52.
      ENDIF.
      IF lv_field IS NOT INITIAL AND NOT temp51 = 0.
        CLEAR lv_field.
      ENDIF.
      message( text  = lv_text
               type  = lv_type
               field = lv_field ).
    ENDLOOP.

  ENDMETHOD.

  METHOD popup_to_confirm.

    DATA lv_event TYPE string.
    DATA lv_cancel LIKE cs_ucomm-cancel.
    lv_event = cgui_popup_event( ucomm = ucomm
                                  then  = then ).
    lv_cancel = cs_ucomm-cancel.
    " the user command the answer arrives with - a run waits for it
    mv_cgui_pending_ucomm = lv_event.
    " with then both answers go to the method - the answer as of decide
    IF then IS NOT INITIAL.
      CLEAR mv_cgui_answer.
      mv_cgui_pending_kind = cs_cgui_pending-decide.
      lv_cancel = lv_event.
    ENDIF.
    mv_cgui_nav = abap_true.
    client->nav_app_call( /z2ui5/cl_cgui_popup=>confirm( question     = question
                                                        title        = title
                                                        event        = lv_event
                                                        event_cancel = lv_cancel ) ).

  ENDMETHOD.

  METHOD popup_to_decide.
    DATA lv_event TYPE string.

    CLEAR: mv_cgui_answer, mt_cgui_decide_line.
    lv_event = cgui_popup_event( ucomm = ucomm
                                  then  = then ).
    mv_cgui_pending_kind = cs_cgui_pending-decide.
    mv_cgui_pending_ucomm = lv_event.
    mv_cgui_nav = abap_true.
    client->nav_app_call( /z2ui5/cl_cgui_popup=>decide( question = question
                                                       options  = options
                                                       title    = title
                                                       event    = lv_event ) ).

  ENDMETHOD.

  METHOD popup_get_values.
    DATA lv_event TYPE string.

    CLEAR: mt_cgui_popup_values, mv_cgui_answer.
    lv_event = cgui_popup_event( ucomm = ucomm
                                  then  = then ).
    mv_cgui_pending_kind = cs_cgui_pending-values.
    mv_cgui_pending_ucomm = lv_event.
    mv_cgui_nav = abap_true.
    client->nav_app_call( /z2ui5/cl_cgui_popup=>get_values( fields  = fields
                                                           title   = title
                                                           text    = text
                                                           listbox = listbox
                                                           event   = lv_event ) ).

  ENDMETHOD.

  METHOD popup_answer.

    result = mv_cgui_answer.

  ENDMETHOD.

  METHOD popup_values.

    result = mt_cgui_popup_values.

  ENDMETHOD.

  METHOD value_help_popup.
    FIELD-SYMBOLS <range> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.
    DATA lr_tab TYPE REF TO data.
    DATA lr_field TYPE REF TO data.
    DATA lv_multi TYPE abap_bool.
    DATA temp13 TYPE xsdboolean.
      DATA temp14 TYPE xsdboolean.
    DATA temp150 TYPE string.

    IF mv_cgui_value_field IS INITIAL.
      RETURN.
    ENDIF.


    lr_field = value_help_target( mv_cgui_value_field ).
    IF lr_field IS NOT BOUND.
      RETURN.
    ENDIF.
    temp13 = boolc( cl_abap_typedescr=>describe_by_data_ref( lr_field )->kind = cl_abap_typedescr=>kind_table ).
    lv_multi = temp13.
    " in the multiple selection: one value for a line, several for new ones
    IF mv_cgui_range_f4 = abap_true.
      temp14 = boolc( mv_cgui_range_key IS INITIAL ).
      lv_multi = temp14.
    ENDIF.
    " the upper limit takes one value
    IF mv_cgui_value_part = /z2ui5/cl_cgui_selscreen=>cs_part-high.
      lv_multi = abap_false.
    ENDIF.

    mv_cgui_pending_field = mv_cgui_value_field.
    IF mv_cgui_alv_f4_col IS NOT INITIAL.
      temp150 = cs_cgui_pending-alv_f4.
    ELSE.
      temp150 = cs_cgui_pending-f4.
    ENDIF.
    mv_cgui_pending_kind = temp150.
    mv_cgui_pending_part = mv_cgui_value_part.
    mv_cgui_pending_col = to_upper( col ).
    mv_cgui_nav = abap_true.

    IF lv_multi = abap_true AND mv_cgui_range_f4 = abap_false.
      ASSIGN lr_field->* TO <range>.
      lr_tab = value_help_preselect( tab   = tab
                                     col   = mv_cgui_pending_col
                                     range = <range> ).
    ENDIF.
    IF lr_tab IS BOUND.
      ASSIGN lr_tab->* TO <tab>.
    ELSE.
      ASSIGN tab TO <tab>.
    ENDIF.

    client->nav_app_call( /z2ui5/cl_cgui_popup=>select( tab         = <tab>
                                                         title       = title
                                                         multiselect = lv_multi ) ).

  ENDMETHOD.

  METHOD leave_to_selection_screen.

    mv_cgui_screen = cs_cgui_screen-selection.
    mv_cgui_left = abap_true.
    " the report starts anew when the event is over (restart_pending( ))
    mv_cgui_restart = abap_true.
    mv_cgui_run_wait = abap_false.
    " LEAVE PROGRAM on a dynpro - the screens called are gone as well
    CLEAR: mt_cgui_level, mv_cgui_window, mt_cgui_dynpro_stack, mv_cgui_dynpro, mv_cgui_dynpro_next.

  ENDMETHOD.

  METHOD on_screen_ok.
    DATA temp151 LIKE LINE OF mt_cgui_dynnr_field.
    DATA lr_field LIKE REF TO temp151.
    DATA lv_dynnr LIKE mv_cgui_dynnr.

    " the input as on the selection screen, the required fields of the
    " popup screen, then AT SELECTION-SCREEN ON field and AT SELECTION-SCREEN
    " as for every selection screen - an error keeps the dialog
    input_convert( mt_cgui_dynnr_field ).
    IF check_obligatory( mt_cgui_dynnr_field ) = abap_false.
      RETURN.
    ENDIF.
    mv_cgui_stop = abap_false.
    LOOP AT mt_cgui_dynnr_field REFERENCE INTO lr_field WHERE shown = abap_true.
      mv_cgui_on_field = lr_field->name.
      at_selection_screen_on( lr_field->name ).
      CLEAR mv_cgui_on_field.
      IF mv_cgui_stop = abap_true.
        EXIT.
      ENDIF.
    ENDLOOP.
    IF mv_cgui_stop = abap_false.
      at_selection_screen( ).
    ENDIF.
    IF mv_cgui_stop = abap_true.
      mv_cgui_stop = abap_false.
      RETURN.
    ENDIF.

    lv_dynnr = mv_cgui_dynnr.
    CLEAR mv_cgui_dynnr.
    client->popup_destroy( ).
    cgui_after_call_selscreen( dynnr = lv_dynnr
                                 subrc = 0 ).

  ENDMETHOD.

  METHOD cgui_report_new.

    CREATE OBJECT result TYPE (name).

  ENDMETHOD.

  METHOD submit.

    DATA lo_app TYPE REF TO /z2ui5/cl_cgui_report.
    DATA temp15 TYPE xsdboolean.

    " typed: a class that is no report fails before it is created
    TRY.
        lo_app = cgui_report_new( report ).
      CATCH cx_sy_create_object_error cx_sy_move_cast_error.
        message( text = replace( val  = 'Report &1 cannot be started'(024)
                                 sub  = `&1`
                                 with = report )
                 type = `E` ).
        RETURN.
    ENDTRY.

    lo_app->mt_cgui_submit = values.
    lo_app->mv_cgui_called = abap_true.
    " a dialog box is the selection screen - it is shown
    temp15 = boolc( via_selection_screen = abap_false AND as_window = abap_false ).
    lo_app->mv_cgui_skip = temp15.
    lo_app->mv_cgui_using_dynnr = using_selection_screen.
    lo_app->mv_cgui_as_window = as_window.
    IF using_variant IS NOT INITIAL.
      lo_app->mv_cgui_variant_start = using_variant.
    ENDIF.

    mv_cgui_nav = abap_true.
    client->nav_app_call( lo_app ).

  ENDMETHOD.

  METHOD call_transaction.

    DATA lo_app TYPE REF TO /z2ui5/cl_cgui_report.

    DATA temp152 TYPE string.
    DATA lv_code TYPE string.
    DATA ls_tcode TYPE /z2ui5/if_cgui_catalog=>ty_s_transaction.
    DATA temp153 TYPE string.
    DATA lv_report LIKE temp153.
    DATA lv_variant LIKE ls_tcode-variant.
    temp152 = code.
    lv_code = to_upper( condense( temp152 ) ).
    ls_tcode = /z2ui5/cl_cgui_command=>tcode_find( code    = lv_code
                                                        catalog = mo_cgui_catalog ).
    " the tile of the launchpad - its intent instead of the class
    IF ls_tcode-semantic_object IS NOT INITIAL AND client->get( )-check_launchpad_active = abap_true.
      intent_navigate( semantic_object = ls_tcode-semantic_object
                       action          = ls_tcode-action
                       values          = values ).
      RETURN.
    ENDIF.
    IF ls_tcode IS INITIAL.
      temp153 = lv_code.
    ELSE.
      temp153 = to_upper( ls_tcode-report ).
    ENDIF.
    lv_report = temp153.
    lv_variant = ls_tcode-variant.

    " typed: a class that is no report fails before it is created
    TRY.
        lo_app = cgui_report_new( lv_report ).
      CATCH cx_sy_create_object_error cx_sy_move_cast_error.
        message( text = replace( val  = 'Transaction &1 does not exist'(051)
                                 sub  = `&1`
                                 with = lv_code )
                 type = `E` ).
        RETURN.
    ENDTRY.

    lo_app->mt_cgui_submit = values.
    lo_app->mv_cgui_called = abap_true.
    lo_app->mv_cgui_skip = skip_first.
    IF lv_variant IS NOT INITIAL.
      lo_app->mv_cgui_variant_start = lv_variant.
    ENDIF.

    mv_cgui_nav = abap_true.
    client->nav_app_call( lo_app ).

  ENDMETHOD.

  METHOD call_intent.
      DATA temp154 TYPE /z2ui5/if_cgui_catalog=>ty_t_transaction.
      DATA ls_tcode LIKE LINE OF temp154.
        DATA temp155 TYPE string.

    IF client->get( )-check_launchpad_active = abap_true.
      intent_navigate( semantic_object = semantic_object
                       action          = action
                       values          = values ).
      RETURN.
    ENDIF.

    " outside the launchpad: the transaction of the catalog with the intent
    IF mo_cgui_catalog IS BOUND.
      temp154 = mo_cgui_catalog->get( ).
      LOOP AT temp154 INTO ls_tcode
          WHERE semantic_object IS NOT INITIAL.
        IF ls_tcode-action IS INITIAL.
          temp155 = `display`.
        ELSE.
          temp155 = ls_tcode-action.
        ENDIF.
        IF to_upper( ls_tcode-semantic_object ) = to_upper( semantic_object )
            AND to_upper( temp155 )
              = to_upper( action ).
          call_transaction( code   = ls_tcode-code
                            values = values ).
          RETURN.
        ENDIF.
      ENDLOOP.
    ENDIF.
    message( text = replace( val  = 'Intent &1 needs the Fiori launchpad'(072)
                             sub  = `&1`
                             with = |{ semantic_object }-{ action }| )
             type = `E` ).

  ENDMETHOD.

  METHOD intent_navigate.

    DATA lt_name TYPE string_table.

    DATA lv_params TYPE string.
    DATA ls_value LIKE LINE OF values.
      DATA temp156 LIKE sy-subrc.
      DATA temp157 TYPE string.
    DATA temp158 TYPE string_table.
    DATA temp53 TYPE string.
    DATA temp1 TYPE string.
    DATA temp2 LIKE LINE OF temp158.
    DATA temp54 LIKE LINE OF temp158.
    lv_params = ``.
    LOOP AT values INTO ls_value.
      READ TABLE lt_name WITH KEY table_line = ls_value-name TRANSPORTING NO FIELDS.
      temp156 = sy-subrc.
      IF temp156 = 0.
        CONTINUE.
      ENDIF.
      IF ls_value-kind <> /z2ui5/cl_cgui_variant=>cs_kind-parameter
          AND NOT ( ( ls_value-sign = `I` OR ls_value-sign IS INITIAL )
                    AND ( ls_value-option = `EQ` OR ls_value-option IS INITIAL ) ).
        CONTINUE.
      ENDIF.
      INSERT ls_value-name INTO TABLE lt_name.
      IF lv_params IS NOT INITIAL.
        temp157 = `,`.
      ELSE.
        CLEAR temp157.
      ENDIF.
      lv_params = |{ lv_params }{ temp157 }| &&
                  |"{ /z2ui5/cl_cgui_variant=>json_escape( ls_value-name ) }":"{ /z2ui5/cl_cgui_variant=>json_escape( ls_value-low ) }"|.
    ENDLOOP.

    mv_cgui_nav = abap_true.
    CLEAR temp158.
    temp53 = semantic_object.
    IF action IS INITIAL.
      temp1 = `display`.
    ELSE.
      temp1 = action.
    ENDIF.
    temp2 = |\{"semanticObject":"{ /z2ui5/cl_cgui_variant=>json_escape( temp53 ) }",| &&
|"action":"{ /z2ui5/cl_cgui_variant=>json_escape( temp1 ) }"\}|.
    INSERT temp2 INTO TABLE temp158.
    temp54 = |\{{ lv_params }\}|.
    INSERT temp54 INTO TABLE temp158.
    client->follow_up_action(
        val   = client->cs_event-cross_app_nav_to_ext
        t_arg = temp158 ).

  ENDMETHOD.

  METHOD set_title.

    mv_cgui_title = val.

  ENDMETHOD.

  METHOD shortcuts_register.

    " registered with every view, the frontend binds them to the controller
    " of the view
    DATA lt_shortcut TYPE /z2ui5/cl_cgui_command=>ty_t_shortcut.
    DATA ls_shortcut LIKE LINE OF lt_shortcut.
      DATA temp160 TYPE string_table.
    lt_shortcut = /z2ui5/cl_cgui_command=>shortcuts( cgui_command_ctx( ) ).
    LOOP AT lt_shortcut INTO ls_shortcut.
      CLEAR temp160.
      INSERT ls_shortcut-key INTO TABLE temp160.
      INSERT ls_shortcut-ucomm INTO TABLE temp160.
      INSERT client->cs_view-main INTO TABLE temp160.
      client->follow_up_action( val   = client->cs_event-keyboard_shortcut
                                t_arg = temp160 ).
    ENDLOOP.

  ENDMETHOD.

  METHOD cgui_print_lines.

    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.
      DATA lr_tab TYPE REF TO data.

    INSERT mv_cgui_title INTO TABLE result.
    INSERT `` INTO TABLE result.
    IF mo_cgui_alv IS BOUND.
      lr_tab = alv_visible_source( ).
      IF lr_tab IS BOUND.
        ASSIGN lr_tab->* TO <tab>.
        INSERT LINES OF mo_cgui_alv->to_text( <tab> ) INTO TABLE result.
      ENDIF.
    ENDIF.
    IF mo_cgui_tree IS BOUND.
      INSERT LINES OF mo_cgui_tree->to_text( ) INTO TABLE result.
    ENDIF.
    IF mo_cgui_list IS BOUND.
      INSERT LINES OF mo_cgui_list->to_text( ) INTO TABLE result.
    ENDIF.

  ENDMETHOD.

  METHOD on_print.

    " the printout as a PDF for the browser to print or keep - ABAP Cloud
    " has no spool, and a spool request is no paper next to the user
    DATA lv_file TYPE xstring.
    DATA temp162 TYPE string_table.
    DATA temp55 LIKE LINE OF temp162.
    DATA temp56 LIKE LINE OF temp162.
    lv_file = /z2ui5/cl_cgui_pdf=>from_lines( lines = cgui_print_lines( )
                                                   title = mv_cgui_title ).
    IF lv_file IS INITIAL.
      message( text = 'The output could not be printed'(037)
               type = `E` ).
      RETURN.
    ENDIF.

    CLEAR temp162.
    temp55 = |data:application/pdf;base64,| &&
/z2ui5/cl_utk_util_context=>conv_encode_x_base64( lv_file ).
    INSERT temp55 INTO TABLE temp162.
    temp56 = |{ mv_cgui_title }.pdf|.
    INSERT temp56 INTO TABLE temp162.
    client->follow_up_action( val   = client->cs_event-download_b64_file
                              t_arg = temp162 ).

  ENDMETHOD.

  METHOD layouts.

    DATA lo_store TYPE REF TO /z2ui5/cl_utk_layo_store.
    lo_store = layout_store( ).
    IF lo_store IS BOUND.
      result = lo_store->load( app    = cgui_variant_key( )
                               handle = cgui_layout_handle( ) ).
    ELSE.
      result = /z2ui5/cl_cgui_layout=>from_variants( /z2ui5/cl_cgui_memory=>variant_catalog( cgui_memory_ctx( ) ) ).
    ENDIF.

  ENDMETHOD.

  METHOD layout_popup.

    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.

    DATA lr_tab TYPE REF TO data.
    DATA lo_store TYPE REF TO /z2ui5/cl_utk_layo_store.
    DATA temp16 TYPE xsdboolean.
    lr_tab = alv_shown( ).
    IF lr_tab IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_tab->* TO <tab>.

    mv_cgui_pending_kind = cs_cgui_pending-layout.
    mv_cgui_nav = abap_true.
    lo_store = layout_store( ).
    temp16 = boolc( lo_store IS BOUND
AND lo_store->check_sharing( ) = abap_true ).
    client->nav_app_call( /z2ui5/cl_cgui_layout=>factory( layout  = mo_cgui_alv->get_layout( <tab> )
                                                         saved   = layouts( )
                                                         current = mv_cgui_layout
                                                         sharing = temp16 ) ).

  ENDMETHOD.

  METHOD layout_result.

    DATA lo_popup TYPE REF TO /z2ui5/cl_cgui_layout.
    DATA ls_result TYPE /z2ui5/cl_cgui_layout=>ty_s_result.
        DATA lv_saved LIKE abap_false.
          DATA temp164 TYPE /z2ui5/cl_cgui_layout=>ty_s_saved.
            DATA temp165 TYPE /z2ui5/cl_cgui_layout=>ty_t_saved.
            DATA ls_saved LIKE LINE OF temp165.
          DATA temp166 TYPE /z2ui5/cl_cgui_layout=>ty_s_saved.
          DATA lv_deleted TYPE abap_bool.

    TRY.
        lo_popup ?= client->get_app_prev( ).
      CATCH cx_root.
        RETURN.
    ENDTRY.
    IF mo_cgui_alv IS NOT BOUND.
      RETURN.
    ENDIF.
    ls_result = lo_popup->result( ).

    CASE ls_result-action.

      WHEN /z2ui5/cl_cgui_layout=>cs_action-apply.
        mo_cgui_alv->set_layout( ls_result-layout ).
        " a saved layout picked and taken as it is - the one in use now
        IF ls_result-name IS NOT INITIAL.
          mv_cgui_layout = ls_result-name.
        ENDIF.

      WHEN /z2ui5/cl_cgui_layout=>cs_action-save.
        mo_cgui_alv->set_layout( ls_result-layout ).
        lv_saved = abap_false.
        IF layout_store( ) IS BOUND.
          " the store keeps one default layout per user
          CLEAR temp164.
          temp164-name = ls_result-name.
          temp164-is_default = ls_result-is_default.
          temp164-layout = ls_result-layout.
          temp164-shared = ls_result-shared.
          temp164-protected = ls_result-protected.
          lv_saved = layout_store_change( temp164 ).
        ELSE.
          " one default layout - the one saved as default takes the flag
          IF ls_result-is_default = abap_true.
            temp165 = layouts( ).
            LOOP AT temp165 INTO ls_saved WHERE is_default = abap_true AND name <> ls_result-name.
              variant_put( /z2ui5/cl_cgui_layout=>to_variant( name   = ls_saved-name
                                                             layout = ls_saved-layout ) ).
            ENDLOOP.
          ENDIF.
          lv_saved = variant_put( /z2ui5/cl_cgui_layout=>to_variant( name       = ls_result-name
                                                                    is_default = ls_result-is_default
                                                                    layout     = ls_result-layout ) ).
        ENDIF.
        IF lv_saved = abap_true.
          mv_cgui_layout = ls_result-name.
          message( replace( val  = 'Layout &1 saved'(032)
                            sub  = `&1`
                            with = ls_result-name ) ).
        ENDIF.

      WHEN /z2ui5/cl_cgui_layout=>cs_action-delete.
        IF layout_store( ) IS BOUND.
          CLEAR temp166.
          temp166-name = ls_result-name.
          lv_deleted = layout_store_change( layout = temp166
                                                  delete = abap_true ).
        ELSE.
          lv_deleted = variant_remove( |{ /z2ui5/cl_cgui_layout=>cv_prefix }{ ls_result-name }| ).
        ENDIF.
        IF lv_deleted = abap_true.

          IF mv_cgui_layout = ls_result-name.
            CLEAR mv_cgui_layout.
          ENDIF.
          message( replace( val  = 'Layout &1 deleted'(033)
                            sub  = `&1`
                            with = ls_result-name ) ).
        ENDIF.
        layout_popup( ).

    ENDCASE.

  ENDMETHOD.

  METHOD layout_default_apply.
    DATA temp167 TYPE /z2ui5/cl_cgui_layout=>ty_t_saved.
    DATA ls_saved LIKE LINE OF temp167.

    mv_cgui_layout_done = abap_true.
    temp167 = layouts( ).
    LOOP AT temp167 INTO ls_saved WHERE is_default = abap_true.
      mo_cgui_alv->set_layout( /z2ui5/cl_cgui_layout=>layout_merge( base  = mo_cgui_alv->get_layout( tab )
                                                                   saved = ls_saved-layout ) ).
      mv_cgui_layout = ls_saved-name.
      EXIT.
    ENDLOOP.

  ENDMETHOD.

  METHOD variant_put.
        DATA lx_error TYPE REF TO /z2ui5/cx_utk_util_error.

    TRY.
        /z2ui5/cl_cgui_memory=>variant_put( ctx     = cgui_memory_ctx( )
                                           variant = variant ).
      CATCH /z2ui5/cx_utk_util_error INTO lx_error.
        message( text = lx_error->get_text( )
                 type = `E` ).
        RETURN.
    ENDTRY.
    result = abap_true.

  ENDMETHOD.

  METHOD variant_remove.
        DATA lx_error TYPE REF TO /z2ui5/cx_utk_util_error.

    TRY.
        /z2ui5/cl_cgui_memory=>variant_remove( ctx  = cgui_memory_ctx( )
                                              name = name ).
      CATCH /z2ui5/cx_utk_util_error INTO lx_error.
        message( text = lx_error->get_text( )
                 type = `E` ).
        RETURN.
    ENDTRY.
    result = abap_true.

  ENDMETHOD.

  METHOD alv_single_sync.

    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.
    DATA lr_tab TYPE REF TO data.

    IF mo_cgui_alv IS NOT BOUND
        OR mo_cgui_alv->get_selection_mode( ) <> /z2ui5/cl_cgui_alv=>cs_selection_mode-single.
      RETURN.
    ENDIF.
    lr_tab = alv_shown( ).
    IF lr_tab IS BOUND.
      ASSIGN lr_tab->* TO <tab>.
      mo_cgui_alv->single_normalize( CHANGING tab = <tab> ).
    ENDIF.

  ENDMETHOD.

  METHOD alv_row.

    result = row.
    IF row <= 0 OR mo_cgui_alv IS NOT BOUND.
      RETURN.
    ENDIF.

    " filtered or paged: the bound table is the copy, the browser shows its
    " rows as they are - a row of it leads back to the table
    IF mr_cgui_alv_page IS BOUND.
      READ TABLE mt_cgui_alv_index INTO result INDEX row.
      IF sy-subrc <> 0.
        result = row.
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD alv_page_load.

    FIELD-SYMBOLS <tab>  TYPE STANDARD TABLE.
    FIELD-SYMBOLS <page> TYPE STANDARD TABLE.

    DATA lr_tab TYPE REF TO data.
    DATA lv_from TYPE i.
    DATA lv_to TYPE i.
    DATA lv_row LIKE LINE OF mt_cgui_alv_order.
      FIELD-SYMBOLS <row> TYPE data.
    lr_tab = alv_shown( ).
    IF lr_tab IS NOT BOUND OR mr_cgui_alv_page IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_tab->* TO <tab>.
    ASSIGN mr_cgui_alv_page->* TO <page>.
    " empty - the transpiled runtime copies the rows along with LIKE
    CLEAR: <page>, mt_cgui_alv_index.
    mv_cgui_alv_total = lines( mt_cgui_alv_order ).
    " a page past the end - the filter left fewer rows - is the last one
    mo_cgui_alv->page_turn( direction = ``
                            lines     = mv_cgui_alv_total ).
    lv_from = mo_cgui_alv->get_page_offset( ) + 1.
    lv_to = lv_from + mo_cgui_alv->get_page_size( ) - 1.
    LOOP AT mt_cgui_alv_order INTO lv_row FROM lv_from TO lv_to.
      READ TABLE <tab> ASSIGNING <row> INDEX lv_row.
      IF sy-subrc = 0.
        INSERT <row> INTO TABLE <page>.
        INSERT lv_row INTO TABLE mt_cgui_alv_index.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD alv_order_rows.

    FIELD-SYMBOLS <tab>  TYPE STANDARD TABLE.
    FIELD-SYMBOLS <rows> TYPE STANDARD TABLE.
    DATA lv_row LIKE LINE OF mt_cgui_alv_order.
      FIELD-SYMBOLS <row> TYPE data.

    ASSIGN tab->* TO <tab>.
    IF mo_cgui_alv->is_filtered( ) = abap_false.
      result = tab.
      RETURN.
    ENDIF.
    CREATE DATA result LIKE <tab>.
    ASSIGN result->* TO <rows>.
    " empty - the transpiled runtime copies the rows along with LIKE
    CLEAR <rows>.
    LOOP AT mt_cgui_alv_order INTO lv_row.
      READ TABLE <tab> ASSIGNING <row> INDEX lv_row.
      IF sy-subrc = 0.
        INSERT <row> INTO TABLE <rows>.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD alv_visible_source.

    result = cgui_alv_source( ).
    IF result IS NOT BOUND OR mo_cgui_alv IS NOT BOUND OR mo_cgui_alv->is_filtered( ) = abap_false.
      RETURN.
    ENDIF.
    " the copy with the box field has the rows of the table, one to one
    result = mo_cgui_alv->filtered_copy( source = result
                                         shown  = alv_shown( ) ).

  ENDMETHOD.

  METHOD alv_filter_popup.

    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.

    DATA lr_tab TYPE REF TO data.
    DATA lt_col TYPE /z2ui5/cl_cgui_alv=>ty_t_filter_col.
    lr_tab = alv_shown( ).
    IF lr_tab IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_tab->* TO <tab>.
    lt_col = mo_cgui_alv->filter_columns( <tab> ).

    mv_cgui_pending_kind = cs_cgui_pending-filter_col.
    mv_cgui_nav = abap_true.
    client->nav_app_call( /z2ui5/cl_cgui_popup=>select( tab   = lt_col
                                                         title = 'Filter'(043) ) ).

  ENDMETHOD.

  METHOD alv_filter_column_result.

    FIELD-SYMBOLS <col> TYPE /z2ui5/cl_cgui_alv=>ty_s_filter_col.
    DATA lo_popup TYPE REF TO /z2ui5/cl_utk_pop_select.
    DATA ls_result TYPE /z2ui5/cl_utk_pop_select=>ty_s_result.
    DATA lt_filter TYPE /z2ui5/cl_cgui_alv=>ty_t_filter.
    DATA ls_filter TYPE /z2ui5/cl_cgui_alv=>ty_s_filter.

    TRY.
        lo_popup ?= client->get_app_prev( ).
      CATCH cx_root.
        RETURN.
    ENDTRY.
    ls_result = lo_popup->result( ).
    IF ls_result-check_confirmed = abap_false OR ls_result-row IS NOT BOUND OR mo_cgui_alv IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN ls_result-row->* TO <col>.
    mv_cgui_filter_col = condense( <col>-column ).
    lt_filter = mo_cgui_alv->get_filter( ).
    READ TABLE lt_filter INTO ls_filter WITH KEY name = mv_cgui_filter_col.
    alv_filter_open( ls_filter-rows ).

  ENDMETHOD.

  METHOD alv_filter_open.

    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.

    DATA lr_tab TYPE REF TO data.
    DATA ls_setting TYPE /z2ui5/cl_utk_pop_range=>ty_s_setting.
    lr_tab = alv_shown( ).
    IF lr_tab IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_tab->* TO <tab>.
    ls_setting = mo_cgui_alv->filter_setting( tab  = <tab>
                                                    name = mv_cgui_filter_col ).

    mv_cgui_pending_kind = cs_cgui_pending-filter.
    mv_cgui_nav = abap_true.
    client->nav_app_call( /z2ui5/cl_cgui_popup=>range( rows    = rows
                                                         setting = ls_setting
                                                         error   = error ) ).

  ENDMETHOD.

  METHOD alv_filter_result.

    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.
    DATA lo_popup TYPE REF TO /z2ui5/cl_utk_pop_range.
    DATA ls_result TYPE /z2ui5/cl_utk_pop_range=>ty_s_result.
    DATA lr_tab TYPE REF TO data.
    DATA lv_error TYPE string.

    TRY.
        lo_popup ?= client->get_app_prev( ).
      CATCH cx_root.
        RETURN.
    ENDTRY.
    ls_result = lo_popup->result( ).
    IF ls_result-check_confirmed = abap_false OR mo_cgui_alv IS NOT BOUND.
      RETURN.
    ENDIF.
    lr_tab = alv_shown( ).
    IF lr_tab IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_tab->* TO <tab>.

    lv_error = mo_cgui_alv->check_filter( name = mv_cgui_filter_col
                                                rows = ls_result-rows
                                                tab  = <tab> ).
    IF lv_error IS NOT INITIAL.
      " the user stays in the popup with what was entered
      alv_filter_open( rows  = ls_result-rows
                       error = lv_error ).
      RETURN.
    ENDIF.
    mo_cgui_alv->set_filter( name = mv_cgui_filter_col
                             rows = ls_result-rows ).

  ENDMETHOD.

  METHOD cgui_on_exit ##NEEDED.
  ENDMETHOD.

  METHOD view_display_window_base.

    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.
    DATA lt_text TYPE string_table.
    DATA lr_tab  TYPE REF TO data.

    " the list the dialog box stands on cannot be used while it is open -
    " it is shown as the text it prints as
    DATA ls_level LIKE LINE OF mt_cgui_level.
    FIELD-SYMBOLS <temp57> LIKE LINE OF mt_cgui_level.
    DATA temp58 LIKE sy-tabix.
    temp58 = sy-tabix.
    READ TABLE mt_cgui_level INDEX lines( mt_cgui_level ) ASSIGNING <temp57>.
    sy-tabix = temp58.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    ls_level = <temp57>.
    IF ls_level-alv IS BOUND.
      IF ls_level-alv_name IS NOT INITIAL.
        lr_tab = attri_assign( ls_level-alv_name ).
      ELSE.
        lr_tab = ls_level-alv_data.
      ENDIF.
      IF lr_tab IS BOUND.
        ASSIGN lr_tab->* TO <tab>.
        INSERT LINES OF ls_level-alv->to_text( <tab> ) INTO TABLE lt_text.
      ENDIF.
    ENDIF.
    IF ls_level-tree IS BOUND.
      INSERT LINES OF ls_level-tree->to_text( ) INTO TABLE lt_text.
    ENDIF.
    IF ls_level-list IS BOUND.
      INSERT LINES OF ls_level-list->to_text( ) INTO TABLE lt_text.
    ENDIF.

    page->ele( `ScrollContainer`
        )->a( n = `horizontal` b = abap_true
        )->a( n = `vertical`   b = abap_true
        )->a( n = `height`     v = `100%`
        )->tag( `Text`
        )->a( n = `text`             t = concat_lines_of( table = lt_text sep = |\n| )
        )->a( n = `renderWhitespace` b = abap_true
        )->a( n = `wrapping`         b = abap_false
        )->a( n = `class`            v = `sapUiSmallMargin` ).

  ENDMETHOD.

  METHOD view_display_window.

    " WINDOW STARTING AT ... ENDING AT - a column is about 0.6rem wide, a
    " line about 1.5rem high
    DATA temp168 TYPE string.
    DATA lo_dialog TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA temp169 TYPE string.
    IF mv_cgui_window_title IS NOT INITIAL.
      temp168 = mv_cgui_window_title.
    ELSE.
      temp168 = mv_cgui_title.
    ENDIF.
    lo_dialog = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `FragmentDefinition` ns = `core`
        )->a( n = `xmlns`      v = `sap.m`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->ele( `Dialog`
        )->a( n = `title`        t = temp168
        )->a( n = `contentWidth` v = |{ nmax( val1 = 20 val2 = mv_cgui_window_cols * 6 / 10 ) }rem|
        )->a( n = `resizable`    b = abap_true
        )->a( n = `draggable`    b = abap_true ).
    IF mv_cgui_window_lines > 0.
      lo_dialog->a( n = `contentHeight` v = |{ nmax( val1 = 6 val2 = mv_cgui_window_lines * 3 / 2 ) }rem| ).
    ENDIF.

    view_display_output( lo_dialog->ele( `content` ) ).

    temp169 = 'Back'(025).
    lo_dialog->ele( `buttons`
        )->tag( `Button`
        )->a( n = `text`    t = temp169
        )->a( n = `icon`    v = `sap-icon://nav-back`
        )->a( n = `type`    v = `Emphasized`
        )->a( n = `tooltip` v = `F3`
        )->a( n = `press`   v = client->_event( cs_ucomm-back ) ).

    client->popup_display( lo_dialog->stringify( ) ).

  ENDMETHOD.

  METHOD alv_page_sync.
    DATA lr_full TYPE REF TO data.

    " selection and input of the rows shown go back to the rows they are
    " cut from
    IF mo_cgui_alv IS NOT BOUND OR mr_cgui_alv_page IS NOT BOUND.
      RETURN.
    ENDIF.
    lr_full = alv_shown( ).
    IF lr_full IS NOT BOUND.
      RETURN.
    ENDIF.
    mo_cgui_alv->page_write_back( full  = lr_full
                                  page  = mr_cgui_alv_page
                                  index = mt_cgui_alv_index ).

  ENDMETHOD.

  METHOD alv_edit_sync.
    DATA lr_src TYPE REF TO data.

    IF mo_cgui_alv IS NOT BOUND OR mr_cgui_alv_box IS NOT BOUND OR mo_cgui_alv->is_editable( ) = abap_false.
      RETURN.
    ENDIF.
    lr_src = cgui_alv_source( ).
    IF lr_src IS NOT BOUND.
      RETURN.
    ENDIF.
    mo_cgui_alv->box_write_back( source = lr_src
                                 box    = mr_cgui_alv_box ).

  ENDMETHOD.

  METHOD cgui_view_display.
    DATA view TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA temp170 TYPE REF TO /z2ui5/cl_cgui_selscreen.
    DATA lo_dynpro LIKE temp170.
    DATA page TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA temp17 TYPE xsdboolean.
    DATA lv_window TYPE abap_bool.
    DATA temp18 TYPE xsdboolean.
    DATA ls_button TYPE /z2ui5/cl_cgui_report=>ty_s_cgui_button.
    DATA toolbar TYPE REF TO /z2ui5/cl_ui5_view_builder.

    " submit( as_window ): the selection screen over the caller's view
    IF mv_cgui_as_window = abap_true AND mv_cgui_screen = cs_cgui_screen-selection AND mv_cgui_denied = abap_false.
      view_display_submit_window( ).
      RETURN.
    ENDIF.
    IF mv_cgui_as_window_on = abap_true.
      client->popup_destroy( ).
      mv_cgui_as_window_on = abap_false.
    ENDIF.

    view = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `View` ns = `mvc`
            )->a( n = `xmlns`        v = `sap.m`
            )->a( n = `xmlns:mvc`    v = `sap.ui.core.mvc`
            )->a( n = `xmlns:z2ui5`  v = `z2ui5.cc`
            )->a( n = `displayBlock` v = `true`
            )->a( n = `height`       v = `100%` ).

    " the PBO of a dynpro runs first - its title is the title of the page
    IF mv_cgui_screen = cs_cgui_screen-dynpro AND mv_cgui_denied = abap_false.
      temp170 = view_display_dynpro( ).
    ELSE.
      CLEAR temp170.
    ENDIF.
    lo_dynpro = temp170.

    temp17 = boolc( mv_cgui_screen = cs_cgui_screen-output OR mv_cgui_screen = cs_cgui_screen-dynpro OR mv_cgui_called = abap_true ).
    page = view->ele( `Page`
        )->a( n = `title`          t = mv_cgui_title
        )->a( n = `showNavButton`  b = temp17
        )->a( n = `navButtonPress` v = client->_event( cs_ucomm-back ) ).
    view_display_header( page ).

    temp18 = boolc( mv_cgui_screen = cs_cgui_screen-output
AND mv_cgui_window = abap_true
AND mt_cgui_level IS NOT INITIAL ).
    lv_window = temp18.
    " no authorization: nothing but the messages
    IF mv_cgui_denied = abap_true.
      CLEAR lv_window.
    ENDIF.
    ls_button = view_display_body( page   = page
                                         dynpro = lo_dynpro
                                         window = lv_window ).

    toolbar = page->ele( `footer`
        )->ele( `OverflowToolbar` ).

    messages_render( page    = page
                     toolbar = toolbar ).

    IF mv_cgui_denied = abap_true.
      client->view_display( view->stringify( ) ).
      RETURN.
    ENDIF.

    view_display_toolbar( toolbar = toolbar
                          button  = ls_button ).

    client->view_display( view->stringify( ) ).
    shortcuts_register( ).
    view_display_after( lv_window ).

  ENDMETHOD.

  METHOD view_display_header.
      DATA temp171 TYPE string.
      DATA temp172 TYPE /z2ui5/if_client=>ty_s_event_control.
    DATA temp173 TYPE /z2ui5/if_client=>ty_s_event_control.
      DATA temp174 TYPE /z2ui5/if_client=>ty_s_event_control.

    IF mv_cgui_cmd_on = abap_true AND mv_cgui_denied = abap_false.
      temp171 = 'Command'(054).
      page->ele( `headerContent`
          )->tag( `Input`
              )->a( n = `value`       v = client->_bind( mv_cgui_okcode )
              )->a( n = `placeholder` t = temp171
              )->a( n = `width`       v = `12rem`
              )->a( n = `submit`      v = client->_event( cs_ucomm-okcode ) ).
    ENDIF.

    " the storage controls read the variants and the parameter IDs out of
    " the browser's local storage into mv_cgui_variants and mv_cgui_spa and
    " report them when they differ from what the backend has - fired while
    " the first view still renders, so the event is queued instead of
    " dropped (check_queue_last); both report the same event, which handles
    " what arrived
    IF mo_cgui_store IS NOT BOUND.
      CLEAR temp172.
      temp172-check_queue_last = abap_true.
      page->tag( n = `Storage` ns = `z2ui5`
          )->a( n = `type`     v = `local`
          )->a( n = `prefix`   v = cv_cgui_variant_prefix
          )->a( n = `key`      t = cgui_variant_key( )
          )->a( n = `value`    v = client->_bind( mv_cgui_variants )
          )->a( n = `finished` v = client->_event( val    = cs_ucomm-variants_loaded
                                                   s_ctrl = temp172 ) ).
    ENDIF.
    " the input history of this report - read once, written by history_store( )
    CLEAR temp173.
    temp173-check_queue_last = abap_true.
    page->tag( n = `Storage` ns = `z2ui5`
        )->a( n = `type`     v = `local`
        )->a( n = `prefix`   v = cv_cgui_history_prefix
        )->a( n = `key`      t = cgui_variant_key( )
        )->a( n = `value`    v = client->_bind( mv_cgui_history )
        )->a( n = `finished` v = client->_event( val    = cs_ucomm-variants_loaded
                                                 s_ctrl = temp173 ) ).
    " the parameter IDs - a server store has them already (spa_load( ))
    IF mo_cgui_store IS NOT BOUND.
      CLEAR temp174.
      temp174-check_queue_last = abap_true.
      page->tag( n = `Storage` ns = `z2ui5`
          )->a( n = `type`     v = `local`
          )->a( n = `prefix`   v = cv_cgui_spa_prefix
          )->a( n = `key`      v = cv_cgui_spa_key
          )->a( n = `value`    v = client->_bind( mv_cgui_spa )
          )->a( n = `finished` v = client->_event( val    = cs_ucomm-variants_loaded
                                                   s_ctrl = temp174 ) ).
    ENDIF.

  ENDMETHOD.

  METHOD view_display_body.
      DATA screen TYPE REF TO /z2ui5/cl_cgui_selscreen.

    " no authorization: nothing but the messages
    IF mv_cgui_denied = abap_true.
      RETURN.
    ENDIF.
    IF dynpro IS BOUND.
      dynpro->render( page ).
      gui_docked( dynnr = mv_cgui_dynpro
                  node  = page ).
      CLEAR result.
      result-text = 'Continue'(046).
      result-icon = `sap-icon://accept`.
      result-ucomm = cs_ucomm-enter.
    ELSEIF mv_cgui_screen = cs_cgui_screen-output.
      IF window = abap_true.
        view_display_window_base( page ).
      ELSE.
        view_display_output( page ).
      ENDIF.
      CLEAR result.
      result-text = 'Back'(025).
      result-icon = `sap-icon://nav-back`.
      result-ucomm = cs_ucomm-back.
    ELSE.
      screen = selection_screen_prepare( ).
      screen->render( page ).
      gui_docked( dynnr = `1000`
                  node  = page ).
      CLEAR result.
      result-text = 'Execute'(026).
      result-icon = `sap-icon://begin`.
      result-ucomm = cs_ucomm-execute.
    ENDIF.


  ENDMETHOD.

  METHOD view_display_toolbar.
      DATA temp175 LIKE sy-subrc.
        DATA temp176 TYPE string.
      DATA temp177 LIKE sy-subrc.
        DATA temp178 TYPE string.
      DATA temp179 LIKE sy-subrc.
        DATA temp180 TYPE string.
      DATA temp181 LIKE sy-subrc.
        DATA temp182 TYPE string.
        DATA temp183 TYPE string.
      DATA temp184 LIKE sy-subrc.
        DATA temp185 TYPE string.

    IF mv_cgui_screen = cs_cgui_screen-selection AND mt_cgui_field IS NOT INITIAL.
      " RS_SET_SELSCREEN_STATUS switches standard functions off
      IF mo_cgui_job IS BOUND.
        READ TABLE mt_cgui_excl_sel WITH KEY table_line = cs_ucomm-background TRANSPORTING NO FIELDS.
        temp175 = sy-subrc.
      ENDIF.
      IF mo_cgui_job IS BOUND AND NOT temp175 = 0.
        temp176 = 'Execute in Background'(049).
        toolbar->tag( `Button`
            )->a( n = `text`  t = temp176
            )->a( n = `icon`  v = `sap-icon://history`
            )->a( n = `press` v = client->_event( cs_ucomm-background ) ).
      ENDIF.
      READ TABLE mt_cgui_excl_sel WITH KEY table_line = cs_ucomm-variant_get TRANSPORTING NO FIELDS.
      temp177 = sy-subrc.
      IF NOT temp177 = 0.
        temp178 = 'Get Variant'(016).
        toolbar->tag( `Button`
            )->a( n = `text`  t = temp178
            )->a( n = `icon`  v = `sap-icon://open-folder`
            )->a( n = `press` v = client->_event( cs_ucomm-variant_get ) ).
      ENDIF.
      READ TABLE mt_cgui_excl_sel WITH KEY table_line = cs_ucomm-variant_save TRANSPORTING NO FIELDS.
      temp179 = sy-subrc.
      IF NOT temp179 = 0.
        temp180 = 'Save as Variant'(014).
        toolbar->tag( `Button`
            )->a( n = `text`  t = temp180
            )->a( n = `icon`  v = `sap-icon://save`
            )->a( n = `press` v = client->_event( cs_ucomm-variant_save ) ).
      ENDIF.
      READ TABLE mt_cgui_excl_sel WITH KEY table_line = cs_ucomm-variant_delete TRANSPORTING NO FIELDS.
      temp181 = sy-subrc.
      IF NOT temp181 = 0.
        temp182 = 'Delete Variant'(007).
        toolbar->tag( `Button`
            )->a( n = `text`  t = temp182
            )->a( n = `icon`  v = `sap-icon://delete`
            )->a( n = `press` v = client->_event( cs_ucomm-variant_delete ) ).
      ENDIF.
      IF mv_cgui_draft_restored = abap_true.
        temp183 = 'Discard Draft'(071).
        toolbar->tag( `Button`
            )->a( n = `text`  t = temp183
            )->a( n = `icon`  v = `sap-icon://delete`
            )->a( n = `press` v = client->_event( cs_ucomm-draft_discard ) ).
      ENDIF.
      READ TABLE mt_cgui_excl_sel WITH KEY table_line = cs_ucomm-link_copy TRANSPORTING NO FIELDS.
      temp184 = sy-subrc.
      IF NOT temp184 = 0.
        temp185 = 'Copy Link'(027).
        toolbar->tag( `Button`
            )->a( n = `text`    t = temp185
            )->a( n = `icon`    v = `sap-icon://chain-link`
            )->a( n = `press`   v = client->_event( cs_ucomm-link_copy ) ).
      ENDIF.

    ENDIF.

    view_display_toolbar_keys( toolbar = toolbar
                               button  = button ).

  ENDMETHOD.

  METHOD view_display_toolbar_keys.
      DATA ls_fkey LIKE LINE OF mt_cgui_fkey.
      DATA ls_pf LIKE LINE OF mt_cgui_pf.
        DATA temp186 TYPE string.
        DATA temp59 LIKE sy-subrc.
        DATA temp60 LIKE sy-subrc.
      DATA temp187 LIKE sy-subrc.
        DATA temp188 TYPE string.
    DATA temp189 LIKE sy-subrc.
      DATA temp190 TYPE string.

    " SELECTION-SCREEN FUNCTION KEY - and SET PF-STATUS on the output
    IF mv_cgui_screen = cs_cgui_screen-selection.
      LOOP AT mt_cgui_fkey INTO ls_fkey.
        toolbar->tag( `Button`
            )->a( n = `text`  t = ls_fkey-text
            )->a( n = `icon`  v = ls_fkey-icon
            )->a( n = `press` v = client->_event( ls_fkey-ucomm ) ).
      ENDLOOP.
    ELSE.
      LOOP AT mt_cgui_pf INTO ls_pf.
        temp186 = to_upper( ls_pf-name ).
        temp60 = sy-subrc.
        READ TABLE mt_cgui_excl_out WITH KEY table_line = temp186 TRANSPORTING NO FIELDS.
        temp59 = sy-subrc.
        sy-subrc = temp60.
        IF temp59 = 0.
          CONTINUE.
        ENDIF.
        toolbar->tag( `Button`
            )->a( n = `text`    t = ls_pf-text
            )->a( n = `icon`    v = ls_pf-icon
            )->a( n = `tooltip` t = ls_pf-tooltip
            )->a( n = `press`   v = client->_event( ls_pf-name ) ).
      ENDLOOP.
      IF mv_cgui_screen <> cs_cgui_screen-dynpro.
        READ TABLE mt_cgui_excl_out WITH KEY table_line = cs_ucomm-print TRANSPORTING NO FIELDS.
        temp187 = sy-subrc.
      ENDIF.
      IF mv_cgui_screen <> cs_cgui_screen-dynpro AND NOT temp187 = 0.
        temp188 = 'Print'(034).
        toolbar->tag( `Button`
            )->a( n = `text`  t = temp188
            )->a( n = `icon`  v = `sap-icon://print`
            )->a( n = `press` v = client->_event( cs_ucomm-print ) ).
      ENDIF.
    ENDIF.

    toolbar->tag( `ToolbarSpacer` ).
    IF button-ucomm = cs_ucomm-execute.
      READ TABLE mt_cgui_excl_sel WITH KEY table_line = cs_ucomm-execute TRANSPORTING NO FIELDS.
      temp189 = sy-subrc.
    ENDIF.
    IF NOT ( button-ucomm = cs_ucomm-execute AND temp189 = 0 ).
      IF button-ucomm = cs_ucomm-execute.
        temp190 = `F8`.
      ELSEIF button-ucomm = cs_ucomm-enter.
        temp190 = `Enter`.
      ELSE.
        temp190 = `F3`.
      ENDIF.
      toolbar->tag( `Button`
          )->a( n = `text`    t = button-text
          )->a( n = `icon`    v = button-icon
          )->a( n = `type`    v = `Emphasized`
          )->a( n = `tooltip` v = temp190
          )->a( n = `press`   v = client->_event( button-ucomm ) ).
    ENDIF.


  ENDMETHOD.

  METHOD view_display_after.
      DATA temp191 TYPE string_table.
      DATA temp193 TYPE string_table.

    " inside the Fiori launchpad the shell shows the title of the report
    IF client->get( )-check_launchpad_active = abap_true AND mv_cgui_title <> mv_cgui_title_shell.
      mv_cgui_title_shell = mv_cgui_title.
      CLEAR temp191.
      INSERT mv_cgui_title INTO TABLE temp191.
      client->follow_up_action( val   = client->cs_event-set_title_launchpad
                                t_arg = temp191 ).
    ENDIF.

    " SET CURSOR FIELD
    IF mv_cgui_screen = cs_cgui_screen-selection AND mv_cgui_cursor_field IS NOT INITIAL.
      CLEAR temp193.
      INSERT /z2ui5/cl_cgui_selscreen=>field_id( mv_cgui_cursor_field ) INTO TABLE temp193.
      client->follow_up_action( val   = client->cs_event-set_focus
                                t_arg = temp193 ).
      CLEAR mv_cgui_cursor_field.
    ENDIF.

    IF window = abap_true.
      view_display_window( ).
    ELSEIF mv_cgui_window_shown = abap_true.
      client->popup_destroy( ).
    ENDIF.
    mv_cgui_window_shown = window.

    IF mv_cgui_dynnr IS NOT INITIAL.
      view_display_dynnr( ).
    ENDIF.

  ENDMETHOD.

  METHOD cgui_selscreen_layout.

    IF mv_cgui_using_dynnr IS NOT INITIAL.
      cgui_selscreen_dynnr( dynnr  = mv_cgui_using_dynnr
                              screen = screen ).
      RETURN.
    ENDIF.
    selection_screen( screen ).

  ENDMETHOD.

  METHOD selection_screen_prepare.
    DATA temp195 LIKE LINE OF mt_cgui_vrm.
    DATA lr_vrm LIKE REF TO temp195.
    DATA temp196 TYPE /z2ui5/cl_cgui_memory=>ty_t_history.
    DATA ls_history LIKE LINE OF temp196.

    result = /z2ui5/cl_cgui_selscreen=>factory( client          = client
                                               value_help_auto = abap_true ).
    cgui_selscreen_layout( result ).
    LOOP AT mt_cgui_vrm REFERENCE INTO lr_vrm.
      result->set_listbox_values( name   = lr_vrm->name
                                  values = lr_vrm->values ).
    ENDLOOP.
    mo_cgui_screen = result.
    at_selection_screen_output( result ).
    CLEAR mo_cgui_screen.
    /z2ui5/cl_cgui_memory=>variant_attributes_apply( ctx    = cgui_memory_ctx( )
                                                    screen = result ).
    value_state_set( result ).
    mt_cgui_field = result->get_fields( ).
    mt_cgui_fkey = result->get_function_keys( ).
    so_buffer_prepare( result ).
    tab_binding_prepare( result ).
    temp196 = /z2ui5/cl_cgui_memory=>history_get( cgui_memory_ctx( ) ).
    LOOP AT temp196 INTO ls_history.
      result->set_history( name   = ls_history-name
                           values = ls_history-values ).
    ENDLOOP.

  ENDMETHOD.

  METHOD view_display_submit_window.

    DATA screen TYPE REF TO /z2ui5/cl_cgui_selscreen.
    DATA lo_dialog TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA temp197 TYPE string.
    DATA temp61 TYPE string.
    screen = selection_screen_prepare( ).

    lo_dialog = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `FragmentDefinition` ns = `core`
        )->a( n = `xmlns`      v = `sap.m`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->ele( `Dialog`
        )->a( n = `title`        t = mv_cgui_title
        )->a( n = `contentWidth` v = `40rem`
        )->a( n = `resizable`    b = abap_true
        )->a( n = `draggable`    b = abap_true ).

    screen->render( lo_dialog->ele( `content` ) ).
    " the messages of the checks - a bar of their own only when there are any
    IF mt_cgui_log IS NOT INITIAL.
      messages_render( page    = lo_dialog
                       toolbar = lo_dialog->ele( `subHeader` )->ele( `OverflowToolbar` ) ).
    ENDIF.

    temp197 = 'Execute'(026).
    temp61 = 'Cancel'(068).
    lo_dialog->ele( `buttons`
        )->tag( `Button`
        )->a( n = `text`    t = temp197
        )->a( n = `icon`    v = `sap-icon://begin`
        )->a( n = `type`    v = `Emphasized`
        )->a( n = `tooltip` v = `F8`
        )->a( n = `press`   v = client->_event( cs_ucomm-execute )
        )->tag( `Button`
        )->a( n = `text`    t = temp61
        )->a( n = `icon`    v = `sap-icon://decline`
        )->a( n = `press`   v = client->_event( cs_ucomm-back ) ).

    client->popup_display( lo_dialog->stringify( ) ).
    mv_cgui_as_window_on = abap_true.

  ENDMETHOD.

  METHOD view_display_dynnr.

    " CALL SELECTION-SCREEN ... AS WINDOW - bound to the attributes of the
    " report like the selection screen itself
    DATA screen TYPE REF TO /z2ui5/cl_cgui_selscreen.
    DATA temp198 TYPE string.
    DATA lo_dialog TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA lo_content TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA temp199 LIKE LINE OF mt_cgui_log.
    DATA lr_msg LIKE REF TO temp199.
    DATA temp200 TYPE string.
    DATA temp62 TYPE string.
    screen = /z2ui5/cl_cgui_selscreen=>factory( client ).
    cgui_selscreen_dynnr( dynnr  = mv_cgui_dynnr
                            screen = screen ).
    " its PBO: AT SELECTION-SCREEN OUTPUT, as for every selection screen
    mo_cgui_screen = screen.
    at_selection_screen_output( screen ).
    CLEAR mo_cgui_screen.
    mt_cgui_dynnr_field = screen->get_fields( ).

    IF mv_cgui_dynnr_title IS NOT INITIAL.
      temp198 = mv_cgui_dynnr_title.
    ELSE.
      temp198 = mv_cgui_title.
    ENDIF.
    lo_dialog = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `FragmentDefinition` ns = `core`
        )->a( n = `xmlns`      v = `sap.m`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->ele( `Dialog`
        )->a( n = `title`        t = temp198
        )->a( n = `contentWidth` v = `40rem`
        )->a( n = `afterClose`   v = client->_event( cs_ucomm-screen_cancel ) ).

    lo_content = lo_dialog->ele( `content` ).
    LOOP AT mt_cgui_log REFERENCE INTO lr_msg WHERE type = `E`.
      lo_content->tag( `MessageStrip`
          )->a( n = `text`  t = lr_msg->text
          )->a( n = `type`  v = `Error`
          )->a( n = `class` v = `sapUiSmallMargin` ).
    ENDLOOP.
    screen->render( lo_content ).

    temp200 = 'OK'(029).
    temp62 = 'Cancel'(030).
    lo_dialog->ele( `buttons`
        )->tag( `Button`
        )->a( n = `text`  t = temp200
        )->a( n = `type`  v = `Emphasized`
        )->a( n = `press` v = client->_event( cs_ucomm-screen_ok )
        )->tag( `Button`
        )->a( n = `text`  t = temp62
        )->a( n = `press` v = client->_event( cs_ucomm-screen_cancel ) ).

    client->popup_display( lo_dialog->stringify( ) ).

  ENDMETHOD.

  METHOD alv_render.

    FIELD-SYMBOLS <tab>  TYPE STANDARD TABLE.
    FIELD-SYMBOLS <page> TYPE STANDARD TABLE.
      DATA lr_src TYPE REF TO data.
        DATA lr_tab TYPE REF TO data.
        DATA lv_all TYPE i.
          DATA lr_sums TYPE REF TO data.
        DATA lt_index TYPE /z2ui5/cl_cgui_alv=>ty_t_index.
        DATA lv_total TYPE i.
          DATA lv_row LIKE LINE OF lt_index.
            FIELD-SYMBOLS <page_row> TYPE data.

    IF mo_cgui_alv IS BOUND.
      lr_src = cgui_alv_source( ).
      IF lr_src IS BOUND.
        " the copy with the box field follows the table of the report
        ASSIGN lr_src->* TO <tab>.
        IF mo_cgui_alv->has_selection( ) = abap_true
            AND mo_cgui_alv->has_box_field( <tab> ) = abap_false.
          alv_box_refresh( lr_src ).
        ENDIF.
        lr_tab = alv_shown( ).
        ASSIGN lr_tab->* TO <tab>.
        IF mv_cgui_layout_done = abap_false.
          layout_default_apply( <tab> ).
        ENDIF.
        " filtered: the browser gets a copy of the rows the filter lets
        " through, mt_cgui_alv_index leads back to the rows of the table.
        " Paged (set_paging): the copy holds the page shown of the order the
        " grid pages through (alv_page_load( ))
        lv_all = lines( <tab> ).
        CLEAR: mr_cgui_alv_page, mt_cgui_alv_index, mt_cgui_alv_order.
        IF mo_cgui_alv->get_page_size( ) > 0.
          mt_cgui_alv_order = mo_cgui_alv->page_order( <tab> ).
          " the totals add up every row of the order, not the ones the
          " page holds
          lr_sums = alv_order_rows( lr_tab ).
          CREATE DATA mr_cgui_alv_page LIKE <tab>.
          alv_page_load( ).
          ASSIGN mr_cgui_alv_page->* TO <tab>.
          mo_cgui_alv->render( node   = node
                               client = client
                               tab    = <tab>
                               total  = mv_cgui_alv_total
                               all    = lv_all
                               sums   = lr_sums ).
          RETURN.
        ENDIF.
        lt_index = mo_cgui_alv->filter_index( <tab> ).
        lv_total = lines( lt_index ).
        IF mo_cgui_alv->is_filtered( ) = abap_true.
          CREATE DATA mr_cgui_alv_page LIKE <tab>.
          ASSIGN mr_cgui_alv_page->* TO <page>.
          " empty - the transpiled runtime copies the rows along with LIKE
          CLEAR <page>.
          LOOP AT lt_index INTO lv_row.
            READ TABLE <tab> ASSIGNING <page_row> INDEX lv_row.
            IF sy-subrc = 0.
              INSERT <page_row> INTO TABLE <page>.
              INSERT lv_row INTO TABLE mt_cgui_alv_index.
            ENDIF.
          ENDLOOP.
          ASSIGN mr_cgui_alv_page->* TO <tab>.
        ENDIF.
        mo_cgui_alv->render( node   = node
                             client = client
                             tab    = <tab>
                             total  = lv_total
                             all    = lv_all ).
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD view_display_output.
      DATA lt_input_bind TYPE /z2ui5/cl_cgui_list=>ty_t_input_bind.
      FIELD-SYMBOLS <input> LIKE LINE OF mt_cgui_list_input.
        DATA lv_input LIKE sy-tabix.
        DATA temp201 TYPE /z2ui5/cl_cgui_list=>ty_s_input_bind.

    " the controls on the list - cl_gui_container=>default_screen, a
    " docking container of the run - above what it writes
    gui_docked( dynnr = `LIST`
                node  = page ).

    " a grid of the report shows the ALV in its container
    IF mo_cgui_alv IS BOUND AND mv_cgui_grid IS INITIAL.
      alv_render( page ).
    ENDIF.

    IF mo_cgui_tree IS BOUND.
      mt_cgui_tree_view = mo_cgui_tree->view( ).
      mo_cgui_tree->render( node      = page
                            client    = client
                            view      = mt_cgui_tree_view
                            rows_bind = client->_bind( mt_cgui_tree_view ) ).
    ENDIF.

    IF mo_cgui_list IS BOUND.
      " the input fields bound to their lines of mt_cgui_list_input
      mt_cgui_list_input = mo_cgui_list->get_inputs( ).
      LOOP AT mt_cgui_list_input ASSIGNING <input>.
        lv_input = sy-tabix.
        CLEAR temp201.
        temp201-id = <input>-id.
        temp201-value = client->_bind( val = <input>-value tab = mt_cgui_list_input tab_index = lv_input ).
        temp201-flag = client->_bind( val = <input>-flag tab = mt_cgui_list_input tab_index = lv_input ).
        INSERT temp201 INTO TABLE lt_input_bind.
      ENDLOOP.
      mo_cgui_list->set_input_binds( lt_input_bind ).
      mo_cgui_list->render( node   = page
                            client = client
                            inputs = mt_cgui_list_input ).
    ENDIF.

  ENDMETHOD.

  METHOD value_state_set.

    DATA lv_state TYPE string.

    DATA temp202 LIKE LINE OF mt_cgui_log.
    DATA lr_msg LIKE REF TO temp202.
    LOOP AT mt_cgui_log REFERENCE INTO lr_msg WHERE field IS NOT INITIAL.
      CASE lr_msg->type.
        WHEN `E` OR `A`.
          lv_state = `Error`.
        WHEN `W`.
          lv_state = `Warning`.
        WHEN `S`.
          lv_state = `Success`.
        WHEN OTHERS.
          lv_state = `Information`.
      ENDCASE.
      screen->set_value_state( name  = lr_msg->field
                               text  = lr_msg->text
                               state = lv_state ).
    ENDLOOP.

  ENDMETHOD.

  METHOD cgui_messages_display.

    " S as a toast, I as a box - and W, E, A open the message popover,
    " which lists the I messages of the run as well
    DATA lv_text    TYPE string.
    DATA lv_popover TYPE abap_bool.

    DATA temp203 LIKE LINE OF mt_cgui_msg.
    DATA lr_msg LIKE REF TO temp203.
    DATA lv_listed LIKE abap_false.
        DATA temp204 TYPE string_table.
    DATA lv_box TYPE string.
    DATA ls_box LIKE LINE OF mt_cgui_box.
      DATA temp206 TYPE string.
      DATA temp207 TYPE string.
          DATA temp63 TYPE string.
          DATA temp64 TYPE string.
    LOOP AT mt_cgui_msg REFERENCE INTO lr_msg.
      CASE lr_msg->type.
        WHEN `S`.
          client->message_toast_display( lr_msg->text ).
        WHEN `I`.
          IF lv_text IS NOT INITIAL.
            lv_text = lv_text && cl_abap_char_utilities=>newline.
          ENDIF.
          lv_text = lv_text && lr_msg->text.
        WHEN OTHERS.
          lv_popover = abap_true.
      ENDCASE.
    ENDLOOP.

    " a popup opened in this roundtrip covers the screen - the popover waits
    " for the screen to show again
    lv_listed = abap_false.
    IF lv_popover = abap_true AND mv_cgui_nav = abap_true.
      mv_cgui_log_later = abap_true.
      lv_listed = abap_true.
    ELSEIF mv_cgui_nav = abap_false AND mv_cgui_dynnr IS INITIAL.
      IF mv_cgui_log_later = abap_true AND mt_cgui_log IS NOT INITIAL.
        lv_popover = abap_true.
      ENDIF.
      mv_cgui_log_later = abap_false.
      IF lv_popover = abap_true.
        lv_listed = abap_true.
        " the popover is part of the screen, and opened in a roundtrip of its
        " own: opened by the response that builds the screen, it stayed open
        " without ever being rendered (the frontend holds the rendering back
        " while it swaps the view). A timer of no time raises that roundtrip
        CLEAR temp204.
        INSERT cs_ucomm-messages_open INTO TABLE temp204.
        INSERT `0` INTO TABLE temp204.
        INSERT `X` INTO TABLE temp204.
        client->follow_up_action( val   = client->cs_event-start_timer
                                  t_arg = temp204 ).
      ENDIF.
    ENDIF.
    " the I messages - in the popover when it opens, else in a box
    IF lv_listed = abap_true.
      CLEAR lv_text.
    ENDIF.

    " _msg_box( ): one box, its type the worst of the messages - the I
    " messages of the run in it as well, a second box would replace the first
    IF mt_cgui_box IS INITIAL.
      IF lv_text IS NOT INITIAL.
        client->message_box_display( text = lv_text
                                     type = `information` ).
      ENDIF.
      RETURN.
    ENDIF.
    lv_box = `information`.
    LOOP AT mt_cgui_box INTO ls_box.
      IF lv_text IS INITIAL.
        temp206 = ls_box-text.
      ELSE.
        temp206 = lv_text && cl_abap_char_utilities=>newline && ls_box-text.
      ENDIF.
      lv_text = temp206.
      CASE ls_box-type.
        WHEN `E` OR `A`.
          temp207 = `error`.
        WHEN `W`.
          IF lv_box = `error`.
            temp63 = lv_box.
          ELSE.
            temp63 = `warning`.
          ENDIF.
          temp207 = temp63.
        WHEN `S`.
          IF lv_box = `information`.
            temp64 = `success`.
          ELSE.
            temp64 = lv_box.
          ENDIF.
          temp207 = temp64.
        WHEN OTHERS.
          temp207 = lv_box.
      ENDCASE.
      lv_box = temp207.
    ENDLOOP.
    client->message_box_display( text = lv_text
                                 type = lv_box ).

  ENDMETHOD.

  METHOD messages_render.

    " the button counts the messages of the run - icon and type follow the
    " worst of them - and opens the popover in the browser, no roundtrip.
    " The popover is a dependent of the page, not a popover of its own: it
    " comes and goes with the screen it belongs to
    DATA lv_index TYPE i.
    DATA lv_icon TYPE string.
    DATA lv_type TYPE string.
    DATA temp208 LIKE sy-subrc.
    DATA temp209 LIKE sy-tabix.
    DATA temp210 TYPE string_table.
    DATA temp65 TYPE string.
    DATA items TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA temp212 LIKE LINE OF mt_cgui_log.
    DATA lr_msg LIKE REF TO temp212.
      DATA temp213 TYPE string.
      DATA temp19 TYPE xsdboolean.

    IF mt_cgui_log IS INITIAL.
      RETURN.
    ENDIF.

    lv_icon = `sap-icon://message-information`.
    lv_type = `Transparent`.
    temp209 = sy-tabix.
    READ TABLE mt_cgui_log WITH KEY type = `W` TRANSPORTING NO FIELDS.
    temp208 = sy-subrc.
    sy-tabix = temp209.
    IF temp208 = 0.
      lv_icon = `sap-icon://message-warning`.
      lv_type = `Default`.
    ENDIF.
    LOOP AT mt_cgui_log TRANSPORTING NO FIELDS WHERE type = `E` OR type = `A`.
      lv_icon = `sap-icon://message-error`.
      lv_type = `Reject`.
      EXIT.
    ENDLOOP.

    CLEAR temp210.
    INSERT cv_cgui_popover_id INTO TABLE temp210.
    INSERT `toggleBy` INTO TABLE temp210.
    INSERT cv_cgui_messages_id INTO TABLE temp210.
    temp65 = 'Messages'(031).
    toolbar->tag( `Button`
        )->a( n = `id`      v = cv_cgui_messages_id
        )->a( n = `icon`    v = lv_icon
        )->a( n = `type`    v = lv_type
        )->a( n = `text`    t = |{ lines( mt_cgui_log ) }|
        )->a( n = `tooltip` t = temp65
        )->a( n = `press`   v = client->follow_up_action( val   = client->cs_event-control_by_id
                                                          t_arg = temp210 ) ).

    items = page->ele( `dependents`
        )->ele( `MessagePopover`
            )->a( n = `id`               v = cv_cgui_popover_id
            )->a( n = `placement`        v = `Top`
            )->a( n = `activeTitlePress` v = client->_event( val = cs_ucomm-message_focus
                                                             arg = `${$parameters>/item}` )
        )->ele( `items` ).

    " the id carries the index into the log: the event hands the item over
    " as its properties and its id, and the id leads back to the field
    LOOP AT mt_cgui_log REFERENCE INTO lr_msg.
      lv_index = sy-tabix.
      CASE lr_msg->type.
        WHEN `E` OR `A`.
          temp213 = `Error`.
        WHEN `W`.
          temp213 = `Warning`.
        WHEN OTHERS.
          temp213 = `Information`.
      ENDCASE.
      temp19 = boolc( lr_msg->field IS NOT INITIAL AND mv_cgui_screen = cs_cgui_screen-selection ).
      items->tag( `MessageItem`
          )->a( n = `id`          t = |cgui_msg_{ lv_index }|
          )->a( n = `type`        v = temp213
          )->a( n = `title`       t = lr_msg->text
          )->a( n = `subtitle`    t = message_field_text( lr_msg->field )
          )->a( n = `activeTitle` b = temp19 ).
    ENDLOOP.

  ENDMETHOD.

  METHOD message_focus.

    DATA lv_index TYPE string.

    DATA temp214 TYPE string_table.
    DATA lv_length TYPE i.
    DATA lv_digits TYPE i.
      DATA lv_digit TYPE string.
    DATA temp216 TYPE i.
    DATA lr_msg TYPE REF TO /z2ui5/cl_cgui_report=>ty_s_cgui_msg.
    DATA temp217 TYPE string_table.
    CLEAR temp214.
    INSERT cv_cgui_popover_id INTO TABLE temp214.
    INSERT `close` INTO TABLE temp214.
    client->follow_up_action( val   = client->cs_event-control_by_id
                              t_arg = temp214 ).

    " the id of the item, cgui_msg_<n> - n is the index into the log
    lv_index = substring_after( val = arg
                                sub = `cgui_msg_` ).
    IF lv_index IS INITIAL.
      RETURN.
    ENDIF.
    lv_length = strlen( lv_index ).
    lv_digits = 0.
    WHILE lv_digits < lv_length.
      lv_digit = substring( val = lv_index off = lv_digits len = 1 ).
      IF lv_digit CN `0123456789`.
        EXIT.
      ENDIF.
      lv_digits = lv_digits + 1.
    ENDWHILE.
    IF lv_digits = 0.
      RETURN.
    ENDIF.
    lv_index = substring( val = lv_index len = lv_digits ).

    temp216 = lv_index.
    READ TABLE mt_cgui_log REFERENCE INTO lr_msg INDEX temp216.
    IF sy-subrc <> 0 OR lr_msg->field IS INITIAL OR mv_cgui_screen <> cs_cgui_screen-selection.
      RETURN.
    ENDIF.

    CLEAR temp217.
    INSERT /z2ui5/cl_cgui_selscreen=>field_id( lr_msg->field ) INTO TABLE temp217.
    client->follow_up_action( val   = client->cs_event-set_focus
                              t_arg = temp217 ).

  ENDMETHOD.

  METHOD message_field_text.
    DATA lr_field TYPE REF TO /z2ui5/cl_cgui_selscreen=>ty_s_field.

    IF field IS INITIAL.
      RETURN.
    ENDIF.
    READ TABLE mt_cgui_field REFERENCE INTO lr_field WITH KEY name = field.
    IF sy-subrc = 0.
      result = lr_field->text.
    ELSE.
      result = field.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
