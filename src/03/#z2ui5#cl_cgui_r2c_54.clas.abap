CLASS /z2ui5/cl_cgui_r2c_54 DEFINITION PUBLIC
  INHERITING FROM /z2ui5/cl_cgui_classic
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    " types and constants of the report
    TYPES:
      BEGIN OF ty_item,
        id     TYPE i,
        name   TYPE c LENGTH 20,
        amount TYPE p LENGTH 8 DECIMALS 2,
        curr   TYPE c LENGTH 5,
        due    TYPE d,
      END OF ty_item,
      ty_t_item TYPE STANDARD TABLE OF ty_item WITH DEFAULT KEY.
    TYPES:
      BEGIN OF ty_value,
        id   TYPE c LENGTH 3,
        text TYPE c LENGTH 20,
      END OF ty_value.

    " global data of the report
    DATA gt_item TYPE STANDARD TABLE OF ty_item WITH DEFAULT KEY.
    DATA wa_gt_item LIKE LINE OF gt_item.
    DATA:
      gt_value TYPE STANDARD TABLE OF ty_value WITH DEFAULT KEY,
      gt_ret   TYPE STANDARD TABLE OF ty_value WITH DEFAULT KEY,
      gv_key   TYPE c LENGTH 4,
      gv_type  TYPE c LENGTH 1 VALUE 'S'.

    " selection screen
    DATA p_id    TYPE c LENGTH 3.
    DATA p_cb    TYPE abap_bool.
    DATA p_list  TYPE abap_bool.
    DATA p_total TYPE abap_bool.

  PROTECTED SECTION.
    METHODS initialization REDEFINITION.
    METHODS selection_screen REDEFINITION.
    METHODS start_of_selection REDEFINITION.
    METHODS at_line_selection REDEFINITION.
    METHODS at_value_request REDEFINITION.
    METHODS at_roundtrip_start REDEFINITION.

  PRIVATE SECTION.
    METHODS header.

    METHODS detail.

    METHODS mark_due
      CHANGING
        ut_item TYPE ty_t_item.
ENDCLASS.


CLASS /z2ui5/cl_cgui_r2c_54 IMPLEMENTATION.

  METHOD initialization.

    p_cb = abap_true.
    p_total = abap_true.

  ENDMETHOD.

  METHOD selection_screen.

    screen->parameter( val        = p_id
                       value_help = abap_true
        )->checkbox( p_cb
        )->radiobutton( val   = p_list
                        group = `OUT`
        )->radiobutton( val   = p_total
                        group = `OUT` ).

  ENDMETHOD.

  METHOD start_of_selection.

    DATA temp1 TYPE ty_t_item.
    DATA temp2 LIKE LINE OF temp1.
      DATA temp3 TYPE REF TO lcl_lines.
    CLEAR temp1.
    temp2-id = 1.
    temp2-name = 'Rent'.
    temp2-amount = '1200.50'.
    temp2-curr = 'EUR'.
    temp2-due = '20260105'.
    INSERT temp2 INTO TABLE temp1.
    temp2-id = 2.
    temp2-name = 'Train'.
    temp2-amount = '89.00'.
    temp2-curr = 'JPY'.
    temp2-due = '20260212'.
    INSERT temp2 INTO TABLE temp1.
    gt_item = temp1.
    mark_due( CHANGING
                ut_item = gt_item ).

    list( )->format( color = /z2ui5/cl_cgui_list=>cs_color-key ).
    header( ).
    list( )->format( reset = abap_true ).

    LOOP AT gt_item INTO wa_gt_item.
      new_line(
          )->write( wa_gt_item-name
          )->write( val      = wa_gt_item-amount
                    currency = wa_gt_item-curr
                    no_zero  = abap_true
                    justify  = /z2ui5/cl_cgui_list=>cs_justify-right
          )->write( val         = wa_gt_item-due
                    date_format = /z2ui5/cl_cgui_list=>cs_date_format-dd_mm_yyyy
                    quickinfo   = 'Due date' ).
      list( )->hide_field( name = `WA_GT_ITEM-ID`
                           val  = wa_gt_item-id
          )->hide_field( name = `WA_GT_ITEM-NAME`
                         val  = wa_gt_item-name ).
    ENDLOOP.

    IF p_total = abap_true.
      CREATE OBJECT temp3 TYPE lcl_lines.
      temp3->write_totals( ).
    ENDIF.

    message( text = 'List written'
             type = gv_type ).
    IF gv_type CA 'EA'.
      RETURN.
    ENDIF.

  ENDMETHOD.

  METHOD at_line_selection.

    detail( ).

  ENDMETHOD.

  METHOD at_value_request.
        DATA temp4 LIKE gt_value.
        DATA temp5 LIKE LINE OF temp4.

    CASE field.
      WHEN `P_ID`.
        CLEAR temp4.
        temp5-id = 'A01'.
        temp5-text = 'First'.
        INSERT temp5 INTO TABLE temp4.
        temp5-id = 'B02'.
        temp5-text = 'Second'.
        INSERT temp5 INTO TABLE temp4.
        gt_value = temp4.
        CLEAR gt_ret.
        value_help_popup( tab = gt_value
                          col = `ID` ).
      WHEN OTHERS.
        super->at_value_request( field ).
    ENDCASE.

  ENDMETHOD.

  METHOD at_roundtrip_start.

    lcl_r2c=>app = me.

  ENDMETHOD.

  METHOD header.

    new_line(
        )->write( 'Name'
        )->write( 'Amount'
        )->write( 'Due' ).
    uline( ).

  ENDMETHOD.

  METHOD detail.

    DATA lv_lisel TYPE c LENGTH 1023.

    lv_lisel = lisel( ).
    gv_key = lv_lisel(4).
    new_line(
        )->write( 'Item'
        )->write( wa_gt_item-id
        )->write( wa_gt_item-name
        )->write( 'line'
        )->write( get_cursor( )-line
        )->write( 'starts with'
        )->write( gv_key ).

  ENDMETHOD.

  METHOD mark_due.

    FIELD-SYMBOLS <ls_item> TYPE ty_item.

    LOOP AT ut_item ASSIGNING <ls_item>.
      IF <ls_item>-due IS INITIAL.
        <ls_item>-due = sy-datum.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
