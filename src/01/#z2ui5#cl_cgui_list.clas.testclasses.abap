CLASS ltcl_client DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES /z2ui5/if_client .

ENDCLASS.


CLASS ltcl_client IMPLEMENTATION.
  METHOD /z2ui5/if_client~timer_stop.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~timer_set.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~check_on_nav_back.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~get_nav_tag.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~check_nav_pending.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~get_app_prev.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~check_on_navigated.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~check_app_prev_stack.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~check_on_init.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~check_on_event.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~follow_up_action.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~window_bind_tab.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~_bind_path.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~message_toast_display.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~message_box_display.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~nav_app_call.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~nav_app_leave.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~_event_nav_app_leave.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~get_app.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~get_event_arg.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~get_event.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~get_start_param.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~get.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~popover_destroy.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~popover_display.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~popup_destroy.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~popup_display.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~nest2_view_destroy.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~nest2_view_display.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~nest_view_destroy.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~nest_view_display.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~hash_replace.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~hash_set.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~app_state_get_href.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~app_state_set_active.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~set_session_stateful.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~view_display.
    RETURN. " todo, implement method
  ENDMETHOD.
  METHOD /z2ui5/if_client~view_destroy.
    RETURN. " todo, implement method
  ENDMETHOD.

  METHOD /z2ui5/if_client~_event.

    result = |EVENT:{ val }|.

  ENDMETHOD.

  METHOD /z2ui5/if_client~_bind.

    result = |\{/INPUTS/{ tab_index - 1 }\}|.

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_test DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS write_lines FOR TESTING.
    METHODS hide_keeps_tabix FOR TESTING.
    METHODS clear FOR TESTING.
    METHODS header_repeats FOR TESTING.
    METHODS write_at_position FOR TESTING.
    METHODS hide_of_a_structure FOR TESTING.
    METHODS hide_fields_by_name FOR TESTING.
    METHODS write_formats FOR TESTING.
    METHODS input_read_modify FOR TESTING.
    METHODS fields_by_name FOR TESTING.
    METHODS line_count_and_footer FOR TESTING.
    METHODS format_and_columns FOR TESTING.
    METHODS write_options_r10 FOR TESTING.
    METHODS date_formats_of_the_user FOR TESTING.
    METHODS pages_and_lines FOR TESTING.
    METHODS cut_from_a_line FOR TESTING.
    METHODS skip_lines FOR TESTING.

ENDCLASS.


CLASS ltcl_test IMPLEMENTATION.

  METHOD write_lines.

    DATA lo_list TYPE REF TO /z2ui5/cl_cgui_list.
    DATA lt_item TYPE /z2ui5/cl_cgui_list=>ty_t_item.
    FIELD-SYMBOLS <temp1> LIKE LINE OF lt_item.
    DATA temp2 LIKE sy-tabix.
    FIELD-SYMBOLS <temp3> LIKE LINE OF lt_item.
    DATA temp4 LIKE sy-tabix.
    DATA ls_item TYPE /z2ui5/cl_cgui_list=>ty_s_item.
    lo_list = /z2ui5/cl_cgui_list=>factory( ).
    lo_list->write( `a`
        )->write( `b`
        )->new_line(
        )->write( val     = `c`
                  hotspot = abap_true
                  hide    = `K1` ).

    lt_item = lo_list->get_items( ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_item ) ).
    temp2 = sy-tabix.
    READ TABLE lt_item INDEX 2 ASSIGNING <temp1>.
    sy-tabix = temp2.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = <temp1>-line ).
    temp4 = sy-tabix.
    READ TABLE lt_item INDEX 3 ASSIGNING <temp3>.
    sy-tabix = temp4.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = <temp3>-line ).

    ls_item = lo_list->get_item_by_line( 2 ).
    cl_abap_unit_assert=>assert_equals( exp = `c`
                                        act = ls_item-text ).
    cl_abap_unit_assert=>assert_equals( exp = `K1`
                                        act = ls_item-hide ).

  ENDMETHOD.

  METHOD hide_keeps_tabix.

    DATA lt_text TYPE string_table.

    DATA lo_list TYPE REF TO /z2ui5/cl_cgui_list.
    DATA temp5 TYPE string_table.
    DATA lv_text LIKE LINE OF lt_text.
    lo_list = /z2ui5/cl_cgui_list=>factory( ).
    CLEAR temp5.
    INSERT `x` INTO TABLE temp5.
    INSERT `y` INTO TABLE temp5.
    INSERT `z` INTO TABLE temp5.
    lt_text = temp5.

    LOOP AT lt_text INTO lv_text.
      lo_list->write( val     = lv_text
                      hotspot = abap_true
                      hide    = sy-tabix
          )->new_line( ).
    ENDLOOP.

    cl_abap_unit_assert=>assert_equals( exp = `3`
                                        act = lo_list->get_item_by_line( 3 )-hide ).

  ENDMETHOD.

  METHOD clear.

    DATA lo_list TYPE REF TO /z2ui5/cl_cgui_list.
    lo_list = /z2ui5/cl_cgui_list=>factory( ).
    lo_list->write( `a` )->uline( ).
    lo_list->clear( ).

    cl_abap_unit_assert=>assert_initial( lo_list->get_items( ) ).

  ENDMETHOD.

  METHOD header_repeats.

    DATA lo_list TYPE REF TO /z2ui5/cl_cgui_list.
    DATA lv_view TYPE string.
    DATA temp1 TYPE REF TO ltcl_client.
    lo_list = /z2ui5/cl_cgui_list=>factory( ).
    lo_list->header_begin( ).
    lo_list->write( `HEAD` ).
    lo_list->header_end( ).
    cl_abap_unit_assert=>assert_false( lo_list->has_content( ) ).

    lo_list->write( `one` )->new_page( `Page 2` )->write( `two` ).
    cl_abap_unit_assert=>assert_true( lo_list->has_content( ) ).

    CREATE OBJECT temp1 TYPE ltcl_client.
    lv_view = lo_list->stringify( temp1 ).
    " the header above the list and again after the page break
    cl_abap_unit_assert=>assert_char_cp( act = lv_view
                                         exp = `*HEAD*one*Page 2*HEAD*two*` ).

  ENDMETHOD.

  METHOD hide_fields_by_name.

    " HIDE of named fields: any number per line, a value with any character
    DATA lo_list TYPE REF TO /z2ui5/cl_cgui_list.
    DATA lt_field TYPE /z2ui5/cl_cgui_list=>ty_t_hide_field.
    DATA temp7 TYPE /z2ui5/cl_cgui_list=>ty_t_hide_field.
    DATA temp8 LIKE LINE OF temp7.
    lo_list = /z2ui5/cl_cgui_list=>factory( ).
    lo_list->write( `A` )->hide_field( name = `gs_flight-carrid`
                                       val  = `L:H` ).
    lo_list->write( `B` )->hide_field( name = `GV_NO`
                                       val  = 42 ).
    lt_field = /z2ui5/cl_cgui_list=>hide_fields( lo_list->get_item_by_line( 1 )-hide ).
    CLEAR temp7.
    temp8-name = `GS_FLIGHT-CARRID`.
    temp8-value = `L:H`.
    INSERT temp8 INTO TABLE temp7.
    temp8-name = `GV_NO`.
    temp8-value = `42`.
    INSERT temp8 INTO TABLE temp7.
    cl_abap_unit_assert=>assert_equals(
        act = lt_field
        exp = temp7 ).
    cl_abap_unit_assert=>assert_true( lo_list->get_item_by_line( 1 )-hotspot ).

    " the value of hide( ) holds no named fields, nor does a broken one
    cl_abap_unit_assert=>assert_initial( /z2ui5/cl_cgui_list=>hide_fields( `K1` ) ).
    cl_abap_unit_assert=>assert_initial( /z2ui5/cl_cgui_list=>hide_fields( |{ /z2ui5/cl_cgui_list=>cv_hide_fields }X:9:ab| ) ).

  ENDMETHOD.

  METHOD hide_of_a_structure.

    TYPES:
      BEGIN OF ty_s_flight,
        carrid TYPE c LENGTH 3,
        seats  TYPE i,
        price  TYPE p LENGTH 8 DECIMALS 2,
        fldate TYPE d,
      END OF ty_s_flight.
    DATA ls_flight TYPE ty_s_flight.
    DATA ls_back   TYPE ty_s_flight.
    DATA lv_number TYPE i.
    DATA lv_text TYPE string.

    " a structure that is no character-like one: component by component
    CLEAR ls_flight.
    ls_flight-carrid = 'LH'.
    ls_flight-seats = 120.
    ls_flight-price = '420.50'.
    ls_flight-fldate = '20260105'.
    lv_text = /z2ui5/cl_cgui_list=>hide_text( ls_flight ).
    cl_abap_unit_assert=>assert_equals( act = lv_text
                                        exp = |LH\t120\t420.50\t20260105| ).
    /z2ui5/cl_cgui_list=>hide_restore( EXPORTING hide = lv_text
                                      CHANGING  val  = ls_back ).
    cl_abap_unit_assert=>assert_equals( act = ls_back
                                        exp = ls_flight ).

    " a single value as it is
    /z2ui5/cl_cgui_list=>hide_restore( EXPORTING hide = /z2ui5/cl_cgui_list=>hide_text( 42 )
                                      CHANGING  val  = lv_number ).
    cl_abap_unit_assert=>assert_equals( act = lv_number
                                        exp = 42 ).

  ENDMETHOD.

  METHOD write_at_position.

    DATA lo_list TYPE REF TO /z2ui5/cl_cgui_list.
    DATA lt_text TYPE string_table.
    FIELD-SYMBOLS <temp9> LIKE LINE OF lt_text.
    DATA temp10 LIKE sy-tabix.
    DATA lv_view TYPE string.
    DATA temp2 TYPE REF TO ltcl_client.
    lo_list = /z2ui5/cl_cgui_list=>factory( ).
    lo_list->write( val = `AB` pos = 1 len = 5
        )->write( val = `CD` pos = 10 ).

    lt_text = lo_list->to_text( ).
    temp10 = sy-tabix.
    READ TABLE lt_text INDEX 1 ASSIGNING <temp9>.
    sy-tabix = temp10.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp9>
                                        exp = `AB       CD` ).

    " the items of a line with a position stand in boxes of their width, so
    " the columns line up whatever the font; a line without one flows
    lo_list->new_line( )->write( `free` ).
    CREATE OBJECT temp2 TYPE ltcl_client.
    lv_view = lo_list->stringify( temp2 ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_view
                                         exp = `*width="3.0em"*AB*width="2.4em"*width="1.8em"*CD*` ).
    " the two boxes, the spacer and the width of AB itself - the free line
    " has none
    cl_abap_unit_assert=>assert_equals( act = count( val = lv_view
                                                     sub = `em"` )
                                        exp = 4 ).

  ENDMETHOD.

  METHOD write_formats.

    DATA lv_zero   TYPE n LENGTH 6 VALUE '000042'.
    DATA lv_amount TYPE p LENGTH 8 DECIMALS 2 VALUE '-12.50'.
    DATA lv_count  TYPE i.

    DATA lo_list TYPE REF TO /z2ui5/cl_cgui_list.
    DATA lt_item TYPE /z2ui5/cl_cgui_list=>ty_t_item.
    FIELD-SYMBOLS <temp11> LIKE LINE OF lt_item.
    DATA temp12 LIKE sy-tabix.
    FIELD-SYMBOLS <temp13> LIKE LINE OF lt_item.
    DATA temp14 LIKE sy-tabix.
    FIELD-SYMBOLS <temp15> LIKE LINE OF lt_item.
    DATA temp16 LIKE sy-tabix.
    DATA temp2 TYPE xsdboolean.
    DATA temp17 TYPE string_table.
    FIELD-SYMBOLS <temp3> LIKE LINE OF lt_item.
    DATA temp4 LIKE sy-tabix.
    DATA temp1 LIKE LINE OF temp17.
    DATA lv_view TYPE string.
    DATA temp5 TYPE REF TO ltcl_client.
    DATA temp3 TYPE xsdboolean.
    DATA temp6 TYPE xsdboolean.
    DATA temp7 TYPE xsdboolean.
    lo_list = /z2ui5/cl_cgui_list=>factory( ).
    lo_list->write( val     = lv_zero
                    no_zero = abap_true
        )->write( val     = lv_count
                  no_zero = abap_true
        )->write( val     = lv_amount
                  no_sign = abap_true
        )->write( val         = `bold`
                  intensified = abap_true
        )->write( val     = `inv`
                  inverse = abap_true
        )->write( val     = `R`
                  len     = 3
                  justify = /z2ui5/cl_cgui_list=>cs_justify-right ).

    lt_item = lo_list->get_items( ).
    temp12 = sy-tabix.
    READ TABLE lt_item INDEX 1 ASSIGNING <temp11>.
    sy-tabix = temp12.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp11>-text
                                        exp = `42` ).
    temp14 = sy-tabix.
    READ TABLE lt_item INDEX 2 ASSIGNING <temp13>.
    sy-tabix = temp14.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_initial( <temp13>-text ).
    temp16 = sy-tabix.
    READ TABLE lt_item INDEX 3 ASSIGNING <temp15>.
    sy-tabix = temp16.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    temp2 = boolc( <temp15>-text CS `-` ).
    cl_abap_unit_assert=>assert_false( temp2 ).
    CLEAR temp17.
    temp4 = sy-tabix.
    READ TABLE lt_item INDEX 3 ASSIGNING <temp3>.
    sy-tabix = temp4.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    temp1 = |42  { <temp3>-text } bold inv   R|.
    INSERT temp1 INTO TABLE temp17.
    cl_abap_unit_assert=>assert_equals( act = lo_list->to_text( )
                                        exp = temp17 ).

    CREATE OBJECT temp5 TYPE ltcl_client.
    lv_view = lo_list->stringify( temp5 ).
    temp3 = boolc( lv_view CS `design="Bold"` ).
    cl_abap_unit_assert=>assert_true( temp3 ).
    temp6 = boolc( lv_view CS `inverted="true"` ).
    cl_abap_unit_assert=>assert_true( temp6 ).
    temp7 = boolc( lv_view CS `textAlign="End"` ).
    cl_abap_unit_assert=>assert_true( temp7 ).

  ENDMETHOD.

  METHOD fields_by_name.

    DATA lv_check TYPE c LENGTH 1.
    DATA lv_carrid TYPE c LENGTH 3 VALUE `XX`.

    " READ LINE n FIELD VALUE: the fields written with their names
    DATA lo_list TYPE REF TO /z2ui5/cl_cgui_list.
    DATA lt_input TYPE /z2ui5/cl_cgui_list=>ty_t_input.
    FIELD-SYMBOLS <temp19> LIKE LINE OF lt_input.
    DATA temp20 LIKE sy-tabix.
    lo_list = /z2ui5/cl_cgui_list=>factory( ).
    lo_list->write_as_checkbox( val   = abap_false
                                input = abap_true
                                name  = `gv_check`
        )->write( val  = `LH`
                  name = `GS-CARRID` ).
    lt_input = lo_list->get_inputs( ).
    temp20 = sy-tabix.
    READ TABLE lt_input INDEX 1 ASSIGNING <temp19>.
    sy-tabix = temp20.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp19>-flag = abap_true.
    lo_list->set_inputs( lt_input ).

    lo_list->read_field( EXPORTING  line    = 1
                                    name    = `GV_CHECK`
                         CHANGING   value   = lv_check
                         EXCEPTIONS no_line = 4 ).
    cl_abap_unit_assert=>assert_subrc( exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = lv_check
                                        exp = `X` ).
    lo_list->read_field( EXPORTING  line    = 1
                                    name    = `gs-carrid`
                         CHANGING   value   = lv_carrid
                         EXCEPTIONS no_line = 4 ).
    cl_abap_unit_assert=>assert_equals( act = lv_carrid
                                        exp = `LH` ).

    " MODIFY LINE n FIELD VALUE ... FROM
    lo_list->modify_field( EXPORTING  line    = 1
                                      name    = `GS-CARRID`
                                      value   = `UA`
                           EXCEPTIONS no_line = 4 ).
    cl_abap_unit_assert=>assert_equals( act = lo_list->read_value( line = 1 index = 2 )
                                        exp = `UA` ).

    " no such line: sy-subrc 4, the field unchanged
    lo_list->read_field( EXPORTING  line    = 2
                                    name    = `GS-CARRID`
                         CHANGING   value   = lv_carrid
                         EXCEPTIONS no_line = 4 ).
    cl_abap_unit_assert=>assert_subrc( exp = 4 ).
    cl_abap_unit_assert=>assert_equals( act = lv_carrid
                                        exp = `LH` ).

  ENDMETHOD.

  METHOD input_read_modify.

    DATA lo_list TYPE REF TO /z2ui5/cl_cgui_list.
    DATA lt_input TYPE /z2ui5/cl_cgui_list=>ty_t_input.
    FIELD-SYMBOLS <temp21> LIKE LINE OF lt_input.
    DATA temp22 LIKE sy-tabix.
    FIELD-SYMBOLS <temp23> LIKE LINE OF lt_input.
    DATA temp24 LIKE sy-tabix.
    DATA lo_view TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA temp25 TYPE REF TO ltcl_client.
    DATA lv_view TYPE string.
    DATA temp8 TYPE xsdboolean.
    DATA temp9 TYPE xsdboolean.
    lo_list = /z2ui5/cl_cgui_list=>factory( ).
    lo_list->write( `Qty`
        )->write( val   = `5`
                  input = abap_true
        )->write_as_checkbox( val   = abap_false
                              input = abap_true
        )->new_line(
        )->write( `fix` ).

    lt_input = lo_list->get_inputs( ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_input )
                                        exp = 2 ).
    temp22 = sy-tabix.
    READ TABLE lt_input INDEX 1 ASSIGNING <temp21>.
    sy-tabix = temp22.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp21>-value = `7`.
    temp24 = sy-tabix.
    READ TABLE lt_input INDEX 2 ASSIGNING <temp23>.
    sy-tabix = temp24.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp23>-flag = abap_true.
    lo_list->set_inputs( lt_input ).

    cl_abap_unit_assert=>assert_equals( act = lo_list->read_value( line = 1 index = 2 )
                                        exp = `7` ).
    cl_abap_unit_assert=>assert_equals( act = lo_list->read_value( line = 1 index = 3 )
                                        exp = `X` ).

    lo_list->modify_line( line  = 2
                          value = `changed`
                          color = /z2ui5/cl_cgui_list=>cs_color-positive ).
    cl_abap_unit_assert=>assert_equals( act = lo_list->read_value( 2 )
                                        exp = `changed` ).

    lo_view = /z2ui5/cl_ui5_view_builder=>factory( )->ele( `VBox` ).
    CREATE OBJECT temp25 TYPE ltcl_client.
    lo_list->render( node   = lo_view
                     client = temp25
                     inputs = lt_input ).
    lv_view = lo_view->stringify( ).
    temp8 = boolc( lv_view CS `<Input value="{/INPUTS/0}"` ).
    cl_abap_unit_assert=>assert_true( temp8 ).
    temp9 = boolc( lv_view CS `<CheckBox selected="{/INPUTS/1}"` ).
    cl_abap_unit_assert=>assert_true( temp9 ).

  ENDMETHOD.

  METHOD line_count_and_footer.

    DATA lo_list TYPE REF TO /z2ui5/cl_cgui_list.
    DATA lt_text TYPE string_table.
    DATA temp26 TYPE string_table.
    lo_list = /z2ui5/cl_cgui_list=>factory( ).
    lo_list->set_line_count( 2 ).
    lo_list->header_begin( ).
    lo_list->write( `Head` ).
    lo_list->header_end( ).
    DO 5 TIMES.
      lo_list->write( |row{ sy-index }| )->new_line( ).
    ENDDO.
    lo_list->footer_begin( ).
    lo_list->write( |Page { /z2ui5/cl_cgui_list=>cv_page }| ).
    lo_list->footer_end( ).

    cl_abap_unit_assert=>assert_equals( act = lo_list->get_page_count( )
                                        exp = 3 ).
    lt_text = lo_list->to_text( ).
    DELETE lt_text WHERE table_line IS INITIAL.
    CLEAR temp26.
    INSERT `Head` INTO TABLE temp26.
    INSERT `row1` INTO TABLE temp26.
    INSERT `row2` INTO TABLE temp26.
    INSERT `Page 1` INTO TABLE temp26.
    INSERT `Head` INTO TABLE temp26.
    INSERT `row3` INTO TABLE temp26.
    INSERT `row4` INTO TABLE temp26.
    INSERT `Page 2` INTO TABLE temp26.
    INSERT `Head` INTO TABLE temp26.
    INSERT `row5` INTO TABLE temp26.
    INSERT `Page 3` INTO TABLE temp26.
    cl_abap_unit_assert=>assert_equals( act = lt_text
                                        exp = temp26 ).

  ENDMETHOD.

  METHOD format_and_columns.

    DATA lo_list TYPE REF TO /z2ui5/cl_cgui_list.
    DATA lt_item TYPE /z2ui5/cl_cgui_list=>ty_t_item.
    FIELD-SYMBOLS <temp28> LIKE LINE OF lt_item.
    DATA temp29 LIKE sy-tabix.
    FIELD-SYMBOLS <temp30> LIKE LINE OF lt_item.
    DATA temp31 LIKE sy-tabix.
    FIELD-SYMBOLS <temp32> LIKE LINE OF lt_item.
    DATA temp33 LIKE sy-tabix.
    FIELD-SYMBOLS <temp34> LIKE LINE OF lt_item.
    DATA temp35 LIKE sy-tabix.
    FIELD-SYMBOLS <temp36> LIKE LINE OF lt_item.
    DATA temp37 LIKE sy-tabix.
    FIELD-SYMBOLS <temp38> LIKE LINE OF lt_item.
    DATA temp39 LIKE sy-tabix.
    FIELD-SYMBOLS <temp40> LIKE LINE OF lt_item.
    DATA temp41 LIKE sy-tabix.
    lo_list = /z2ui5/cl_cgui_list=>factory( ).

    " FORMAT holds for the WRITEs after it, a WRITE option wins
    lo_list->format( color       = /z2ui5/cl_cgui_list=>cs_color-positive
                     intensified = abap_true ).
    lo_list->write( val  = `Carrier`
                    name = `carrid` ).
    lo_list->write( val   = `x`
                    color = /z2ui5/cl_cgui_list=>cs_color-negative ).
    lo_list->format( reset = abap_true ).
    lo_list->write( `plain` ).
    lt_item = lo_list->get_items( ).
    temp29 = sy-tabix.
    READ TABLE lt_item INDEX 1 ASSIGNING <temp28>.
    sy-tabix = temp29.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp28>-color
                                        exp = /z2ui5/cl_cgui_list=>cs_color-positive ).
    temp31 = sy-tabix.
    READ TABLE lt_item INDEX 1 ASSIGNING <temp30>.
    sy-tabix = temp31.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_true( <temp30>-intensified ).
    temp33 = sy-tabix.
    READ TABLE lt_item INDEX 2 ASSIGNING <temp32>.
    sy-tabix = temp33.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp32>-color
                                        exp = /z2ui5/cl_cgui_list=>cs_color-negative ).
    temp35 = sy-tabix.
    READ TABLE lt_item INDEX 3 ASSIGNING <temp34>.
    sy-tabix = temp35.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_initial( <temp34>-color ).

    " columns: Carrier at 1, x at 9, plain at 11 - SY-COLNO
    temp37 = sy-tabix.
    READ TABLE lt_item INDEX 2 ASSIGNING <temp36>.
    sy-tabix = temp37.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp36>-col
                                        exp = 9 ).
    cl_abap_unit_assert=>assert_equals( act = lo_list->current_column( )
                                        exp = 17 ).

    " WRITE UNDER and POSITION
    lo_list->new_line( ).
    lo_list->write( val   = `LH`
                    under = `CARRID` ).
    lo_list->position( 20 ).
    lo_list->write( `at20` ).
    lt_item = lo_list->get_items( ).
    temp39 = sy-tabix.
    READ TABLE lt_item INDEX 4 ASSIGNING <temp38>.
    sy-tabix = temp39.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp38>-pos
                                        exp = 1 ).
    temp41 = sy-tabix.
    READ TABLE lt_item INDEX 5 ASSIGNING <temp40>.
    sy-tabix = temp41.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp40>-col
                                        exp = 20 ).
    cl_abap_unit_assert=>assert_equals( act = lo_list->line_text( 2 )
                                        exp = `LH                 at20` ).

  ENDMETHOD.

  METHOD date_formats_of_the_user.

    DATA lv_date TYPE d VALUE '20261127'.

    " DD/MM/YYYY and MM/DD/YYYY are the user's date format, as in the
    " classic list; DD/MM/YY and MM/DD/YY the same with two digits of the year
    DATA lv_user TYPE string.
    DATA lo_list TYPE REF TO /z2ui5/cl_cgui_list.
    DATA lt_item TYPE /z2ui5/cl_cgui_list=>ty_t_item.
    FIELD-SYMBOLS <temp42> LIKE LINE OF lt_item.
    DATA temp43 LIKE sy-tabix.
    FIELD-SYMBOLS <temp44> LIKE LINE OF lt_item.
    DATA temp45 LIKE sy-tabix.
    FIELD-SYMBOLS <temp46> LIKE LINE OF lt_item.
    DATA temp47 LIKE sy-tabix.
    FIELD-SYMBOLS <temp48> LIKE LINE OF lt_item.
    DATA temp49 LIKE sy-tabix.
    FIELD-SYMBOLS <temp6> LIKE LINE OF lt_item.
    DATA temp7 LIKE sy-tabix.
    FIELD-SYMBOLS <temp50> LIKE LINE OF lt_item.
    DATA temp51 LIKE sy-tabix.
    FIELD-SYMBOLS <temp52> LIKE LINE OF lt_item.
    DATA temp53 LIKE sy-tabix.
    lv_user = |{ lv_date DATE = USER }|.
    lo_list = /z2ui5/cl_cgui_list=>factory( ).
    lo_list->write( val         = lv_date
                    date_format = /z2ui5/cl_cgui_list=>cs_date_format-dd_mm_yyyy
        )->write( val         = lv_date
                  date_format = /z2ui5/cl_cgui_list=>cs_date_format-mm_dd_yyyy
        )->write( val         = lv_date
                  date_format = /z2ui5/cl_cgui_list=>cs_date_format-dd_mm_yy
        )->write( val         = lv_date
                  date_format = /z2ui5/cl_cgui_list=>cs_date_format-mm_dd_yy
        )->write( val         = lv_date
                  date_format = /z2ui5/cl_cgui_list=>cs_date_format-ddmmyy ).
    lt_item = lo_list->get_items( ).
    temp43 = sy-tabix.
    READ TABLE lt_item INDEX 1 ASSIGNING <temp42>.
    sy-tabix = temp43.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp42>-text
                                        exp = lv_user ).
    temp45 = sy-tabix.
    READ TABLE lt_item INDEX 2 ASSIGNING <temp44>.
    sy-tabix = temp45.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp44>-text
                                        exp = lv_user ).
    temp47 = sy-tabix.
    READ TABLE lt_item INDEX 3 ASSIGNING <temp46>.
    sy-tabix = temp47.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = strlen( <temp46>-text )
                                        exp = strlen( lv_user ) - 2 ).
    temp49 = sy-tabix.
    READ TABLE lt_item INDEX 4 ASSIGNING <temp48>.
    sy-tabix = temp49.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    temp7 = sy-tabix.
    READ TABLE lt_item INDEX 3 ASSIGNING <temp6>.
    sy-tabix = temp7.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp48>-text
                                        exp = <temp6>-text ).
    temp51 = sy-tabix.
    READ TABLE lt_item INDEX 3 ASSIGNING <temp50>.
    sy-tabix = temp51.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_char_cp( act = <temp50>-text
                                         exp = `*26*` ).
    temp53 = sy-tabix.
    READ TABLE lt_item INDEX 5 ASSIGNING <temp52>.
    sy-tabix = temp53.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp52>-text
                                        exp = `271126` ).

  ENDMETHOD.

  METHOD write_options_r10.

    DATA lv_date TYPE d VALUE '20261002'.
    DATA lv_amount TYPE p LENGTH 10 DECIMALS 2 VALUE '1234567.89'.
    DATA lv_time TYPE t VALUE '134500'.

    DATA lo_list TYPE REF TO /z2ui5/cl_cgui_list.
    DATA lt_item TYPE /z2ui5/cl_cgui_list=>ty_t_item.
    FIELD-SYMBOLS <temp54> LIKE LINE OF lt_item.
    DATA temp55 LIKE sy-tabix.
    FIELD-SYMBOLS <temp56> LIKE LINE OF lt_item.
    DATA temp57 LIKE sy-tabix.
    FIELD-SYMBOLS <temp58> LIKE LINE OF lt_item.
    DATA temp59 LIKE sy-tabix.
    DATA temp10 TYPE xsdboolean.
    FIELD-SYMBOLS <temp60> LIKE LINE OF lt_item.
    DATA temp61 LIKE sy-tabix.
    FIELD-SYMBOLS <temp62> LIKE LINE OF lt_item.
    DATA temp63 LIKE sy-tabix.
    DATA temp11 TYPE xsdboolean.
    FIELD-SYMBOLS <temp64> LIKE LINE OF lt_item.
    DATA temp65 LIKE sy-tabix.
    DATA temp12 TYPE xsdboolean.
    DATA lt_text TYPE string_table.
    FIELD-SYMBOLS <temp66> LIKE LINE OF lt_text.
    DATA temp67 LIKE sy-tabix.
    DATA temp13 TYPE xsdboolean.
    DATA lv_view TYPE string.
    DATA temp8 TYPE REF TO ltcl_client.
    DATA temp14 TYPE xsdboolean.
    lo_list = /z2ui5/cl_cgui_list=>factory( ).
    lo_list->write( val       = lv_time
                    edit_mask = `__:__`
        )->write( val         = lv_date
                  date_format = /z2ui5/cl_cgui_list=>cs_date_format-yymmdd
        )->write( val         = lv_amount
                  no_grouping = abap_true
        )->write( val    = `A`
                  no_gap = abap_true
        )->write( `B`
        )->write( val   = 1234500
                  round = 3
        )->write( val       = `tip`
                  quickinfo = `the tip` ).
    lt_item = lo_list->get_items( ).
    temp55 = sy-tabix.
    READ TABLE lt_item INDEX 1 ASSIGNING <temp54>.
    sy-tabix = temp55.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp54>-text
                                        exp = `13:45` ).
    temp57 = sy-tabix.
    READ TABLE lt_item INDEX 2 ASSIGNING <temp56>.
    sy-tabix = temp57.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp56>-text
                                        exp = `261002` ).
    temp59 = sy-tabix.
    READ TABLE lt_item INDEX 3 ASSIGNING <temp58>.
    sy-tabix = temp59.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    temp10 = boolc( <temp58>-text CA ` ` ).
    cl_abap_unit_assert=>assert_false( temp10 ).
    temp61 = sy-tabix.
    READ TABLE lt_item INDEX 3 ASSIGNING <temp60>.
    sy-tabix = temp61.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = strlen( <temp60>-text )
                                        exp = 10 ).
    " ROUND 3: 1234500 / 1000, rounded to the decimals of the type - 1,235
    temp63 = sy-tabix.
    READ TABLE lt_item INDEX 6 ASSIGNING <temp62>.
    sy-tabix = temp63.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    temp11 = boolc( <temp62>-text CS `235` ).
    cl_abap_unit_assert=>assert_true( temp11 ).
    temp65 = sy-tabix.
    READ TABLE lt_item INDEX 6 ASSIGNING <temp64>.
    sy-tabix = temp65.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    temp12 = boolc( strlen( <temp64>-text ) < 7 ).
    cl_abap_unit_assert=>assert_true( temp12 ).

    lt_text = lo_list->to_text( ).
    temp67 = sy-tabix.
    READ TABLE lt_text INDEX 1 ASSIGNING <temp66>.
    sy-tabix = temp67.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    temp13 = boolc( <temp66> CS ` AB ` ).
    cl_abap_unit_assert=>assert_true( temp13 ).

    CREATE OBJECT temp8 TYPE ltcl_client.
    lv_view = lo_list->stringify( temp8 ).
    temp14 = boolc( lv_view CS `the tip` ).
    cl_abap_unit_assert=>assert_true( temp14 ).

  ENDMETHOD.

  METHOD pages_and_lines.

    DATA lo_list TYPE REF TO /z2ui5/cl_cgui_list.
    DATA lt_text TYPE string_table.
    DATA lv_heads TYPE i.
    DATA temp15 TYPE xsdboolean.
    DATA temp1 LIKE sy-subrc.
    lo_list = /z2ui5/cl_cgui_list=>factory( ).
    lo_list->set_line_size( 20 ).
    lo_list->header_begin( ).
    lo_list->write( `HEAD` ).
    lo_list->header_end( ).
    lo_list->set_line_count( 3 ).
    lo_list->write( `1` )->new_line( )->write( `2` )->new_line( ).
    " two lines left on the page - RESERVE 3 starts a new one
    lo_list->reserve( 3 ).
    lo_list->write( `3` ).
    cl_abap_unit_assert=>assert_equals( act = lo_list->current_page( )
                                        exp = 2 ).
    lo_list->new_page( no_heading = abap_true ).
    lo_list->write( `4` ).
    lo_list->uline( pos = 3
                    len = 5 ).

    lt_text = lo_list->to_text( ).
    LOOP AT lt_text TRANSPORTING NO FIELDS WHERE table_line = `HEAD`.
      lv_heads = lv_heads + 1.
    ENDLOOP.
    " page 1 and 2 with the header, page 3 NO-HEADING
    cl_abap_unit_assert=>assert_equals( act = lv_heads
                                        exp = 2 ).
    READ TABLE lt_text WITH KEY table_line = `  -----` TRANSPORTING NO FIELDS.
    temp1 = sy-subrc.
    temp15 = boolc( temp1 = 0 ).
    cl_abap_unit_assert=>assert_true( temp15 ).
    cl_abap_unit_assert=>assert_equals( act = lo_list->describe_lines( )
                                        exp = 7 ).

  ENDMETHOD.

  METHOD skip_lines.

    " SKIP 2: two empty lines in the text and two lines of the page
    DATA lo_list TYPE REF TO /z2ui5/cl_cgui_list.
    DATA temp68 TYPE string_table.
    DATA temp70 TYPE string_table.
    lo_list = /z2ui5/cl_cgui_list=>factory( ).
    lo_list->write( `a` ).
    lo_list->skip( 2 ).
    lo_list->write( `b` ).
    CLEAR temp68.
    INSERT `a` INTO TABLE temp68.
    INSERT `` INTO TABLE temp68.
    INSERT `` INTO TABLE temp68.
    INSERT `b` INTO TABLE temp68.
    cl_abap_unit_assert=>assert_equals( exp = temp68
                                        act = lo_list->to_text( ) ).

    lo_list = /z2ui5/cl_cgui_list=>factory( ).
    lo_list->set_line_count( 3 ).
    lo_list->write( `a` ).
    lo_list->skip( 2 ).
    lo_list->write( `b` ).
    cl_abap_unit_assert=>assert_equals( act = lo_list->current_page( )
                                        exp = 2 ).

    " SKIP TO LINE 4 after one line: two lines skipped
    lo_list = /z2ui5/cl_cgui_list=>factory( ).
    lo_list->write( `a` ).
    lo_list->skip_to_line( 4 ).
    lo_list->write( `d` ).
    CLEAR temp70.
    INSERT `a` INTO TABLE temp70.
    INSERT `` INTO TABLE temp70.
    INSERT `` INTO TABLE temp70.
    INSERT `d` INTO TABLE temp70.
    cl_abap_unit_assert=>assert_equals( exp = temp70
                                        act = lo_list->to_text( ) ).

  ENDMETHOD.

  METHOD cut_from_a_line.

    DATA lo_list TYPE REF TO /z2ui5/cl_cgui_list.
    DATA lv_from TYPE i.
    DATA temp72 TYPE string_table.
    DATA temp74 TYPE string_table.
    lo_list = /z2ui5/cl_cgui_list=>factory( ).
    lo_list->write( `one` ).
    lo_list->new_line( ).
    lv_from = lo_list->current_line( ).
    lo_list->write( `two` ).
    lo_list->new_line( ).
    lo_list->write( `three` ).

    CLEAR temp72.
    INSERT `two` INTO TABLE temp72.
    INSERT `three` INTO TABLE temp72.
    cl_abap_unit_assert=>assert_equals( exp = temp72
                                        act = lo_list->cut( lv_from ) ).
    " the list goes on where the cut started
    lo_list->write( `four` ).
    CLEAR temp74.
    INSERT `one` INTO TABLE temp74.
    INSERT `four` INTO TABLE temp74.
    cl_abap_unit_assert=>assert_equals( exp = temp74
                                        act = lo_list->to_text( ) ).

  ENDMETHOD.

ENDCLASS.
