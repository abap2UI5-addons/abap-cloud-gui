"! The stand-in of cl_salv_column, cl_salv_column_table and
"! cl_salv_column_list - a column of z2ui5_cl_cgui_salv_table. What is set
"! here is the field catalog of the grid at display( ) - texts, visibility,
"! key, hotspot, length, tooltip, zero, alignment; the rest of the settings
"! of a classic column are taken without effect
CLASS /z2ui5/cl_cgui_salv_column DEFINITION PUBLIC CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_serializable_object.

    DATA mv_name      TYPE string READ-ONLY.
    DATA mv_long      TYPE string READ-ONLY.
    DATA mv_medium    TYPE string READ-ONLY.
    DATA mv_short     TYPE string READ-ONLY.
    DATA mv_hidden    TYPE abap_bool READ-ONLY.
    DATA mv_technical TYPE abap_bool READ-ONLY.
    DATA mv_hotspot   TYPE abap_bool READ-ONLY.
    DATA mv_key       TYPE abap_bool READ-ONLY.
    DATA mv_length    TYPE i READ-ONLY.
    DATA mv_tooltip   TYPE string READ-ONLY.
    "! set_zero( abap_false ) - a zero shows as an empty cell
    DATA mv_no_zero   TYPE abap_bool READ-ONLY.
    "! set_alignment( ) - L, R or C, the JUST of the field catalog
    DATA mv_just      TYPE c LENGTH 1 READ-ONLY.

    METHODS constructor
      IMPORTING
        name TYPE clike.

    METHODS get_columnname
      RETURNING
        VALUE(value) TYPE string.

    METHODS set_long_text
      IMPORTING
        value TYPE clike.

    METHODS set_medium_text
      IMPORTING
        value TYPE clike.

    METHODS set_short_text
      IMPORTING
        value TYPE clike.

    "! the longest text set - long, else medium, else short
    METHODS get_text
      RETURNING
        VALUE(value) TYPE string.

    METHODS get_long_text
      RETURNING
        VALUE(value) TYPE string.

    METHODS get_medium_text
      RETURNING
        VALUE(value) TYPE string.

    METHODS get_short_text
      RETURNING
        VALUE(value) TYPE string.

    METHODS set_visible
      IMPORTING
        value TYPE abap_bool DEFAULT abap_true.

    METHODS is_visible
      RETURNING
        VALUE(value) TYPE abap_bool.

    METHODS set_technical
      IMPORTING
        value TYPE abap_bool DEFAULT abap_true.

    METHODS set_key
      IMPORTING
        value TYPE abap_bool DEFAULT abap_true.

    METHODS set_output_length
      IMPORTING
        value TYPE i.

    METHODS set_tooltip
      IMPORTING
        value TYPE clike.

    "! hotspot (5) and link (4) are a hotspot of the grid - link_click
    METHODS set_cell_type
      IMPORTING
        value TYPE i.

    METHODS set_alignment
      IMPORTING
        value TYPE i.

    METHODS set_optimized
      IMPORTING
        value TYPE abap_bool DEFAULT abap_true.

    METHODS set_zero
      IMPORTING
        value TYPE abap_bool DEFAULT abap_true.

    METHODS set_lowercase
      IMPORTING
        value TYPE abap_bool DEFAULT abap_true.

    METHODS set_specific_group
      IMPORTING
        id TYPE clike.

    METHODS set_color
      IMPORTING
        value TYPE any.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS /z2ui5/cl_cgui_salv_column IMPLEMENTATION.

  METHOD constructor.

    mv_name = to_upper( condense( name ) ).

  ENDMETHOD.

  METHOD get_columnname.

    value = mv_name.

  ENDMETHOD.

  METHOD set_long_text.

    mv_long = value.

  ENDMETHOD.

  METHOD set_medium_text.

    mv_medium = value.

  ENDMETHOD.

  METHOD set_short_text.

    mv_short = value.

  ENDMETHOD.

  METHOD get_text.

    DATA temp1 TYPE string.
    IF mv_long IS NOT INITIAL.
      temp1 = mv_long.
    ELSEIF mv_medium IS NOT INITIAL.
      temp1 = mv_medium.
    ELSE.
      temp1 = mv_short.
    ENDIF.
    value = temp1.

  ENDMETHOD.

  METHOD get_long_text.

    value = mv_long.

  ENDMETHOD.

  METHOD get_medium_text.

    value = mv_medium.

  ENDMETHOD.

  METHOD get_short_text.

    value = mv_short.

  ENDMETHOD.

  METHOD set_visible.

    DATA temp1 TYPE xsdboolean.
    temp1 = boolc( value = abap_false ).
    mv_hidden = temp1.

  ENDMETHOD.

  METHOD is_visible.

    DATA temp2 TYPE xsdboolean.
    temp2 = boolc( mv_hidden = abap_false AND mv_technical = abap_false ).
    value = temp2.

  ENDMETHOD.

  METHOD set_technical.

    mv_technical = value.

  ENDMETHOD.

  METHOD set_key.

    mv_key = value.

  ENDMETHOD.

  METHOD set_output_length.

    mv_length = value.

  ENDMETHOD.

  METHOD set_tooltip.

    mv_tooltip = value.

  ENDMETHOD.

  METHOD set_cell_type.

    DATA temp3 TYPE xsdboolean.
    temp3 = boolc( value = /z2ui5/if_cgui_salv_c=>cell_type-hotspot OR value = /z2ui5/if_cgui_salv_c=>cell_type-link ).
    mv_hotspot = temp3.

  ENDMETHOD.

  METHOD set_alignment.

    DATA temp2 LIKE mv_just.
    CASE value.
      WHEN /z2ui5/if_cgui_salv_c=>alignment-left.
        temp2 = `L`.
      WHEN /z2ui5/if_cgui_salv_c=>alignment-right.
        temp2 = `R`.
      WHEN /z2ui5/if_cgui_salv_c=>alignment-centered.
        temp2 = `C`.
    ENDCASE.
    mv_just = temp2.

  ENDMETHOD.

  METHOD set_optimized ##NEEDED.
  ENDMETHOD.

  METHOD set_zero.

    DATA temp4 TYPE xsdboolean.
    temp4 = boolc( value = abap_false ).
    mv_no_zero = temp4.

  ENDMETHOD.

  METHOD set_lowercase ##NEEDED.
  ENDMETHOD.

  METHOD set_specific_group ##NEEDED.
  ENDMETHOD.

  METHOD set_color ##NEEDED.
  ENDMETHOD.

ENDCLASS.
