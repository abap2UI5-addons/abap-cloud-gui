# report2UI5: ZR2C_49_COLTREE → z2ui5_cl_cgui_r2c_49

| | |
|---|---|
| Source | `zr2c_49_coltree.prog.abap` |
| Text pool | `zr2c_49_coltree.prog.xml` |
| Result | **converted** - `z2ui5_cl_cgui_r2c_49.clas.abap`, `z2ui5_cl_cgui_r2c_49.clas.locals_def.abap`, `z2ui5_cl_cgui_r2c_49.clas.locals_imp.abap`, `z2ui5_cl_cgui_r2c_49.clas.xml` |
| Mapped | 14 construct(s) |
| TODO | 1 |

## TODO

- `zr2c_49_coltree.prog.abap:94:7` - MESSAGE TYPE E in method display of lcl_tree: the classic message ended the event block, RETURN here only leaves the method - the runtime still stops the run, but the caller continues

## Not carried over

Layout, formatting and behaviour of the classic report that the list, the ALV or the selection screen of abap-cloud-gui do not have:

- a local class whose instance the report keeps implements if_serializable_object - the app is serialized between two roundtrips, its attributes with it
- local classes that write the list, call a FORM or use a global of the report reach the report through lcl_r2c=>app, the instance of the class - LOCAL FRIENDS of the class, so the FORMs and the methods of the runtime are theirs to call

## Mapped

| Line | Classic | abap-cloud-gui |
|---|---|---|
| 9 | `REPORT zr2c_49_coltree` | the class, `INHERITING FROM z2ui5_cl_cgui_classic` - the classic layer of `z2ui5_cl_cgui_report` |
| 11 | `CLASS lcl_tree DEFINITION FINAL` | locals_def |
| 25 | `CLASS lcl_tree IMPLEMENTATION` | locals_imp |
| 38 | `CREATE OBJECT tree EXPORTING parent = NEW cl_gui_custom_container( ...` | `tree = NEW #( )` - the stand-in z2ui5_cl_cgui_column_tree |
| 94 | `MESSAGE 'The tree could not be built' TYPE 'E'` | `message( )` |
| 97 | `SET HANDLER on_item_double_click FOR tree` | `tree->set_handler( )` - the stand-in keeps the handler and calls it for the event of the browser |
| 98 | `SET HANDLER on_link_click FOR tree` | `tree->set_handler( )` - the stand-in keeps the handler and calls it for the event of the browser |
| 102 | `MESSAGE \|{ node_key } { item_name }\| TYPE 'S'` | `message( )` |
| 106 | `MESSAGE \|Open { node_key } { item_name }\| TYPE 'S'` | `message( )` |
| 111 | `START-OF-SELECTION` | `start_of_selection( )` |
| 112 | `CALL SCREEN 100` | `call_screen( dynnr )` - the dynpro shows when the event block is done, what follows goes on in `after_call_screen( dynnr )` |
| 114 | `MODULE status_0100 OUTPUT` | private method `status_0100( )` - the module, called by dynpro_pbo( ) as the flow logic of the screen did |
| 121 | `MODULE user_command_0100 INPUT` | private method `user_command_0100( )` - the module, called by dynpro_pai( ) as the flow logic of the screen did |
| 124 | `LEAVE TO SCREEN 0` | `leave_to_screen( dynnr )` and `RETURN` - the modules after it do not run; screen 0 goes back to where CALL SCREEN stood |

## Launchpad tile

The class runs as a tile of the Fiori launchpad with this target mapping (the frontend app `z2ui5` of abap2UI5):

| | |
|---|---|
| Semantic object | `Z2UI5_CL_CGUI_R2C_49` |
| Action | `display` |
| URL | `/sap/bc/ui5_ui5/sap/z2ui5` |
| ID | `z2ui5` |
| Parameter | `app_start` = `Z2UI5_CL_CGUI_R2C_49` |

Each field of its selection screen is a startup parameter of the same name (`P_CARRID=LH`, a select-option `S_DATE=20260101,20260131`), and so is `variant`. So that `CALL TRANSACTION` of another report navigates to the tile inside the launchpad, give the transaction its intent in the catalog of the installation (`set_catalog( )`):

```abap
( code = `ZR2C_49_COLTREE` report = `Z2UI5_CL_CGUI_R2C_49` text = `ZR2C_49_COLTREE` semantic_object = `Z2UI5_CL_CGUI_R2C_49` action = `display` )
```

## Next steps

1. Work through the TODOs above.
2. The logic of the report is copied as it is: its tables, function modules and classes are yours to check on the target system - on ABAP Cloud only released objects are allowed.
3. Check the views with the abap2UI5 linter (`npx abap2ui5lint`) and run the report: `?app_start=z2ui5_cl_cgui_r2c_49`.
