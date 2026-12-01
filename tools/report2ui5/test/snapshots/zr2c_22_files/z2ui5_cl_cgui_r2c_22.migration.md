# report2UI5: ZR2C_22_FILES → z2ui5_cl_cgui_r2c_22

| | |
|---|---|
| Source | `zr2c_22_files.prog.abap` |
| Text pool | `zr2c_22_files.prog.xml` |
| Result | **converted** - `z2ui5_cl_cgui_r2c_22.clas.abap`, `z2ui5_cl_cgui_r2c_22.clas.xml` |
| Mapped | 22 construct(s) |
| TODO | 0 |

## Not carried over

Layout, formatting and behaviour of the classic report that the list, the ALV or the selection screen of abap-cloud-gui do not have:

- cl_gui_frontend_services is z2ui5_cl_cgui_frontend - a file the user picks is uploaded in the browser (file_open_dialog( ) in an F4 opens the upload, the F4 runs again with the file), gui_download( ) is a download of the browser (4×)
- MESSAGE ... DISPLAY LIKE 'E' - a status or info message displayed as an error becomes a warning (shown in the popover, the run goes on)

## Mapped

| Line | Classic | abap-cloud-gui |
|---|---|---|
| 9 | `REPORT zr2c_22_files` | the class, `INHERITING FROM z2ui5_cl_cgui_classic` - the classic layer of `z2ui5_cl_cgui_report` |
| 21 | `PARAMETERS p_file TYPE string LOWER CASE OBLIGATORY` | attribute `p_file`, `screen->parameter( )` |
| 22 | `PARAMETERS p_save AS CHECKBOX` | attribute `p_save`, `screen->checkbox( )` |
| 24 | `AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_file` | `at_value_request( field )` - WHEN `P_FILE`, the field declared with value_help |
| 25 | `PERFORM pick_file CHANGING p_file` | `pick_file( )` |
| 27 | `START-OF-SELECTION` | `start_of_selection( )` |
| 28 | `CALL FUNCTION 'GUI_UPLOAD' EXPORTING filename = p_file filetype = '...` | `z2ui5_cl_cgui_frontend=>gui_upload( )` - the function module as the method of the frontend services, its EXCEPTIONS kept |
| 39 | `MESSAGE \|File { p_file } cannot be read\| TYPE 'S' DISPLAY LIKE 'E'` | `message( )` |
| 43 | `WRITE / 'Seats per airline'` | `write( )` |
| 44 | `ULINE` | `uline( )` |
| 46 | `WRITE / ls_seats-carrid` | `write( )` |
| 46 | `WRITE ls_seats-seats` | `write( )` |
| 49 | `ULINE` | `uline( )` |
| 50 | `WRITE / 'Total'` | `write( )` |
| 50 | `WRITE gv_total` | `write( )` |
| 53 | `PERFORM save_total` | `save_total( )` |
| 56 | `FORM pick_file CHANGING cv_file TYPE string` | private method `pick_file( )` |
| 61 | `CALL METHOD cl_gui_frontend_services=>file_open_dialog EXPORTING wi...` | `z2ui5_cl_cgui_frontend=>...` - the same method, parameters and exceptions, for the files in the browser |
| 77 | `FORM save_total` | private method `save_total( )` |
| 84 | `cl_gui_frontend_services=>file_save_dialog( EXPORTING default_file_...` | `z2ui5_cl_cgui_frontend=>...` - the same method, parameters and exceptions, for the files in the browser |
| 96 | `cl_gui_frontend_services=>gui_download( EXPORTING filename = lv_ful...` | `z2ui5_cl_cgui_frontend=>...` - the same method, parameters and exceptions, for the files in the browser |
| 104 | `MESSAGE \|Saved as { lv_name }\| TYPE 'S'` | `message( )` |

## Launchpad tile

The class runs as a tile of the Fiori launchpad with this target mapping (the frontend app `z2ui5` of abap2UI5):

| | |
|---|---|
| Semantic object | `Z2UI5_CL_CGUI_R2C_22` |
| Action | `display` |
| URL | `/sap/bc/ui5_ui5/sap/z2ui5` |
| ID | `z2ui5` |
| Parameter | `app_start` = `Z2UI5_CL_CGUI_R2C_22` |

Each field of its selection screen is a startup parameter of the same name (`P_CARRID=LH`, a select-option `S_DATE=20260101,20260131`), and so is `variant`. So that `CALL TRANSACTION` of another report navigates to the tile inside the launchpad, give the transaction its intent in the catalog of the installation (`set_catalog( )`):

```abap
( code = `ZR2C_22_FILES` report = `Z2UI5_CL_CGUI_R2C_22` text = `ZR2C_22_FILES` semantic_object = `Z2UI5_CL_CGUI_R2C_22` action = `display` )
```

## Next steps

1. Work through the TODOs above.
2. The logic of the report is copied as it is: its tables, function modules and classes are yours to check on the target system - on ABAP Cloud only released objects are allowed.
3. Check the views with the abap2UI5 linter (`npx abap2ui5lint`) and run the report: `?app_start=z2ui5_cl_cgui_r2c_22`.
