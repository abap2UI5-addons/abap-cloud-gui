CLASS /z2ui5/cl_cgui_r2c_40 DEFINITION PUBLIC
  INHERITING FROM /z2ui5/cl_cgui_classic
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    " types and constants of the report
    TYPES ty_line TYPE c LENGTH 255.

    " global data of the report
    DATA go_html         TYPE REF TO /z2ui5/cl_cgui_html_viewer.
    DATA lt_html         TYPE STANDARD TABLE OF ty_line WITH DEFAULT KEY.
    DATA lv_url          TYPE c LENGTH 255.
    DATA lt_event        TYPE /z2ui5/cl_cgui_gui=>ty_t_simple_events.
    DATA lv_initial_line TYPE ty_line.

  PROTECTED SECTION.
    METHODS initialization REDEFINITION.
    METHODS start_of_selection REDEFINITION.
    METHODS at_roundtrip_start REDEFINITION.

  PRIVATE SECTION.
    " global data of the report typed with its local classes - local types
    " can type the private section only
    DATA go_menu TYPE REF TO lcl_menu.

ENDCLASS.


CLASS /z2ui5/cl_cgui_r2c_40 IMPLEMENTATION.

  METHOD initialization.

    set_title( `A Menu as HTML` ).

  ENDMETHOD.

  METHOD start_of_selection.
    DATA temp1 TYPE /z2ui5/cl_cgui_gui=>ty_s_simple_event.

    CREATE OBJECT go_html TYPE /z2ui5/cl_cgui_html_viewer EXPORTING PARENT = /z2ui5/cl_cgui_container=>default_screen.
    CLEAR temp1.
    temp1-eventid = /z2ui5/cl_cgui_html_viewer=>m_id_sapevent.
    temp1-appl_event = abap_true.
    APPEND temp1 TO lt_event.
    go_html->set_registered_events( lt_event ).
    CREATE OBJECT go_menu TYPE lcl_menu.
    go_html->set_handler( handler = go_menu
                          method  = `ON_SAPEVENT`
                          event   = `SAPEVENT` ).

    CLEAR lt_html.
    lv_initial_line = '<h2>Menu</h2>'.
    APPEND lv_initial_line TO lt_html.
    lv_initial_line = '<a href="sapevent:SOUP">Soup of the day</a><br>'.
    APPEND lv_initial_line TO lt_html.
    lv_initial_line = '<a href="sapevent:PASTA">Pasta</a>'.
    APPEND lv_initial_line TO lt_html.
    go_html->load_data( IMPORTING assigned_url = lv_url
                        CHANGING  data_table   = lt_html ).
    go_html->show_url( lv_url ).
    write( space ).

  ENDMETHOD.

  METHOD at_roundtrip_start.

    lcl_r2c=>app = me.

  ENDMETHOD.

ENDCLASS.
