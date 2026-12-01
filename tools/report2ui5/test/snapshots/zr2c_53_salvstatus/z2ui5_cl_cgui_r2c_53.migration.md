# report2UI5: ZR2C_53_SALVSTATUS → z2ui5_cl_cgui_r2c_53

| | |
|---|---|
| Source | `zr2c_53_salvstatus.prog.abap` |
| Text pool | `zr2c_53_salvstatus.prog.xml` |
| Result | **converted** - `z2ui5_cl_cgui_r2c_53.clas.abap`, `z2ui5_cl_cgui_r2c_53.clas.locals_def.abap`, `z2ui5_cl_cgui_r2c_53.clas.locals_imp.abap`, `z2ui5_cl_cgui_r2c_53.clas.xml` |
| Mapped | 19 construct(s) |
| TODO | 0 |

## Not carried over

Layout, formatting and behaviour of the classic report that the list, the ALV or the selection screen of abap-cloud-gui do not have:

- sy-repid / sy-cprog are the name of the report, 'ZR2C_53_SALVSTATUS' - in a class they name the class pool
- set_screen_status( ): the icon ICON_EXECUTE_OBJECT has no UI5 icon in the converter's table - the button shows its text
- a local class whose instance the report keeps implements if_serializable_object - the app is serialized between two roundtrips, its attributes with it
- local classes that write the list, call a FORM or use a global of the report reach the report through lcl_r2c=>app, the instance of the class - LOCAL FRIENDS of the class, so the FORMs and the methods of the runtime are theirs to call

## Mapped

| Line | Classic | abap-cloud-gui |
|---|---|---|
| 10 | `REPORT zr2c_53_salvstatus` | the class, `INHERITING FROM z2ui5_cl_cgui_classic` - the classic layer of `z2ui5_cl_cgui_report` |
| 24 | `CLASS lcl_events DEFINITION FINAL` | locals_def |
| 34 | `CLASS lcl_events IMPLEMENTATION` | locals_imp |
| 36 | `PERFORM handle_user_command USING e_salv_function` | `handle_user_command( )` |
| 42 | `MESSAGE \|{ ls_call-interface } ({ column }): { ls_call-message }\| T...` | `message( )` |
| 47 | `START-OF-SELECTION` | `start_of_selection( )` |
| 48 | `PERFORM get_data` | `get_data( )` |
| 50 | `PERFORM display` | `display( )` |
| 52 | `FORM get_data` | private method `get_data( )` |
| 58 | `FORM display` | private method `display( )` |
| 68 | `gr_alv->set_screen_status( pfstatus = 'SALV_STANDARD' report = sy-r...` | `gr_alv->get_functions( )->add_function( )` - 2 function(s) of status SALV_STANDARD as buttons of the grid, each raises added_function; the SALV functions of the status are the grid's own |
| 78 | `MESSAGE 'The column INTERFACE is missing' TYPE 'I'` | `message( )` |
| 82 | `SET HANDLER gr_events->on_user_command FOR lr_events` | `lr_events->set_handler( )` - the stand-in keeps the handler and calls it for the event of the browser |
| 83 | `SET HANDLER gr_events->on_link_click FOR lr_events` | `lr_events->set_handler( )` - the stand-in keeps the handler and calls it for the event of the browser |
| 88 | `FORM handle_user_command USING i_ucomm TYPE salv_de_function` | private method `handle_user_command( )` |
| 91 | `PERFORM process_selected_rows` | `process_selected_rows( )` |
| 93 | `PERFORM get_data` | `get_data( )` |
| 98 | `FORM process_selected_rows` | private method `process_selected_rows( )` |
| 108 | `MESSAGE \|{ lines( lt_rows ) } call(s) processed\| TYPE 'S'` | `message( )` |

## Launchpad tile

The class runs as a tile of the Fiori launchpad with this target mapping (the frontend app `z2ui5` of abap2UI5):

| | |
|---|---|
| Semantic object | `Z2UI5_CL_CGUI_R2C_53` |
| Action | `display` |
| URL | `/sap/bc/ui5_ui5/sap/z2ui5` |
| ID | `z2ui5` |
| Parameter | `app_start` = `Z2UI5_CL_CGUI_R2C_53` |

Each field of its selection screen is a startup parameter of the same name (`P_CARRID=LH`, a select-option `S_DATE=20260101,20260131`), and so is `variant`. So that `CALL TRANSACTION` of another report navigates to the tile inside the launchpad, give the transaction its intent in the catalog of the installation (`set_catalog( )`):

```abap
( code = `ZR2C_53_SALVSTATUS` report = `Z2UI5_CL_CGUI_R2C_53` text = `ZR2C_53_SALVSTATUS` semantic_object = `Z2UI5_CL_CGUI_R2C_53` action = `display` )
```

## Next steps

1. Work through the TODOs above.
2. The logic of the report is copied as it is: its tables, function modules and classes are yours to check on the target system - on ABAP Cloud only released objects are allowed.
3. Check the views with the abap2UI5 linter (`npx abap2ui5lint`) and run the report: `?app_start=z2ui5_cl_cgui_r2c_53`.
