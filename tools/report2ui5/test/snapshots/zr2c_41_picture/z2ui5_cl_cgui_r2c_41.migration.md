# report2UI5: ZR2C_41_PICTURE → z2ui5_cl_cgui_r2c_41

| | |
|---|---|
| Source | `zr2c_41_picture.prog.abap` |
| Text pool | `zr2c_41_picture.prog.xml` |
| Result | **converted** - `z2ui5_cl_cgui_r2c_41.clas.abap`, `z2ui5_cl_cgui_r2c_41.clas.locals_def.abap`, `z2ui5_cl_cgui_r2c_41.clas.locals_imp.abap`, `z2ui5_cl_cgui_r2c_41.clas.xml` |
| Mapped | 10 construct(s) |
| TODO | 1 |

## TODO

- `zr2c_41_picture.prog.abap:44:7` - MESSAGE TYPE E in method constructor of lcl_stamp: the classic message ended the event block, RETURN here only leaves the method - the runtime still stops the run, but the caller continues

## Not carried over

Layout, formatting and behaviour of the classic report that the list, the ALV or the selection screen of abap-cloud-gui do not have:

- a local class whose instance the report keeps implements if_serializable_object - the app is serialized between two roundtrips, its attributes with it
- DP_CREATE_URL is z2ui5_cl_cgui_frontend=>dp_create_url( ) - the URL names a data URI of the bytes, which the picture and the HTML viewer of the browser show
- local classes that write the list, call a FORM or use a global of the report reach the report through lcl_r2c=>app, the instance of the class - LOCAL FRIENDS of the class, so the FORMs and the methods of the runtime are theirs to call

## Mapped

| Line | Classic | abap-cloud-gui |
|---|---|---|
| 8 | `REPORT zr2c_41_picture` | the class, `INHERITING FROM z2ui5_cl_cgui_classic` - the classic layer of `z2ui5_cl_cgui_report` |
| 10 | `CLASS lcl_stamp DEFINITION` | locals_def |
| 19 | `PARAMETERS p_fit AS CHECKBOX DEFAULT 'X'` | attribute `p_fit`, `screen->checkbox( )` |
| 23 | `CLASS lcl_stamp IMPLEMENTATION` | locals_imp |
| 32 | `CALL FUNCTION 'DP_CREATE_URL' EXPORTING type = 'image' subtype = 'g...` | `z2ui5_cl_cgui_frontend=>dp_create_url( )` - the function module as the method of the frontend services, its EXCEPTIONS kept |
| 44 | `MESSAGE 'No URL for the stamp' TYPE 'E'` | `message( )` |
| 55 | `SET HANDLER on_click FOR mo_picture` | `mo_picture->set_handler( )` - the stand-in keeps the handler and calls it for the event of the browser |
| 60 | `MESSAGE \|{ mv_count } stamp(s)\| TYPE 'S'` | `message( )` |
| 64 | `START-OF-SELECTION` | `start_of_selection( )` |
| 66 | `WRITE / 'Click the stamp'` | `write( )` |

## Launchpad tile

The class runs as a tile of the Fiori launchpad with this target mapping (the frontend app `z2ui5` of abap2UI5):

| | |
|---|---|
| Semantic object | `Z2UI5_CL_CGUI_R2C_41` |
| Action | `display` |
| URL | `/sap/bc/ui5_ui5/sap/z2ui5` |
| ID | `z2ui5` |
| Parameter | `app_start` = `Z2UI5_CL_CGUI_R2C_41` |

Each field of its selection screen is a startup parameter of the same name (`P_CARRID=LH`, a select-option `S_DATE=20260101,20260131`), and so is `variant`. So that `CALL TRANSACTION` of another report navigates to the tile inside the launchpad, give the transaction its intent in the catalog of the installation (`set_catalog( )`):

```abap
( code = `ZR2C_41_PICTURE` report = `Z2UI5_CL_CGUI_R2C_41` text = `ZR2C_41_PICTURE` semantic_object = `Z2UI5_CL_CGUI_R2C_41` action = `display` )
```

## Next steps

1. Work through the TODOs above.
2. The logic of the report is copied as it is: its tables, function modules and classes are yours to check on the target system - on ABAP Cloud only released objects are allowed.
3. Check the views with the abap2UI5 linter (`npx abap2ui5lint`) and run the report: `?app_start=z2ui5_cl_cgui_r2c_41`.
