CLASS /z2ui5/cl_cgui_r2c_33 DEFINITION PUBLIC
  INHERITING FROM /z2ui5/cl_cgui_classic
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    " global data of the report
    DATA lt_part     TYPE STANDARD TABLE OF string WITH DEFAULT KEY.
    DATA lv_initials TYPE string.

    " selection screen
    DATA p_name TYPE string.

  PROTECTED SECTION.
    METHODS initialization REDEFINITION.
    METHODS selection_screen REDEFINITION.
    METHODS start_of_selection REDEFINITION.

  PRIVATE SECTION.
ENDCLASS.


CLASS /z2ui5/cl_cgui_r2c_33 IMPLEMENTATION.

  METHOD initialization.

    set_title( `Working with Strings` ).
    p_name = 'ada   augusta  lovelace'.

  ENDMETHOD.

  METHOD selection_screen.

    screen->parameter( val        = p_name
                       text       = `Name`
                       lower_case = abap_true ).

  ENDMETHOD.

  METHOD start_of_selection.

    DATA lv_clean TYPE string.
    DATA lv_part LIKE LINE OF lt_part.
      DATA lv_word TYPE string.
    DATA lv_upper TYPE string.
    DATA lv_dashed LIKE lv_clean.
    DATA lv_vowels LIKE lv_clean.
    lv_clean = condense( p_name ).
    SPLIT lv_clean AT space INTO TABLE lt_part.

    new_line(
        )->write( 'Input:'
        )->write( p_name ).
    new_line(
        )->write( 'Condensed:'
        )->write( lv_clean ).
    new_line(
        )->write( 'Parts:'
        )->write( lines( lt_part ) ).
    uline( ).

    LOOP AT lt_part INTO lv_part.
      lv_word = to_upper( substring( val = lv_part len = 1 ) ) && substring( val = lv_part off = 1 ).
      new_line(
          )->write( sy-tabix
          )->write( lv_word
          )->write( strlen( lv_part ) ).
      CONCATENATE lv_initials lv_word(1) '.' INTO lv_initials.
    ENDLOOP.
    uline( ).

    lv_upper = to_upper( lv_clean ).
    lv_dashed = lv_clean.
    REPLACE ALL OCCURRENCES OF ` ` IN lv_dashed WITH `-`.
    lv_vowels = lv_clean.
    TRANSLATE lv_vowels USING 'aAeEiIoOuU'.

    new_line(
        )->write( 'Initials:'
        )->write( lv_initials ).
    new_line(
        )->write( 'Upper case:'
        )->write( lv_upper ).
    new_line(
        )->write( 'With dashes:'
        )->write( lv_dashed ).
    new_line(
        )->write( 'Vowels raised:'
        )->write( lv_vowels ).
    new_line(
        )->write( 'Reversed:'
        )->write( reverse( lv_clean ) ).

  ENDMETHOD.

ENDCLASS.
