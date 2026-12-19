"! Selection variants - the values of a selection screen under a name, the
"! classic variant of a report. A variant holds every field of the screen:
"! a parameter as one value, a select-option as its lines. The variants of
"! a report form its catalog, which z2ui5_cl_cgui_report keeps in ui-kit's
"! store (store( ), table Z2UI5_UTK1), in a store of the report's own or in
"! the browser's local storage - this class reads the fields out of the app,
"! writes them back, and turns the catalog into the string the browser keeps.
CLASS /z2ui5/cl_cgui_variant DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.

    CONSTANTS:
      BEGIN OF cs_kind,
        parameter     TYPE string VALUE `P`,
        select_option TYPE string VALUE `S`,
      END OF cs_kind.

    CONSTANTS:
      "! the dynamic dates of a variant - TODAY also with an offset in days,
      "! TODAY-1 or TODAY+7
      BEGIN OF cs_dynamic,
        today            TYPE string VALUE `TODAY`,
        month_start      TYPE string VALUE `MONTH_START`,
        month_end        TYPE string VALUE `MONTH_END`,
        prev_month_start TYPE string VALUE `PREV_MONTH_START`,
        prev_month_end   TYPE string VALUE `PREV_MONTH_END`,
        year_start       TYPE string VALUE `YEAR_START`,
        year_end         TYPE string VALUE `YEAR_END`,
      END OF cs_dynamic.

    "! the date a dynamic date stands for on date today (the system date
    "! when empty) - initial for an unknown one
    CLASS-METHODS dynamic_date
      IMPORTING
        dynamic       TYPE clike
        today         TYPE d OPTIONAL
      RETURNING
        VALUE(result) TYPE d.

    "! the dynamic dates with their texts - what a variant offers for a date
    CLASS-METHODS dynamic_values
      RETURNING
        VALUE(result) TYPE /z2ui5/cl_cgui_selscreen=>ty_t_value.

    "! one value of a variant - ui-kit's: a parameter has one line with its
    "! value in low, a select-option one line per range line, and one line
    "! without sign when it is empty; dynamic / dynamic_high a dynamic date
    "! (cs_dynamic, TODAY-3 / TODAY+7) resolved whenever it is loaded
    TYPES ty_s_value TYPE /z2ui5/cl_utk_var_store=>ty_s_value.
    TYPES ty_t_value TYPE /z2ui5/cl_utk_var_store=>ty_t_value.

    "! a variant - ui-kit's: its values, shared and protected (kept by a
    "! server store), the protected and hidden fields
    TYPES ty_s_variant TYPE /z2ui5/cl_utk_var_store=>ty_s_variant.
    TYPES ty_t_variant TYPE /z2ui5/cl_utk_var_store=>ty_t_variant.

    "! the server store of the variants - ui-kit's z2ui5_cl_utk_var_store
    "! (table Z2UI5_UTK1) with the texts of this addon
    CLASS-METHODS store
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_utk_var_store.

    "! the current values of the attributes names of app
    CLASS-METHODS values_get
      IMPORTING
        app           TYPE REF TO object
        names         TYPE string_table
      RETURNING
        VALUE(result) TYPE ty_t_value.

    "! write values into the attributes of app - a value whose attribute is
    "! gone or no longer fits is left out
    CLASS-METHODS values_set
      IMPORTING
        app    TYPE REF TO object
        values TYPE ty_t_value.

    "! the lines of a range as the values of the select-option name - one
    "! line per range line, one without sign when the range is empty (so
    "! that values_set( ) clears it); what SUBMIT ... WITH s IN range hands over
    CLASS-METHODS range_lines_get
      IMPORTING
        name          TYPE string
        range         TYPE ANY TABLE
      RETURNING
        VALUE(result) TYPE ty_t_value.

    "! the values of a selection table as SUBMIT ... WITH SELECTION-TABLE
    "! takes it - lines with selname, kind, sign, option, low and high
    "! (RSPARAMS); the lines without a selname are skipped
    CLASS-METHODS selection_table_get
      IMPORTING
        table         TYPE ANY TABLE
      RETURNING
        VALUE(result) TYPE ty_t_value.

    "! a one-line summary of the filled values - the text of a variant.
    "! fields gives the labels to show instead of the attribute names
    CLASS-METHODS values_to_text
      IMPORTING
        values        TYPE ty_t_value
        fields        TYPE /z2ui5/cl_cgui_selscreen=>ty_t_field OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! the catalog as the string that is stored
    CLASS-METHODS catalog_to_string
      IMPORTING
        variants      TYPE ty_t_variant
      RETURNING
        VALUE(result) TYPE string.

    "! the catalog back from the stored string - empty when it cannot be read
    CLASS-METHODS catalog_from_string
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_variant.

    "! the argument of the STORE_DATA frontend action that writes val under
    "! prefix and key into the browser's local storage - composed as JSON:
    "! the action takes one argument and destructures it as TYPE, PREFIX,
    "! KEY and VALUE
    CLASS-METHODS storage_json
      IMPORTING
        prefix        TYPE clike
        key           TYPE clike
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS json_escape
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS /z2ui5/cl_cgui_variant IMPLEMENTATION.

  METHOD store.

    DATA temp35 TYPE /z2ui5/cl_utk_var_store=>ty_s_texts.
    CLEAR temp35.
    temp35-private = 'Variant &1 is a private variant of user &2'(009).
    temp35-protected = 'Variant &1 is protected by user &2'(010).
    result = /z2ui5/cl_utk_var_store=>factory(
        temp35 ).

  ENDMETHOD.

  METHOD values_get.

    result = /z2ui5/cl_utk_var_store=>values_of_object( app   = app
                                                       names = names ).

  ENDMETHOD.

  METHOD range_lines_get.

    result = /z2ui5/cl_utk_var_store=>values_of_range( name  = name
                                                      range = range ).

  ENDMETHOD.

  METHOD values_set.

    " the dynamic dates of the values resolved on today
    /z2ui5/cl_utk_var_store=>values_to_object( app    = app
                                              values = values ).

  ENDMETHOD.

  METHOD selection_table_get.

    FIELD-SYMBOLS <line> TYPE any.
    FIELD-SYMBOLS <comp> TYPE any.
    DATA ls_value TYPE ty_s_value.
        DATA temp36 TYPE /z2ui5/cl_utk_var_store=>ty_s_value-kind.

    LOOP AT table ASSIGNING <line>.
      CLEAR ls_value.
      UNASSIGN <comp>.
      ASSIGN COMPONENT `SELNAME` OF STRUCTURE <line> TO <comp>.
      IF <comp> IS NOT ASSIGNED OR <comp> IS INITIAL.
        UNASSIGN <comp>.
        CONTINUE.
      ENDIF.
      ls_value-name = to_upper( <comp> ).
      UNASSIGN <comp>.
      ASSIGN COMPONENT `KIND` OF STRUCTURE <line> TO <comp>.
      IF <comp> IS ASSIGNED.
        IF <comp> = cs_kind-parameter.
          temp36 = cs_kind-parameter.
        ELSE.
          temp36 = cs_kind-select_option.
        ENDIF.
        ls_value-kind = temp36.
      ENDIF.
      UNASSIGN <comp>.
      ASSIGN COMPONENT `SIGN` OF STRUCTURE <line> TO <comp>.
      IF <comp> IS ASSIGNED.
        ls_value-sign = <comp>.
      ENDIF.
      UNASSIGN <comp>.
      ASSIGN COMPONENT `OPTION` OF STRUCTURE <line> TO <comp>.
      IF <comp> IS ASSIGNED.
        ls_value-option = <comp>.
      ENDIF.
      UNASSIGN <comp>.
      ASSIGN COMPONENT `LOW` OF STRUCTURE <line> TO <comp>.
      IF <comp> IS ASSIGNED.
        ls_value-low = <comp>.
      ENDIF.
      UNASSIGN <comp>.
      ASSIGN COMPONENT `HIGH` OF STRUCTURE <line> TO <comp>.
      IF <comp> IS ASSIGNED.
        ls_value-high = <comp>.
      ENDIF.
      UNASSIGN <comp>.
      INSERT ls_value INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD values_to_text.

    DATA lv_part TYPE string.
    DATA lv_name TYPE string.

    DATA temp37 LIKE LINE OF values.
    DATA lr_value LIKE REF TO temp37.
      DATA lr_field TYPE REF TO /z2ui5/cl_cgui_selscreen=>ty_s_field.
    LOOP AT values REFERENCE INTO lr_value
         WHERE low IS NOT INITIAL OR high IS NOT INITIAL.
      lv_name = lr_value->name.
      READ TABLE fields REFERENCE INTO lr_field WITH KEY name = lr_value->name.
      IF sy-subrc = 0 AND lr_field->text IS NOT INITIAL.
        lv_name = lr_field->text.
      ENDIF.

      IF lr_value->high IS INITIAL.
        lv_part = |{ lv_name } { lr_value->option } { lr_value->low }|.
      ELSE.
        lv_part = |{ lv_name } { lr_value->option } { lr_value->low } - { lr_value->high }|.
      ENDIF.
      IF lr_value->kind = cs_kind-parameter.
        lv_part = |{ lv_name } = { lr_value->low }|.
      ELSEIF lr_value->sign = `E`.
        lv_part = |{ lv_part } (excl.)|.
      ENDIF.
      CONDENSE lv_part.

      IF result IS INITIAL.
        result = lv_part.
      ELSE.
        result = |{ result }, { lv_part }|.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD dynamic_date.

    " ui-kit resolves them - it knows a year (YEAR, YEAR-1) too, which is
    " no date
    DATA lv_value TYPE string.
    lv_value = /z2ui5/cl_utk_var_store=>dynamic_value( dynamic = dynamic
                                                            today   = today ).
    IF strlen( lv_value ) = 8.
      result = lv_value.
    ENDIF.

  ENDMETHOD.

  METHOD dynamic_values.

    DATA temp38 TYPE /z2ui5/cl_cgui_selscreen=>ty_t_value.
    DATA temp39 LIKE LINE OF temp38.
    DATA temp5 TYPE /z2ui5/cl_cgui_selscreen=>ty_s_value-text.
    DATA temp6 TYPE /z2ui5/cl_cgui_selscreen=>ty_s_value-text.
    DATA temp7 TYPE /z2ui5/cl_cgui_selscreen=>ty_s_value-text.
    DATA temp8 TYPE /z2ui5/cl_cgui_selscreen=>ty_s_value-text.
    DATA temp9 TYPE /z2ui5/cl_cgui_selscreen=>ty_s_value-text.
    DATA temp10 TYPE /z2ui5/cl_cgui_selscreen=>ty_s_value-text.
    DATA temp11 TYPE /z2ui5/cl_cgui_selscreen=>ty_s_value-text.
    DATA temp12 TYPE /z2ui5/cl_cgui_selscreen=>ty_s_value-text.
    CLEAR temp38.
    temp39-key = cs_dynamic-today.
    temp5 = 'Today'(001).
    temp39-text = temp5.
    INSERT temp39 INTO TABLE temp38.
    temp39-key = |{ cs_dynamic-today }-1|.
    temp6 = 'Yesterday'(002).
    temp39-text = temp6.
    INSERT temp39 INTO TABLE temp38.
    temp39-key = cs_dynamic-month_start.
    temp7 = 'First day of the month'(003).
    temp39-text = temp7.
    INSERT temp39 INTO TABLE temp38.
    temp39-key = cs_dynamic-month_end.
    temp8 = 'Last day of the month'(004).
    temp39-text = temp8.
    INSERT temp39 INTO TABLE temp38.
    temp39-key = cs_dynamic-prev_month_start.
    temp9 = 'First day of the previous month'(005).
    temp39-text = temp9.
    INSERT temp39 INTO TABLE temp38.
    temp39-key = cs_dynamic-prev_month_end.
    temp10 = 'Last day of the previous month'(006).
    temp39-text = temp10.
    INSERT temp39 INTO TABLE temp38.
    temp39-key = cs_dynamic-year_start.
    temp11 = 'First day of the year'(007).
    temp39-text = temp11.
    INSERT temp39 INTO TABLE temp38.
    temp39-key = cs_dynamic-year_end.
    temp12 = 'Last day of the year'(008).
    temp39-text = temp12.
    INSERT temp39 INTO TABLE temp38.
    result = temp38.

  ENDMETHOD.

  METHOD catalog_to_string.

    CALL TRANSFORMATION id SOURCE variants = variants RESULT XML result.

  ENDMETHOD.

  METHOD catalog_from_string.

    IF val IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        CALL TRANSFORMATION id SOURCE XML val RESULT variants = result.
      CATCH cx_root.
        CLEAR result.
    ENDTRY.

  ENDMETHOD.

  METHOD storage_json.

    result = |\{"TYPE":"local","PREFIX":"{ json_escape( |{ prefix }| ) }",| &&
             |"KEY":"{ json_escape( |{ key }| ) }","VALUE":"{ json_escape( val ) }"\}|.

  ENDMETHOD.

  METHOD json_escape.

    result = /z2ui5/cl_utk_util_context=>c_escape_json( val ).

  ENDMETHOD.

ENDCLASS.
