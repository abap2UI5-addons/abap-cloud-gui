" the instance of the report for its local classes - set at the start of
" every event method; the local classes reach the report's data through it
CLASS lcl_r2c DEFINITION FINAL.
  PUBLIC SECTION.
    CLASS-DATA app TYPE REF TO /z2ui5/cl_cgui_r2c_26.
ENDCLASS.


CLASS lcl_r2c IMPLEMENTATION.
ENDCLASS.

CLASS /z2ui5/cl_cgui_r2c_26 DEFINITION LOCAL FRIENDS lcl_app.


CLASS lcl_app IMPLEMENTATION.

  METHOD create.
    DATA lo_top TYPE REF TO /z2ui5/cl_cgui_container.
    DATA lo_bottom TYPE REF TO /z2ui5/cl_cgui_container.
    CREATE OBJECT mo_cont EXPORTING CONTAINER_NAME = 'CC'.
    CREATE OBJECT mo_split EXPORTING parent = mo_cont rows = 2 columns = 1.
    " the container first: the 7.02 downport of NEW #( call( a = 1 ) ) passes a
    " and drops the call
    lo_top = mo_split->get_container( row = 1 column = 1 ).
    CREATE OBJECT mo_toolbar EXPORTING PARENT = lo_top.
    mo_toolbar->add_button( fcode     = 'REFRESH'
                            icon      = `sap-icon://refresh`
                            butn_type = /z2ui5/cl_cgui_toolbar=>cntb_btype_button
                            text      = 'Refresh' ).
    mo_toolbar->add_button( fcode     = 'SEP'
                            icon      = space
                            butn_type = /z2ui5/cl_cgui_toolbar=>cntb_btype_sep ).
    mo_toolbar->add_button( fcode     = 'DETAILS'
                            icon      = `sap-icon://detail-view`
                            butn_type = /z2ui5/cl_cgui_toolbar=>cntb_btype_button
                            text      = 'Details' ).
    mo_toolbar->set_handler( handler = me
                             method  = `ON_FUNCTION`
                             event   = `FUNCTION_SELECTED` ).

    lo_bottom = mo_split->get_container( row = 2 column = 1 ).
    CREATE OBJECT mo_html EXPORTING PARENT = lo_bottom.
    mo_html->set_handler( handler = me
                          method  = `ON_SAPEVENT`
                          event   = `SAPEVENT` ).
    show_flights( ).
  ENDMETHOD.

  METHOD show_flights.
    DATA lt_html TYPE STANDARD TABLE OF /z2ui5/cl_cgui_r2c_26=>ty_line WITH DEFAULT KEY.
    DATA lv_url  TYPE c LENGTH 250.
    DATA temp1 LIKE LINE OF lt_html.
    mv_count = mv_count + 1.
    temp1 = |<p>Shown { mv_count } time(s)</p>|.
    APPEND temp1 TO lt_html.
    APPEND '<a href="SAPEVENT:SHOW?CONNID=0400">Flight 0400</a>' TO lt_html.
    APPEND '<a href="SAPEVENT:SHOW?CONNID=0402">Flight 0402</a>' TO lt_html.
    mo_html->load_data( IMPORTING assigned_url = lv_url
                        CHANGING  data_table   = lt_html ).
    mo_html->show_url( lv_url ).
  ENDMETHOD.

  METHOD on_function.
    CASE fcode.
      WHEN 'REFRESH'.
        show_flights( ).
      WHEN 'DETAILS'.
        IF mo_box IS INITIAL.
          CREATE OBJECT mo_box EXPORTING caption = 'Details' width = 400 height = 200.
          mo_box->set_handler( handler = me
                               method  = `ON_CLOSE`
                               event   = `CLOSE` ).
        ENDIF.
    ENDCASE.
  ENDMETHOD.

  METHOD on_sapevent.
    DATA ls_query TYPE /z2ui5/cl_cgui_html_viewer=>ty_s_query.
    READ TABLE query_table INTO ls_query WITH KEY name = 'CONNID'.
    lcl_r2c=>app->message( |{ action } { ls_query-value }| ).
  ENDMETHOD.

  METHOD on_close.
    sender->free( ).
    CLEAR mo_box.
  ENDMETHOD.

ENDCLASS.
