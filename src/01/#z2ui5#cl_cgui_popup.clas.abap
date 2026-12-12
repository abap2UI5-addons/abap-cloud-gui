"! The popups of a report - POPUP_TO_DECIDE, POPUP_TO_CONFIRM and
"! POPUP_GET_VALUES are ui-kit's popup apps z2ui5_cl_utk_pop_decide,
"! _confirm and _values. This class creates them with the texts of this
"! addon (translated in its text pool) and the event the report waits for,
"! and keeps the public types the report's methods and the classes
"! report2UI5 writes name: the fields of popup_get_values( ) (ty_t_field,
"! ty_t_listbox, cs_kind - ui-kit's), the answer of popup_answer( )
"! (cs_answer), the line of POPUP_TO_DECIDE_LIST (ty_s_spopli) and the
"! answer of the transport request popup (transport( ), ty_s_transport);
"! file( ) is ui-kit's upload, z2ui5_cl_utk_pop_file_ul:
"!   client->nav_app_call( z2ui5_cl_cgui_popup=>decide(
"!       question = `Save the changes?`
"!       options  = VALUE #( ( `Save` ) ( `Discard` ) )
"!       event    = `DECIDED` ) ).
"!   ...
"!   DATA(lv_answer) = CAST z2ui5_cl_utk_pop_decide( client->get_app_prev( ) )->result( ).
"! decide( ) answers with the number of the button (`1`, `2`, ...) or
"! cs_answer-cancel and leaves with event either way; get_values( ) leaves
"! with event on OK and on Cancel; confirm( ) with event on OK and with
"! event_cancel on Cancel.
CLASS /z2ui5/cl_cgui_popup DEFINITION PUBLIC FINAL CREATE PRIVATE.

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
    TYPES ty_s_field TYPE /z2ui5/cl_utk_pop_values=>ty_s_field.
    TYPES ty_t_field TYPE /z2ui5/cl_utk_pop_values=>ty_t_field.

    "! the values of the listbox of field name
    TYPES ty_t_listbox TYPE /z2ui5/cl_utk_pop_values=>ty_t_listbox.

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
        VALUE(result) TYPE REF TO /z2ui5/cl_utk_pop_decide.

    CLASS-METHODS get_values
      IMPORTING
        fields        TYPE ty_t_field
        title         TYPE clike        OPTIONAL
        text          TYPE clike        OPTIONAL
        listbox       TYPE ty_t_listbox OPTIONAL
        event         TYPE clike        OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_utk_pop_values.

    CLASS-METHODS confirm
      IMPORTING
        question      TYPE clike
        title         TYPE clike OPTIONAL
        event         TYPE clike OPTIONAL
        event_cancel  TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_utk_pop_confirm.

    TYPES:
      "! the answer of the transport request popup - confirmed: a request
      "! picked or local (no transport wanted)
      BEGIN OF ty_s_transport,
        confirmed TYPE abap_bool,
        local     TYPE abap_bool,
        transport TYPE string,
        task      TYPE string,
      END OF ty_s_transport.

    "! the transport request popup - the modifiable requests of the user
    "! with a task of the user (none on ABAP Cloud), or No Transport; it
    "! leaves with event after a pick, No Transport and Cancel
    CLASS-METHODS transport
      IMPORTING
        title         TYPE clike OPTIONAL
        event         TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_utk_pop_show_tr.

    "! the file upload - filter is the file filter of SAP GUI
    "! (`CSV (*.csv)|*.csv|`); without event the popup leaves with none
    CLASS-METHODS file
      IMPORTING
        title         TYPE clike     OPTIONAL
        multiple      TYPE abap_bool DEFAULT abap_false
        filter        TYPE clike     OPTIONAL
        event         TYPE clike     OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_utk_pop_file_ul.

    "! value selection - a hit list to pick one row or several from: ui-kit's
    "! z2ui5_cl_utk_pop_select; event / event_cancel - what it leaves with
    "! after a pick and after Cancel (none when empty)
    CLASS-METHODS select
      IMPORTING
        tab           TYPE STANDARD TABLE
        title         TYPE clike     OPTIONAL
        multiselect   TYPE abap_bool DEFAULT abap_false
        event         TYPE clike     OPTIONAL
        event_cancel  TYPE clike     OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_utk_pop_select.

    "! the multiple selection of a select-option: ui-kit's
    "! z2ui5_cl_utk_pop_range with this addon's texts
    CLASS-METHODS range
      IMPORTING
        rows          TYPE /z2ui5/cl_utk_pop_range=>ty_t_row     OPTIONAL
        setting       TYPE /z2ui5/cl_utk_pop_range=>ty_s_setting OPTIONAL
        error         TYPE clike                                OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_utk_pop_range.

    "! the texts of the multiple selection - its messages for
    "! z2ui5_cl_utk_pop_range=>rows_to_range( texts = )
    CLASS-METHODS range_texts
      RETURNING
        VALUE(result) TYPE /z2ui5/cl_utk_pop_range=>ty_s_texts.

    "! the answer of transport( )
    CLASS-METHODS transport_result
      IMPORTING
        popup         TYPE REF TO /z2ui5/if_app
      RETURNING
        VALUE(result) TYPE ty_s_transport.

    "! the answer of a popup of this class as popup_answer( ) has it -
    "! the number of the button of decide( ), cs_answer-ok for OK of
    "! get_values( ) and confirm( ), else cs_answer-cancel
    CLASS-METHODS answer
      IMPORTING
        popup         TYPE REF TO /z2ui5/if_app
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


CLASS /z2ui5/cl_cgui_popup IMPLEMENTATION.

  METHOD decide.

    DATA temp1 TYPE string.
    DATA lv_title LIKE temp1.
    DATA temp2 TYPE string.
    DATA temp3 TYPE string.
    DATA temp4 TYPE string.
    DATA temp5 TYPE string.
    temp1 = title.
    lv_title = temp1.
    IF lv_title IS INITIAL.
      lv_title = 'Decide'(001).
    ENDIF.
    " the caller reads the answer: Cancel leaves with the same event
    temp2 = question.
    temp3 = 'Cancel'(005).
    temp4 = event.
    temp5 = event.
    result = /z2ui5/cl_utk_pop_decide=>factory( i_question_text      = temp2
                                               i_options            = options
                                               i_title              = lv_title
                                               i_icon               = ``
                                               i_cancel             = cancel
                                               i_button_text_cancel = temp3
                                               i_event_decided      = temp4
                                               i_event_cancel       = temp5 ).

  ENDMETHOD.

  METHOD get_values.

    DATA temp3 TYPE string.
    DATA lv_title LIKE temp3.
    DATA temp4 TYPE string.
    DATA temp5 TYPE string.
    DATA temp6 TYPE string.
    DATA temp7 TYPE string.
    DATA temp1 TYPE string.
    DATA temp2 TYPE string.
    temp3 = title.
    lv_title = temp3.
    IF lv_title IS INITIAL.
      lv_title = 'Enter Values'(002).
    ENDIF.
    temp4 = text.
    temp5 = 'OK'(004).
    temp6 = 'Cancel'(005).
    temp7 = 'Fill in the required field &1'(003).
    temp1 = event.
    temp2 = event.
    result = /z2ui5/cl_utk_pop_values=>factory( i_fields              = fields
                                               i_title               = lv_title
                                               i_text                = temp4
                                               i_listbox             = listbox
                                               i_button_text_confirm = temp5
                                               i_button_text_cancel  = temp6
                                               i_text_required       = temp7
                                               i_event_confirm       = temp1
                                               i_event_cancel        = temp2 ).

  ENDMETHOD.

  METHOD confirm.

    DATA temp5 TYPE string.
    DATA lv_title LIKE temp5.
    DATA temp6 TYPE string.
    DATA temp7 TYPE string.
    DATA temp8 TYPE string.
    DATA temp9 TYPE string.
    DATA temp2 TYPE string.
    temp5 = title.
    lv_title = temp5.
    IF lv_title IS INITIAL.
      lv_title = 'Confirm'(006).
    ENDIF.
    temp6 = question.
    temp7 = 'OK'(004).
    temp8 = 'Cancel'(005).
    temp9 = event.
    temp2 = event_cancel.
    result = /z2ui5/cl_utk_pop_confirm=>factory( i_question_text       = temp6
                                                i_title               = lv_title
                                                i_icon                = ``
                                                i_button_text_confirm = temp7
                                                i_button_text_cancel  = temp8
                                                i_event_confirm       = temp9
                                                i_event_cancel        = temp2 ).

  ENDMETHOD.

  METHOD transport.

    DATA temp7 TYPE string.
    DATA lv_title LIKE temp7.
    DATA temp8 TYPE string.
    DATA temp9 TYPE string.
    DATA temp10 TYPE string.
    DATA temp11 TYPE string.
    DATA temp3 TYPE string.
    DATA temp4 TYPE string.
    DATA temp1 TYPE string.
    DATA temp2 TYPE string.
    DATA temp5 TYPE string.
    DATA temp6 TYPE string.
    temp7 = title.
    lv_title = temp7.
    IF lv_title IS INITIAL.
      lv_title = 'Transport Request'(007).
    ENDIF.
    temp8 = event.
    temp9 = event.
    temp10 = 'Select'(008).
    temp11 = 'No Transport'(009).
    temp3 = 'Cancel'(005).
    temp4 = 'No modifiable transport request of yours'(010).
    temp1 = 'Select a transport request'(011).
    temp2 = 'Request'(012).
    temp5 = 'Task'(013).
    temp6 = 'Description'(014).
    result = /z2ui5/cl_utk_pop_show_tr=>factory( i_title              = lv_title
                                                i_event_confirm      = temp8
                                                i_event_cancel       = temp9
                                                i_button_text_select = temp10
                                                i_button_text_local  = temp11
                                                i_button_text_cancel = temp3
                                                i_text_no_data       = temp4
                                                i_text_select        = temp1
                                                i_text_request       = temp2
                                                i_text_task          = temp5
                                                i_text_description   = temp6 ).

  ENDMETHOD.

  METHOD file.

    DATA temp9 TYPE string.
    DATA lv_title LIKE temp9.
    DATA temp10 TYPE string.
    DATA temp11 TYPE string.
    DATA temp12 TYPE string.
    DATA temp13 TYPE string.
    DATA temp4 TYPE string.
    DATA temp5 TYPE string.
    temp9 = title.
    lv_title = temp9.
    IF lv_title IS INITIAL.
      lv_title = 'Upload File'(015).
    ENDIF.
    temp10 = 'OK'(004).
    temp11 = 'Cancel'(005).
    temp12 = 'Choose a file'(016).
    temp13 = filter.
    temp4 = event.
    temp5 = event.
    result = /z2ui5/cl_utk_pop_file_ul=>factory( i_text                = ``
                                                i_title               = lv_title
                                                i_button_text_confirm = temp10
                                                i_button_text_cancel  = temp11
                                                i_placeholder         = temp12
                                                i_multiple            = multiple
                                                i_filter              = temp13
                                                i_event_confirm       = temp4
                                                i_event_cancel        = temp5 ).

  ENDMETHOD.

  METHOD select.

    DATA temp11 TYPE string.
    DATA lv_title LIKE temp11.
      DATA temp12 TYPE string.
    DATA temp13 TYPE string.
    DATA temp14 TYPE string.
    temp11 = title.
    lv_title = temp11.
    IF lv_title IS INITIAL.
      IF multiselect = abap_true.
        temp12 = 'Select Values'(017).
      ELSE.
        temp12 = 'Select a Value'(018).
      ENDIF.
      lv_title = temp12.
    ENDIF.
    temp13 = event.
    temp14 = event_cancel.
    result = /z2ui5/cl_utk_pop_select=>factory( i_tab             = tab
                                               i_title           = lv_title
                                               i_multiselect     = multiselect
                                               i_event_confirmed = temp13
                                               i_event_canceled  = temp14 ).

  ENDMETHOD.

  METHOD range.

    result = /z2ui5/cl_utk_pop_range=>factory( rows    = rows
                                              setting = setting
                                              error   = error
                                              texts   = range_texts( ) ).

  ENDMETHOD.

  METHOD range_texts.

    result-title = 'Multiple Selection'(019).
    result-include = 'Include'(020).
    result-exclude = 'Exclude'(021).
    result-add = 'Add'(022).
    result-pick_values = 'Pick values'(023).
    result-paste = 'Insert from clipboard'(024).
    result-delete_all = 'Delete all'(025).
    result-delete_line = 'Delete line'(026).
    result-selection = 'Selection'(027).
    result-option = 'Option'(028).
    result-from = 'From'(029).
    result-to = 'To'(030).
    result-take_over = 'Take over'(031).
    result-paste_placeholder = 'Paste values, one per line'(032).
    result-ok = 'OK'(004).
    result-cancel = 'Cancel'(005).
    result-invalid_value = 'Line &1: enter a valid value'(033).
    result-low_above_high = 'Line &1: the lower limit is greater than the upper limit'(034).
    result-no_data = 'No conditions'(035).
    result-eq = 'equal to'(036).
    result-ne = 'not equal to'(037).
    result-gt = 'greater than'(038).
    result-ge = 'greater than or equal to'(039).
    result-lt = 'less than'(040).
    result-le = 'less than or equal to'(041).
    result-bt = 'between'(042).
    result-nb = 'not between'(043).
    result-cp = 'pattern'(044).
    result-np = 'not pattern'(045).

  ENDMETHOD.

  METHOD transport_result.

    DATA lo_popup TYPE REF TO /z2ui5/cl_utk_pop_show_tr.
    DATA temp15 TYPE string.
    DATA temp16 TYPE string.

    TRY.
        lo_popup ?= popup.
      CATCH cx_sy_move_cast_error.
        RETURN.
    ENDTRY.
    CLEAR result.
    result-confirmed = lo_popup->check_confirmed( ).
    result-local = lo_popup->ms_transport-locl.
    temp15 = lo_popup->ms_transport-transport.
    result-transport = condense( temp15 ).
    temp16 = lo_popup->ms_transport-task.
    result-task = condense( temp16 ).

  ENDMETHOD.

  METHOD answer.

    DATA lo_decide  TYPE REF TO /z2ui5/cl_utk_pop_decide.
    DATA lo_confirm TYPE REF TO /z2ui5/cl_utk_pop_confirm.
    DATA lo_values  TYPE REF TO /z2ui5/cl_utk_pop_values.

    " decide( ) answers the number of its button, confirm( ) and
    " get_values( ) OK or Cancel
    result = cs_answer-cancel.
    IF popup IS NOT BOUND.
      RETURN.
    ENDIF.
    TRY.
        lo_decide ?= popup.
        result = lo_decide->result( ).
        RETURN.
      CATCH cx_sy_move_cast_error ##NO_HANDLER.
        " another popup
    ENDTRY.
    TRY.
        lo_confirm ?= popup.
        IF lo_confirm->check_confirmed( ) = abap_true.
          result = cs_answer-ok.
        ENDIF.
        RETURN.
      CATCH cx_sy_move_cast_error ##NO_HANDLER.
        " another popup
    ENDTRY.
    TRY.
        lo_values ?= popup.
        IF lo_values->check_confirmed( ) = abap_true.
          result = cs_answer-ok.
        ENDIF.
      CATCH cx_sy_move_cast_error ##NO_HANDLER.
        " no popup of this class
    ENDTRY.

  ENDMETHOD.

  METHOD field_keys.

    DATA lv_name TYPE string.
    DATA lr_field TYPE REF TO /z2ui5/cl_utk_pop_values=>ty_s_field.
    lv_name = to_upper( name ).
    READ TABLE fields REFERENCE INTO lr_field WITH KEY name = lv_name.
    IF sy-subrc = 0.
      result = lr_field->keys.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
