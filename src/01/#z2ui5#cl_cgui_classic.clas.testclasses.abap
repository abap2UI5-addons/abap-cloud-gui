CLASS ltcl_test DEFINITION DEFERRED.
CLASS /z2ui5/cl_cgui_classic DEFINITION LOCAL FRIENDS ltcl_test.

" a variant store of a customer - in memory, plugged in with
" set_variant_store( ); it travels in the draft with the report
CLASS ltcl_variant_store DEFINITION FINAL INHERITING FROM /z2ui5/cl_utk_var_store.
  PUBLIC SECTION.
    METHODS load REDEFINITION.
    METHODS save REDEFINITION.
    METHODS delete REDEFINITION.
    METHODS check_sharing REDEFINITION.
    DATA mt_variant TYPE /z2ui5/cl_cgui_variant=>ty_t_variant.
ENDCLASS.

" the store every report of the tests starts with - what the table
" Z2UI5_UTK1 of ui-kit is to a report on a system: one set of variants
" behind every store object, whichever report holds it, and none of it in
" the draft. In memory and emptied before each test, because the table
" keeps what a test saved under names that are the same on every run and
" for every user: the next user's run found a private layout it may not
" save over (alv_layout_without_store) and customizing parameters that
" were there before the test set any (parameter_levels)
CLASS ltcl_server_store DEFINITION FINAL INHERITING FROM /z2ui5/cl_utk_var_store.
  PUBLIC SECTION.
    METHODS load REDEFINITION.
    METHODS save REDEFINITION.
    METHODS delete REDEFINITION.
    CLASS-METHODS reset.
  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_s_row,
        app     TYPE string,
        variant TYPE /z2ui5/cl_utk_var_store=>ty_s_variant,
      END OF ty_s_row.
    CLASS-DATA gt_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
ENDCLASS.

" a layout store of a customer - in memory, plugged in with
" set_layout_store( ); the tests keep the default store, the table
" Z2UI5_UTK1 of ui-kit, out of the way with it
CLASS ltcl_layout_store DEFINITION FINAL INHERITING FROM /z2ui5/cl_utk_layo_store.
  PUBLIC SECTION.
    METHODS load REDEFINITION.
    METHODS save REDEFINITION.
    METHODS delete REDEFINITION.
    METHODS check_sharing REDEFINITION.
    DATA mt_layout TYPE /z2ui5/cl_cgui_layout=>ty_t_saved.
ENDCLASS.

CLASS ltcl_layout_store IMPLEMENTATION.
  METHOD load.
    result = mt_layout.
  ENDMETHOD.

  METHOD save.
    IF layout-is_default = abap_true.
      LOOP AT mt_layout REFERENCE INTO DATA(lr_layout).
        lr_layout->is_default = abap_false.
      ENDLOOP.
    ENDIF.
    DELETE mt_layout WHERE name = layout-name.
    INSERT layout INTO TABLE mt_layout.
  ENDMETHOD.

  METHOD delete.
    DELETE mt_layout WHERE name = name.
  ENDMETHOD.

  METHOD check_sharing.
    result = abap_true.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_server_store IMPLEMENTATION.
  METHOD load.
    DATA(lv_app) = to_upper( app ).
    LOOP AT gt_row INTO DATA(ls_row) WHERE app = lv_app.
      INSERT ls_row-variant INTO TABLE result.
    ENDLOOP.
    SORT result BY name.
  ENDMETHOD.

  METHOD save.
    DATA(ls_row) = VALUE ty_s_row( app     = to_upper( app )
                                   variant = variant ).
    " a variant belongs to the user who saved it first
    IF ls_row-variant-owner IS INITIAL.
      ls_row-variant-owner = sy-uname.
    ENDIF.
    DELETE gt_row WHERE app = ls_row-app AND variant-name = variant-name.
    INSERT ls_row INTO TABLE gt_row.
  ENDMETHOD.

  METHOD delete.
    DATA(lv_app) = to_upper( app ).
    DELETE gt_row WHERE app = lv_app AND variant-name = name.
  ENDMETHOD.

  METHOD reset.
    CLEAR gt_row.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_variant_store IMPLEMENTATION.
  METHOD load.
    result = mt_variant.
  ENDMETHOD.

  METHOD save.
    DELETE mt_variant WHERE name = variant-name.
    INSERT variant INTO TABLE mt_variant.
  ENDMETHOD.

  METHOD delete.
    DELETE mt_variant WHERE name = name.
  ENDMETHOD.

  METHOD check_sharing.
    result = abap_false.
  ENDMETHOD.
ENDCLASS.

" a report as the tests drive it - every kind of field, a list or an ALV
" the report the tests run: ltcl_test reaches the protected members of
" z2ui5_cl_cgui_report and of its classic layer through a reference typed
" with this class, so the friendship has to come from this class too. The
" tests of the report runtime live here, in z2ui5_cl_cgui_classic: a test
" class in z2ui5_cl_cgui_report that inherits from its subclass is a cycle
" the transpiled runtime does not load
CLASS ltcl_report DEFINITION INHERITING FROM /z2ui5/cl_cgui_classic FINAL FRIENDS ltcl_test.

  PUBLIC SECTION.
    TYPES ty_c4 TYPE c LENGTH 4.
    TYPES:
      BEGIN OF ty_s_row,
        carrid TYPE c LENGTH 3,
        seats  TYPE i,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    TYPES:
      BEGIN OF ty_s_pick,
        value TYPE c LENGTH 4,
      END OF ty_s_pick.
    TYPES ty_t_pick TYPE STANDARD TABLE OF ty_s_pick WITH EMPTY KEY.

    DATA p_carrid    TYPE c LENGTH 3.
    DATA p_text      TYPE c LENGTH 20.
    DATA p_hidden    TYPE c LENGTH 1.
    DATA s_date      TYPE RANGE OF d.
    DATA s_code      TYPE RANGE OF ty_c4.
    " NO-DISPLAY - a switch only SUBMIT sets
    DATA s_hidden    TYPE RANGE OF ty_c4.
    DATA mt_row      TYPE ty_t_row.
    DATA mv_alv      TYPE abap_bool.
    " SET PF-STATUS in START-OF-SELECTION - the status of the list
    DATA mv_status   TYPE abap_bool.
    " START-OF-SELECTION writes nothing / asks first (POPUP_TO_CONFIRM, the
    " rest follows in at_user_command( 'ASK' ))
    DATA mv_empty    TYPE abap_bool.
    DATA mv_ask      TYPE abap_bool.
    " AT LINE-SELECTION: SET PF-STATUS, CALL SCREEN 100
    DATA mv_line_status TYPE abap_bool.
    DATA mv_line_dynpro TYPE abap_bool.
    " AT USER-COMMAND writes a list
    DATA mv_cmd_write TYPE abap_bool.
    DATA mv_starts   TYPE i.
    " a total of the runs - the classic report starts it at 100 every run
    DATA mv_total    TYPE i VALUE 100.
    DATA mv_inits    TYPE i.
    DATA mv_tree     TYPE abap_bool.

    DATA mv_end      TYPE abap_bool.
    DATA mv_secret   TYPE string.
    DATA mv_lsel_row TYPE i.
    DATA mv_ucomm    TYPE string.
    DATA p_check     TYPE xsdboolean.
    DATA mv_block    TYPE string.
    DATA mv_window   TYPE abap_bool.
    DATA mv_leave    TYPE abap_bool.
    DATA mv_dynpro   TYPE abap_bool.
    " call_screen( owner = ): the class whose dynpro 100 is called
    DATA mo_owner    TYPE REF TO ltcl_report.
    " a tabstrip on dynpro 0100: two tabs on one subscreen area
    DATA mv_tabs     TYPE abap_bool.
    DATA tabstr      TYPE /z2ui5/cl_cgui_report=>ty_s_tabstrip.
    DATA mv_sub      TYPE c LENGTH 4.
    DATA mv_sub_text TYPE c LENGTH 10.
    " a table control on dynpro 0100: its lines, the work area of the loop
    DATA mv_tc       TYPE abap_bool.
    DATA tc          TYPE /z2ui5/cl_cgui_report=>ty_s_tableview.
    DATA mt_seat     TYPE ty_t_row.
    DATA ms_seat     TYPE ty_s_row.
    DATA mv_seats    TYPE i.
    DATA mv_after    TYPE string.
    DATA mv_pai      TYPE string.
    " a text editor in the custom control area CC of screen 0100
    DATA mv_gui      TYPE abap_bool.
    DATA mo_edit     TYPE REF TO /z2ui5/cl_cgui_textedit.
    DATA mv_note     TYPE string.
    " F1 in it: the line and position of the cursor
    DATA mv_f1       TYPE string.
    DATA mv_replace TYPE abap_bool.
    DATA mv_exit     TYPE string.
    DATA mv_exit_err TYPE abap_bool.
    DATA mv_then     TYPE string.
    " SPRO: may the user maintain the customizing parameters
    DATA mv_customizing TYPE abap_bool.
    " a field whose value help is an entity - the variant table stands in
    " for a CDS view entity
    DATA p_var TYPE c LENGTH 40.

    METHODS constructor.

    "! the callback of a popup with then = `ON_SURE`
    METHODS on_sure
      IMPORTING
        answer TYPE string.

    METHODS on_f1 FOR EVENT f1 OF /z2ui5/cl_cgui_textedit
      IMPORTING
        sender.

  PROTECTED SECTION.
    METHODS cgui_report_new REDEFINITION.
    METHODS selection_screen REDEFINITION.
    METHODS start_of_selection REDEFINITION.
    METHODS end_of_selection REDEFINITION.
    METHODS top_of_page REDEFINITION.
    METHODS at_line_selection REDEFINITION.
    METHODS at_user_command REDEFINITION.
    METHODS at_roundtrip_start REDEFINITION.
    METHODS initialization REDEFINITION.
    METHODS at_selection_screen_on_block REDEFINITION.
    METHODS at_selection_screen_on REDEFINITION.
    METHODS end_of_page REDEFINITION.
    METHODS at_selection_screen_on_exit REDEFINITION.
    METHODS at_value_request REDEFINITION.
    METHODS at_alv_value_request REDEFINITION.
    METHODS at_tree_node REDEFINITION.
    METHODS dynpro_screen REDEFINITION.
    METHODS dynpro_pbo REDEFINITION.
    METHODS dynpro_pai REDEFINITION.
    METHODS after_call_screen REDEFINITION.
    METHODS authority_check_customizing REDEFINITION.
    METHODS selection_screen_dynnr REDEFINITION.

ENDCLASS.


CLASS ltcl_job DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES /z2ui5/if_cgui_job.
    DATA mv_report TYPE string.
    DATA mt_values TYPE /z2ui5/cl_cgui_variant=>ty_t_value.
ENDCLASS.

CLASS ltcl_job IMPLEMENTATION.
  METHOD /z2ui5/if_cgui_job~schedule.
    CLEAR error.
    mv_report = report.
    mt_values = values.
    job = `4711`.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_catalog DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES /z2ui5/if_cgui_catalog.
ENDCLASS.

CLASS ltcl_catalog IMPLEMENTATION.
  METHOD /z2ui5/if_cgui_catalog~get.
    result = VALUE #( ( code = `ZFLY`  report = `z2ui5_cl_cgui_app_smp_04` text = `Flights` variant = `MINE` )
                      ( code = `ZGONE` report = `ZCL_NOT_THERE`           text = `Gone` )
                      ( code = `ZAIR`  report = `LTCL_REPORT`             text = `Airline`
                        semantic_object = `Airline` action = `display` )
                      ( code = `zlow`  report = `z2ui5_cl_cgui_app_smp_04` text = `Lower case` )
                      ( code = `ZOWN`  report = `LTCL_REPORT`             text = `Own` variant = `MINE` ) ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_client DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES /z2ui5/if_client PARTIALLY IMPLEMENTED.

    DATA mo_app       TYPE REF TO object.
    DATA mv_init      TYPE abap_bool.
    DATA mv_navigated TYPE abap_bool.
    DATA mv_event     TYPE string.
    DATA mt_arg       TYPE string_table.
    DATA ms_get       TYPE /z2ui5/if_client=>ty_s_get.
    DATA mv_view      TYPE string.
    DATA mv_popup     TYPE string.
    DATA mt_action    TYPE string_table.
    DATA mo_called    TYPE REF TO /z2ui5/if_app.
    DATA mo_prev      TYPE REF TO /z2ui5/if_app.
    DATA mv_left      TYPE abap_bool.
    DATA mv_box       TYPE string.
    DATA mv_box_type  TYPE string.

    " the name of the public attribute val is - or, as the framework's model
    " dissolves a reference, the attribute whose REF TO data points at val
    METHODS attri_name
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS ltcl_test DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    DATA mo_report TYPE REF TO ltcl_report.
    DATA mo_cut    TYPE REF TO ltcl_report.
    DATA mo_client TYPE REF TO ltcl_client.

    METHODS setup.

    METHODS init.

    METHODS event
      IMPORTING
        name TYPE string
        args TYPE string_table OPTIONAL.

    METHODS obligatory_stops_run FOR TESTING.
    METHODS execute_shows_list FOR TESTING.
    METHODS upper_and_lower_case FOR TESTING.
    METHODS select_option_buffer FOR TESTING.
    METHODS select_option_complex FOR TESTING.
    METHODS secondary_list_and_back FOR TESTING.
    METHODS line_selection_calls_screen FOR TESTING.
    METHODS user_command_secondary_list FOR TESTING.
    METHODS empty_list_restarts FOR TESTING.
    METHODS screen_as_window_checks FOR TESTING.
    METHODS salv_sorts_and_totals FOR TESTING.
    METHODS controls_released FOR TESTING.
    METHODS popup_in_the_run FOR TESTING.
    METHODS leave_during_the_run FOR TESTING.
    METHODS file_upload_and_download FOR TESTING.
    METHODS current_screen_afresh FOR TESTING.
    METHODS dynpro_call_and_leave FOR TESTING.
    METHODS dynpro_of_another_class FOR TESTING.
    METHODS dynpro_number_four_digits FOR TESTING.
    METHODS dynpro_text_editor FOR TESTING.
    METHODS dynpro_tabstrip FOR TESTING.
    METHODS dynpro_table_control FOR TESTING.
    METHODS alv_box_copy_selection FOR TESTING.
    METHODS url_values_screen_only FOR TESTING.
    METHODS url_skip_screen FOR TESTING.
    METHODS url_range FOR TESTING.
    METHODS variant_screen_only FOR TESTING.
    METHODS variant_names_refused FOR TESTING.
    METHODS events_screen_only FOR TESTING.
    METHODS submit_starts_report FOR TESTING.
    METHODS link_holds_values FOR TESTING.
    METHODS parameter_id FOR TESTING.
    METHODS shortcuts_registered FOR TESTING.
    METHODS f8_on_output_ignored FOR TESTING.
    METHODS run_in_background FOR TESTING.
    METHODS range_popup_keeps_exclude FOR TESTING.
    METHODS range_f4_returns_to_popup FOR TESTING.
    METHODS f4_keeps_other_lines FOR TESTING.
    METHODS popups_of_the_project FOR TESTING.
    METHODS short_api FOR TESTING.
    METHODS messages_after_popup FOR TESTING.
    METHODS input_history FOR TESTING.
    METHODS execute_in_background FOR TESTING.
    METHODS command_field FOR TESTING.
    METHODS command_field_off FOR TESTING.
    METHODS hide_fields_restored FOR TESTING.
    METHODS user_parameters FOR TESTING.
    METHODS parameter_levels FOR TESTING.
    METHODS value_help_entity FOR TESTING.
    METHODS submit_using_screen FOR TESTING.
    METHODS draft FOR TESTING.
    METHODS application_log FOR TESTING.
    METHODS alv_chart FOR TESTING.
    METHODS transport_popup FOR TESTING.
    METHODS popup_then FOR TESTING.
    METHODS popup_decide_list FOR TESTING.
    METHODS call_transaction FOR TESTING.
    METHODS call_intent FOR TESTING.
    METHODS read_list_clicked FOR TESTING.
    METHODS roundtrip_start FOR TESTING.
    METHODS fresh_start FOR TESTING.
    METHODS popup_values_of_an_sval FOR TESTING.
    METHODS alv_layout_default FOR TESTING.
    METHODS alv_layout_without_store FOR TESTING.

    METHODS value_check_and_block FOR TESTING.
    METHODS footer_print_function_key FOR TESTING.
    METHODS alv_paging_maps_rows FOR TESTING.
    METHODS alv_paging_filtered_maps_rows FOR TESTING.
    METHODS alv_filter_by_popup FOR TESTING.
    METHODS window_shows_dialog FOR TESTING.
    METHODS exit_command FOR TESTING.
    METHODS write_takes_format FOR TESTING.
    METHODS cursor_and_lisel FOR TESTING.
    METHODS selscreen_status_and_cursor FOR TESTING.
    METHODS alv_search_and_details FOR TESTING.
    METHODS f4_on_high FOR TESTING.
    METHODS f4_in_alv_cell FOR TESTING.
    METHODS tree_expand_and_node FOR TESTING.
    METHODS draft_serializable FOR TESTING.
    METHODS draft_references FOR TESTING.
    METHODS demo_output_into_list FOR TESTING.
    METHODS serialize
      IMPORTING
        step TYPE string.

    " an app through the draft of abap2UI5 and back
    METHODS roundtrip
      IMPORTING
        app           TYPE REF TO /z2ui5/if_app
        step          TYPE string
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/if_app.

    "! the select popup the report opened, left with the row at index
    METHODS select_popup_pick
      IMPORTING
        index TYPE i.

    TYPES:
      BEGIN OF ty_s_pick,
        value TYPE c LENGTH 4,
      END OF ty_s_pick.
    TYPES ty_t_pick TYPE STANDARD TABLE OF ty_s_pick WITH EMPTY KEY.

    "! the multiple selection the report opened, left with event
    METHODS range_popup_leave
      IMPORTING
        event         TYPE string
        args          TYPE string_table OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_utk_pop_range.

ENDCLASS.


CLASS ltcl_report IMPLEMENTATION.

  METHOD constructor.

    super->constructor( ).
    " never the table of the variants - see ltcl_server_store. A test that
    " wants another store, or none, says so after this
    set_variant_store( NEW ltcl_server_store( ) ).

  ENDMETHOD.

  METHOD cgui_report_new.

    " this report by its name: a local class of this class pool
    IF name = `LTCL_REPORT`.
      result = NEW ltcl_report( ).
    ELSE.
      result = super->cgui_report_new( name ).
    ENDIF.

  ENDMETHOD.

  METHOD selection_screen.

    screen->block_begin( title = `Airline`
                         name  = `B1`
        )->parameter( val        = p_carrid
                      text       = `Airline`
                      obligatory = abap_true
        )->block_end(
        )->parameter( val         = p_check
                      text        = `Check`
                      value_check = abap_true
        )->function_key( number = 1
                         text   = `Refresh`
        )->parameter( val        = p_text
                      text       = `Text`
                      lower_case = abap_true
        )->parameter( val        = p_hidden
                      no_display = abap_true
        )->select_option( val  = s_date
                          text = `Date`
        )->select_option( val  = s_code
                          text = `Code`
        )->select_option( val        = s_hidden
                          no_display = abap_true
        )->parameter( val                = p_var
                      text               = `Report of a variant`
                      value_help_entity  = `Z2UI5_UTK1`
                      value_help_element = `HANDLE01` ).

  ENDMETHOD.

  METHOD dynpro_screen.

    IF mv_tc = abap_true.
      screen->table_control( name    = 'TC'
                             title   = `Seats`
                             columns = VALUE #( ( text = `Airline` )
                                                ( text = `Seats` input = abap_true width = 5 ) ) ).
      RETURN.
    ENDIF.
    IF mv_tabs = abap_true.
      CASE dynnr.
        WHEN `0100`.
          screen->tabbed_block_begin( 'TABSTR'
              )->tab( text  = `One`
                      fcode = 'TAB1'
                      area  = 'SUB'
              )->tab( text  = `Two`
                      fcode = 'TAB2'
                      area  = 'SUB'
              )->subscreen( 'SUB'
              )->tabbed_block_end( ).
        WHEN `0110`.
          screen->parameter( val  = mv_sub_text
                             text = `First` ).
        WHEN `0120`.
          screen->comment( `Second tab` ).
      ENDCASE.
      RETURN.
    ENDIF.
    IF dynnr = `0100` AND mv_gui = abap_true.
      screen->custom_control( 'CC' ).
      RETURN.
    ENDIF.
    IF dynnr = `0100`.
      screen->parameter( val       = p_carrid
                         text      = `Airline`
                         read_only = abap_true
          )->parameter( val        = mv_seats
                        text       = `Seats`
                        obligatory = abap_true
                        modif_id   = `SEA`
          )->button( text  = `Check`
                     event = `CHECK` ).
    ENDIF.

  ENDMETHOD.

  METHOD dynpro_pbo.

    " the classic PBO: the control once, in the container of the area
    IF mv_gui = abap_true AND mo_edit IS NOT BOUND.
      " the container first: the 7.02 downport of NEW #( NEW c( a = 1 ) )
      " passes a and drops the inner object
      DATA(lo_cont) = NEW /z2ui5/cl_cgui_container( container_name = 'CC' ).
      mo_edit = NEW #( lo_cont ).
      mo_edit->set_textstream( `first note` ).
      mo_edit->set_registered_events( VALUE /z2ui5/cl_cgui_gui=>ty_t_simple_events( ( eventid = /z2ui5/cl_cgui_textedit=>event_f1 ) ) ).
      mo_edit->set_handler( event   = `F1`
                            method  = `ON_F1`
                            handler = me ).
    ENDIF.
    set_pf_status( VALUE #( ( name = `SAVE` text = `Save` ) ) ).
    LOOP AT current_screen( )->loop_at_screen( ) INTO DATA(ls_screen) WHERE group1 = `SEA`.
      ls_screen-intensified = abap_true.
      current_screen( )->modify_screen( ls_screen ).
    ENDLOOP.
    mv_pai = |{ mv_pai }PBO{ dynnr };|.
    " the classic PBO of a table control: a line of it at a time
    IF mv_tc = abap_true.
      tablecontrol_begin( 'TC' ).
      tc-lines = lines( mt_seat ).
      DO tc-lines TIMES.
        tc-current_line = sy-index.
        ms_seat = mt_seat[ tc-current_line ].
        tablecontrol_row( name   = 'TC'
                          values = VALUE #( ( CONV #( ms_seat-carrid ) ) ( |{ ms_seat-seats }| ) ) ).
      ENDDO.
    ENDIF.
    " the classic PBO of a tabstrip: the tab and its subscreen
    IF mv_tabs = abap_true AND dynnr = `0100`.
      IF tabstr-activetab IS INITIAL.
        tabstr-activetab = 'TAB1'.
        mv_sub = '0110'.
      ENDIF.
      call_subscreen( area  = 'SUB'
                      dynnr = mv_sub ).
    ENDIF.

  ENDMETHOD.

  METHOD on_f1.

    DATA lv_line TYPE i.
    DATA lv_pos TYPE i.

    sender->get_selection_pos( IMPORTING from_line = lv_line
                                         from_pos  = lv_pos ).
    mv_f1 = |{ lv_line }:{ lv_pos }|.

  ENDMETHOD.

  METHOD dynpro_pai.

    IF mo_edit IS BOUND.
      mo_edit->get_textstream( IMPORTING text = mv_note ).
    ENDIF.
    mv_pai = |{ mv_pai }PAI{ dynnr }:{ ucomm };|.
    " the classic PAI of a table control: its line into the work area,
    " MODIFY at current_line
    IF mv_tc = abap_true.
      DO tablecontrol_count( 'TC' ) TIMES.
        tc-current_line = sy-index.
        ms_seat = mt_seat[ tc-current_line ].
        ms_seat-seats = tablecontrol_cell( name = 'TC'
                                           row  = sy-index
                                           col  = 2 ).
        MODIFY mt_seat FROM ms_seat INDEX tc-current_line.
      ENDDO.
      RETURN.
    ENDIF.
    IF mv_tabs = abap_true AND dynnr = `0100`.
      call_subscreen_pai( area  = 'SUB'
                          ucomm = ucomm ).
      CASE ucomm.
        WHEN `TAB1`.
          tabstr-activetab = ucomm.
          mv_sub = '0110'.
        WHEN `TAB2`.
          tabstr-activetab = ucomm.
          mv_sub = '0120'.
      ENDCASE.
      RETURN.
    ENDIF.
    CASE ucomm.
      WHEN `SAVE`.
        leave_to_screen( `0` ).
      WHEN `NEXT`.
        set_screen( `0200` ).
      WHEN `BACK`.
        leave_to_screen( `0` ).
    ENDCASE.

  ENDMETHOD.

  METHOD after_call_screen.

    mv_after = dynnr.
    " the dynpro of another class: its fields as it left them
    IF mo_owner IS BOUND.
      mv_seats = mo_owner->mv_seats.
    ENDIF.
    list( )->new_line(
        )->write( |Seats { mv_seats }| ).

  ENDMETHOD.

  METHOD start_of_selection.

    mv_total = mv_total + 1.

    IF mv_status = abap_true.
      set_pf_status( functions = VALUE #( ( name = `SAVE` text = `Save` ) ( name = `DELE` text = `Delete` ) )
                     shortcuts = VALUE #( ( key = `F5` ucomm = `SAVE` ) ( key = `Shift+F2` ucomm = `DELE` ) )
                     excluding = VALUE string_table( ( `dele` ) ) ).
    ENDIF.

    " CALL SCREEN - the rest comes in after_call_screen( )
    IF mo_owner IS BOUND.
      mo_owner->p_carrid = p_carrid.
      call_screen( dynnr = `100`
                   owner = mo_owner ).
      RETURN.
    ENDIF.
    IF mv_dynpro = abap_true.
      call_screen( `100` ).
      RETURN.
    ENDIF.

    IF mv_ask = abap_true.
      popup_to_confirm( question = `Go on?`
                        ucomm    = `ASK` ).
      RETURN.
    ENDIF.
    IF mv_empty = abap_true.
      RETURN.
    ENDIF.

    " LEAVE PROGRAM after a message - back on the selection screen
    IF mv_leave = abap_true.
      message( `Unknown airline` ).
      leave_to_selection_screen( ).
      RETURN.
    ENDIF.

    IF mv_tree = abap_true.
      DATA(lo_tree) = tree( ).
      DATA(lv_lh) = lo_tree->add_node( text  = `LH`
                                       data  = VALUE ty_s_row( carrid = `LH` seats = 3 )
                                       value = `LH` ).
      lo_tree->add_node( parent = lv_lh
                         text   = `0400`
                         data   = VALUE ty_s_row( carrid = `LH` seats = 1 )
                         value  = `LH-0400` ).
      RETURN.
    ENDIF.

    IF mv_alv = abap_true.
      mt_row = VALUE #( ( carrid = `LH` seats = 1 )
                        ( carrid = `AA` seats = 2 )
                        ( carrid = `UA` seats = 3 ) ).
      alv( mt_row )->set_selection_mode( ).
      RETURN.
    ENDIF.

    write( val     = `row1`
           hotspot = abap_true
           hide    = `H1` )->new_line( ).

  ENDMETHOD.

  METHOD end_of_selection.

    mv_end = abap_true.

  ENDMETHOD.

  METHOD top_of_page.

    write( `HEADER` ).

  ENDMETHOD.

  METHOD at_line_selection.

    mv_lsel_row = row.
    IF mv_line_status = abap_true.
      set_pf_status( VALUE #( ( name = `DETAIL` text = `Detail` ) ) ).
    ENDIF.
    IF mv_line_dynpro = abap_true.
      call_screen( `100` ).
      RETURN.
    ENDIF.
    " sy-lsind = sy-lsind - 1: the detail replaces the list it comes from
    IF mv_replace = abap_true.
      set_lsind( lsind( ) - 1 ).
    ENDIF.
    IF mv_window = abap_true.
      window( title   = `Detail`
              columns = 50
              lines   = 10 ).
    ENDIF.
    write( |Detail { hide }| ).

  ENDMETHOD.

  METHOD on_sure.

    mv_then = |{ mv_then }{ answer }|.

  ENDMETHOD.

  METHOD at_user_command.

    mv_ucomm = ucomm.
    " the rest of START-OF-SELECTION after the popup
    IF ucomm = `ASK`.
      write( `Answered` ).
      RETURN.
    ENDIF.
    IF mv_cmd_write = abap_true.
      " sy-lsind = sy-lsind - 1: the list written replaces the one shown
      IF mv_replace = abap_true.
        set_lsind( lsind( ) - 1 ).
      ENDIF.
      write( |Command { ucomm }| ).
    ENDIF.

  ENDMETHOD.

  METHOD initialization.

    mv_inits = mv_inits + 1.

  ENDMETHOD.

  METHOD authority_check_customizing.

    result = mv_customizing.

  ENDMETHOD.

  METHOD selection_screen_dynnr.

    " SELECTION-SCREEN BEGIN OF SCREEN 1100 - one field of its own
    IF dynnr = `1100`.
      screen->parameter( val  = p_text
                         text = `Note on 1100` ).
    ENDIF.

  ENDMETHOD.

  METHOD at_roundtrip_start.

    mv_starts = mv_starts + 1.

  ENDMETHOD.

  METHOD at_tree_node.

    write( |Node { value } { key }| ).

  ENDMETHOD.

  METHOD at_value_request.

    TYPES:
      BEGIN OF ty_s_file,
        filename TYPE c LENGTH 1024,
      END OF ty_s_file.
    DATA lt_file   TYPE STANDARD TABLE OF ty_s_file WITH DEFAULT KEY.
    DATA lv_rc     TYPE i.
    DATA lv_action TYPE i.

    " F4 on the text - the file dialog of SAP GUI, converted
    IF field = `P_TEXT`.
      /z2ui5/cl_cgui_frontend=>file_open_dialog( EXPORTING  file_filter = `Text (*.txt)|*.txt|`
                                                CHANGING   file_table  = lt_file
                                                           rc          = lv_rc
                                                           user_action = lv_action
                                                EXCEPTIONS OTHERS      = 1 ).
      IF sy-subrc = 0 AND lv_action = /z2ui5/cl_cgui_frontend=>action_ok AND lv_rc = 1.
        p_text = lt_file[ 1 ]-filename.
      ENDIF.
      RETURN.
    ENDIF.

    " F4 on the upper limit of the code - a hit list of its own
    IF field = `S_CODE` AND value_request_part( ) = /z2ui5/cl_cgui_selscreen=>cs_part-high.
      value_help_popup( tab = VALUE ty_t_pick( ( value = `ZZ` ) )
                        col = `VALUE` ).
      RETURN.
    ENDIF.
    super->at_value_request( field ).

  ENDMETHOD.

  METHOD at_alv_value_request.

    IF column = `CARRID`.
      value_help_popup( tab = VALUE ty_t_pick( ( value = `QF` ) ( value = `SQ` ) )
                        col = `VALUE` ).
      RETURN.
    ENDIF.
    super->at_alv_value_request( row    = row
                                 column = column ).

  ENDMETHOD.

  METHOD at_selection_screen_on_exit.

    mv_exit = ucomm.
    IF mv_exit_err = abap_true.
      message( text = `Not now`
               type = `E` ).
    ENDIF.

  ENDMETHOD.

  METHOD at_selection_screen_on.

    IF field = `P_TEXT` AND p_text = `BAD`.
      message( text  = `Not this text`
               type  = `E`
               field = field ).
    ENDIF.

  ENDMETHOD.

  METHOD at_selection_screen_on_block.

    mv_block = block.

  ENDMETHOD.

  METHOD end_of_page.

    write( |FOOT { /z2ui5/cl_cgui_list=>cv_page }| ).

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_client IMPLEMENTATION.

  METHOD /z2ui5/if_client~check_on_init.

    result = mv_init.

  ENDMETHOD.

  METHOD /z2ui5/if_client~check_on_navigated.

    result = mv_navigated.

  ENDMETHOD.

  METHOD /z2ui5/if_client~check_on_event.

    result = xsdbool( mv_init = abap_false AND mv_navigated = abap_false ).

  ENDMETHOD.

  METHOD /z2ui5/if_client~get_event.

    result = mv_event.

  ENDMETHOD.

  METHOD /z2ui5/if_client~get_event_arg.

    READ TABLE mt_arg INTO result INDEX v.

  ENDMETHOD.

  METHOD /z2ui5/if_client~get.

    result = ms_get.
    result-event = mv_event.

  ENDMETHOD.

  METHOD /z2ui5/if_client~get_app.

    result ?= mo_app.

  ENDMETHOD.

  METHOD /z2ui5/if_client~get_app_prev.

    result = mo_prev.

  ENDMETHOD.

  METHOD attri_name.

    DATA lr_val   TYPE REF TO data.
    DATA lr_attri TYPE REF TO data.
    FIELD-SYMBOLS <ref>   TYPE REF TO data.
    FIELD-SYMBOLS <attri> TYPE any.

    result = /z2ui5/cl_utk_util_context=>attri_name_by_ref( app = mo_app
                                                       val = val ).
    IF result IS NOT INITIAL.
      RETURN.
    ENDIF.

    GET REFERENCE OF val INTO lr_val.
    DATA(lo_class) = CAST cl_abap_classdescr( cl_abap_typedescr=>describe_by_object_ref( mo_app ) ).
    LOOP AT lo_class->attributes REFERENCE INTO DATA(lr_descr)
         WHERE visibility = cl_abap_classdescr=>public
           AND is_constant = abap_false
           AND type_kind = cl_abap_typedescr=>typekind_dref.
      UNASSIGN <ref>.
      ASSIGN mo_app->(lr_descr->name) TO <ref>.
      IF <ref> IS NOT ASSIGNED OR <ref> IS NOT BOUND.
        CONTINUE.
      ENDIF.
      ASSIGN <ref>->* TO <attri>.
      GET REFERENCE OF <attri> INTO lr_attri.
      IF lr_attri = lr_val.
        result = lr_descr->name.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD /z2ui5/if_client~_bind.

    " the framework finds a binding by the reference of the value: a public
    " attribute of the app, or a component of the row tab_index of such a
    " table. A copy of the row binds nothing - BINDING_ERROR_TAB_CELL_LEVEL
    " on the real client, so the double fails the same way, in the unit test
    " instead of the runtime job
    IF tab IS SUPPLIED.
      DATA(lv_tab) = attri_name( tab ).
      cl_abap_unit_assert=>assert_not_initial( act = lv_tab
                                               msg = `BINDING_ERROR - the bound table is no public attribute` ).
      " tab is typed data - lines( ) takes the table behind a field symbol
      FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.
      ASSIGN tab TO <tab>.
      cl_abap_unit_assert=>assert_true( act = xsdbool( tab_index >= 1 AND tab_index <= lines( <tab> ) )
                                        msg = |BINDING_ERROR_TAB_CELL_LEVEL - row { tab_index } of { lv_tab } out of range| ).
      ASSIGN <tab>[ tab_index ] TO FIELD-SYMBOL(<row>).
      DATA lr_val  TYPE REF TO data.
      DATA lr_cell TYPE REF TO data.
      GET REFERENCE OF val INTO lr_val.
      DATA(lo_struct) = CAST cl_abap_structdescr( cl_abap_typedescr=>describe_by_data( <row> ) ).
      LOOP AT lo_struct->components REFERENCE INTO DATA(lr_comp).
        ASSIGN COMPONENT lr_comp->name OF STRUCTURE <row> TO FIELD-SYMBOL(<cell>).
        GET REFERENCE OF <cell> INTO lr_cell.
        IF lr_cell = lr_val.
          result = |\{/{ lv_tab }/{ tab_index - 1 }/{ lr_comp->name }\}|.
          RETURN.
        ENDIF.
      ENDLOOP.
      cl_abap_unit_assert=>fail( |BINDING_ERROR_TAB_CELL_LEVEL - the value is no cell of row { tab_index } of { lv_tab } - a copy of the row?| ).
    ENDIF.
    DATA(lv_attri) = attri_name( val ).
    cl_abap_unit_assert=>assert_not_initial( act = lv_attri
                                             msg = `BINDING_ERROR - the bound value is no public attribute of the app` ).
    result = |\{/{ lv_attri }\}|.

  ENDMETHOD.

  METHOD /z2ui5/if_client~_event.

    result = |EVENT:{ val }|.

  ENDMETHOD.

  METHOD /z2ui5/if_client~view_display.

    mv_view = val.

  ENDMETHOD.

  METHOD /z2ui5/if_client~popup_display.

    mv_popup = val.

  ENDMETHOD.

  METHOD /z2ui5/if_client~popup_destroy.

    CLEAR mv_popup.

  ENDMETHOD.

  METHOD /z2ui5/if_client~follow_up_action.

    INSERT |{ val }:{ concat_lines_of( table = t_arg sep = `|` ) }| INTO TABLE mt_action.

  ENDMETHOD.

  METHOD /z2ui5/if_client~message_toast_display ##NEEDED.
  ENDMETHOD.

  METHOD /z2ui5/if_client~message_box_display.

    mv_box = text.
    mv_box_type = type.

  ENDMETHOD.

  METHOD /z2ui5/if_client~nav_app_call.

    mo_called = app.

  ENDMETHOD.

  METHOD /z2ui5/if_client~nav_app_leave.

    mv_left = abap_true.

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_test IMPLEMENTATION.

  METHOD setup.

    ltcl_server_store=>reset( ).
    mo_report = NEW #( ).
    mo_cut = mo_report.
    mo_client = NEW #( ).
    mo_client->mo_app = mo_report.

  ENDMETHOD.

  METHOD init.

    IF mo_cut->mo_cgui_lay_store IS NOT BOUND AND mo_cut->mv_cgui_lay_none = abap_false.
      mo_cut->set_layout_store( NEW ltcl_layout_store( ) ).
    ENDIF.
    mo_client->mv_init = abap_true.
    mo_cut->/z2ui5/if_app~main( mo_client ).
    mo_client->mv_init = abap_false.

  ENDMETHOD.

  METHOD event.

    mo_client->mv_event = name.
    mo_client->mt_arg = args.
    mo_cut->/z2ui5/if_app~main( mo_client ).

  ENDMETHOD.

  METHOD obligatory_stops_run.

    init( ).
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).

    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `SELECTION` ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( mo_cut->mt_cgui_log[ type = `E` field = `P_CARRID` ] ) ) ).
    cl_abap_unit_assert=>assert_false( mo_report->mv_end ).

  ENDMETHOD.

  METHOD execute_shows_list.

    init( ).
    mo_report->p_carrid = `LH`.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).

    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `OUTPUT` ).
    cl_abap_unit_assert=>assert_true( mo_report->mv_end ).
    DATA(lt_item) = mo_cut->mo_cgui_list->get_items( ).
    cl_abap_unit_assert=>assert_equals( act = lt_item[ 1 ]-text
                                        exp = `HEADER` ).
    cl_abap_unit_assert=>assert_true( lt_item[ 1 ]-header ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `row1` ) ).

  ENDMETHOD.

  METHOD upper_and_lower_case.

    init( ).
    mo_report->p_carrid = `lh`.
    mo_report->p_text = `Hello`.
    event( `SOME_COMMAND` ).

    cl_abap_unit_assert=>assert_equals( act = mo_report->p_carrid
                                        exp = `LH` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->p_text
                                        exp = `Hello` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_ucomm
                                        exp = `SOME_COMMAND` ).

  ENDMETHOD.

  METHOD select_option_buffer.

    init( ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( mo_report->mt_cgui_so[ name = `S_DATE` ] ) ) ).

    mo_report->mt_cgui_so[ name = `S_DATE` ]-low  = `20260101`.
    mo_report->mt_cgui_so[ name = `S_DATE` ]-high = `20260131`.
    mo_report->mt_cgui_so[ name = `S_CODE` ]-low  = `ab*`.
    event( `SOME_COMMAND` ).

    cl_abap_unit_assert=>assert_equals( act = lines( mo_report->s_date )
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->s_date[ 1 ]-option
                                        exp = `BT` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->s_date[ 1 ]-high
                                        exp = CONV d( `20260131` ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->s_code[ 1 ]-option
                                        exp = `CP` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->s_code[ 1 ]-low
                                        exp = `AB*` ).
    " the inputs are bound to the buffer
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `{/MT_CGUI_SO/` ) ).

  ENDMETHOD.

  METHOD select_option_complex.

    mo_report->s_code = VALUE #( ( sign = `I` option = `EQ` low = `A` )
                                 ( sign = `E` option = `EQ` low = `B` ) ).
    init( ).

    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( mo_report->mt_cgui_so[ name = `S_CODE` ] ) ) ).
    event( `SOME_COMMAND` ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_report->s_code )
                                        exp = 2 ).

  ENDMETHOD.

  METHOD leave_during_the_run.

    init( ).
    mo_report->p_carrid = `LH`.
    mo_report->mv_leave = abap_true.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `SELECTION` ).
    " the message of the report, and not the one of an empty list
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( mo_cut->mt_cgui_msg[ text = `Unknown airline` ] ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( mo_cut->mt_cgui_msg[ text = `List contains no data` ] ) ) ).
    " the classic restart: the data as after INITIALIZATION, the input kept
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_total
                                        exp = 100 ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_inits
                                        exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->p_carrid
                                        exp = `LH` ).

  ENDMETHOD.

  METHOD controls_released.

    init( ).
    DATA(lo_cont) = NEW /z2ui5/cl_cgui_container( container_name = 'CC' ).
    DATA(lo_edit) = NEW /z2ui5/cl_cgui_textedit( lo_cont ).
    lo_edit->set_textstream( `a long note` ).
    DATA(lv_id) = lo_edit->get_id( ).
    event( `NOTHING` ).
    cl_abap_unit_assert=>assert_bound( mo_cut->mt_cgui_gui_obj[ lv_id ] ).

    " FREE: the object and its text no longer travel with the draft
    lo_edit->free( ).
    event( `NOTHING` ).
    cl_abap_unit_assert=>assert_not_bound( mo_cut->mt_cgui_gui_obj[ lv_id ] ).
    cl_abap_unit_assert=>assert_initial( mo_cut->mt_cgui_gui[ lv_id ]-text ).
    cl_abap_unit_assert=>assert_true( mo_cut->mt_cgui_gui[ lv_id ]-freed ).

  ENDMETHOD.

  METHOD salv_sorts_and_totals.

    DATA lo_salv TYPE REF TO /z2ui5/cl_cgui_salv_table.

    init( ).
    mo_report->mt_row = VALUE #( ( carrid = `LH` seats = 1 ) ( carrid = `AA` seats = 2 ) ( carrid = `LH` seats = 4 ) ).
    " cl_salv_table: a total, a sort with subtotals, a column moved
    /z2ui5/cl_cgui_salv_table=>factory( IMPORTING r_salv_table = lo_salv
                                       CHANGING  t_table      = mo_report->mt_row ).
    lo_salv->get_aggregations( )->add_aggregation( 'SEATS' ).
    lo_salv->get_sorts( )->add_sort( columnname = 'CARRID'
                                     subtotal   = abap_true ).
    lo_salv->get_columns( )->set_column_position( columnname = 'SEATS'
                                                  position   = 1 ).
    lo_salv->display( ).

    cl_abap_unit_assert=>assert_bound( mo_cut->mo_cgui_alv ).
    DATA(lt_layout) = mo_cut->mo_cgui_alv->get_layout( mo_report->mt_row ).
    cl_abap_unit_assert=>assert_equals( act = lt_layout[ 1 ]-name
                                        exp = `SEATS` ).
    cl_abap_unit_assert=>assert_true( lt_layout[ name = `SEATS` ]-sum ).
    cl_abap_unit_assert=>assert_not_initial( lt_layout[ name = `CARRID` ]-sort ).
    cl_abap_unit_assert=>assert_true( lt_layout[ name = `CARRID` ]-subtotal ).

  ENDMETHOD.

  METHOD screen_as_window_checks.

    " CALL SELECTION-SCREEN 1100 AS WINDOW
    init( ).
    mo_cut->call_selection_screen( `1100` ).
    event( `NOTHING` ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_popup CS `Note on 1100` ) ).

    " the input as SAP GUI converts it, then AT SELECTION-SCREEN ON - an
    " error keeps the dialog
    mo_report->p_text = `bad`.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-screen_ok ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->p_text
                                        exp = `BAD` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_dynnr
                                        exp = `1100` ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( mo_cut->mt_cgui_msg[ text = `Not this text` ] ) ) ).

    mo_report->p_text = `fine`.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-screen_ok ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->p_text
                                        exp = `FINE` ).
    cl_abap_unit_assert=>assert_initial( mo_cut->mv_cgui_dynnr ).

  ENDMETHOD.

  METHOD empty_list_restarts.

    init( ).
    mo_report->p_carrid = `LH`.
    mo_report->mv_empty = abap_true.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `SELECTION` ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( mo_cut->mt_cgui_msg[ text = `List contains no data` ] ) ) ).
    " the next Execute does not add to what this one collected
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_total
                                        exp = 100 ).
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_total
                                        exp = 101 ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `OUTPUT` ).

  ENDMETHOD.

  METHOD popup_in_the_run.

    init( ).
    mo_report->p_carrid = `LH`.
    mo_report->mv_ask = abap_true.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    " the run waits for the answer: no END-OF-SELECTION, no empty list yet
    cl_abap_unit_assert=>assert_bound( mo_client->mo_called ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `SELECTION` ).
    cl_abap_unit_assert=>assert_false( mo_report->mv_end ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( mo_cut->mt_cgui_msg[ text = `List contains no data` ] ) ) ).

    " the answer: the rest of START-OF-SELECTION, END-OF-SELECTION, the list
    event( `ASK` ).
    cl_abap_unit_assert=>assert_true( mo_report->mv_end ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `OUTPUT` ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `Answered` ) ).

    " Cancel ends the run on the selection screen - the report starts anew
    event( /z2ui5/cl_cgui_report=>cs_ucomm-back ).
    mo_report->mv_ask = abap_true.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_total
                                        exp = 101 ).
    event( /z2ui5/cl_cgui_report=>cs_ucomm-cancel ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `SELECTION` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_total
                                        exp = 100 ).

  ENDMETHOD.

  METHOD demo_output_into_list.

    TYPES:
      BEGIN OF ty_s_air,
        carrid TYPE c LENGTH 3,
        seats  TYPE i,
      END OF ty_s_air.
    DATA lt_air TYPE STANDARD TABLE OF ty_s_air WITH DEFAULT KEY.

    /z2ui5/cl_cgui_gui=>set_report( mo_cut ).
    lt_air = VALUE #( ( carrid = `LH` seats = 120 ) ( carrid = `AA` seats = 8 ) ).
    /z2ui5/cl_cgui_demo_output=>begin_section( `Flights` ).
    /z2ui5/cl_cgui_demo_output=>write_text( `Seats per airline` ).
    /z2ui5/cl_cgui_demo_output=>write( data = lt_air
                                      name = `LT_AIR` ).
    /z2ui5/cl_cgui_demo_output=>new( )->write_html( `<p>a <b>bold</b> end</p>` )->line( ).
    /z2ui5/cl_cgui_demo_output=>display( 42 ).

    DATA(lt_text) = mo_cut->list( )->to_text( ).
    DELETE lt_text WHERE table_line IS INITIAL.
    " a section is a heading, a table its columns under the component names,
    " html its text, line( ) a ULINE - after the page header of the report
    cl_abap_unit_assert=>assert_equals(
        act = concat_lines_of( table = lt_text sep = `|` )
        exp = |HEADER\|Flights\|Seats per airline\|LT_AIR\|CARRID SEATS\|LH     120  \|AA     8    \| a  bold  end\||
           && |{ repeat( val = `-` occ = 80 ) }\|42| ).

  ENDMETHOD.

  METHOD file_upload_and_download.

    TYPES:
      BEGIN OF ty_s_air,
        carrid TYPE c LENGTH 3,
        name   TYPE c LENGTH 20,
      END OF ty_s_air.
    DATA lt_air TYPE STANDARD TABLE OF ty_s_air WITH DEFAULT KEY.

    init( ).
    " F4 opens the upload - the dialog answers cancel the first time
    event( name = /z2ui5/cl_cgui_selscreen=>cs_event-value_request
           args = VALUE #( ( `P_TEXT` ) ) ).
    DATA(lo_file) = CAST /z2ui5/cl_utk_pop_file_ul( mo_client->mo_called ).
    cl_abap_unit_assert=>assert_initial( mo_report->p_text ).

    " the user picks a file in the browser and confirms
    mo_client->mo_app = lo_file.
    mo_client->mv_init = abap_true.
    lo_file->/z2ui5/if_app~main( mo_client ).
    mo_client->mv_init = abap_false.
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_popup CS `FileUploader` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_popup CS `fileType="txt"` ) ).
    lo_file->mv_value = `data:text/plain;base64,` && /z2ui5/cl_utk_util_context=>conv_encode_x_base64(
        /z2ui5/cl_utk_util_context=>conv_get_xstring_by_string( |LH\tLufthansa\r\nAA\tAmerican\r\n| ) ).
    lo_file->mv_path = `C:\fakepath\airlines.txt`.
    mo_client->mv_event = `UPLOAD`.
    lo_file->/z2ui5/if_app~main( mo_client ).
    mo_client->mv_event = `BUTTON_CONFIRM`.
    lo_file->/z2ui5/if_app~main( mo_client ).
    cl_abap_unit_assert=>assert_true( mo_client->mv_left ).

    " back in the report: the F4 runs again, and the dialog answers the file
    mo_client->mo_app = mo_report.
    CLEAR: mo_client->mo_called, mo_client->mv_event.
    mo_client->mo_prev = lo_file.
    mo_client->mv_navigated = abap_true.
    mo_cut->/z2ui5/if_app~main( mo_client ).
    mo_client->mv_navigated = abap_false.
    cl_abap_unit_assert=>assert_equals( act = mo_report->p_text
                                        exp = `airlines.txt` ).
    cl_abap_unit_assert=>assert_not_bound( mo_client->mo_called ).

    " gui_upload( ) reads it by its name, whatever the folder and the case
    /z2ui5/cl_cgui_frontend=>gui_upload( EXPORTING  filename            = `C:\any\AIRLINES.TXT`
                                                   has_field_separator = abap_true
                                        CHANGING   data_tab            = lt_air
                                        EXCEPTIONS file_open_error     = 1
                                                   OTHERS              = 2 ).
    cl_abap_unit_assert=>assert_subrc( exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = lt_air[ 2 ]-name
                                        exp = `American` ).
    " a name the browser has no file of - a path of the PC: the upload
    " dialog opens for it, the run stops and Execute runs again with the file
    CLEAR mo_client->mo_called.
    TRY.
        /z2ui5/cl_cgui_frontend=>gui_upload( EXPORTING  filename        = `C:\data\missing.txt`
                                            CHANGING   data_tab        = lt_air
                                            EXCEPTIONS file_open_error = 1
                                                       OTHERS          = 2 ).
        cl_abap_unit_assert=>fail( `the run goes on without the file` ).
      CATCH /z2ui5/cx_cgui_stop ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_initial( lt_air ).
    lo_file = CAST /z2ui5/cl_utk_pop_file_ul( mo_client->mo_called ).
    mo_client->mo_app = lo_file.
    mo_client->mv_init = abap_true.
    lo_file->/z2ui5/if_app~main( mo_client ).
    mo_client->mv_init = abap_false.
    mo_client->mo_app = mo_report.
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_popup CS `title="missing.txt"` ) ).

    " gui_download( ) hands the file to the browser
    lt_air = VALUE #( ( carrid = `LH` name = `Lufthansa` ) ).
    CLEAR mo_client->mt_action.
    /z2ui5/cl_cgui_frontend=>gui_download( EXPORTING  filename              = `C:\out\list.csv`
                                                     write_field_separator = abap_true
                                          CHANGING   data_tab              = lt_air
                                          EXCEPTIONS OTHERS                = 1 ).
    cl_abap_unit_assert=>assert_subrc( exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = mo_client->mt_action[ 1 ]
                                        exp = |{ mo_client->/z2ui5/if_client~cs_event-download_b64_file }:data:text/csv;base64,| &&
                                              |{ /z2ui5/cl_utk_util_context=>conv_encode_x_base64(
                                                     /z2ui5/cl_utk_util_context=>conv_get_xstring_by_string( |LH\tLufthansa\r\n| ) ) }\|list.csv| ).

  ENDMETHOD.

  METHOD dynpro_call_and_leave.

    init( ).
    mo_report->p_carrid = `LH`.
    mo_report->mv_dynpro = abap_true.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).

    " the dynpro shows - its PBO ran, its fields and its status are on the page
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `DYNPRO` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_dynpro
                                        exp = `0100` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_pai
                                        exp = `PBO0100;` ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `Seats` AND mo_client->mv_view CS `EVENT:SAVE` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `EVENT:CHECK` ) ).

    " a push button: the required seats are checked first, no PAI
    event( `CHECK` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_pai
                                        exp = `PBO0100;PBO0100;` ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( mo_cut->mt_cgui_msg[ type = `E` ] ) ) ).

    " with the seats: PAI, the dynpro stays and its PBO runs again
    mo_report->mv_seats = 2.
    event( `CHECK` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_pai
                                        exp = `PBO0100;PBO0100;PAI0100:CHECK;PBO0100;` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `DYNPRO` ).

    " SET SCREEN goes on to the next dynpro, on the same call
    event( `NEXT` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_dynpro
                                        exp = `0200` ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->mt_cgui_dynpro_stack )
                                        exp = 1 ).

    " SAVE leaves: what followed CALL SCREEN runs - for the screen it
    " called - then END-OF-SELECTION, and the list shows without the
    " status of the dynpro
    cl_abap_unit_assert=>assert_false( mo_report->mv_end ).
    event( `SAVE` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_after
                                        exp = `0100` ).
    cl_abap_unit_assert=>assert_true( mo_report->mv_end ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `OUTPUT` ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `Seats 2` ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( mo_client->mv_view CS `EVENT:SAVE` ) ).

    " Back on the list - the selection screen, the dynpro stack is empty
    event( /z2ui5/cl_cgui_report=>cs_ucomm-back ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `SELECTION` ).
    cl_abap_unit_assert=>assert_initial( mo_cut->mt_cgui_dynpro_stack ).

  ENDMETHOD.

  METHOD dynpro_of_another_class.

    " CALL SCREEN of a dynpro of another class: it runs as its own app
    init( ).
    mo_report->p_carrid = `LH`.
    DATA(lo_owner) = NEW ltcl_report( ).
    mo_report->mo_owner = lo_owner.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    cl_abap_unit_assert=>assert_true( act = xsdbool( mo_client->mo_called = lo_owner )
                                      msg = `not called` ).

    " started, it shows dynpro 100 with its PBO - no selection screen
    DATA(lo_client) = NEW ltcl_client( ).
    lo_client->mo_app = lo_owner.
    lo_client->mv_init = abap_true.
    lo_owner->/z2ui5/if_app~main( lo_client ).
    cl_abap_unit_assert=>assert_equals( act = lo_owner->mv_cgui_screen
                                        exp = `DYNPRO` ).
    cl_abap_unit_assert=>assert_equals( act = lo_owner->mv_pai
                                        exp = `PBO0100;` ).
    cl_abap_unit_assert=>assert_true( act = xsdbool( lo_client->mv_view CS `Seats` )
                                      msg = `the dynpro is not on the page` ).

    " its PAI leaves (SET SCREEN 0): back to the caller
    lo_client->mv_init = abap_false.
    lo_owner->mv_seats = 3.
    lo_client->mv_event = `SAVE`.
    lo_owner->/z2ui5/if_app~main( lo_client ).
    cl_abap_unit_assert=>assert_true( act = lo_client->mv_left
                                      msg = `not left` ).

    " the caller goes on after CALL SCREEN, with the fields of the dynpro
    CLEAR: mo_client->mv_event, mo_client->mo_called.
    mo_client->mo_prev = lo_owner.
    mo_client->mv_navigated = abap_true.
    mo_cut->/z2ui5/if_app~main( mo_client ).
    mo_client->mv_navigated = abap_false.
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_after
                                        exp = `0100` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `OUTPUT` ).
    cl_abap_unit_assert=>assert_true( act = xsdbool( mo_client->mv_view CS `Seats 3` )
                                      msg = `no seats 3` ).

  ENDMETHOD.

  METHOD dynpro_table_control.

    init( ).
    mo_report->p_carrid = `LH`.
    mo_report->mv_dynpro = abap_true.
    mo_report->mv_tc = abap_true.
    mo_report->mt_seat = VALUE #( ( carrid = 'LH' seats = 10 ) ( carrid = 'AA' seats = 20 ) ).
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).

    " the lines of the PBO loop, a table bound to them - the seats an input
    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->mt_cgui_tc_row )
                                        exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_cgui_tc_row[ 2 ]-c01
                                        exp = `AA` ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `<Table` AND mo_client->mv_view CS `<Input value="{C02}"` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `<Text text="{C01}"` AND mo_client->mv_view CS `Seats` ) ).
    " the browser holds the lines, the table grows by cv_tc_window of them
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_cgui_tc_view
                                        exp = mo_cut->mt_cgui_tc_row ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_tc_total
                                        exp = 2 ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS |growingThreshold="{ /z2ui5/cl_cgui_view=>cv_tc_window }"| ) ).

    " the user changes a cell of the line the browser holds: the PAI loop
    " reads it into the work area and modifies its line; the PBO hands the
    " lines over anew
    mo_cut->mt_cgui_tc_view[ 2 ]-c02 = `25`.
    event( `CHECK` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mt_seat[ 2 ]-seats
                                        exp = 25 ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_cgui_tc_view[ 2 ]-c02
                                        exp = `25` ).

  ENDMETHOD.

  METHOD dynpro_tabstrip.

    init( ).
    mo_report->p_carrid = `LH`.
    mo_report->mv_dynpro = abap_true.
    mo_report->mv_tabs = abap_true.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).

    " the tabstrip: its tabs by function code, the first selected, the
    " subscreen the PBO called on it - its PBO ran too
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_pai
                                        exp = `PBO0100;PBO0110;` ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `IconTabBar` AND mo_client->mv_view CS `selectedKey="TAB1"` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `key="TAB2"` AND mo_client->mv_view CS `First` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS /z2ui5/cl_cgui_selscreen=>cs_event-tab ) ).

    " the second tab: a function of the dynpro - its PAI (logged first)
    " calls that of the subscreen and switches the subscreen
    event( name = /z2ui5/cl_cgui_selscreen=>cs_event-tab
           args = VALUE #( ( `TAB2` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_pai
                                        exp = `PBO0100;PBO0110;PAI0100:TAB2;PAI0110:TAB2;PBO0100;PBO0120;` ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `selectedKey="TAB2"` AND mo_client->mv_view CS `Second tab` ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( mo_client->mv_view CS `First` ) ).

  ENDMETHOD.

  METHOD dynpro_number_four_digits.

    " a screen number as CALL SCREEN and SET SCREEN take it - a literal, a
    " number written into a field, with or without its zeros
    cl_abap_unit_assert=>assert_equals( act = mo_report->cgui_dynnr_norm( `100` )
                                        exp = `0100` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->cgui_dynnr_norm( '0200' )
                                        exp = `0200` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->cgui_dynnr_norm( ` 20 ` )
                                        exp = `0020` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->cgui_dynnr_norm( `0` )
                                        exp = `0000` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->cgui_dynnr_norm( `` )
                                        exp = `0000` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->cgui_dynnr_norm( `12345` )
                                        exp = `2345` ).

  ENDMETHOD.

  METHOD dynpro_text_editor.

    init( ).
    mo_report->p_carrid = `LH`.
    mo_report->mv_dynpro = abap_true.
    mo_report->mv_gui = abap_true.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).

    " the text editor of the PBO in the area CC, bound to its line
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `DYNPRO` ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->mt_cgui_gui )
                                        exp = 2 ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `<TextArea` ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_cgui_gui[ 2 ]-text
                                        exp = `first note` ).

    " what the user typed, on Save: the PAI reads it, the PBO does not set it again
    mo_cut->mt_cgui_gui[ 2 ]-text = `typed note`.
    event( `CHECK` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_note
                                        exp = `typed note` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_cgui_gui[ 2 ]-text
                                        exp = `typed note` ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->mt_cgui_gui )
                                        exp = 2 ).

    " F1 registered: the key on the page, the text area with its id
    DATA(lv_f1_key) = |KEYBOARD_SHORTCUT:F1\|CGUI_GUI_F1\|{ mo_client->/z2ui5/if_client~cs_view-main }|.
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( mo_client->mt_action[ table_line = lv_f1_key ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `cgui_textedit_2` ) ).

    " F1 with the cursor in the second line: the handler, where it stood
    mo_cut->mt_cgui_gui[ 2 ]-text = |first\nsecond|.
    mo_client->ms_get-s_focus = VALUE #( id              = `cgui_textedit_2`
                                         selection_start = 8
                                         selection_end   = 8 ).
    event( /z2ui5/cl_cgui_report=>cs_ucomm-gui_f1 ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_f1
                                        exp = `2:3` ).

  ENDMETHOD.

  METHOD current_screen_afresh.

    init( ).
    " outside of at_selection_screen_output( ): a screen built afresh, with
    " the fields of selection_screen( ) - and none kept in the app
    DATA(lt_screen) = mo_cut->current_screen( )->loop_at_screen( ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_screen[ name = `P_CARRID` ] ) ) ).
    cl_abap_unit_assert=>assert_not_bound( mo_cut->mo_cgui_screen ).

  ENDMETHOD.

  METHOD secondary_list_and_back.

    init( ).
    mo_report->p_carrid = `LH`.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).

    event( name = /z2ui5/cl_cgui_list=>cs_event-line_selection
           args = VALUE #( ( `2` ) ( `H1` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->lsind( )
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_lsel_row
                                        exp = 2 ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `Detail H1` ) ).

    event( /z2ui5/cl_cgui_report=>cs_ucomm-back ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->lsind( )
                                        exp = 0 ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `row1` ) ).

    event( /z2ui5/cl_cgui_report=>cs_ucomm-back ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `SELECTION` ).

    " sy-lsind = sy-lsind - 1: a second detail replaces the first, Back
    " returns to the basic list
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    mo_report->mv_replace = abap_true.
    event( name = /z2ui5/cl_cgui_list=>cs_event-line_selection
           args = VALUE #( ( `2` ) ( `H1` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->lsind( )
                                        exp = 0 ).
    mo_report->mv_replace = abap_false.
    event( name = /z2ui5/cl_cgui_list=>cs_event-line_selection
           args = VALUE #( ( `1` ) ( `H2` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->lsind( )
                                        exp = 1 ).
    event( /z2ui5/cl_cgui_report=>cs_ucomm-back ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `Detail H1` ) ).

  ENDMETHOD.

  METHOD line_selection_calls_screen.

    init( ).
    mo_report->p_carrid = `LH`.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).

    " AT LINE-SELECTION sets a status and calls a dynpro
    mo_report->mv_line_status = abap_true.
    mo_report->mv_line_dynpro = abap_true.
    event( name = /z2ui5/cl_cgui_list=>cs_event-line_selection
           args = VALUE #( ( `2` ) ( `H1` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `DYNPRO` ).
    mo_report->mv_line_dynpro = abap_false.
    mo_report->mv_seats = 2.
    event( `SAVE` ).

    " back from the dynpro: what followed the call is the secondary list,
    " with the status of the line selection, not the dynpro's
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `OUTPUT` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->lsind( )
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `Seats 2` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `EVENT:DETAIL` ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( mo_client->mv_view CS `EVENT:SAVE` ) ).

    " Back: the list clicked, with its own status
    event( /z2ui5/cl_cgui_report=>cs_ucomm-back ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `OUTPUT` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->lsind( )
                                        exp = 0 ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `row1` ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( mo_client->mv_view CS `EVENT:DETAIL` ) ).

  ENDMETHOD.

  METHOD user_command_secondary_list.

    init( ).
    mo_report->p_carrid = `LH`.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).

    " nothing written: the list stays
    event( `NOTHING` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_ucomm
                                        exp = `NOTHING` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->lsind( )
                                        exp = 0 ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `row1` ) ).

    " written: a secondary list
    mo_report->mv_cmd_write = abap_true.
    event( `DETAIL` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->lsind( )
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `Command DETAIL` ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( mo_client->mv_view CS `row1` ) ).

    " sy-lsind = sy-lsind - 1: the new list replaces it
    mo_report->mv_replace = abap_true.
    event( `AGAIN` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->lsind( )
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `Command AGAIN` ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( mo_client->mv_view CS `Command DETAIL` ) ).

    " Back: the basic list
    event( /z2ui5/cl_cgui_report=>cs_ucomm-back ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->lsind( )
                                        exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `OUTPUT` ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `row1` ) ).

  ENDMETHOD.

  METHOD alv_box_copy_selection.

    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <box> TYPE any.

    mo_report->mv_alv = abap_true.
    init( ).
    mo_report->p_carrid = `LH`.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).

    cl_abap_unit_assert=>assert_bound( mo_report->mr_cgui_alv_box ).
    ASSIGN mo_report->mr_cgui_alv_box->* TO <tab>.
    cl_abap_unit_assert=>assert_equals( act = lines( <tab> )
                                        exp = 3 ).
    " the row first: abaplint's 7.02 downport turns OF STRUCTURE itab[ n ] into a
    " READ TABLE of the row and drops the component
    ASSIGN <tab>[ 2 ] TO FIELD-SYMBOL(<row>).
    ASSIGN COMPONENT /z2ui5/cl_cgui_alv=>cv_box_field OF STRUCTURE <row> TO <box>.
    <box> = abap_true.

    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_selected_rows( )
                                        exp = VALUE /z2ui5/cl_cgui_alv=>ty_t_row( ( 2 ) ) ).

    " the selection survives the next render, select all marks every row
    event( `SOME_COMMAND` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_selected_rows( )
                                        exp = VALUE /z2ui5/cl_cgui_alv=>ty_t_row( ( 2 ) ) ).
    " and a line selection that wrote nothing, or Back from a secondary list
    mo_cut->cgui_level_push( ).
    mo_cut->cgui_level_pop( ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_selected_rows( )
                                        exp = VALUE /z2ui5/cl_cgui_alv=>ty_t_row( ( 2 ) ) ).
    event( /z2ui5/cl_cgui_alv=>cs_event-select_all ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->get_selected_rows( ) )
                                        exp = 3 ).

  ENDMETHOD.

  METHOD url_values_screen_only.

    mo_client->ms_get-s_config-search = `?app_start=x&p_carrid=AA&mv_secret=abc&p_hidden=Z&s_date=20260101..20260131`.
    init( ).

    cl_abap_unit_assert=>assert_equals( act = mo_report->p_carrid
                                        exp = `AA` ).
    cl_abap_unit_assert=>assert_initial( mo_report->mv_secret ).
    cl_abap_unit_assert=>assert_initial( mo_report->p_hidden ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->s_date[ 1 ]-option
                                        exp = `BT` ).

  ENDMETHOD.

  METHOD url_skip_screen.

    mo_client->ms_get-s_config-search = `?p_carrid=LH&skip_screen=X`.
    init( ).

    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `OUTPUT` ).

  ENDMETHOD.

  METHOD url_range.

    DATA(lt_value) = /z2ui5/cl_cgui_command=>url_range( name = `S_CODE`
                                                      val  = `A,B..C,!D,>=E,F*` ).

    cl_abap_unit_assert=>assert_equals( act = lines( lt_value )
                                        exp = 5 ).
    cl_abap_unit_assert=>assert_equals( act = lt_value[ 2 ]-option
                                        exp = `BT` ).
    cl_abap_unit_assert=>assert_equals( act = lt_value[ 2 ]-high
                                        exp = `C` ).
    cl_abap_unit_assert=>assert_equals( act = lt_value[ 3 ]-sign
                                        exp = `E` ).
    cl_abap_unit_assert=>assert_equals( act = lt_value[ 4 ]-option
                                        exp = `GE` ).
    cl_abap_unit_assert=>assert_equals( act = lt_value[ 5 ]-option
                                        exp = `CP` ).
    cl_abap_unit_assert=>assert_equals( act = /z2ui5/cl_cgui_command=>url_from_range( lt_value )
                                        exp = `A,B..C,!D,>=E,F*` ).

    " NB and NP have no form of their own - I NB is E BT, I NP is E CP
    cl_abap_unit_assert=>assert_equals(
        act = /z2ui5/cl_cgui_command=>url_from_range( VALUE #( ( sign = `I` option = `NB` low = `A` high = `B` )
                                                               ( sign = `I` option = `NP` low = `C*` )
                                                               ( sign = `E` option = `NB` low = `D` high = `E` ) ) )
        exp = `!A..B,!C*,D..E` ).

  ENDMETHOD.

  METHOD variant_screen_only.

    " a variant names the fields of the screen - one from the browser's
    " storage may name anything, and sets no other attribute
    DATA(lo_store) = NEW ltcl_variant_store( ).
    lo_store->mt_variant = VALUE #( ( name   = `V1`
                                      values = VALUE #( ( name = `P_CARRID`  kind = `P` low = `LH` )
                                                        ( name = `mv_secret` kind = `P` low = `abc` )
                                                        ( name = `MV_UCOMM`  kind = `P` low = `X` ) ) ) ).
    mo_cut->set_variant_store( lo_store ).
    mo_cut->set_variant( `V1` ).
    init( ).

    cl_abap_unit_assert=>assert_equals( act = mo_report->p_carrid
                                        exp = `LH` ).
    cl_abap_unit_assert=>assert_initial( mo_report->mv_secret ).
    cl_abap_unit_assert=>assert_initial( mo_report->mv_ucomm ).

  ENDMETHOD.

  METHOD variant_names_refused.

    DATA(lo_store) = NEW ltcl_variant_store( ).
    mo_cut->set_variant_store( lo_store ).
    init( ).

    " the name scheme of the drafts and a name longer than the stores keep
    " are no names of a variant
    DATA(lt_name) = VALUE string_table( ( `%DRAFT_SOMEONE` )
                                        ( `A123456789B123456789C123456789D123456789E` ) ).
    LOOP AT lt_name INTO DATA(lv_name).
      DATA(lo_popup) = /z2ui5/cl_cgui_popup=>get_values( VALUE #( ( name = `NAME` value = lv_name ) ) ).
      DATA(lo_client) = NEW ltcl_client( ).
      lo_client->mo_app = lo_popup.
      lo_client->mv_event = `BUTTON_CONFIRM`.
      lo_popup->/z2ui5/if_app~main( lo_client ).
      cl_abap_unit_assert=>assert_true( lo_popup->result( )-check_confirmed ).
      mo_cut->cgui_variant_save( lo_popup ).
      cl_abap_unit_assert=>assert_initial( lo_store->mt_variant ).
      cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_cgui_msg[ lines( mo_cut->mt_cgui_msg ) ]-type
                                          exp = `E` ).
    ENDLOOP.

    " a draft of another user's name, planted past the popup, is not
    " restored
    lo_store->mt_variant = VALUE #( ( name   = /z2ui5/cl_cgui_memory=>draft_name( )
                                      owner  = `ZZ_OTHER`
                                      values = VALUE #( ( name = `P_CARRID` kind = `P` low = `XX` ) ) ) ).
    DATA(lo_next) = NEW ltcl_report( ).
    DATA(lo_next_client) = NEW ltcl_client( ).
    lo_next_client->mo_app = lo_next.
    lo_next_client->mv_init = abap_true.
    lo_next->set_layout_store( NEW ltcl_layout_store( ) ).
    lo_next->set_variant_store( lo_store ).
    lo_next->set_draft( ).
    lo_next->/z2ui5/if_app~main( lo_next_client ).
    cl_abap_unit_assert=>assert_differs( act = lo_next->p_carrid
                                         exp = `XX` ).

  ENDMETHOD.

  METHOD events_screen_only.

    " F4 and the multiple selection name their field in the argument - an
    " attribute that is no field of the screen opens nothing
    init( ).
    event( name = /z2ui5/cl_cgui_selscreen=>cs_event-select_option
           args = VALUE #( ( `MT_ROW` ) ) ).
    cl_abap_unit_assert=>assert_not_bound( mo_client->mo_called ).

    event( name = /z2ui5/cl_cgui_selscreen=>cs_event-value_request
           args = VALUE #( ( `MV_SECRET` ) ) ).
    cl_abap_unit_assert=>assert_not_bound( mo_client->mo_called ).

    " nor does a NO-DISPLAY field, or a parameter named as a select-option
    event( name = /z2ui5/cl_cgui_selscreen=>cs_event-select_option
           args = VALUE #( ( `S_HIDDEN` ) ) ).
    cl_abap_unit_assert=>assert_not_bound( mo_client->mo_called ).
    event( name = /z2ui5/cl_cgui_selscreen=>cs_event-select_option
           args = VALUE #( ( `P_CARRID` ) ) ).
    cl_abap_unit_assert=>assert_not_bound( mo_client->mo_called ).

    " a field of the screen still does
    event( name = /z2ui5/cl_cgui_selscreen=>cs_event-select_option
           args = VALUE #( ( `s_code` ) ) ).
    cl_abap_unit_assert=>assert_bound( mo_client->mo_called ).

  ENDMETHOD.

  METHOD submit_starts_report.

    init( ).
    mo_cut->submit( report = `LTCL_REPORT`
                    values = VALUE #( ( name = `P_CARRID` kind = `P` low = `UA` ) ) ).

    DATA(lo_called) = CAST ltcl_report( mo_client->mo_called ).
    cl_abap_unit_assert=>assert_true( lo_called->mv_cgui_called ).
    cl_abap_unit_assert=>assert_true( lo_called->mv_cgui_skip ).
    cl_abap_unit_assert=>assert_equals( act = lo_called->mt_cgui_submit[ 1 ]-low
                                        exp = `UA` ).

    " started, it runs without its selection screen
    DATA(lo_client) = NEW ltcl_client( ).
    lo_client->mo_app = lo_called.
    lo_client->mv_init = abap_true.
    lo_called->/z2ui5/if_app~main( lo_client ).
    cl_abap_unit_assert=>assert_equals( act = lo_called->mv_cgui_screen
                                        exp = `OUTPUT` ).
    cl_abap_unit_assert=>assert_equals( act = lo_called->p_carrid
                                        exp = `UA` ).

    " Back on its output returns to the caller
    lo_client->mv_init = abap_false.
    lo_client->mv_event = /z2ui5/cl_cgui_report=>cs_ucomm-back.
    lo_called->/z2ui5/if_app~main( lo_client ).
    cl_abap_unit_assert=>assert_true( lo_client->mv_left ).

  ENDMETHOD.

  METHOD link_holds_values.

    mo_client->ms_get-s_config-origin = `https://host`.
    mo_client->ms_get-s_config-pathname = `/sap/bc/z2ui5`.
    mo_client->ms_get-s_config-search = `?sap-client=100&app_start=ltcl_report`.
    init( ).
    mo_report->p_carrid = `LH`.
    mo_report->p_hidden = `X`.
    mo_report->s_date = VALUE #( ( sign = `I` option = `BT` low = `20260101` high = `20260131` ) ).

    DATA(lv_link) = mo_cut->get_link( abap_true ).

    cl_abap_unit_assert=>assert_char_cp( act = lv_link
                                         exp = `https://host/sap/bc/z2ui5?sap-client=100&app_start=ltcl_report*` ).
    cl_abap_unit_assert=>assert_true( xsdbool( lv_link CS `p_carrid=LH` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( lv_link CS `s_date=20260101..20260131` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( lv_link CS `skip_screen=X` ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( lv_link CS `p_hidden` ) ).

  ENDMETHOD.

  METHOD parameter_id.

    init( ).
    mo_cut->set_parameter_id( id    = `ZCGUI_TEST`
                              value = `LH` ).

    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_parameter_id( `zcgui_test` )
                                        exp = `LH` ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_report->mv_cgui_spa CS `ZCGUI_TEST=LH` ) ).

  ENDMETHOD.

  METHOD fresh_start.

    init( ).
    mo_report->p_carrid = `LH`.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_total
                                        exp = 101 ).
    " Back: the classic restart - the data as after INITIALIZATION, which
    " runs again; the selection screen keeps its input
    event( /z2ui5/cl_cgui_report=>cs_ucomm-back ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_total
                                        exp = 100 ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_inits
                                        exp = 2 ).
    " the output of the run is gone with it - it no longer travels with the
    " selection screen
    cl_abap_unit_assert=>assert_not_bound( mo_cut->mo_cgui_list ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->p_carrid
                                        exp = `LH` ).
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_total
                                        exp = 101 ).

    " off: the data stays from one run to the next
    DATA(lo_keep) = NEW ltcl_report( ).
    lo_keep->set_fresh_start( abap_false ).
    mo_report = lo_keep.
    mo_cut = lo_keep.
    mo_client = NEW #( ).
    mo_client->mo_app = lo_keep.
    init( ).
    lo_keep->p_carrid = `LH`.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    event( /z2ui5/cl_cgui_report=>cs_ucomm-back ).
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    cl_abap_unit_assert=>assert_equals( act = lo_keep->mv_total
                                        exp = 102 ).

  ENDMETHOD.

  METHOD roundtrip_start.

    " first in every roundtrip, before the event - and in the background run
    init( ).
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_starts
                                        exp = 2 ).
    DATA(lo_job) = NEW ltcl_report( ).
    lo_job->cgui_run_in_background( VALUE #( ( name = `P_CARRID` kind = `P` low = `LH` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lo_job->mv_starts
                                        exp = 1 ).

  ENDMETHOD.

  METHOD transport_popup.

    init( ).
    mo_cut->_popup( )->transport( `TR` ).
    DATA(lo_popup) = CAST /z2ui5/cl_utk_pop_show_tr( mo_client->mo_called ).
    " the transpiled runtime has no E070 - the list is empty
    lo_popup->/z2ui5/if_app~main( mo_client ).

    " No Transport - the popup leaves with TR, at_user_command( ) runs
    mo_client->mv_event = `LOCL`.
    lo_popup->/z2ui5/if_app~main( mo_client ).
    mo_client->mo_prev = lo_popup.
    mo_client->mv_event = `TR`.
    mo_client->mv_navigated = abap_true.
    mo_cut->/z2ui5/if_app~main( mo_client ).
    mo_client->mv_navigated = abap_false.

    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_ucomm
                                        exp = `TR` ).
    cl_abap_unit_assert=>assert_true( mo_cut->get_transport( )-local ).

  ENDMETHOD.

  METHOD read_list_clicked.

    init( ).
    " outside a line selection: the list of list( )
    DATA(lo_list) = mo_cut->list( ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_cut->read_list( ) = lo_list ) ).

    " in at_line_selection( ): the list clicked, not the next level
    mo_cut->cgui_level_push( ).
    mo_cut->mv_cgui_on_line = abap_true.
    DATA(lo_next) = mo_cut->list( ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_cut->read_list( ) = lo_list ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( lo_next = lo_list ) ).
    mo_cut->mv_cgui_on_line = abap_false.

  ENDMETHOD.

  METHOD call_transaction.

    init( ).
    " a transaction of the catalog: its class with its variant
    mo_cut->set_catalog( NEW ltcl_catalog( ) ).
    mo_cut->call_transaction( `zfly` ).
    cl_abap_unit_assert=>assert_equals(
        act = cl_abap_typedescr=>describe_by_object_ref( mo_client->mo_called )->get_relative_name( )
        exp = `Z2UI5_CL_CGUI_APP_SMP_04` ).
    " the variant of the catalog - read at this report, whose members the
    " tests reach
    mo_cut->call_transaction( `zown` ).
    DATA(lo_called) = CAST ltcl_report( mo_client->mo_called ).
    cl_abap_unit_assert=>assert_equals( act = lo_called->mv_cgui_variant_start
                                        exp = `MINE` ).
    cl_abap_unit_assert=>assert_false( lo_called->mv_cgui_skip ).

    " no transaction of the catalog: the class; AND SKIP FIRST SCREEN
    mo_cut->call_transaction( code       = `LTCL_REPORT`
                              skip_first = abap_true ).
    lo_called = CAST ltcl_report( mo_client->mo_called ).
    cl_abap_unit_assert=>assert_true( lo_called->mv_cgui_called ).
    cl_abap_unit_assert=>assert_true( lo_called->mv_cgui_skip ).

    " neither: an error, nothing starts
    CLEAR mo_client->mo_called.
    mo_cut->call_transaction( `ZGONE` ).
    cl_abap_unit_assert=>assert_not_bound( mo_client->mo_called ).
    cl_abap_unit_assert=>assert_true( mo_cut->mv_cgui_stop ).

  ENDMETHOD.

  METHOD call_intent.

    init( ).
    mo_cut->set_catalog( NEW ltcl_catalog( ) ).
    DATA(lt_value) = VALUE /z2ui5/cl_cgui_variant=>ty_t_value(
        ( name = `P_CARRID` kind = /z2ui5/cl_cgui_variant=>cs_kind-parameter low = `LH` )
        ( name = `S_CODE` kind = /z2ui5/cl_cgui_variant=>cs_kind-select_option sign = `I` option = `BT` low = `A` high = `B` ) ).

    " outside the launchpad: the transaction of the catalog with the intent
    mo_cut->call_intent( semantic_object = `airline`
                         values          = lt_value ).
    DATA(lo_called) = CAST ltcl_report( mo_client->mo_called ).
    DATA(lt_submit) = lo_called->mt_cgui_submit.
    cl_abap_unit_assert=>assert_equals( act = lt_submit[ 1 ]-low
                                        exp = `LH` ).

    " inside: the cross-app navigation of the shell, the single values as
    " the startup parameters - CALL TRANSACTION of the tile alike
    CLEAR: mo_client->mo_called, mo_client->mt_action.
    mo_client->ms_get-check_launchpad_active = abap_true.
    mo_cut->call_intent( semantic_object = `Airline`
                         values          = lt_value ).
    cl_abap_unit_assert=>assert_not_bound( mo_client->mo_called ).
    cl_abap_unit_assert=>assert_equals( act = mo_client->mt_action[ 1 ]
                                        exp = `CROSS_APP_NAV_TO_EXT:{"semanticObject":"Airline","action":"display"}|{"P_CARRID":"LH"}` ).
    CLEAR mo_client->mt_action.
    mo_cut->call_transaction( `ZAIR` ).
    cl_abap_unit_assert=>assert_not_bound( mo_client->mo_called ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_client->mt_action[ 1 ]
                                         exp = `CROSS_APP_NAV_TO_EXT:*Airline*` ).

    " the shell shows the title of the report
    mo_cut->set_title( `Flights` ).
    mo_cut->cgui_view_display( ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( mo_client->mt_action[ table_line = `SET_TITLE_LAUNCHPAD:Flights` ] ) ) ).

  ENDMETHOD.

  METHOD popup_decide_list.

    DATA lt_list TYPE STANDARD TABLE OF /z2ui5/cl_cgui_popup=>ty_s_spopli WITH DEFAULT KEY.

    init( ).
    " POPUP_TO_DECIDE_LIST: each VAROPTION an option, the answer its line
    lt_list = VALUE #( ( varoption = 'Packages' ) ( varoption = 'Source code' ) ).
    mo_cut->popup_to_decide_list( question = `Which objects?`
                                  list     = lt_list
                                  then     = `ON_SURE` ).
    DATA(lo_popup) = CAST /z2ui5/cl_utk_pop_decide( mo_client->mo_called ).
    " the popup's first roundtrip draws it
    mo_client->mv_init = abap_true.
    lo_popup->/z2ui5/if_app~main( mo_client ).
    mo_client->mv_init = abap_false.
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_popup CS `Source code` ) ).
    mo_client->mv_event = `OPTION_2`.
    lo_popup->/z2ui5/if_app~main( mo_client ).
    mo_client->mo_prev = lo_popup.
    mo_client->mv_event = /z2ui5/cl_cgui_report=>cs_ucomm-popup_answer.
    mo_client->mv_navigated = abap_true.
    mo_cut->/z2ui5/if_app~main( mo_client ).
    mo_client->mv_navigated = abap_false.
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_then
                                        exp = `2` ).

    " HIDE and INACTIVE lines are no option - the answer is still the line
    lt_list = VALUE #( ( varoption = 'Hidden' hide = 'X' )
                       ( varoption = 'Packages' )
                       ( varoption = 'Locked' inactive = 'X' )
                       ( varoption = 'Source code' ) ).
    CLEAR mo_report->mv_then.
    mo_cut->popup_to_decide_list( question = `Which objects?`
                                  list     = lt_list
                                  then     = `ON_SURE` ).
    lo_popup = CAST /z2ui5/cl_utk_pop_decide( mo_client->mo_called ).
    mo_client->mv_init = abap_true.
    lo_popup->/z2ui5/if_app~main( mo_client ).
    mo_client->mv_init = abap_false.
    cl_abap_unit_assert=>assert_false( xsdbool( mo_client->mv_popup CS `Hidden` ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( mo_client->mv_popup CS `Locked` ) ).
    mo_client->mv_event = `OPTION_2`.
    lo_popup->/z2ui5/if_app~main( mo_client ).
    mo_client->mo_prev = lo_popup.
    mo_client->mv_event = /z2ui5/cl_cgui_report=>cs_ucomm-popup_answer.
    mo_client->mv_navigated = abap_true.
    mo_cut->/z2ui5/if_app~main( mo_client ).
    mo_client->mv_navigated = abap_false.
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_then
                                        exp = `4` ).

  ENDMETHOD.

  METHOD popup_then.

    init( ).
    " then: on both answers on_sure( answer ) runs, not at_user_command( )
    mo_cut->_popup( )->confirm( question = `Sure?`
                                then     = `on_sure` ).
    DATA(lo_popup) = CAST /z2ui5/cl_utk_pop_confirm( mo_client->mo_called ).
    lo_popup->/z2ui5/if_app~main( mo_client ).
    " the Cancel button of the popup
    mo_client->mv_event = `BUTTON_CANCEL`.
    lo_popup->/z2ui5/if_app~main( mo_client ).
    mo_client->mo_prev = lo_popup.
    mo_client->mv_event = /z2ui5/cl_cgui_report=>cs_ucomm-popup_answer.
    mo_client->mv_navigated = abap_true.
    mo_cut->/z2ui5/if_app~main( mo_client ).
    mo_client->mv_navigated = abap_false.
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_then
                                        exp = `A` ).
    cl_abap_unit_assert=>assert_initial( mo_report->mv_ucomm ).

    " decide: the number of the option
    mo_cut->popup_to_decide( question = `Which one?`
                             options  = VALUE #( ( `First` ) ( `Second` ) )
                             then     = `ON_SURE` ).
    DATA(lo_decide) = CAST /z2ui5/cl_utk_pop_decide( mo_client->mo_called ).
    mo_client->mv_event = `OPTION_2`.
    lo_decide->/z2ui5/if_app~main( mo_client ).
    mo_client->mo_prev = lo_decide.
    mo_client->mv_event = /z2ui5/cl_cgui_report=>cs_ucomm-popup_answer.
    mo_client->mv_navigated = abap_true.
    mo_cut->/z2ui5/if_app~main( mo_client ).
    mo_client->mv_navigated = abap_false.
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_then
                                        exp = `A2` ).

  ENDMETHOD.

  METHOD alv_chart.

    init( ).
    mo_report->p_carrid = `LH`.
    mo_report->mv_alv = abap_true.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS /z2ui5/cl_cgui_alv=>cs_event-chart ) ).

    " the chart: the carriers, their seats - the first text, the first number
    event( /z2ui5/cl_cgui_alv=>cs_event-chart ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_popup CS `&lt;svg` OR mo_client->mv_popup CS `<svg` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_popup CS `selectedKey="SEATS"` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_popup CS `UA` ) ).

    " the kinds of chart, a column - the pie
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_popup CS `SegmentedButton` ) ).
    event( name = /z2ui5/cl_cgui_alv=>cs_event-chart
           args = VALUE #( ( `KIND` ) ( `PIE` ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_popup CS `path d=` OR mo_client->mv_popup CS `circle cx=` ) ).

    " the rows counted instead
    event( name = /z2ui5/cl_cgui_alv=>cs_event-chart
           args = VALUE #( ( `VALUE` ) ( `%COUNT` ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( mo_client->mv_popup CS `selectedKey="SEATS"` ) ).

    event( /z2ui5/cl_cgui_alv=>cs_event-chart_close ).

  ENDMETHOD.

  METHOD application_log.

    TYPES:
      BEGIN OF ty_s_bapiret,
        type    TYPE c LENGTH 1,
        message TYPE c LENGTH 220,
      END OF ty_s_bapiret.
    DATA lt_return TYPE STANDARD TABLE OF ty_s_bapiret WITH EMPTY KEY.

    " the messages of the report go into its log - the required field
    DATA(lo_log) = NEW /z2ui5/cl_cgui_log( ).
    mo_cut->set_log( lo_log ).
    init( ).
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    DATA(lt_logged) = lo_log->/z2ui5/if_cgui_log~get( ).
    cl_abap_unit_assert=>assert_equals( act = lt_logged[ 1 ]-type
                                        exp = `E` ).

    " a log of another source - a BAPI's return table - in the popover
    lt_return = VALUE #( ( type = 'W' message = 'Seats nearly gone' ) ( type = 'I' message = 'Flight LH 400' ) ).
    DATA(lo_bapi) = NEW /z2ui5/cl_cgui_log( ).
    lo_bapi->add_table( lt_return ).
    CLEAR: mo_cut->mt_cgui_log, mo_cut->mv_cgui_stop.
    mo_cut->messages_from_log( lo_bapi ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->mt_cgui_log )
                                        exp = 2 ).
    cl_abap_unit_assert=>assert_false( mo_cut->mv_cgui_stop ).

    " the log as a popup - ui-kit's message popup, a message a row with
    " its type as UI5 names it
    mo_cut->log_display( lo_bapi ).
    DATA lo_popup TYPE REF TO /z2ui5/cl_utk_pop_messages.
    lo_popup ?= mo_client->mo_called.
    cl_abap_unit_assert=>assert_bound( lo_popup ).
    cl_abap_unit_assert=>assert_equals( act = lines( lo_popup->mt_msg )
                                        exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lo_popup->mt_msg[ 1 ]-type
                                        exp = `Warning` ).
    cl_abap_unit_assert=>assert_equals( act = lo_popup->mt_msg[ 2 ]-title
                                        exp = `Flight LH 400` ).

  ENDMETHOD.

  METHOD user_parameters.

    " the server store - the table of the variants: a parameter ID set in
    " one report is there in the next one, in any browser
    init( ).
    mo_cut->set_parameter_id( id    = `ZCGUI_SRV`
                              value = `UA` ).
    DATA(lo_next) = NEW ltcl_report( ).
    DATA(lo_next_client) = NEW ltcl_client( ).
    lo_next_client->mo_app = lo_next.
    lo_next_client->mv_init = abap_true.
    lo_next->set_layout_store( NEW ltcl_layout_store( ) ).
    lo_next->/z2ui5/if_app~main( lo_next_client ).
    cl_abap_unit_assert=>assert_equals( act = lo_next->get_parameter_id( `ZCGUI_SRV` )
                                        exp = `UA` ).
    " the browser's storage control for them is gone
    cl_abap_unit_assert=>assert_false( xsdbool( lo_next_client->mv_view CS `z2ui5_cgui_spa` ) ).

    " SU3 in the command field: the parameters in a popup - one changed,
    " one added, an emptied one deleted
    mo_cut->set_parameter_id( id    = `ZCGUI_DEL`
                              value = `X1` ).
    mo_cut->okcode_execute( `/nSU3` ).
    DATA(lo_popup) = CAST /z2ui5/cl_utk_pop_values( mo_client->mo_called ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lo_popup->mt_field[ name = `ZCGUI_SRV` value = `UA` ] ) ) ).
    lo_popup->mt_field[ name = `ZCGUI_SRV` ]-value = `LH`.
    lo_popup->mt_field[ name = `ZCGUI_DEL` ]-value = ``.
    lo_popup->mt_field[ name = `%NEW_ID` ]-value = `zcgui_add`.
    lo_popup->mt_field[ name = `%NEW_VALUE` ]-value = `0017`.
    " OK of the popup - its event
    mo_client->mv_event = `BUTTON_CONFIRM`.
    lo_popup->/z2ui5/if_app~main( mo_client ).
    CLEAR: mo_client->mo_called, mo_client->mv_event.
    mo_client->mo_prev = lo_popup.
    mo_client->mv_navigated = abap_true.
    mo_cut->/z2ui5/if_app~main( mo_client ).
    mo_client->mv_navigated = abap_false.

    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_parameter_id( `ZCGUI_SRV` )
                                        exp = `LH` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_parameter_id( `ZCGUI_ADD` )
                                        exp = `0017` ).
    cl_abap_unit_assert=>assert_initial( mo_cut->get_parameter_id( `ZCGUI_DEL` ) ).
    " and on the server
    /z2ui5/cl_cgui_memory=>spa_load( lo_next->cgui_memory_ctx( ) ).
    cl_abap_unit_assert=>assert_equals( act = lo_next->get_parameter_id( `ZCGUI_ADD` )
                                        exp = `0017` ).

  ENDMETHOD.

  METHOD draft.

    " set_draft( ): what is entered and not executed is kept with the
    " roundtrip
    mo_cut->set_draft( ).
    init( ).
    mo_report->p_carrid = `LH`.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-enter ).
    DATA(lt_variant) = mo_cut->mo_cgui_store->load( mo_cut->cgui_variant_key( ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_variant[ name = /z2ui5/cl_cgui_memory=>draft_name( ) ] ) ) ).

    " the next start brings it back, with Discard Draft
    DATA(lo_next) = NEW ltcl_report( ).
    DATA(lo_next_client) = NEW ltcl_client( ).
    lo_next_client->mo_app = lo_next.
    lo_next_client->mv_init = abap_true.
    lo_next->set_layout_store( NEW ltcl_layout_store( ) ).
    lo_next->set_draft( ).
    lo_next->/z2ui5/if_app~main( lo_next_client ).
    cl_abap_unit_assert=>assert_equals( act = lo_next->p_carrid
                                        exp = `LH` ).
    cl_abap_unit_assert=>assert_char_cp( act = lo_next_client->mv_view
                                         exp = `*Discard Draft*` ).
    " not in the variants to pick
    cl_abap_unit_assert=>assert_initial( lo_next->mv_cgui_variant ).

    " Execute uses it up
    lo_next_client->mv_init = abap_false.
    lo_next_client->mv_event = /z2ui5/cl_cgui_report=>cs_ucomm-execute.
    lo_next->/z2ui5/if_app~main( lo_next_client ).
    lt_variant = mo_cut->mo_cgui_store->load( mo_cut->cgui_variant_key( ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_variant[ name = /z2ui5/cl_cgui_memory=>draft_name( ) ] ) ) ).

  ENDMETHOD.

  METHOD submit_using_screen.

    " SUBMIT ... USING SELECTION-SCREEN 1100 VIA SELECTION-SCREEN: the
    " report shows screen 1100, not its selection screen
    init( ).
    mo_cut->submit( report                 = `LTCL_REPORT`
                    via_selection_screen   = abap_true
                    using_selection_screen = `1100` ).
    DATA(lo_called) = CAST ltcl_report( mo_client->mo_called ).
    DATA(lo_client) = NEW ltcl_client( ).
    lo_client->mo_app = lo_called.
    lo_client->mv_init = abap_true.
    lo_called->/z2ui5/if_app~main( lo_client ).
    cl_abap_unit_assert=>assert_char_cp( act = lo_client->mv_view
                                         exp = `*Note on 1100*` ).
    cl_abap_unit_assert=>assert_false( xsdbool( lo_client->mv_view CS `Report of a variant` ) ).

    " as a window: the selection screen as a dialog box over the caller -
    " no view of its own
    CLEAR mo_client->mo_called.
    mo_cut->submit( report    = `LTCL_REPORT`
                    as_window = abap_true ).
    lo_called = CAST ltcl_report( mo_client->mo_called ).
    lo_client = NEW ltcl_client( ).
    lo_client->mo_app = lo_called.
    lo_client->mv_init = abap_true.
    lo_called->/z2ui5/if_app~main( lo_client ).
    cl_abap_unit_assert=>assert_initial( lo_client->mv_view ).
    cl_abap_unit_assert=>assert_char_cp( act = lo_client->mv_popup
                                         exp = `*<Dialog*Report of a variant*Execute*` ).

    " Cancel closes it and returns to the caller
    lo_client->mv_init = abap_false.
    lo_client->mv_event = /z2ui5/cl_cgui_report=>cs_ucomm-back.
    lo_called->/z2ui5/if_app~main( lo_client ).
    cl_abap_unit_assert=>assert_initial( lo_client->mv_popup ).
    cl_abap_unit_assert=>assert_true( lo_client->mv_left ).

  ENDMETHOD.

  METHOD value_help_entity.

    FIELD-SYMBOLS <rows> TYPE STANDARD TABLE.

    " a row in the entity: the user parameters of the server store - the
    " one test that needs the table itself, and the row it writes is the
    " user's own (its name is the user's), so no other user's run meets it
    mo_cut->set_variant_store( /z2ui5/cl_cgui_variant=>store( ) ).
    init( ).
    mo_cut->set_parameter_id( id    = `ZCGUI_ENT`
                              value = `X` ).

    " F4 on the field: the rows of the entity, the element named the value
    event( name = /z2ui5/cl_cgui_selscreen=>cs_event-value_request
           args = VALUE #( ( `P_VAR` ) ) ).
    DATA(lo_select) = CAST /z2ui5/cl_utk_pop_select( mo_client->mo_called ).
    ASSIGN lo_select->mr_tab->* TO <rows>.
    cl_abap_unit_assert=>assert_true( xsdbool( lines( <rows> ) > 0 ) ).

    " an entity that does not exist: no popup, the message of no help
    CLEAR mo_client->mo_called.
    mo_cut->mt_cgui_field[ name = `P_VAR` ]-entity = `ZZZ_NO_SUCH_ENTITY`.
    mo_cut->cgui_value_help_ddic( `P_VAR` ).
    cl_abap_unit_assert=>assert_not_bound( mo_client->mo_called ).

  ENDMETHOD.

  METHOD parameter_levels.

    " GET PARAMETER ID: the user's parameter, else the customizing one, else
    " the system parameter given in code
    init( ).
    mo_cut->set_system_parameters( VALUE #( ( n = `zcgui_lvl` v = `SYS` )
                                            ( n = `ZCGUI_SYS` v = `S1` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_parameter_id( `ZCGUI_LVL` )
                                        exp = `SYS` ).

    " SPRO without the authorization: refused, nothing opens
    mo_cut->okcode_execute( `/nSPRO` ).
    cl_abap_unit_assert=>assert_not_bound( mo_client->mo_called ).

    " with it: the customizing parameters in a popup, one added
    mo_report->mv_customizing = abap_true.
    mo_cut->okcode_execute( `SPRO` ).
    DATA(lo_popup) = CAST /z2ui5/cl_utk_pop_values( mo_client->mo_called ).
    lo_popup->mt_field[ name = `%NEW_ID` ]-value = `zcgui_lvl`.
    lo_popup->mt_field[ name = `%NEW_VALUE` ]-value = `CUST`.
    mo_client->mv_event = `BUTTON_CONFIRM`.
    lo_popup->/z2ui5/if_app~main( mo_client ).
    CLEAR: mo_client->mo_called, mo_client->mv_event.
    mo_client->mo_prev = lo_popup.
    mo_client->mv_navigated = abap_true.
    mo_cut->/z2ui5/if_app~main( mo_client ).
    mo_client->mv_navigated = abap_false.
    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_parameter_id( `ZCGUI_LVL` )
                                        exp = `CUST` ).
    " the system parameter where the customizing has none
    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_parameter_id( `ZCGUI_SYS` )
                                        exp = `S1` ).

    " the user's own wins
    mo_cut->set_parameter_id( id    = `ZCGUI_LVL`
                              value = `USER` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_parameter_id( `ZCGUI_LVL` )
                                        exp = `USER` ).

    " stored shared - the store gives other users only shared variants
    DATA(lt_spa_store) = mo_cut->mo_cgui_store->load( `%SPA` ).
    cl_abap_unit_assert=>assert_true( lt_spa_store[ name = `%CUSTOMIZING` ]-shared ).

    " the customizing is on the server - the next report reads it, for a
    " user without a parameter of their own
    DATA(lo_next) = NEW ltcl_report( ).
    DATA(lo_next_client) = NEW ltcl_client( ).
    lo_next_client->mo_app = lo_next.
    lo_next_client->mv_init = abap_true.
    lo_next->set_layout_store( NEW ltcl_layout_store( ) ).
    lo_next->/z2ui5/if_app~main( lo_next_client ).
    cl_abap_unit_assert=>assert_equals( act = lo_next->get_parameter_id( `ZCGUI_LVL` )
                                        exp = `USER` ).
    lo_next->mv_cgui_spa = ``.
    cl_abap_unit_assert=>assert_equals( act = lo_next->get_parameter_id( `ZCGUI_LVL` )
                                        exp = `CUST` ).

  ENDMETHOD.

  METHOD command_field_off.

    mo_cut->set_command_field( abap_false ).
    init( ).
    cl_abap_unit_assert=>assert_false( xsdbool( mo_client->mv_view CS `CGUI_OKCODE` ) ).

  ENDMETHOD.

  METHOD hide_fields_restored.

    " HIDE by name: the fields of the clicked line are back in the PUBLIC
    " attributes before at_line_selection( ) runs; a name that is no
    " attribute is passed over
    init( ).
    mo_report->p_carrid = `LH`.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).

    DATA(lv_hide) = |{ /z2ui5/cl_cgui_list=>cv_hide_fields }P_CARRID:2:UANOPE:1:xMV_SECRET:3:a:b|.
    event( name = /z2ui5/cl_cgui_list=>cs_event-line_selection
           args = VALUE #( ( `2` ) ( lv_hide ) ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_lsel_row
                                        exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->p_carrid
                                        exp = `UA` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_secret
                                        exp = `a:b` ).

  ENDMETHOD.

  METHOD command_field.

    mo_client->ms_get-s_config-origin = `https://host`.
    mo_client->ms_get-s_config-pathname = `/sap/bc/z2ui5`.
    mo_client->ms_get-s_config-search = `?sap-client=100&app_start=ltcl_report`.
    " on without a call: the command field is part of a classic report
    mo_cut->set_catalog( NEW ltcl_catalog( ) ).
    init( ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `CGUI_OKCODE` ) ).
    DATA(lv_ctrl_k) = |{ /z2ui5/if_client=>cs_event-keyboard_shortcut }:Ctrl+K\|CGUI_PALETTE\|MAIN|.
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( mo_client->mt_action[ table_line = lv_ctrl_k ] ) ) ).

    " an OK code of the screen - at_user_command( ), the field empty again
    mo_report->mv_cgui_okcode = ` mycmd `.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-okcode ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_ucomm
                                        exp = `MYCMD` ).
    cl_abap_unit_assert=>assert_initial( mo_report->mv_cgui_okcode ).

    " /o and a transaction: a new tab with the report and its variant
    mo_cut->okcode_execute( `/oZFLY` ).
    DATA(lv_tab) = |{ /z2ui5/if_client=>cs_event-open_new_tab }:https://host/sap/bc/z2ui5?sap-client=100&app_start=z2ui5_cl_cgui_app_smp_04&variant=MINE|.
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( mo_client->mt_action[ table_line = lv_tab ] ) ) ).

    " the transaction in this window
    mo_cut->okcode_execute( `zfly` ).
    DATA lo_started TYPE REF TO /z2ui5/cl_cgui_report.
    lo_started ?= mo_client->mo_called.
    cl_abap_unit_assert=>assert_bound( lo_started ).

    " what is no report and no command says so
    CLEAR mo_client->mo_called.
    mo_cut->okcode_execute( `/nZGONE` ).
    cl_abap_unit_assert=>assert_not_bound( mo_client->mo_called ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_cgui_msg[ lines( mo_cut->mt_cgui_msg ) ]-text
                                         exp = `*ZGONE*` ).
    mo_cut->okcode_execute( `/x` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_cgui_msg[ lines( mo_cut->mt_cgui_msg ) ]-type
                                        exp = `E` ).

    " a class that is no report is not even created - its constructor wants
    " parameters
    mo_cut->okcode_execute( `/nZ2UI5_CL_CGUI_MSG` ).
    cl_abap_unit_assert=>assert_not_bound( mo_client->mo_called ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_cgui_msg[ lines( mo_cut->mt_cgui_msg ) ]-text
                                         exp = `*Z2UI5_CL_CGUI_MSG*` ).
    cl_abap_unit_assert=>assert_not_bound( /z2ui5/cl_cgui_command=>start_resolve( code    = `Z2UI5_CL_CGUI_LOG`
                                                                                 catalog = mo_cut->mo_cgui_catalog )-app ).
    cl_abap_unit_assert=>assert_bound( /z2ui5/cl_cgui_command=>start_resolve( code    = `z2ui5_cl_cgui_app_smp_04`
                                                                             catalog = mo_cut->mo_cgui_catalog )-app ).

    " the code of the catalog in any case, as CALL TRANSACTION finds it
    mo_cut->okcode_execute( `ZLOW` ).
    cl_abap_unit_assert=>assert_bound( mo_client->mo_called ).
    CLEAR mo_client->mo_called.

    " Ctrl+K: the palette - the transactions and Execute
    event( /z2ui5/cl_cgui_report=>cs_ucomm-palette ).
    DATA lo_palette TYPE REF TO /z2ui5/cl_utk_pop_select.
    lo_palette ?= mo_client->mo_called.
    cl_abap_unit_assert=>assert_bound( lo_palette ).
    DATA(lt_rows) = /z2ui5/cl_cgui_command=>palette_rows( mo_cut->cgui_command_ctx( ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_rows[ command = `ZFLY` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_rows[ command = `ONLI` ] ) ) ).

  ENDMETHOD.

  METHOD execute_in_background.

    DATA(lo_job) = NEW ltcl_job( ).
    mo_cut->set_job( lo_job ).
    init( ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `CGUI_BACKGROUND` ) ).

    " the checks of Execute first - the required field is empty
    event( /z2ui5/cl_cgui_report=>cs_ucomm-background ).
    cl_abap_unit_assert=>assert_initial( lo_job->mv_report ).

    mo_report->p_carrid = `LH`.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-background ).
    cl_abap_unit_assert=>assert_equals( act = lo_job->mv_report
                                        exp = `LTCL_REPORT` ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lo_job->mt_values[ name = `P_CARRID` low = `LH` ] ) ) ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_cgui_msg[ 1 ]-text
                                         exp = `*4711*` ).
    " the selection screen stays - the report did not run here
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `SELECTION` ).
    cl_abap_unit_assert=>assert_false( mo_report->mv_end ).

    " the job's side: the run without a browser, its printout as a PDF
    DATA(lo_run) = NEW ltcl_report( ).
    lo_run->cgui_run_in_background( EXPORTING values = lo_job->mt_values
                                    IMPORTING pdf    = DATA(lv_pdf) ).
    cl_abap_unit_assert=>assert_char_cp( act = /z2ui5/cl_utk_util_context=>conv_get_string_by_xstring( lv_pdf )
                                         exp = `%PDF-*(HEADER) Tj*` ).

  ENDMETHOD.

  METHOD input_history.

    DATA(lv_tab) = cl_abap_char_utilities=>horizontal_tab.

    " two runs: the latest entry first, each once
    init( ).
    mo_report->p_carrid = `LH`.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    event( /z2ui5/cl_cgui_report=>cs_ucomm-back ).
    mo_report->p_carrid = `UA`.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    event( /z2ui5/cl_cgui_report=>cs_ucomm-back ).
    mo_report->p_carrid = `LH`.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).

    cl_abap_unit_assert=>assert_true( xsdbool( mo_report->mv_cgui_history CS |P_CARRID{ lv_tab }LH{ lv_tab }UA| ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( mo_report->mv_cgui_history CS |UA{ lv_tab }LH| ) ).

    " a new start with set_prefill_last( ): the empty field takes LH
    DATA(lv_history) = mo_report->mv_cgui_history.
    mo_report = NEW #( ).
    mo_cut = mo_report.
    mo_client = NEW #( ).
    mo_client->mo_app = mo_report.
    mo_cut->set_prefill_last( ).
    init( ).
    mo_report->mv_cgui_history = lv_history.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-variants_loaded ).

    cl_abap_unit_assert=>assert_equals( act = mo_report->p_carrid
                                        exp = `LH` ).

  ENDMETHOD.

  METHOD shortcuts_registered.

    init( ).

    DATA(lv_f8) = |{ /z2ui5/if_client=>cs_event-keyboard_shortcut }:F8\|CGUI_EXECUTE\|MAIN|.
    DATA(lv_f3) = |{ /z2ui5/if_client=>cs_event-keyboard_shortcut }:F3\|CGUI_BACK\|MAIN|.
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( mo_client->mt_action[ table_line = lv_f8 ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( mo_client->mt_action[ table_line = lv_f3 ] ) ) ).

  ENDMETHOD.

  METHOD f8_on_output_ignored.

    init( ).
    mo_report->p_carrid = `LH`.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    mo_report->mv_end = abap_false.

    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    cl_abap_unit_assert=>assert_false( mo_report->mv_end ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `OUTPUT` ).

  ENDMETHOD.

  METHOD run_in_background.

    " no client at all - the run of the background program
    mo_report->cgui_run_in_background(
      EXPORTING values   = VALUE #( ( name = `P_CARRID` kind = `P` low = `LH` ) )
      IMPORTING list     = DATA(lo_list)
                messages = DATA(lt_msg) ).

    cl_abap_unit_assert=>assert_bound( lo_list ).
    cl_abap_unit_assert=>assert_true( mo_report->mv_end ).
    DATA(lt_text) = lo_list->to_text( ).
    cl_abap_unit_assert=>assert_equals( act = lt_text[ 1 ]
                                        exp = `HEADER` ).
    cl_abap_unit_assert=>assert_initial( lt_msg ).

    " a required field missing - no output, the error as message
    DATA(lo_empty) = NEW ltcl_report( ).
    lo_empty->cgui_run_in_background( EXPORTING values   = VALUE #( )
                                      IMPORTING list     = DATA(lo_none)
                                                messages = DATA(lt_error) ).
    cl_abap_unit_assert=>assert_not_bound( lo_none ).
    cl_abap_unit_assert=>assert_equals( act = lt_error[ 1 ]-type
                                        exp = `E` ).

  ENDMETHOD.

  METHOD range_popup_leave.

    result ?= mo_client->mo_called.
    mo_client->mv_event = event.
    mo_client->mt_arg = args.
    result->/z2ui5/if_app~main( mo_client ).

    " back in the report
    CLEAR: mo_client->mo_called, mo_client->mv_event, mo_client->mt_arg.
    mo_client->mo_prev = result.
    mo_client->mv_navigated = abap_true.
    mo_cut->/z2ui5/if_app~main( mo_client ).
    mo_client->mv_navigated = abap_false.

  ENDMETHOD.

  METHOD range_popup_keeps_exclude.

    mo_report->s_code = VALUE #( ( sign = `I` option = `EQ` low = `A` )
                                 ( sign = `E` option = `EQ` low = `B` ) ).
    init( ).
    event( name = /z2ui5/cl_cgui_selscreen=>cs_event-select_option
           args = VALUE #( ( `S_CODE` ) ) ).

    DATA(lo_popup) = CAST /z2ui5/cl_utk_pop_range( mo_client->mo_called ).
    cl_abap_unit_assert=>assert_equals( act = lines( lo_popup->mt_row )
                                        exp = 2 ).
    lo_popup->mt_row[ 2 ]-low = `c`.
    range_popup_leave( /z2ui5/cl_utk_pop_range=>cs_event-ok ).

    " the excluding line stays one - and is in upper case like the field
    cl_abap_unit_assert=>assert_equals( act = mo_report->s_code[ 2 ]-sign
                                        exp = `E` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->s_code[ 2 ]-low
                                        exp = `C` ).

  ENDMETHOD.

  METHOD range_f4_returns_to_popup.

    mo_report->s_code = VALUE #( ( sign = `E` option = `EQ` low = `B` ) ).
    init( ).
    event( name = /z2ui5/cl_cgui_selscreen=>cs_event-select_option
           args = VALUE #( ( `S_CODE` ) ) ).
    DATA(lo_first) = CAST /z2ui5/cl_utk_pop_range( mo_client->mo_called ).

    " F4 on line 1: the code has no value help - the report says so and
    " opens the popup again with the lines as they were
    range_popup_leave( event = /z2ui5/cl_utk_pop_range=>cs_event-f4
                       args  = VALUE #( ( lo_first->mt_row[ 1 ]-key ) ( `LOW` ) ) ).

    cl_abap_unit_assert=>assert_bound( mo_client->mo_called ).
    DATA(lo_again) = CAST /z2ui5/cl_utk_pop_range( mo_client->mo_called ).
    cl_abap_unit_assert=>assert_false( xsdbool( lo_again = lo_first ) ).
    cl_abap_unit_assert=>assert_equals( act = lo_again->mt_row[ 1 ]-sign
                                        exp = `E` ).
    cl_abap_unit_assert=>assert_false( mo_cut->mv_cgui_range_f4 ).
    " the select-option itself is untouched until OK
    cl_abap_unit_assert=>assert_equals( act = lines( mo_report->s_code )
                                        exp = 1 ).

  ENDMETHOD.

  METHOD f4_keeps_other_lines.

    DATA lt_pick TYPE ty_t_pick.

    init( ).
    mo_report->s_code = VALUE #( ( sign = `I` option = `BT` low = `A` high = `C` )
                                 ( sign = `I` option = `EQ` low = `Q` )
                                 ( sign = `E` option = `EQ` low = `B` ) ).
    lt_pick = VALUE #( ( value = `X` ) ( value = `Y` ) ).
    DATA(lo_select) = /z2ui5/cl_cgui_popup=>select( tab         = lt_pick
                                                     multiselect = abap_true ).
    lo_select->select_row( 1 ).
    lo_select->select_row( 2 ).
    mo_client->mv_event = /z2ui5/cl_utk_pop_select=>cs_event-confirm.
    lo_select->/z2ui5/if_app~main( mo_client ).
    CLEAR mo_client->mv_event.
    mo_client->mo_prev = lo_select.

    mo_cut->cgui_on_f4_result( field = `S_CODE`
                          col   = `VALUE` ).

    " Q gave way to X and Y - the interval and the exclusion stay
    cl_abap_unit_assert=>assert_equals( act = lines( mo_report->s_code )
                                        exp = 4 ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( mo_report->s_code[ option = `BT` low = `A` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( mo_report->s_code[ sign = `E` low = `B` ] ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( mo_report->s_code[ low = `Q` ] ) ) ).

  ENDMETHOD.

  METHOD popup_values_of_an_sval.

    TYPES:
      BEGIN OF ty_s_sval,
        tabname   TYPE c LENGTH 30,
        fieldname TYPE c LENGTH 30,
        value     TYPE c LENGTH 132,
        fieldtext TYPE c LENGTH 60,
        field_obl TYPE c LENGTH 1,
      END OF ty_s_sval.
    DATA lt_sval TYPE STANDARD TABLE OF ty_s_sval WITH DEFAULT KEY.

    init( ).
    lt_sval = VALUE #( ( tabname = 'SFLIGHT' fieldname = 'carrid' fieldtext = 'Airline' value = 'LH' field_obl = 'X' )
                       ( tabname = 'SFLIGHT' fieldname = 'CONNID' ) ).
    mo_cut->popup_get_values_sval( sval  = lt_sval
                                   ucomm = `VALUES`
                                   title = `Flight` ).
    DATA(lo_popup) = CAST /z2ui5/cl_utk_pop_values( mo_client->mo_called ).
    cl_abap_unit_assert=>assert_equals( act = lo_popup->mt_field[ 1 ]-name
                                        exp = `CARRID` ).
    cl_abap_unit_assert=>assert_equals( act = lo_popup->mt_field[ 1 ]-text
                                        exp = `Airline` ).
    cl_abap_unit_assert=>assert_equals( act = lo_popup->mt_field[ 1 ]-value
                                        exp = `LH` ).
    cl_abap_unit_assert=>assert_true( lo_popup->mt_field[ 1 ]-required ).
    cl_abap_unit_assert=>assert_equals( act = lo_popup->mt_field[ 2 ]-text
                                        exp = `CONNID` ).

    " what the user entered, back into the table - and into an empty one
    mo_cut->mt_cgui_popup_values = VALUE #( ( name = `CARRID` text = `Airline` value = `AA` )
                                            ( name = `CONNID` text = `CONNID` value = `0017` ) ).
    mo_cut->popup_values_sval( CHANGING sval = lt_sval ).
    cl_abap_unit_assert=>assert_equals( act = lt_sval[ 2 ]-value
                                        exp = `0017` ).
    cl_abap_unit_assert=>assert_equals( act = lt_sval[ 1 ]-tabname
                                        exp = `SFLIGHT` ).
    CLEAR lt_sval.
    mo_cut->popup_values_sval( CHANGING sval = lt_sval ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_sval )
                                        exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_sval[ 1 ]-fieldname
                                        exp = `CARRID` ).

  ENDMETHOD.

  METHOD popups_of_the_project.

    " the popups of the runtime are ui-kit's
    init( ).
    mo_cut->popup_to_confirm( question = `Sure?`
                              ucomm    = `DO_IT` ).
    TRY.
        cl_abap_unit_assert=>assert_bound( CAST /z2ui5/cl_utk_pop_confirm( mo_client->mo_called ) ).
      CATCH cx_sy_move_cast_error.
        cl_abap_unit_assert=>fail( `not a popup of ui-kit` ).
    ENDTRY.

    " OK leaves with the user command
    mo_client->mv_event = `BUTTON_CONFIRM`.
    mo_client->mo_called->main( mo_client ).
    cl_abap_unit_assert=>assert_true( mo_client->mv_left ).
    CLEAR mo_client->mv_event.

    " a required multi listbox: what is picked counts, not the value
    DATA(lo_values) = /z2ui5/cl_cgui_popup=>get_values(
        fields  = VALUE #( ( name = `CARRIERS` text = `Carriers` kind = /z2ui5/cl_cgui_popup=>cs_kind-multi required = abap_true ) )
        listbox = VALUE #( ( name = `CARRIERS` key = `LH` text = `Lufthansa` ) )
        event   = `PICKED` ).
    " the popup binds its own attributes
    mo_client->mo_app = lo_values.
    mo_client->mv_left = abap_false.
    mo_client->mv_event = `BUTTON_CONFIRM`.
    lo_values->/z2ui5/if_app~main( mo_client ).
    cl_abap_unit_assert=>assert_false( mo_client->mv_left ).
    lo_values->mt_field[ 1 ]-keys = VALUE #( ( `LH` ) ).
    lo_values->/z2ui5/if_app~main( mo_client ).
    cl_abap_unit_assert=>assert_true( mo_client->mv_left ).
    CLEAR mo_client->mv_event.
    mo_client->mo_app = mo_report.

    mo_report->s_code = VALUE #( ( sign = `I` option = `EQ` low = `A` ) ).
    mo_cut->mv_cgui_value_field = `S_CODE`.
    mo_cut->value_help_popup( tab = VALUE ty_t_pick( ( value = `A` ) ( value = `B` ) )
                              col = `VALUE` ).
    TRY.
        cl_abap_unit_assert=>assert_bound( CAST /z2ui5/cl_utk_pop_select( mo_client->mo_called ) ).
      CATCH cx_sy_move_cast_error.
        cl_abap_unit_assert=>fail( `not a z2ui5_cl_utk_pop_select` ).
    ENDTRY.

  ENDMETHOD.

  METHOD messages_after_popup.

    DATA(lv_open) = |*{ /z2ui5/cl_cgui_report=>cs_ucomm-messages_open }*|.

    init( ).
    " a warning of the roundtrip that opened a popup - the popup covers the
    " screen, the popover waits for it
    mo_cut->message( text = `Careful`
                     type = `W` ).
    mo_cut->mv_cgui_nav = abap_true.
    mo_cut->cgui_messages_display( ).
    LOOP AT mo_client->mt_action INTO DATA(lv_action).
      cl_abap_unit_assert=>assert_false( xsdbool( lv_action CP lv_open ) ).
    ENDLOOP.

    " back on the screen: the warning is still in the log, the popover opens
    CLEAR mo_client->mt_action.
    mo_client->mv_navigated = abap_true.
    mo_cut->/z2ui5/if_app~main( mo_client ).
    mo_client->mv_navigated = abap_false.
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( mo_cut->mt_cgui_log[ text = `Careful` ] ) ) ).
    DATA(lv_armed) = abap_false.
    LOOP AT mo_client->mt_action INTO lv_action.
      IF lv_action CP lv_open.
        lv_armed = abap_true.
      ENDIF.
    ENDLOOP.
    cl_abap_unit_assert=>assert_true( lv_armed ).

    " an I message and a box of _msg_box( ) - one box with both
    CLEAR: mo_cut->mt_cgui_msg, mo_cut->mt_cgui_box, mo_client->mv_box.
    mo_cut->mv_cgui_nav = abap_false.
    mo_cut->message( text = `Note`
                     type = `I` ).
    mo_cut->_msg_box( )->w( `Boxed` ).
    mo_cut->cgui_messages_display( ).
    cl_abap_unit_assert=>assert_char_cp( exp = `Note*Boxed`
                                         act = mo_client->mv_box ).
    cl_abap_unit_assert=>assert_equals( exp = `warning`
                                        act = mo_client->mv_box_type ).

  ENDMETHOD.

  METHOD short_api.

    init( ).
    " _msg( ): message( ), the methods chain - a warning and a toast
    mo_cut->_msg( )->w( `Careful` )->s( `Done` ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( mo_cut->mt_cgui_msg ) ).
    cl_abap_unit_assert=>assert_equals( exp = `W`
                                        act = mo_cut->mt_cgui_msg[ 1 ]-type ).
    cl_abap_unit_assert=>assert_false( mo_cut->mv_cgui_stop ).
    " _msg_box( ): a box of its own - an error does not stop the run
    mo_cut->_msg_box( )->i( `Saved` )->e( `But the mail failed` ).
    cl_abap_unit_assert=>assert_false( mo_cut->mv_cgui_stop ).
    mo_cut->cgui_messages_display( ).
    cl_abap_unit_assert=>assert_equals( exp = `error`
                                        act = mo_client->mv_box_type ).
    cl_abap_unit_assert=>assert_char_cp( exp = `Saved*But the mail failed`
                                         act = mo_client->mv_box ).
    " _msg( )->e( ): as MESSAGE TYPE 'E' - the run stops
    mo_cut->_msg( )->e( `Wrong` ).
    cl_abap_unit_assert=>assert_true( mo_cut->mv_cgui_stop ).

    " _popup( ): the popups of the report
    mo_cut->_popup( )->decide( question = `Which one?`
                               options  = VALUE #( ( `First` ) ( `Second` ) )
                               ucomm    = `PICK` ).
    TRY.
        cl_abap_unit_assert=>assert_bound( CAST /z2ui5/cl_utk_pop_decide( mo_client->mo_called ) ).
      CATCH cx_sy_move_cast_error.
        cl_abap_unit_assert=>fail( `not a popup of ui-kit` ).
    ENDTRY.
    CLEAR mo_client->mo_called.
    mo_cut->_popup( )->confirm( question = `Sure?`
                                ucomm    = `DO_IT` ).
    cl_abap_unit_assert=>assert_bound( mo_client->mo_called ).

  ENDMETHOD.

  METHOD alv_layout_default.

    init( ).
    mo_report->p_carrid = `LH`.
    mo_report->mv_alv = abap_true.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `sortProperty="SEATS"` ) ).

    " the layout button opens the dialog - SEATS hidden, saved as default
    event( /z2ui5/cl_cgui_alv=>cs_event-layout ).
    DATA(lo_layout) = CAST /z2ui5/cl_cgui_layout( mo_client->mo_called ).
    lo_layout->mt_row[ name = `SEATS` ]-visible = abap_false.
    lo_layout->mv_name = `MINE`.
    lo_layout->mv_default = abap_true.
    mo_client->mv_event = /z2ui5/cl_cgui_layout=>cs_event-ok.
    lo_layout->/z2ui5/if_app~main( mo_client ).
    CLEAR mo_client->mv_event.
    mo_client->mo_prev = lo_layout.
    mo_client->mv_navigated = abap_true.
    mo_cut->/z2ui5/if_app~main( mo_client ).
    mo_client->mv_navigated = abap_false.

    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_layout
                                        exp = `MINE` ).
    cl_abap_unit_assert=>assert_false( xsdbool( mo_client->mv_view CS `sortProperty="SEATS"` ) ).
    " kept in the layout store, under the attribute the ALV shows
    DATA(lo_store) = CAST ltcl_layout_store( mo_cut->mo_cgui_lay_store ).
    cl_abap_unit_assert=>assert_true( lo_store->mt_layout[ name = `MINE` ]-is_default ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->cgui_layout_handle( )
                                        exp = `MT_ROW` ).
    DATA(lt_catalog) = /z2ui5/cl_cgui_memory=>variant_catalog( mo_cut->cgui_memory_ctx( ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_catalog[ name = `#L#MINE` ] ) ) ).

    " the next run starts with the default layout - the switch of the test
    " is no field of the screen, the restart after the list resets it
    event( /z2ui5/cl_cgui_report=>cs_ucomm-back ).
    mo_report->mv_alv = abap_true.
    CLEAR mo_cut->mv_cgui_layout.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_layout
                                        exp = `MINE` ).
    cl_abap_unit_assert=>assert_false( xsdbool( mo_client->mv_view CS `sortProperty="SEATS"` ) ).

  ENDMETHOD.

  METHOD alv_layout_without_store.

    " no layout store - the layouts are kept with the selection variants
    mo_cut->set_layout_store( ).
    init( ).
    mo_report->p_carrid = `LH`.
    mo_report->mv_alv = abap_true.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).

    event( /z2ui5/cl_cgui_alv=>cs_event-layout ).
    DATA(lo_layout) = CAST /z2ui5/cl_cgui_layout( mo_client->mo_called ).

    lo_layout->mt_row[ name = `SEATS` ]-visible = abap_false.
    lo_layout->mv_name = `MINE`.
    lo_layout->mv_default = abap_true.
    mo_client->mv_event = /z2ui5/cl_cgui_layout=>cs_event-ok.
    lo_layout->/z2ui5/if_app~main( mo_client ).
    CLEAR mo_client->mv_event.
    mo_client->mo_prev = lo_layout.
    mo_client->mv_navigated = abap_true.
    mo_cut->/z2ui5/if_app~main( mo_client ).
    mo_client->mv_navigated = abap_false.

    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_layout
                                        exp = `MINE` ).
    " kept as a variant - but none the variant popup offers
    DATA(lt_catalog) = /z2ui5/cl_cgui_memory=>variant_catalog( mo_cut->cgui_memory_ctx( ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_catalog[ name = `#L#MINE` ] ) ) ).

  ENDMETHOD.

  METHOD value_check_and_block.


    init( ).
    mo_report->p_carrid = `LH`.
    mo_report->p_check = `Q`.
    mo_report->p_text = `BAD`.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).

    " VALUE CHECK stops the run at the field - before ON BLOCK, and before
    " the ON field of the report, as the checks of the screen do
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `SELECTION` ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( mo_cut->mt_cgui_log[ type = `E` field = `P_CHECK` ] ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( mo_cut->mt_cgui_log[ text = `Not this text` ] ) ) ).
    cl_abap_unit_assert=>assert_initial( mo_report->mv_block ).

    mo_report->p_text = ``.
    mo_report->p_check = `X`.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_block
                                        exp = `B1` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `OUTPUT` ).

  ENDMETHOD.

  METHOD footer_print_function_key.

    init( ).
    " the function key of the selection screen
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `EVENT:FC01` ) ).
    event( `FC01` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_ucomm
                                        exp = `FC01` ).

    mo_report->p_carrid = `LH`.
    " a status set before the run is the selection screen's - the list
    " has the one START-OF-SELECTION sets
    mo_cut->set_pf_status( VALUE #( ( name = `EARLY` text = `Early` ) ) ).
    mo_report->mv_status = abap_true.
    CLEAR mo_client->mt_action.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).

    " EXCLUDING leaves out the button and the key of DELE
    cl_abap_unit_assert=>assert_false( xsdbool( mo_client->mv_view CS `EVENT:DELE` ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( mo_client->mv_view CS `EVENT:EARLY` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( mo_client->mt_action[ table_line = `KEYBOARD_SHORTCUT:F5|SAVE|MAIN` ] ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( mo_client->mt_action[ table_line = `KEYBOARD_SHORTCUT:Shift+F2|DELE|MAIN` ] ) ) ).

    " END-OF-PAGE with the page number, the PF-STATUS and print
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `FOOT 1` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `EVENT:SAVE` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `EVENT:CGUI_PRINT` ) ).
    DATA(lt_print) = mo_cut->cgui_print_lines( ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_print[ table_line = `row1` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_print[ table_line = `FOOT 1` ] ) ) ).

  ENDMETHOD.

  METHOD alv_paging_maps_rows.

    init( ).
    mo_report->p_carrid = `LH`.
    mo_report->mv_alv = abap_true.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_report->mt_row )
                                        exp = 3 ).

    " one row a page: the grid binds a copy with the page shown, the title
    " counts all rows and the toolbar says which page
    mo_cut->mo_cgui_alv->set_paging( 1 ).
    event( name = /z2ui5/cl_cgui_alv=>cs_event-search
           args = VALUE #( ( `` ) ) ).
    cl_abap_unit_assert=>assert_bound( mo_cut->mr_cgui_alv_page ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_cgui_alv_index
                                        exp = VALUE /z2ui5/cl_cgui_alv=>ty_t_index( ( 1 ) ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_alv_total
                                        exp = 3 ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `(3)` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `1 / 3` ) ).

    " the next page: the next row of the order, the screen drawn again
    event( name = /z2ui5/cl_cgui_alv=>cs_event-page
           args = VALUE #( ( /z2ui5/cl_cgui_alv=>cs_page-next ) ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_cgui_alv_index
                                        exp = VALUE /z2ui5/cl_cgui_alv=>ty_t_index( ( 2 ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `2 / 3` ) ).

    " the last page: a line selection on the row shown is the last row of
    " the table
    event( name = /z2ui5/cl_cgui_alv=>cs_event-page
           args = VALUE #( ( /z2ui5/cl_cgui_alv=>cs_page-last ) ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_cgui_alv_index
                                        exp = VALUE /z2ui5/cl_cgui_alv=>ty_t_index( ( 3 ) ) ).
    event( name = /z2ui5/cl_cgui_alv=>cs_event-line_selection
           args = VALUE #( ( `/XX/MR_CGUI_ALV_PAGE/0` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_lsel_row
                                        exp = 3 ).

  ENDMETHOD.

  METHOD alv_paging_filtered_maps_rows.

    init( ).
    mo_report->p_carrid = `LH`.
    mo_report->mv_alv = abap_true.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).

    " searched and large: the copy holds the first page of the rows the
    " search lets through - a row of the copy leads to the table's
    mo_cut->mo_cgui_alv->set_paging( 1 ).
    event( name = /z2ui5/cl_cgui_alv=>cs_event-search
           args = VALUE #( ( `A` ) ) ).
    cl_abap_unit_assert=>assert_bound( mo_cut->mr_cgui_alv_page ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_cgui_alv_index
                                        exp = VALUE /z2ui5/cl_cgui_alv=>ty_t_index( ( 2 ) ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_alv_total
                                        exp = 2 ).

    " the second page of them
    event( name = /z2ui5/cl_cgui_alv=>cs_event-page
           args = VALUE #( ( /z2ui5/cl_cgui_alv=>cs_page-next ) ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_cgui_alv_index
                                        exp = VALUE /z2ui5/cl_cgui_alv=>ty_t_index( ( 3 ) ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_alv_total
                                        exp = 2 ).

    event( name = /z2ui5/cl_cgui_alv=>cs_event-line_selection
           args = VALUE #( ( `/XX/MR_CGUI_ALV_PAGE/0` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_lsel_row
                                        exp = 3 ).

  ENDMETHOD.

  METHOD alv_filter_by_popup.

    init( ).
    mo_report->p_carrid = `LH`.
    mo_report->mv_alv = abap_true.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).

    " the filter button lists the columns - pick the airline
    event( /z2ui5/cl_cgui_alv=>cs_event-filter ).
    DATA(lo_select) = CAST /z2ui5/cl_utk_pop_select( mo_client->mo_called ).
    mo_client->mv_event = /z2ui5/cl_utk_pop_select=>cs_event-confirm.
    mo_client->mt_arg = VALUE #( ( `/XX/MR_VIEW/0` ) ).
    lo_select->/z2ui5/if_app~main( mo_client ).
    CLEAR: mo_client->mo_called, mo_client->mv_event, mo_client->mt_arg.
    mo_client->mo_prev = lo_select.
    mo_client->mv_navigated = abap_true.
    mo_cut->/z2ui5/if_app~main( mo_client ).
    mo_client->mv_navigated = abap_false.

    " its multiple selection - UA only
    DATA(lo_range) = CAST /z2ui5/cl_utk_pop_range( mo_client->mo_called ).
    lo_range->mt_row = VALUE #( ( key = `1` sign = `I` option = `EQ` low = `UA` ) ).
    range_popup_leave( /z2ui5/cl_utk_pop_range=>cs_event-ok ).

    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->mo_cgui_alv->get_filter( ) )
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `(1 of 3)` ) ).

    " the one row shown is the third of the table
    event( name = /z2ui5/cl_cgui_alv=>cs_event-line_selection
           args = VALUE #( ( `/XX/MR_CGUI_ALV_PAGE/0` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_lsel_row
                                        exp = 3 ).
    event( /z2ui5/cl_cgui_report=>cs_ucomm-back ).

    " select all takes the rows that pass only
    event( /z2ui5/cl_cgui_alv=>cs_event-select_all ).
    DATA(lt_selected) = mo_cut->get_selected_rows( ).
    cl_abap_unit_assert=>assert_equals( act = lt_selected
                                        exp = VALUE /z2ui5/cl_cgui_alv=>ty_t_row( ( 3 ) ) ).

    event( /z2ui5/cl_cgui_alv=>cs_event-filter_clear ).
    cl_abap_unit_assert=>assert_initial( mo_cut->mo_cgui_alv->get_filter( ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `(3)` ) ).

  ENDMETHOD.

  METHOD window_shows_dialog.

    init( ).
    mo_report->p_carrid = `LH`.
    mo_report->mv_window = abap_true.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).

    " the secondary list in a dialog box, the basic list below as text
    event( name = /z2ui5/cl_cgui_list=>cs_event-line_selection
           args = VALUE #( ( `2` ) ( `H1` ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_popup CS `Detail H1` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_popup CS `30rem` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `row1` ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( mo_client->mv_view CS `Detail H1` ) ).

    " back closes the box
    event( /z2ui5/cl_cgui_report=>cs_ucomm-back ).
    cl_abap_unit_assert=>assert_initial( mo_client->mv_popup ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->lsind( )
                                        exp = 0 ).

  ENDMETHOD.

  METHOD exit_command.

    init( ).
    mo_report->mv_exit_err = abap_true.
    mo_cut->mv_cgui_called = abap_true.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-back ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mv_exit
                                        exp = /z2ui5/cl_cgui_report=>cs_ucomm-back ).
    " the error keeps the screen - nothing left
    cl_abap_unit_assert=>assert_false( mo_client->mv_left ).

    mo_report->mv_exit_err = abap_false.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-back ).
    cl_abap_unit_assert=>assert_true( mo_client->mv_left ).

  ENDMETHOD.

  METHOD write_takes_format.

    init( ).
    mo_cut->format( color = /z2ui5/cl_cgui_list=>cs_color-positive ).
    mo_cut->write( `a` ).
    mo_cut->write( val   = `b`
                   color = /z2ui5/cl_cgui_list=>cs_color-negative ).
    mo_cut->write( val       = CONV d( '20261002' )
                   date_format = /z2ui5/cl_cgui_list=>cs_date_format-ddmmyy ).
    DATA(lt_item) = mo_cut->mo_cgui_list->get_items( ).
    " the header line of TOP-OF-PAGE first
    DELETE lt_item WHERE header = abap_true.
    cl_abap_unit_assert=>assert_equals( act = lt_item[ 1 ]-color
                                        exp = /z2ui5/cl_cgui_list=>cs_color-positive ).
    cl_abap_unit_assert=>assert_equals( act = lt_item[ 2 ]-color
                                        exp = /z2ui5/cl_cgui_list=>cs_color-negative ).
    " as the classic WRITE ... DDMMYY: day, month, year without separators
    cl_abap_unit_assert=>assert_equals( act = lt_item[ 3 ]-text
                                        exp = `021026` ).

  ENDMETHOD.

  METHOD cursor_and_lisel.

    init( ).
    mo_report->p_carrid = `LH`.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    DATA(lt_item) = mo_cut->mo_cgui_list->get_items( ).
    DATA(ls_row) = lt_item[ text = `row1` ].

    event( name = /z2ui5/cl_cgui_list=>cs_event-line_selection
           args = VALUE #( ( |{ ls_row-line }| ) ( `H1` ) ( |{ ls_row-id }| ) ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_cursor( )-value
                                        exp = `row1` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_cursor( )-line
                                        exp = ls_row-line ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->lisel( )
                                        exp = `row1` ).

  ENDMETHOD.

  METHOD selscreen_status_and_cursor.

    init( ).
    mo_cut->set_selscreen_status( VALUE #( ( /z2ui5/cl_cgui_report=>cs_ucomm-variant_save )
                                           ( /z2ui5/cl_cgui_report=>cs_ucomm-execute ) ) ).
    mo_cut->set_cursor_field( `p_text` ).
    event( `NOOP` ).
    cl_abap_unit_assert=>assert_false( xsdbool( mo_client->mv_view CS `Save as Variant` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `Get Variant` ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( mo_client->mv_view CS /z2ui5/cl_cgui_report=>cs_ucomm-execute ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( concat_lines_of( mo_client->mt_action ) CS `cgui_f_p_text` ) ).

    " F8 is switched off as well
    mo_report->p_carrid = `LH`.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `SELECTION` ).

  ENDMETHOD.

  METHOD alv_search_and_details.

    FIELD-SYMBOLS <box> TYPE STANDARD TABLE.

    init( ).
    mo_report->p_carrid = `LH`.
    mo_report->mv_alv = abap_true.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).

    " the search field: UA in one of the columns
    event( name = /z2ui5/cl_cgui_alv=>cs_event-search
           args = VALUE #( ( `ua` ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `(1 of 3)` ) ).

    " details without a row selected: a warning; with one: the dialog box
    event( /z2ui5/cl_cgui_alv=>cs_event-details ).
    cl_abap_unit_assert=>assert_initial( mo_client->mv_popup ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( mo_cut->mt_cgui_log[ type = `W` ] ) ) ).
    event( /z2ui5/cl_cgui_alv=>cs_event-filter_clear ).
    ASSIGN mo_cut->mr_cgui_alv_box->* TO <box>.
    mo_cut->mo_cgui_alv->set_selected_rows( EXPORTING rows = VALUE #( ( 3 ) )
                                            CHANGING  tab  = <box> ).
    event( /z2ui5/cl_cgui_alv=>cs_event-details ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_popup CS `UA` ) ).
    event( /z2ui5/cl_cgui_alv=>cs_event-details_close ).
    cl_abap_unit_assert=>assert_initial( mo_client->mv_popup ).

  ENDMETHOD.

  METHOD select_popup_pick.

    DATA(lo_select) = CAST /z2ui5/cl_utk_pop_select( mo_client->mo_called ).
    mo_client->mv_event = /z2ui5/cl_utk_pop_select=>cs_event-confirm.
    mo_client->mt_arg = VALUE #( ( |/XX/MR_VIEW/{ index - 1 }| ) ).
    lo_select->/z2ui5/if_app~main( mo_client ).
    CLEAR: mo_client->mo_called, mo_client->mv_event, mo_client->mt_arg.
    mo_client->mo_prev = lo_select.
    mo_client->mv_navigated = abap_true.
    mo_cut->/z2ui5/if_app~main( mo_client ).
    mo_client->mv_navigated = abap_false.

  ENDMETHOD.

  METHOD f4_on_high.

    mo_report->s_code = VALUE #( ( sign = `I` option = `EQ` low = `AA` ) ).
    init( ).
    event( name = /z2ui5/cl_cgui_selscreen=>cs_event-value_request
           args = VALUE #( ( `S_CODE` ) ( `HIGH` ) ) ).
    cl_abap_unit_assert=>assert_bound( mo_client->mo_called ).
    select_popup_pick( 1 ).

    " the first line is an interval up to the value picked
    cl_abap_unit_assert=>assert_equals( act = lines( mo_report->s_code )
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->s_code[ 1 ]-option
                                        exp = `BT` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->s_code[ 1 ]-low
                                        exp = `AA` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->s_code[ 1 ]-high
                                        exp = `ZZ` ).

  ENDMETHOD.

  METHOD f4_in_alv_cell.

    init( ).
    mo_report->p_carrid = `LH`.
    mo_report->mv_alv = abap_true.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    mo_cut->mo_cgui_alv->set_edit( )->set_column_f4( `CARRID` ).

    " F4 in the airline of the second row - the second value picked
    event( name = /z2ui5/cl_cgui_alv=>cs_event-f4
           args = VALUE #( ( `/XX/MR_CGUI_ALV_BOX/1` ) ( `CARRID` ) ) ).
    cl_abap_unit_assert=>assert_bound( mo_client->mo_called ).
    select_popup_pick( 2 ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mt_row[ 2 ]-carrid
                                        exp = `SQ` ).
    cl_abap_unit_assert=>assert_equals( act = mo_report->mt_row[ 1 ]-carrid
                                        exp = `LH` ).

  ENDMETHOD.

  METHOD tree_expand_and_node.

    init( ).
    mo_report->p_carrid = `LH`.
    mo_report->mv_tree = abap_true.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mv_cgui_screen
                                        exp = `OUTPUT` ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->mt_cgui_tree_view )
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `EVENT:CGUI_TREE_TOGGLE` ) ).

    " expand the airline - its connection is shown
    event( name = /z2ui5/cl_cgui_tree=>cs_event-toggle
           args = VALUE #( ( `1` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->mt_cgui_tree_view )
                                        exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_cgui_tree_view[ 2 ]-text
                                        exp = `0400` ).

    " a tick in the browser reaches the node with the next event
    mo_cut->mo_cgui_tree->set_checkboxes( ).
    mo_cut->mt_cgui_tree_view[ 2 ]-checked = abap_true.
    event( /z2ui5/cl_cgui_tree=>cs_event-expand_all ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mo_cgui_tree->get_checked( )
                                        exp = VALUE /z2ui5/cl_cgui_tree=>ty_t_key( ( 2 ) ) ).

    " a click on the connection - a secondary list, Back returns to the tree
    event( name = /z2ui5/cl_cgui_tree=>cs_event-node
           args = VALUE #( ( `2` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->lsind( )
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_true( xsdbool( mo_client->mv_view CS `Node LH-0400 2` ) ).
    event( /z2ui5/cl_cgui_report=>cs_ucomm-back ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->lsind( )
                                        exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->mt_cgui_tree_view )
                                        exp = 2 ).

  ENDMETHOD.

  METHOD serialize.

    " the roundtrip of abap2UI5 between two requests: the app in its
    " container to the draft and back - what is not serializable is dropped
    " there without a word
    DATA(lo_app) = CAST ltcl_report( roundtrip( app  = mo_cut
                                                         step = step ) ).

    cl_abap_unit_assert=>assert_equals( act = lo_app->mv_cgui_screen
                                        exp = mo_cut->mv_cgui_screen
                                        msg = |{ step }: screen| ).
    cl_abap_unit_assert=>assert_equals( act = xsdbool( lo_app->mo_cgui_list IS BOUND )
                                        exp = xsdbool( mo_cut->mo_cgui_list IS BOUND )
                                        msg = |{ step }: the list after the roundtrip| ).
    cl_abap_unit_assert=>assert_equals( act = xsdbool( lo_app->mo_cgui_alv IS BOUND )
                                        exp = xsdbool( mo_cut->mo_cgui_alv IS BOUND )
                                        msg = |{ step }: the ALV after the roundtrip| ).
    cl_abap_unit_assert=>assert_equals( act = xsdbool( lo_app->mo_cgui_tree IS BOUND )
                                        exp = xsdbool( mo_cut->mo_cgui_tree IS BOUND )
                                        msg = |{ step }: the tree after the roundtrip| ).
    IF mo_cut->mo_cgui_tree IS BOUND AND lo_app->mo_cgui_tree IS BOUND.
      cl_abap_unit_assert=>assert_equals( act = lines( lo_app->mo_cgui_tree->get_nodes( ) )
                                          exp = lines( mo_cut->mo_cgui_tree->get_nodes( ) )
                                          msg = |{ step }: the nodes of the tree| ).
    ENDIF.

  ENDMETHOD.

  METHOD draft_serializable.

    " the list
    init( ).
    mo_report->p_carrid = `LH`.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    serialize( `list` ).
    event( /z2ui5/cl_cgui_report=>cs_ucomm-back ).

    " the ALV
    mo_report->mv_alv = abap_true.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    serialize( `ALV` ).
    event( /z2ui5/cl_cgui_report=>cs_ucomm-back ).

    " the tree, a node opened
    mo_report->mv_alv = abap_false.
    mo_report->mv_tree = abap_true.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    event( name = /z2ui5/cl_cgui_tree=>cs_event-toggle
           args = VALUE #( ( `1` ) ) ).
    serialize( `tree` ).

  ENDMETHOD.

  METHOD roundtrip.

    " the roundtrip of abap2UI5 between two requests: the app in its
    " container to the draft and back - what is not serializable is dropped
    " there without a word
    DATA lo_load TYPE REF TO object.

    DATA(lo_cont) = NEW /z2ui5/cl_ui5_app_cont( ).
    lo_cont->mo_app = app.
    lo_cont->ms_draft-id = `CGUI_UNIT_TEST`.
    TRY.
        DATA(lo_parsed) = /z2ui5/cl_ui5_app_cont=>all_xml_parse( lo_cont->all_xml_stringify( ) ).
        " as db_load( ): the data references back from their S-RTTI payloads.
        " abap2UI5 1.151.0 restores them in the model, its main in the model's
        " draft half <model>_DB - called by name, so the test compiles against
        " both; the name derived from the model's for the namespace rename
        DATA(lo_model) = NEW /z2ui5/cl_ui5_srv_model( attri = lo_parsed->mt_attri
                                                     app   = lo_parsed->mo_app ).
        TRY.
            DATA(lv_db) = cl_abap_typedescr=>describe_by_object_ref( lo_model )->get_relative_name( ) && `_DB`.
            CREATE OBJECT lo_load TYPE (lv_db)
              EXPORTING
                model = lo_model.
          CATCH cx_sy_create_object_error.
            lo_load = lo_model.
        ENDTRY.
        CALL METHOD lo_load->(`MAIN_ATTRI_DB_LOAD`).
      CATCH cx_root INTO DATA(lx_error).
        " with the causes: the first text only says that the draft failed,
        " the last exception names why (CX_REFERENCE_NOT_SERIALIZABLE)
        DATA(lv_why) = lx_error->get_text( ).
        DATA(lx_cause) = lx_error->previous.
        WHILE lx_cause IS BOUND.
          lv_why = |{ lv_why } - { cl_abap_typedescr=>describe_by_object_ref( lx_cause )->get_relative_name( ) }|.
          lx_cause = lx_cause->previous.
        ENDWHILE.
        cl_abap_unit_assert=>fail( |{ step }: the app cannot be saved - { lv_why }| ).
    ENDTRY.
    result = CAST #( lo_parsed->mo_app ).

  ENDMETHOD.

  METHOD draft_references.

    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.

    " the rows of the ALV - an anonymous copy, its type rebuilt
    init( ).
    " a store of the customer's - it travels in the draft with the report
    mo_cut->set_variant_store( NEW ltcl_variant_store( ) ).

    mo_report->p_carrid = `LH`.
    mo_report->mv_alv = abap_true.
    event( /z2ui5/cl_cgui_report=>cs_ucomm-execute ).
    " a public attribute: the ALV keeps its name
    DATA(lo_app) = CAST ltcl_report( roundtrip( app  = mo_cut
                                                         step = `ALV of an attribute` ) ).
    DATA(lr_rows) = lo_app->cgui_alv_source( ).
    cl_abap_unit_assert=>assert_bound( act = lr_rows
                                       msg = `the rows of the ALV after the roundtrip` ).
    ASSIGN lr_rows->* TO <tab>.
    cl_abap_unit_assert=>assert_equals( act = lines( <tab> )
                                        exp = lines( mo_report->mt_row )
                                        msg = `the rows of the ALV after the roundtrip` ).

    " any other table: the ALV keeps a copy
    mo_cut->alv( VALUE ltcl_report=>ty_t_row( ( carrid = `LH` seats = 1 )
                                              ( carrid = `AA` seats = 2 )
                                              ( carrid = `UA` seats = 3 ) ) ).
    lo_app = CAST ltcl_report( roundtrip( app  = mo_cut
                                                   step = `ALV of a copy` ) ).
    cl_abap_unit_assert=>assert_bound( act = lo_app->mr_cgui_alv
                                       msg = `the copy of the ALV after the roundtrip` ).
    ASSIGN lo_app->mr_cgui_alv->* TO <tab>.
    cl_abap_unit_assert=>assert_equals( act = lines( <tab> )
                                        exp = 3
                                        msg = `the copy of the ALV after the roundtrip` ).

    " the variant store on the server
    cl_abap_unit_assert=>assert_bound( act = lo_app->mo_cgui_store
                                       msg = `the variant store after the roundtrip` ).

    " the popups of the project with their tables of runtime types
    DATA(lo_select) = CAST /z2ui5/cl_utk_pop_select( roundtrip(
        app  = /z2ui5/cl_cgui_popup=>select( tab = VALUE ltcl_report=>ty_t_pick( ( value = `A` ) ( value = `B` ) ) )
        step = `select popup` ) ).
    DATA(ls_result) = lo_select->result( ).
    cl_abap_unit_assert=>assert_bound( act = ls_result-row
                                       msg = `select popup: the result row after the roundtrip` ).
    cl_abap_unit_assert=>assert_bound( act = ls_result-table
                                       msg = `select popup: the result table after the roundtrip` ).

    " the other dialogs - saved without an error, their state kept
    DATA(lo_range) = CAST /z2ui5/cl_utk_pop_range( roundtrip(
        app  = /z2ui5/cl_utk_pop_range=>factory( t_range = mo_report->s_code )
        step = `range popup` ) ).
    cl_abap_unit_assert=>assert_bound( lo_range ).
    roundtrip( app  = /z2ui5/cl_cgui_layout=>factory( layout = VALUE #( ) )
               step = `layout popup` ).
    roundtrip( app  = /z2ui5/cl_cgui_popup=>confirm( question = `Sure?` )
               step = `confirm popup` ).
    roundtrip( app  = /z2ui5/cl_cgui_popup=>get_values( fields = VALUE #( ( name = `A` text = `A` value = `1` ) ) )
               step = `values popup` ).

  ENDMETHOD.

ENDCLASS.
