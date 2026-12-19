"! The classic layer of the report runtime - what only a classic report
"! has, on top of z2ui5_cl_cgui_report: the dynpros (call_screen( ),
"! dynpro_screen / _pbo / _pai( ), leave_to_screen( ), subscreens and table
"! controls), call_selection_screen( ), the list read back (read_list( ),
"! get_cursor( ), lisel( ), lsind( ), format( )), set_pf_status( ),
"! window( ), SAP memory (set_parameter_id( ) / get_parameter_id( )), the
"! command field, the application log, and the event blocks
"!   end_of_page, top_of_page_line_selection
"!   at_selection_screen_on_block / _radio / _end_of / _exit
"!   at_gui_event, at_roundtrip_start
"! report2UI5 writes every converted report against this class. A report
"! written by hand inherits from z2ui5_cl_cgui_report and from this class
"! only when it needs one of these methods.
"! The engine is z2ui5_cl_cgui_report's: where it reaches into this layer
"! it calls one of its cgui_*( ) hooks, which this class redefines FINAL and
"! hands on to the event block of the classic name.
CLASS /z2ui5/cl_cgui_classic DEFINITION PUBLIC INHERITING FROM /z2ui5/cl_cgui_report ABSTRACT CREATE PUBLIC.

  PUBLIC SECTION.
    "! the command field of the SAP GUI is part of a classic report -
    "! set_command_field( abap_false ) in initialization( ) takes it away
    METHODS constructor.

  PROTECTED SECTION.
    "! END-OF-PAGE - the page footer of the list: what is written here ends
    "! every page, &PAGE& in it is the page number. With set_line_count( )
    "! the pages break after so many lines
    METHODS end_of_page.

    "! AT SELECTION-SCREEN ON BLOCK - after Execute, once for every block
    "! named in block_begin( ); a message( ) of type E stops the run
    METHODS at_selection_screen_on_block
      IMPORTING
        block TYPE string.

    "! AT SELECTION-SCREEN ON RADIOBUTTON GROUP - after Execute, once for
    "! every group; a message( ) of type E stops at its first button
    METHODS at_selection_screen_on_radio
      IMPORTING
        group TYPE string.

    "! AT SELECTION-SCREEN ON END OF - the multiple selection of a
    "! select-option was left with OK; a message( ) of type E opens it again
    METHODS at_selection_screen_on_end_of
      IMPORTING
        field TYPE string.

    "! AT SELECTION-SCREEN ON EXIT-COMMAND - Back on the selection screen or
    "! Cancel on a popup screen, before it is left. Nothing is checked; an
    "! error message keeps the screen
    METHODS at_selection_screen_on_exit
      IMPORTING
        ucomm TYPE string.

    "! TOP-OF-PAGE DURING LINE-SELECTION - the header of a secondary list
    METHODS top_of_page_line_selection.

    "! the layout of selection screen dynnr, called by
    "! call_selection_screen( ) - the counterpart of SELECTION-SCREEN BEGIN
    "! OF SCREEN dynnr AS WINDOW
    METHODS selection_screen_dynnr
      IMPORTING
        dynnr  TYPE string
        screen TYPE REF TO /z2ui5/cl_cgui_selscreen.

    "! after call_selection_screen( ) - subrc 0 when the user confirmed,
    "! 4 when he cancelled, as sy-subrc after CALL SELECTION-SCREEN
    METHODS after_call_selection_screen
      IMPORTING
        dynnr TYPE string
        subrc TYPE i.

    "! the fields of dynpro dynnr, written onto screen like the selection
    "! screen - report2UI5 writes it from the screen of the .prog.xml
    METHODS dynpro_screen
      IMPORTING
        dynnr  TYPE string
        screen TYPE REF TO /z2ui5/cl_cgui_selscreen.

    "! PROCESS BEFORE OUTPUT of dynpro dynnr - before it shows, every time;
    "! current_screen( ) is its screen (LOOP AT SCREEN)
    METHODS dynpro_pbo
      IMPORTING
        dynnr TYPE string.

    "! PROCESS AFTER INPUT of dynpro dynnr - for every function: a push
    "! button, a function of the status, Back (`BACK`), Enter (empty)
    METHODS dynpro_pai
      IMPORTING
        dynnr TYPE string
        ucomm TYPE string.

    "! an event of a SAP GUI control, before its handlers run (SET HANDLER)
    METHODS at_gui_event.

    "! the start of every roundtrip, before any event - where the report
    "! hands itself to its local classes (lcl_r2c=>app = me), once instead
    "! of in every event method
    METHODS at_roundtrip_start.

    "! after call_screen( ) - when the dynpro was left with
    "! leave_to_screen( `0` ): what followed CALL SCREEN in the report;
    "! dynnr is the screen call_screen( ) called, whichever screen SET
    "! SCREEN went on to after it
    METHODS after_call_screen
      IMPORTING
        dynnr TYPE string.

    "! SY-LSIND - 0 for the basic list, 1 for the first secondary list, ...
    METHODS lsind
      RETURNING
        VALUE(result) TYPE i.

    "! what the command field does with a command - the event of the field
    METHODS okcode_execute
      IMPORTING
        val TYPE clike.

    "! GET CURSOR FIELD ... VALUE ... LINE ... OFFSET - in
    "! at_line_selection( ): the field clicked (its name( ) of the WRITE, the
    "! column of the ALV), its value, line and column
    METHODS get_cursor
      RETURNING
        VALUE(result) TYPE ty_s_cgui_cursor.

    "! CALL SUBSCREEN area INCLUDING sy-repid dynnr in the PBO of a dynpro -
    "! the subscreen dynnr shows in area (z2ui5_cl_cgui_selscreen=>
    "! subscreen( )), its PBO runs now
    METHODS call_subscreen
      IMPORTING
        area  TYPE clike
        dynnr TYPE clike.

    "! CALL SUBSCREEN area in the PAI of a dynpro - the PAI of the subscreen
    "! the PBO called into area
    METHODS call_subscreen_pai
      IMPORTING
        area  TYPE clike
        ucomm TYPE string.

    "! LOOP WITH CONTROL name in the PBO of a dynpro, before its first line:
    "! the table control shows the lines handed over by tablecontrol_row( )
    METHODS tablecontrol_begin
      IMPORTING
        name TYPE clike.

    "! a line of the table control name in the PBO loop - the values of its
    "! columns in their order, after the modules of the loop ran
    METHODS tablecontrol_row
      IMPORTING
        name   TYPE clike
        values TYPE string_table.

    "! LOOP WITH CONTROL name in the PAI: the lines the table control
    "! showed
    METHODS tablecontrol_count
      IMPORTING
        name          TYPE clike
      RETURNING
        VALUE(result) TYPE i.

    "! the value of column col of line row of the table control name as
    "! the user left it - into its field before the modules of the PAI loop
    METHODS tablecontrol_cell
      IMPORTING
        name          TYPE clike
        row           TYPE i
        col           TYPE i
      RETURNING
        VALUE(result) TYPE string.

    "! SET PF-STATUS - the functions of the toolbar of the output; each
    "! arrives in at_user_command( ) with its name. shortcuts are the
    "! function keys of the status, excluding the functions left out
    "! (SET PF-STATUS ... EXCLUDING) - a table of names of any character type
    METHODS set_pf_status
      IMPORTING
        functions TYPE /z2ui5/cl_cgui_alv=>ty_t_function
        excluding TYPE ANY TABLE   OPTIONAL
        shortcuts TYPE ty_t_shortcut OPTIONAL.

    "! CALL SCREEN dynnr - the dynpro of dynpro_screen( ) shows, its PBO
    "! before, its PAI for every function; the statements after CALL SCREEN
    "! belong into after_call_screen( ), which runs when it is left
    "! owner is another report class whose dynpro it is - the screen of a
    "! function group or another program: it shows with the PBO and PAI of
    "! owner, and when its last dynpro is left (SET SCREEN 0) the caller
    "! goes on in after_call_screen( ), the attributes of owner as the
    "! dynpro left them
    METHODS call_screen
      IMPORTING
        dynnr TYPE clike
        owner TYPE REF TO /z2ui5/cl_cgui_report OPTIONAL.

    "! SET SCREEN dynnr - the next screen after the PAI; `0` returns to the
    "! screen of CALL SCREEN
    METHODS set_screen
      IMPORTING
        dynnr TYPE clike.

    "! LEAVE TO SCREEN dynnr - SET SCREEN and LEAVE SCREEN at once
    METHODS leave_to_screen
      IMPORTING
        dynnr TYPE clike.

    "! LEAVE SCREEN - the PAI ends, the next screen shows
    METHODS leave_screen.

    "! whether the PAI left the dynpro, or an error message stopped it -
    "! its modules after that do not run
    METHODS screen_left
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! in at_value_request( ): the part of a select-option F4 is asked for -
    "! cs_part-high for ON VALUE-REQUEST FOR s-high, LOW otherwise
    METHODS value_request_part
      RETURNING
        VALUE(result) TYPE string.

    "! sy-lsind = n in at_line_selection( ) - the list it writes becomes
    "! level n: the levels above n - 1 are dropped, so Back returns to level
    "! n - 1 (0 replaces the basic list). n above the current level is ignored
    METHODS set_lsind
      IMPORTING
        val TYPE i.

    "! SET PARAMETER ID - kept in the browser's local storage for every
    "! report (there is no SAP memory on ABAP Cloud)
    METHODS set_parameter_id
      IMPORTING
        id    TYPE clike
        value TYPE any.

    "! GET PARAMETER ID - the user's parameter (SU3), else the customizing
    "! parameter of the installation (SPRO), else its system parameter
    "! (set_system_parameters( ))
    METHODS get_parameter_id
      IMPORTING
        id            TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! the system parameters of the installation - what GET PARAMETER ID
    "! answers for an ID that neither the user nor the customizing sets.
    "! Given in code, the same for every user: set them in initialization( )
    "! (or in a common superclass of the installation's reports)
    METHODS set_system_parameters
      IMPORTING
        values TYPE /z2ui5/if_client=>ty_t_name_value.

    "! the command field in the page header, as in the SAP GUI: a
    "! transaction of the catalog, /nCODE and /oCODE (a new browser tab),
    "! /n and /o alone for this report, else an OK code. It is on in a
    "! classic report; abap_false in initialization( ) takes it away
    METHODS set_command_field
      IMPORTING
        val TYPE abap_bool DEFAULT abap_true.

    "! the application log of the report: every message( ) - MESSAGE,
    "! _msg( ) - goes into it as well; the installation's adapter writes it
    "! to BAL, cl_bali_log or the ABAP Logger
    METHODS set_log
      IMPORTING
        val TYPE REF TO /z2ui5/if_cgui_log.

    "! the messages of a log into the message popover of this roundtrip -
    "! an application log as its source; they do not stop the run
    METHODS messages_from_log
      IMPORTING
        log TYPE REF TO /z2ui5/if_cgui_log.

    "! a log as a popup to read - the type and the text of every message,
    "! as SLG1 shows it
    METHODS log_display
      IMPORTING
        log   TYPE REF TO /z2ui5/if_cgui_log
        title TYPE clike OPTIONAL.

    "! the classic restart after the list: Back from the output gives the
    "! global data of the report - its own public attributes - the values
    "! they had after initialization( ), which runs again; the fields of the
    "! selection screen keep their input. On by default - off for a report
    "! that keeps its data from one run to the next
    METHODS set_fresh_start
      IMPORTING
        val TYPE abap_bool DEFAULT abap_true.

    "! FORMAT - the defaults of the WRITEs that follow, see
    "! z2ui5_cl_cgui_list=>format( )
    METHODS format
      IMPORTING
        color         TYPE clike     OPTIONAL
        intensified   TYPE abap_bool OPTIONAL
        inverse       TYPE abap_bool OPTIONAL
        hotspot       TYPE abap_bool OPTIONAL
        input         TYPE abap_bool OPTIONAL
        reset         TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_cgui_list.

    "! SY-LISEL - in at_line_selection( ): the line clicked, as text
    METHODS lisel
      RETURNING
        VALUE(result) TYPE string.

    "! SET CURSOR FIELD - the selection screen opens with the cursor in
    "! field name (in at_selection_screen_output( ) or before)
    METHODS set_cursor_field
      IMPORTING
        name TYPE clike.

    "! RS_SET_SELSCREEN_STATUS - switch off standard functions of the
    "! selection screen: cs_ucomm-execute, variant_get, variant_save,
    "! variant_delete, link_copy
    METHODS set_selscreen_status
      IMPORTING
        excluding TYPE string_table.

    "! the list READ LINE and MODIFY LINE work on - in at_line_selection( )
    "! the one clicked (what list( ) writes there is the next level), else
    "! the list of list( )
    METHODS read_list
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_cgui_list.

    "! POPUP_TO_DECIDE_LIST with its SPOPLI table: every VAROPTION one option
    "! of popup_to_decide( ) - the answer is the number of the line, `A` for
    "! cancel, as the classic one; a line with HIDE or INACTIVE is no option
    METHODS popup_to_decide_list
      IMPORTING
        question TYPE clike
        list     TYPE STANDARD TABLE
        ucomm    TYPE clike OPTIONAL
        title    TYPE clike OPTIONAL
        then     TYPE clike OPTIONAL.

    "! POPUP_GET_VALUES with its SVAL table: fieldname is the name, fieldtext
    "! the label (the field name when empty), value the start value,
    "! field_obl marks a required field - popup_get_values( ) with them
    METHODS popup_get_values_sval
      IMPORTING
        sval  TYPE STANDARD TABLE
        ucomm TYPE clike OPTIONAL
        title TYPE clike OPTIONAL
        text  TYPE clike OPTIONAL
        then  TYPE clike OPTIONAL.

    "! what the user entered in the last popup_get_values_sval( ), written
    "! back into the SVAL table by fieldname - an empty table is filled
    "! with one line per field (fieldname, fieldtext, value)
    METHODS popup_values_sval
      CHANGING
        sval TYPE STANDARD TABLE.

    "! VRM_SET_VALUES - the values of the listbox of field name
    METHODS vrm_set_values
      IMPORTING
        name   TYPE clike
        values TYPE /z2ui5/cl_cgui_selscreen=>ty_t_value.

    "! the selection screen LOOP AT SCREEN changes outside of
    "! at_selection_screen_output( screen ) - in a FORM or a method of a
    "! local class called from there it is that screen; elsewhere (AT
    "! SELECTION-SCREEN, START-OF-SELECTION) a screen built afresh, whose
    "! changes are not shown - as MODIFY SCREEN outside of PBO is not
    METHODS current_screen
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_cgui_selscreen.

    "! CALL SELECTION-SCREEN dynnr AS WINDOW - the fields of
    "! selection_screen_dynnr( ) in a popup; after_call_selection_screen( )
    "! follows
    METHODS call_selection_screen
      IMPORTING
        dynnr TYPE clike
        title TYPE clike OPTIONAL.

    "! WINDOW STARTING AT x1 y1 ENDING AT x2 y2 - in at_line_selection( ):
    "! the secondary list is shown in a dialog box above the list it comes
    "! from. columns and lines - ENDING AT minus STARTING AT - size the box,
    "! 0 lines fits it to the content
    METHODS window
      IMPORTING
        title   TYPE clike OPTIONAL
        columns TYPE i DEFAULT 80
        lines   TYPE i DEFAULT 0.

    METHODS cgui_end_of_page FINAL REDEFINITION.
    METHODS cgui_on_block FINAL REDEFINITION.
    METHODS cgui_on_radio FINAL REDEFINITION.
    METHODS cgui_on_end_of FINAL REDEFINITION.
    METHODS cgui_on_exit FINAL REDEFINITION.
    METHODS cgui_top_of_page_line FINAL REDEFINITION.
    METHODS cgui_selscreen_dynnr FINAL REDEFINITION.
    METHODS cgui_after_call_selscreen FINAL REDEFINITION.
    METHODS cgui_dynpro_screen FINAL REDEFINITION.
    METHODS cgui_dynpro_pbo FINAL REDEFINITION.
    METHODS cgui_dynpro_pai FINAL REDEFINITION.
    METHODS cgui_gui_event FINAL REDEFINITION.
    METHODS cgui_roundtrip_start FINAL REDEFINITION.
    METHODS cgui_after_call_screen FINAL REDEFINITION.

  PRIVATE SECTION.


ENDCLASS.


CLASS /z2ui5/cl_cgui_classic IMPLEMENTATION.

  METHOD constructor.

    super->constructor( ).
    mv_cgui_cmd_on = abap_true.

  ENDMETHOD.

  METHOD call_subscreen.

    DATA temp415 TYPE string.
    DATA lv_area TYPE string.
    DATA temp416 TYPE string.
    DATA lv_dynnr TYPE string.
    DATA temp417 TYPE /z2ui5/cl_cgui_report=>ty_s_cgui_subscreen.
    temp415 = area.
    lv_area = to_upper( condense( temp415 ) ).
    temp416 = dynnr.
    lv_dynnr = cgui_dynnr_norm( condense( temp416 ) ).
    DELETE mt_cgui_subscreen WHERE area = lv_area.
    IF lv_dynnr IS INITIAL OR lv_dynnr = `0000`.
      RETURN.
    ENDIF.
    CLEAR temp417.
    temp417-area = lv_area.
    temp417-dynnr = lv_dynnr.
    INSERT temp417 INTO TABLE mt_cgui_subscreen.
    dynpro_pbo( lv_dynnr ).

  ENDMETHOD.

  METHOD call_subscreen_pai.

    " the key in a variable: a built-in function is no READ TABLE key operand before 7.40
    DATA temp418 TYPE string.
    DATA lv_key TYPE string.
    DATA ls_sub TYPE /z2ui5/cl_cgui_report=>ty_s_cgui_subscreen.
    temp418 = area.
    lv_key = to_upper( condense( temp418 ) ).
    READ TABLE mt_cgui_subscreen INTO ls_sub WITH KEY area = lv_key.
    IF sy-subrc = 0.
      dynpro_pai( dynnr = ls_sub-dynnr
                  ucomm = ucomm ).
    ENDIF.

  ENDMETHOD.

  METHOD tablecontrol_begin.

    DATA temp419 TYPE string.
    temp419 = name.
    mv_cgui_tc = to_upper( condense( temp419 ) ).
    CLEAR mt_cgui_tc_row.

  ENDMETHOD.

  METHOD tablecontrol_row.

    DATA ls_row TYPE ty_s_cgui_tc_row.

    DATA temp420 TYPE string.
    DATA lv_value LIKE LINE OF values.
      FIELD-SYMBOLS <cell> TYPE any.
    temp420 = name.
    IF to_upper( condense( temp420 ) ) <> mv_cgui_tc.
      RETURN.
    ENDIF.
    LOOP AT values INTO lv_value.
      IF sy-tabix > cv_cgui_tc_columns.
        EXIT.
      ENDIF.
      ASSIGN COMPONENT sy-tabix OF STRUCTURE ls_row TO <cell>.
      <cell> = lv_value.
    ENDLOOP.
    INSERT ls_row INTO TABLE mt_cgui_tc_row.

  ENDMETHOD.

  METHOD tablecontrol_count.

    DATA temp421 TYPE string.
    temp421 = name.
    IF to_upper( condense( temp421 ) ) = mv_cgui_tc.
      result = lines( mt_cgui_tc_row ).
    ENDIF.

  ENDMETHOD.

  METHOD tablecontrol_cell.

    DATA temp422 TYPE string.
    FIELD-SYMBOLS <row> TYPE /z2ui5/cl_cgui_report=>ty_s_cgui_tc_row.
      FIELD-SYMBOLS <cell> TYPE any.
    temp422 = name.
    IF to_upper( condense( temp422 ) ) <> mv_cgui_tc OR col < 1 OR col > cv_cgui_tc_columns.
      RETURN.
    ENDIF.
    READ TABLE mt_cgui_tc_row ASSIGNING <row> INDEX row.
    IF sy-subrc = 0.
      ASSIGN COMPONENT col OF STRUCTURE <row> TO <cell>.
      result = <cell>.
    ENDIF.

  ENDMETHOD.

  METHOD set_pf_status.

    FIELD-SYMBOLS <excl> TYPE any.
      DATA temp423 TYPE string.
      DATA temp134 TYPE string.

    mt_cgui_pf = functions.
    mt_cgui_pf_keys = shortcuts.
    CLEAR mt_cgui_excl_out.
    LOOP AT excluding ASSIGNING <excl>.
      temp423 = <excl>.
      temp134 = condense( to_upper( temp423 ) ).
      INSERT temp134 INTO TABLE mt_cgui_excl_out.
    ENDLOOP.

  ENDMETHOD.

  METHOD call_screen.
    DATA temp424 TYPE /z2ui5/cl_cgui_report=>ty_s_cgui_call.

    " the dynpro of another class runs as an app of its own
    IF owner IS BOUND AND owner <> me.
      owner->mv_cgui_owner_dynnr = cgui_dynnr_norm( dynnr ).
      mv_cgui_pending_kind = cs_cgui_pending-screen.
      mv_cgui_pending_field = cgui_dynnr_norm( dynnr ).
      mv_cgui_nav = abap_true.
      client->nav_app_call( owner ).
      RETURN.
    ENDIF.

    CLEAR temp424.
    temp424-screen = mv_cgui_screen.
    temp424-dynnr = mv_cgui_dynpro.
    temp424-called = cgui_dynnr_norm( dynnr ).
    temp424-pf = mt_cgui_pf.
    temp424-pf_keys = mt_cgui_pf_keys.
    temp424-pf_excl = mt_cgui_excl_out.
    INSERT temp424 INTO TABLE mt_cgui_dynpro_stack.
    mv_cgui_dynpro = cgui_dynnr_norm( dynnr ).
    mv_cgui_screen = cs_cgui_screen-dynpro.
    CLEAR: mv_cgui_dynpro_next, mv_cgui_dynpro_left.

  ENDMETHOD.

  METHOD set_screen.

    mv_cgui_dynpro_next = cgui_dynnr_norm( dynnr ).

  ENDMETHOD.

  METHOD leave_to_screen.

    set_screen( dynnr ).
    leave_screen( ).

  ENDMETHOD.

  METHOD leave_screen.

    mv_cgui_dynpro_left = abap_true.

  ENDMETHOD.

  METHOD screen_left.

    DATA temp1 TYPE xsdboolean.
    temp1 = boolc( mv_cgui_dynpro_left = abap_true OR mv_cgui_stop = abap_true ).
    result = temp1.

  ENDMETHOD.

  METHOD value_request_part.

    DATA temp425 TYPE string.
    IF mv_cgui_value_part IS NOT INITIAL.
      temp425 = mv_cgui_value_part.
    ELSE.
      temp425 = /z2ui5/cl_cgui_selscreen=>cs_part-low.
    ENDIF.
    result = temp425.

  ENDMETHOD.

  METHOD set_lsind.

    " sy-lsind = sy-lsind - 1 in at_user_command( ): its list replaces the
    " one shown
    cgui_level_open( ).
    WHILE lines( mt_cgui_level ) > nmax( val1 = 0 val2 = val ).
      DELETE mt_cgui_level INDEX lines( mt_cgui_level ).
    ENDWHILE.

  ENDMETHOD.

  METHOD set_parameter_id.
        DATA lx_error TYPE REF TO /z2ui5/cx_utk_util_error.

    TRY.
        /z2ui5/cl_cgui_memory=>param_set( ctx   = cgui_memory_ctx( )
                                         id    = id
                                         value = value ).
      CATCH /z2ui5/cx_utk_util_error INTO lx_error.
        message( text = lx_error->get_text( )
                 type = `W` ).
    ENDTRY.

  ENDMETHOD.

  METHOD get_parameter_id.

    result = /z2ui5/cl_cgui_memory=>param_get( ctx = cgui_memory_ctx( )
                                              id  = id ).

  ENDMETHOD.

  METHOD set_system_parameters.

    /z2ui5/cl_cgui_memory=>system_set( ctx    = cgui_memory_ctx( )
                                      values = values ).

  ENDMETHOD.

  METHOD set_command_field.

    mv_cgui_cmd_on = val.

  ENDMETHOD.

  METHOD set_log.

    mo_cgui_app_log = val.

  ENDMETHOD.

  METHOD messages_from_log.
    DATA temp426 TYPE /z2ui5/if_cgui_log=>ty_t_message.
    DATA ls_message LIKE LINE OF temp426.
      DATA temp427 TYPE ty_s_cgui_msg.
      DATA ls_msg LIKE temp427.

    IF log IS NOT BOUND.
      RETURN.
    ENDIF.
    temp426 = log->get( ).
    LOOP AT temp426 INTO ls_message.
      CLEAR temp427.
      temp427-type = to_upper( ls_message-type ).
      temp427-text = ls_message-text.
      ls_msg = temp427.
      IF ls_msg-type = `S`.
        INSERT ls_msg INTO TABLE mt_cgui_msg.
      ELSE.
        INSERT ls_msg INTO TABLE mt_cgui_log.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD log_display.
    DATA temp428 TYPE string.

    IF log IS NOT BOUND OR client IS NOT BOUND.
      RETURN.
    ENDIF.
    mv_cgui_nav = abap_true.
    IF title IS INITIAL.
      temp428 = 'Application Log'(060).
    ELSE.
      temp428 = title.
    ENDIF.
    client->nav_app_call( /z2ui5/cl_utk_pop_messages=>factory(
        i_messages = log->get( )
        i_title    = temp428 ) ).

  ENDMETHOD.

  METHOD set_fresh_start.

    DATA temp2 TYPE xsdboolean.
    temp2 = boolc( val = abap_false ).
    mv_cgui_fresh_off = temp2.

  ENDMETHOD.

  METHOD format.

    DATA lt_param TYPE abap_parmbind_tab.
      DATA temp429 TYPE REF TO data.
DATA temp23 TYPE abap_parmbind.
      DATA temp430 LIKE REF TO intensified.
DATA temp24 TYPE abap_parmbind.
      DATA temp431 LIKE REF TO inverse.
DATA temp25 TYPE abap_parmbind.
      DATA temp432 LIKE REF TO hotspot.
DATA temp26 TYPE abap_parmbind.
      DATA temp433 LIKE REF TO input.
DATA temp27 TYPE abap_parmbind.
    DATA temp434 LIKE REF TO reset.
DATA temp28 TYPE abap_parmbind.
    DATA temp435 LIKE REF TO result.
DATA temp29 TYPE abap_parmbind.
    DATA lo_list TYPE REF TO /z2ui5/cl_cgui_list.

    IF color IS SUPPLIED.
      GET REFERENCE OF color INTO temp429.
CLEAR temp23.
temp23-name = `COLOR`.
temp23-kind = cl_abap_objectdescr=>exporting.
temp23-value = temp429.
INSERT temp23 INTO TABLE lt_param.
    ENDIF.
    IF intensified IS SUPPLIED.
      GET REFERENCE OF intensified INTO temp430.
CLEAR temp24.
temp24-name = `INTENSIFIED`.
temp24-kind = cl_abap_objectdescr=>exporting.
temp24-value = temp430.
INSERT temp24 INTO TABLE lt_param.
    ENDIF.
    IF inverse IS SUPPLIED.
      GET REFERENCE OF inverse INTO temp431.
CLEAR temp25.
temp25-name = `INVERSE`.
temp25-kind = cl_abap_objectdescr=>exporting.
temp25-value = temp431.
INSERT temp25 INTO TABLE lt_param.
    ENDIF.
    IF hotspot IS SUPPLIED.
      GET REFERENCE OF hotspot INTO temp432.
CLEAR temp26.
temp26-name = `HOTSPOT`.
temp26-kind = cl_abap_objectdescr=>exporting.
temp26-value = temp432.
INSERT temp26 INTO TABLE lt_param.
    ENDIF.
    IF input IS SUPPLIED.
      GET REFERENCE OF input INTO temp433.
CLEAR temp27.
temp27-name = `INPUT`.
temp27-kind = cl_abap_objectdescr=>exporting.
temp27-value = temp433.
INSERT temp27 INTO TABLE lt_param.
    ENDIF.
    GET REFERENCE OF reset INTO temp434.
CLEAR temp28.
temp28-name = `RESET`.
temp28-kind = cl_abap_objectdescr=>exporting.
temp28-value = temp434.
INSERT temp28 INTO TABLE lt_param.
    GET REFERENCE OF result INTO temp435.
CLEAR temp29.
temp29-name = `RESULT`.
temp29-kind = cl_abap_objectdescr=>receiving.
temp29-value = temp435.
INSERT temp29 INTO TABLE lt_param.

    lo_list = list( ).
    CALL METHOD lo_list->(`FORMAT`)
      PARAMETER-TABLE lt_param.

  ENDMETHOD.

  METHOD lisel.

    result = mv_cgui_lisel.

  ENDMETHOD.

  METHOD set_cursor_field.

    mv_cgui_cursor_field = to_upper( name ).

  ENDMETHOD.

  METHOD set_selscreen_status.

    mt_cgui_excl_sel = excluding.

  ENDMETHOD.

  METHOD read_list.
      DATA temp436 TYPE REF TO /z2ui5/cl_cgui_list.
      FIELD-SYMBOLS <temp437> LIKE LINE OF mt_cgui_level.
      DATA temp438 LIKE sy-tabix.

    " at_user_command( ) before it wrote: the list shown - an ALV or a
    " tree has none, an empty one reads no line
    IF mv_cgui_level_new = abap_true.
      IF mo_cgui_list IS BOUND.
        temp436 = mo_cgui_list.
      ELSE.
        temp436 = /z2ui5/cl_cgui_list=>factory( ).
      ENDIF.
      result = temp436.
      RETURN.
    ENDIF.
    IF ( mv_cgui_on_line = abap_true OR mv_cgui_on_command = abap_true ) AND mt_cgui_level IS NOT INITIAL.
      temp438 = sy-tabix.
      READ TABLE mt_cgui_level INDEX lines( mt_cgui_level ) ASSIGNING <temp437>.
      sy-tabix = temp438.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      result = <temp437>-list.
    ENDIF.
    IF result IS NOT BOUND.
      result = list( ).
    ENDIF.

  ENDMETHOD.

  METHOD popup_to_decide_list.

    DATA lt_option TYPE string_table.
    DATA lt_line   LIKE mt_cgui_decide_line.
    FIELD-SYMBOLS <line> TYPE any.
    FIELD-SYMBOLS <comp> TYPE any.
    FIELD-SYMBOLS <flag> TYPE any.
      DATA lv_index LIKE sy-tabix.
      DATA temp439 TYPE string.
      DATA temp48 TYPE string.

    LOOP AT list ASSIGNING <line>.
      lv_index = sy-tabix.
      " HIDE: not offered; INACTIVE: not to be picked - left out as well
      UNASSIGN <flag>.
      ASSIGN COMPONENT `HIDE` OF STRUCTURE <line> TO <flag>.
      IF <flag> IS ASSIGNED AND <flag> IS NOT INITIAL.
        CONTINUE.
      ENDIF.
      UNASSIGN <flag>.
      ASSIGN COMPONENT `INACTIVE` OF STRUCTURE <line> TO <flag>.
      IF <flag> IS ASSIGNED AND <flag> IS NOT INITIAL.
        CONTINUE.
      ENDIF.
      UNASSIGN <comp>.
      ASSIGN COMPONENT `VAROPTION` OF STRUCTURE <line> TO <comp>.
      IF <comp> IS NOT ASSIGNED.
        ASSIGN <line> TO <comp>.
      ENDIF.
      temp439 = <comp>.
      temp48 = condense( temp439 ).
      INSERT temp48 INTO TABLE lt_option.
      INSERT lv_index INTO TABLE lt_line.
      UNASSIGN <comp>.
    ENDLOOP.

    popup_to_decide( question = question
                     options  = lt_option
                     ucomm    = ucomm
                     title    = title
                     then     = then ).
    " the answer is the line of the table, not the number of the option
    mt_cgui_decide_line = lt_line.

  ENDMETHOD.

  METHOD popup_get_values_sval.

    DATA lt_field TYPE /z2ui5/cl_cgui_popup=>ty_t_field.
    FIELD-SYMBOLS <line> TYPE any.
    FIELD-SYMBOLS <comp> TYPE any.
      DATA temp440 TYPE /z2ui5/cl_cgui_popup=>ty_s_field.
      DATA ls_field LIKE temp440.
        DATA temp3 TYPE xsdboolean.

    LOOP AT sval ASSIGNING <line>.
      CLEAR temp440.
      ls_field = temp440.
      UNASSIGN <comp>.
      ASSIGN COMPONENT `FIELDNAME` OF STRUCTURE <line> TO <comp>.
      IF <comp> IS ASSIGNED.
        ls_field-name = to_upper( <comp> ).
      ENDIF.
      UNASSIGN <comp>.
      ASSIGN COMPONENT `FIELDTEXT` OF STRUCTURE <line> TO <comp>.
      IF <comp> IS ASSIGNED.
        ls_field-text = <comp>.
      ENDIF.
      UNASSIGN <comp>.
      IF ls_field-text IS INITIAL.
        ls_field-text = ls_field-name.
      ENDIF.
      ASSIGN COMPONENT `VALUE` OF STRUCTURE <line> TO <comp>.
      IF <comp> IS ASSIGNED.
        ls_field-value = <comp>.
      ENDIF.
      UNASSIGN <comp>.
      ASSIGN COMPONENT `FIELD_OBL` OF STRUCTURE <line> TO <comp>.
      IF <comp> IS ASSIGNED.
        temp3 = boolc( <comp> IS NOT INITIAL ).
        ls_field-required = temp3.
      ENDIF.
      UNASSIGN <comp>.
      INSERT ls_field INTO TABLE lt_field.
    ENDLOOP.

    popup_get_values( fields = lt_field
                      ucomm  = ucomm
                      title  = title
                      text   = text
                      then   = then ).

  ENDMETHOD.

  METHOD popup_values_sval.

    FIELD-SYMBOLS <line> TYPE any.
    FIELD-SYMBOLS <comp> TYPE any.
    DATA lr_line TYPE REF TO data.
      DATA temp441 LIKE LINE OF mt_cgui_popup_values.
      DATA lr_field LIKE REF TO temp441.
      DATA lv_name TYPE string.

    IF sval IS INITIAL.
      LOOP AT mt_cgui_popup_values REFERENCE INTO lr_field.
        CREATE DATA lr_line LIKE LINE OF sval.
        ASSIGN lr_line->* TO <line>.
        UNASSIGN <comp>.
        ASSIGN COMPONENT `FIELDNAME` OF STRUCTURE <line> TO <comp>.
        IF <comp> IS ASSIGNED.
          <comp> = lr_field->name.
        ENDIF.
        UNASSIGN <comp>.
        ASSIGN COMPONENT `FIELDTEXT` OF STRUCTURE <line> TO <comp>.
        IF <comp> IS ASSIGNED.
          <comp> = lr_field->text.
        ENDIF.
        UNASSIGN <comp>.
        ASSIGN COMPONENT `VALUE` OF STRUCTURE <line> TO <comp>.
        IF <comp> IS ASSIGNED.
          <comp> = lr_field->value.
        ENDIF.
        UNASSIGN <comp>.
        INSERT <line> INTO TABLE sval.
      ENDLOOP.
      RETURN.
    ENDIF.

    LOOP AT sval ASSIGNING <line>.
      UNASSIGN <comp>.
      ASSIGN COMPONENT `FIELDNAME` OF STRUCTURE <line> TO <comp>.
      IF <comp> IS NOT ASSIGNED.
        RETURN.
      ENDIF.
      lv_name = to_upper( <comp> ).
      UNASSIGN <comp>.
      READ TABLE mt_cgui_popup_values REFERENCE INTO lr_field WITH KEY name = lv_name.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      ASSIGN COMPONENT `VALUE` OF STRUCTURE <line> TO <comp>.
      IF <comp> IS ASSIGNED.
        <comp> = lr_field->value.
      ENDIF.
      UNASSIGN <comp>.
    ENDLOOP.

  ENDMETHOD.

  METHOD vrm_set_values.

    DATA lv_name TYPE string.
    DATA temp442 TYPE /z2ui5/cl_cgui_report=>ty_s_cgui_vrm.
    lv_name = to_upper( name ).
    DELETE mt_cgui_vrm WHERE name = lv_name.
    CLEAR temp442.
    temp442-name = lv_name.
    temp442-values = values.
    INSERT temp442 INTO TABLE mt_cgui_vrm.

  ENDMETHOD.

  METHOD current_screen.

    IF mo_cgui_screen IS BOUND.
      result = mo_cgui_screen.
      RETURN.
    ENDIF.
    result = /z2ui5/cl_cgui_selscreen=>factory( client ).
    cgui_selscreen_layout( result ).

  ENDMETHOD.

  METHOD call_selection_screen.

    mv_cgui_dynnr = dynnr.
    mv_cgui_dynnr_title = title.

  ENDMETHOD.

  METHOD window.

    cgui_level_open( ).
    mv_cgui_window       = abap_true.
    mv_cgui_window_title = title.
    mv_cgui_window_cols  = columns.
    mv_cgui_window_lines = lines.

  ENDMETHOD.

  METHOD cgui_end_of_page.

    end_of_page( ).

  ENDMETHOD.

  METHOD end_of_page ##NEEDED.
  ENDMETHOD.

  METHOD cgui_on_block.

    at_selection_screen_on_block( block ).

  ENDMETHOD.

  METHOD at_selection_screen_on_block ##NEEDED.
  ENDMETHOD.

  METHOD cgui_on_radio.

    at_selection_screen_on_radio( group ).

  ENDMETHOD.

  METHOD at_selection_screen_on_radio ##NEEDED.
  ENDMETHOD.

  METHOD cgui_on_end_of.

    at_selection_screen_on_end_of( field ).

  ENDMETHOD.

  METHOD at_selection_screen_on_end_of ##NEEDED.
  ENDMETHOD.

  METHOD cgui_on_exit.

    at_selection_screen_on_exit( ucomm ).

  ENDMETHOD.

  METHOD at_selection_screen_on_exit ##NEEDED.
  ENDMETHOD.

  METHOD cgui_top_of_page_line.

    top_of_page_line_selection( ).

  ENDMETHOD.

  METHOD top_of_page_line_selection ##NEEDED.
  ENDMETHOD.

  METHOD cgui_selscreen_dynnr.

    selection_screen_dynnr( dynnr = dynnr screen = screen ).

  ENDMETHOD.

  METHOD selection_screen_dynnr ##NEEDED.
  ENDMETHOD.

  METHOD cgui_after_call_selscreen.

    after_call_selection_screen( dynnr = dynnr subrc = subrc ).

  ENDMETHOD.

  METHOD after_call_selection_screen ##NEEDED.
  ENDMETHOD.

  METHOD cgui_dynpro_screen.

    dynpro_screen( dynnr = dynnr screen = screen ).

  ENDMETHOD.

  METHOD dynpro_screen ##NEEDED.
  ENDMETHOD.

  METHOD cgui_dynpro_pbo.

    dynpro_pbo( dynnr ).

  ENDMETHOD.

  METHOD dynpro_pbo ##NEEDED.
  ENDMETHOD.

  METHOD cgui_dynpro_pai.

    dynpro_pai( dynnr = dynnr ucomm = ucomm ).

  ENDMETHOD.

  METHOD dynpro_pai ##NEEDED.
  ENDMETHOD.

  METHOD cgui_gui_event.

    at_gui_event( ).

  ENDMETHOD.

  METHOD at_gui_event ##NEEDED.
  ENDMETHOD.

  METHOD cgui_roundtrip_start.

    at_roundtrip_start( ).

  ENDMETHOD.

  METHOD at_roundtrip_start ##NEEDED.
  ENDMETHOD.

  METHOD cgui_after_call_screen.

    after_call_screen( dynnr ).

  ENDMETHOD.

  METHOD after_call_screen ##NEEDED.
  ENDMETHOD.

  METHOD lsind.

    result = cgui_lsind( ).

  ENDMETHOD.

  METHOD okcode_execute.

    cgui_okcode_execute( val ).

  ENDMETHOD.

  METHOD get_cursor.

    result = cgui_get_cursor( ).

  ENDMETHOD.

ENDCLASS.
