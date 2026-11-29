"! The popups of a report - POPUP_TO_DECIDE, POPUP_TO_CONFIRM and
"! POPUP_GET_VALUES are ui-kit's popup apps z2ui5_cl_gui_pop_decide,
"! _confirm and _values. This class creates them with the texts of this
"! addon (translated in its text pool) and the event the report waits for,
"! and keeps the public types the report's methods and the classes
"! report2UI5 writes name: the fields of popup_get_values( ) (ty_t_field,
"! ty_t_listbox, cs_kind - ui-kit's), the answer of popup_answer( )
"! (cs_answer) and the line of POPUP_TO_DECIDE_LIST (ty_s_spopli):
"!   client->nav_app_call( z2ui5_cl_cgui_popup=>decide(
"!       question = `Save the changes?`
"!       options  = VALUE #( ( `Save` ) ( `Discard` ) )
"!       event    = `DECIDED` ) ).
"!   ...
"!   DATA(lv_answer) = CAST z2ui5_cl_gui_pop_decide( client->get_app_prev( ) )->result( ).
"! decide( ) answers with the number of the button (`1`, `2`, ...) or
"! cs_answer-cancel and leaves with event either way; get_values( ) leaves
"! with event on OK and on Cancel; confirm( ) with event on OK and with
"! event_cancel on Cancel.
CLASS z2ui5_cl_cgui_popup DEFINITION PUBLIC FINAL CREATE PRIVATE.

  PUBLIC SECTION.

    CONSTANTS:
      BEGIN OF cs_kind,
        input    TYPE string VALUE `INPUT`,
        date     TYPE string VALUE `DATE`,
        checkbox TYPE string VALUE `CHECKBOX`,
        listbox  TYPE string VALUE `LISTBOX`,
        multi    TYPE string VALUE `MULTI`,
      END OF cs_kind.

    CONSTANTS:
      BEGIN OF cs_answer,
        cancel TYPE string VALUE `A`,
        ok     TYPE string VALUE `1`,
      END OF cs_answer.

    "! a field of popup_get_values( ): value is the text of an input, a date
    "! as yyyyMMdd, the key of a listbox; flag the value of a checkbox; keys
    "! the keys picked in a multi listbox (cs_kind-multi)
    TYPES ty_s_field TYPE z2ui5_cl_gui_pop_values=>ty_s_field.
    TYPES ty_t_field TYPE z2ui5_cl_gui_pop_values=>ty_t_field.

    "! the values of the listbox of field name
    TYPES ty_t_listbox TYPE z2ui5_cl_gui_pop_values=>ty_t_listbox.

    TYPES:
      "! a line of POPUP_TO_DECIDE_LIST - SPOPLI of the classic; ABAP Cloud
      "! has not the DDIC type
      BEGIN OF ty_s_spopli,
        selflag   TYPE c LENGTH 1,
        varoption TYPE c LENGTH 65,
        inactive  TYPE c LENGTH 1,
        hide      TYPE c LENGTH 1,
      END OF ty_s_spopli.

    CLASS-METHODS decide
      IMPORTING
        question      TYPE clike
        options       TYPE string_table
        title         TYPE clike     OPTIONAL
        event         TYPE clike     OPTIONAL
        cancel        TYPE abap_bool DEFAULT abap_true
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_cl_gui_pop_decide.

    CLASS-METHODS get_values
      IMPORTING
        fields        TYPE ty_t_field
        title         TYPE clike        OPTIONAL
        text          TYPE clike        OPTIONAL
        listbox       TYPE ty_t_listbox OPTIONAL
        event         TYPE clike        OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_cl_gui_pop_values.

    CLASS-METHODS confirm
      IMPORTING
        question      TYPE clike
        title         TYPE clike OPTIONAL
        event         TYPE clike OPTIONAL
        event_cancel  TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_cl_gui_pop_confirm.

    "! the answer of a popup of this class as popup_answer( ) has it -
    "! the number of the button of decide( ), cs_answer-ok for OK of
    "! get_values( ) and confirm( ), else cs_answer-cancel
    CLASS-METHODS answer
      IMPORTING
        popup         TYPE REF TO z2ui5_if_app
      RETURNING
        VALUE(result) TYPE string.

    "! the keys picked in the multi listbox name of the fields of a
    "! popup_get_values( ) answered
    CLASS-METHODS field_keys
      IMPORTING
        fields        TYPE ty_t_field
        name          TYPE clike
      RETURNING
        VALUE(result) TYPE string_table.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS z2ui5_cl_cgui_popup IMPLEMENTATION.

  METHOD decide.

    DATA(lv_title) = CONV string( title ).
    IF lv_title IS INITIAL.
      lv_title = 'Decide'(001).
    ENDIF.
    " the caller reads the answer: Cancel leaves with the same event
    result = z2ui5_cl_gui_pop_decide=>factory( i_question_text      = CONV #( question )
                                               i_options            = options
                                               i_title              = lv_title
                                               i_icon               = ``
                                               i_cancel             = cancel
                                               i_button_text_cancel = CONV #( 'Cancel'(005) )
                                               i_event_decided      = CONV #( event )
                                               i_event_cancel       = CONV #( event ) ).

  ENDMETHOD.

  METHOD get_values.

    DATA(lv_title) = CONV string( title ).
    IF lv_title IS INITIAL.
      lv_title = 'Enter Values'(002).
    ENDIF.
    result = z2ui5_cl_gui_pop_values=>factory( i_fields              = fields
                                               i_title               = lv_title
                                               i_text                = CONV #( text )
                                               i_listbox             = listbox
                                               i_button_text_confirm = CONV #( 'OK'(004) )
                                               i_button_text_cancel  = CONV #( 'Cancel'(005) )
                                               i_text_required       = CONV #( 'Fill in the required field &1'(003) )
                                               i_event_confirm       = CONV #( event )
                                               i_event_cancel        = CONV #( event ) ).

  ENDMETHOD.

  METHOD confirm.

    DATA(lv_title) = CONV string( title ).
    IF lv_title IS INITIAL.
      lv_title = 'Confirm'(006).
    ENDIF.
    result = z2ui5_cl_gui_pop_confirm=>factory( i_question_text       = CONV #( question )
                                                i_title               = lv_title
                                                i_icon                = ``
                                                i_button_text_confirm = CONV #( 'OK'(004) )
                                                i_button_text_cancel  = CONV #( 'Cancel'(005) )
                                                i_event_confirm       = CONV #( event )
                                                i_event_cancel        = CONV #( event_cancel ) ).

  ENDMETHOD.

  METHOD answer.

    DATA lo_result TYPE REF TO z2ui5_if_gui_pop_result.

    result = cs_answer-cancel.
    TRY.
        lo_result ?= popup.
      CATCH cx_sy_move_cast_error.
        RETURN.
    ENDTRY.
    IF lo_result->check_confirmed( ) = abap_false.
      RETURN.
    ENDIF.
    " decide( ) answers the number of its button, the others none
    result = lo_result->value_string( ).
    IF result IS INITIAL OR result CN `0123456789`.
      result = cs_answer-ok.
    ENDIF.

  ENDMETHOD.

  METHOD field_keys.

    DATA(lv_name) = to_upper( name ).
    READ TABLE fields REFERENCE INTO DATA(lr_field) WITH KEY name = lv_name.
    IF sy-subrc = 0.
      result = lr_field->keys.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
