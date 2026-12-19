# Changelog

A release is a tag `vX.Y.Z` on `main` (RELEASING.md). Each one has a section
here; `.github/workflows/release.yaml` takes it as the text of the GitHub
release.

## Unreleased

**The report runtime in two layers** (breaking)

- `z2ui5_cl_cgui_classic` is new: it inherits from `z2ui5_cl_cgui_report`
  and carries what only a classic report has - the dynpros (`call_screen( )`,
  `dynpro_screen / _pbo / _pai( )`, `leave_to_screen( )`, subscreens, table
  controls), `call_selection_screen( )`, the list read back (`read_list( )`,
  `get_cursor( )`, `lisel( )`, `lsind( )`, `format( )`), `set_pf_status( )`,
  `window( )`, SAP memory (`set_parameter_id( )`, `get_parameter_id( )`), the
  command field, the application log and the event blocks `end_of_page`,
  `top_of_page_line_selection`, `at_selection_screen_on_block / _radio /
  _end_of / _exit`, `at_gui_event`, `at_roundtrip_start`. These methods left
  `z2ui5_cl_cgui_report`: a report that calls or redefines one of them
  inherits from `z2ui5_cl_cgui_classic` now - nothing else changes in it.
  A report that uses none of them stays as it is. `report2UI5` writes its
  classes against `z2ui5_cl_cgui_classic`; convert a report again or change
  the `INHERITING FROM` of a class converted before.
- The command field is on in `z2ui5_cl_cgui_classic`; `set_command_field(
  abap_false )` in `initialization( )` takes it away. `report2UI5` no longer
  writes `set_command_field( )` into every `initialization( )`.
- `HIDE` by name: `z2ui5_cl_cgui_list=>hide_field( name val )` keeps a value
  with the line under the name of its field, and the runtime writes the
  fields back into the PUBLIC attributes of these names before
  `at_line_selection( )` runs. `report2UI5` writes it for every `HIDE` - the
  `SPLIT hide ...` it wrote into `at_line_selection( )` is gone, and so are
  the refusals "one set of hidden fields per report" and "HIDE apart from
  the HIDE before it". `hide( )` and the `hide` of `write( )` are as before.
- `new_line( )`, `skip( )` and `uline( )` are methods of the report beside
  `write( )`; `report2UI5` writes them instead of `list( )->new_line( )`.
- `cgui_report_new( name )` creates the report of `submit( )` and
  `call_transaction( )` - redefine it for a report that is a local class.
- The unit tests of the report runtime are those of `z2ui5_cl_cgui_classic`.

**Every utility is ui-kit's** (breaking)

- `z2ui5_cl_cgui_context` and `z2ui5_cx_cgui_error` are gone: every helper is
  `z2ui5_cl_utk_util_context` of ui-kit, the exception `z2ui5_cx_utk_util_error`.
  The helpers that were this addon's own (field catalog, select-options as text
  and as a check, value helps, F1 texts, URL and base64 conversions) went into
  abap-util and from there into ui-kit; `conv_alpha_in( )` is
  `conv_alpha_in_by_type( )` there. A report that called
  `z2ui5_cl_cgui_context` or caught `z2ui5_cx_cgui_error` calls and catches
  ui-kit's classes. `conv_get_string_by_xstring( )` raises for bytes that are no
  UTF-8 (it returned an empty text).
- ui-kit's tables: the selection variants and the ALV layouts are rows of its one
  table `Z2UI5_UTK1` (ui-kit dropped `Z2UI5_UTK2` and `Z2UI5_UTK3` on
  2026-11-29); the abaplint globs and the objects of `scripts/ui-kit.mjs` name
  what its stores need now (`z2ui5_cl_utk_layo_db`, `z2ui5_cl_utk_var_sel`, ...).
- More of the runtime's own helpers are ui-kit's and abap-util's: the sort of
  the grid over several columns (`itab_sort_index( )`, `itab_sort_by_order( )`),
  the edit mask of `WRITE` (`text_edit_mask( )`), a time read from a text
  (`conv_string_to_time( )`), the text of an HTML fragment
  (`c_html_to_text( )`), a CSV cell (`csv_escape_cell( )`) and the URL and JSON
  escapes (`url_decode( )`, `c_escape_json( )`). The values of a variant are
  read from and written into the fields of the screen by
  `z2ui5_cl_utk_var_store=>values_of_object( )` / `values_to_object( )`, a
  dynamic date is resolved by its `dynamic_value( )`;
  `z2ui5_cl_cgui_variant=>values_get( )`, `values_set( )`, `range_lines_get( )`,
  `dynamic_date( )` and `json_escape( )` and `z2ui5_cl_cgui_command=>url_decode( )`
  stay and call them.
- `WRITE ... CURRENCY` takes the decimals of a currency from the system
  (`currency_get_decimals( )`: `TCURX` on premise, `I_Currency` on ABAP Cloud)
  and from ISO 4217 only where neither can be read. It was ISO 4217 everywhere:
  a currency the system keeps with other decimals is written with those now.
- `log_display( )` shows the log in ui-kit's message popup
  (`z2ui5_cl_utk_pop_messages`): every message with the icon of its type. It
  was a list to select from.
- `z2ui5_cl_cgui_chart` activates again: the pie mixed `sin( )` / `cos( )` with
  `round( )` in one expression, which a system refuses ("illegal combination
  of mathematical functions"); abaplint and the transpiled runtime accept it.
- A report with a select-option, and a grid over a table declared without a
  type of its own (`DATA ... TYPE STANDARD TABLE OF`, as a local class does),
  can be saved into its draft again. The runtime kept copies of them behind
  data references - the fields of the screen for the restart after the list
  (`set_fresh_start( )`), the table, field catalog, layout and sort of a grid
  - and a reference to data of a type without a name is refused when the app
  is serialized (`CX_REFERENCE_NOT_SERIALIZABLE`, the request ended in
  `APP_SERIALIZATION_ERROR`). The copies are text now: asXML for the fields,
  S-RTTI for the grid. The transpiled runtime of abap2UI5 1.152.0 refuses
  such a reference as a system does - 1.151.0 let it pass, which hid it.
- The gates run against abap2UI5 1.152.0 (`1.152.0-702` for 7.02).

**Popups, selection variants and ALV layouts are ui-kit's** (breaking)

- Every popup of a report is a popup app of ui-kit, created by
  `z2ui5_cl_cgui_popup` with this addon's texts and the report's event:
  POPUP_TO_DECIDE / _LIST, POPUP_TO_CONFIRM and POPUP_GET_VALUES
  (`z2ui5_cl_utk_pop_decide`, `_confirm`, `_values`), the F1 help
  (`_inform` - Escape closes it now), the value help, the variant catalog,
  the ALV filter values and the palette (`_select`), the multiple selection
  of a select-option and of an ALV filter (`_range`), the upload
  (`_file_ul`) and the transport request (`_show_tr`). ui-kit's popups got
  what this addon's had - the window of 100 rows and the search on the
  server of the hit list, F4 on a line, pasted values, date and time inputs
  and the checks of the multiple selection, the events, titles and texts of
  the upload and the transport popup.
- `z2ui5_cl_cgui_range`, `_select`, `_file` and `_transport` are gone.
  `z2ui5_cl_cgui_popup` is no popup app any more: it keeps its types and
  constants (`ty_t_field`, `ty_t_listbox` - now ui-kit's -, `ty_s_spopli`,
  `cs_kind`, `cs_answer`, `ty_s_transport`, the answer of `get_transport( )`)
  and its `decide( )`, `get_values( )`, `confirm( )` return ui-kit's popups,
  whose `result( )` has `check_confirmed` instead of `confirmed`; `select( )`,
  `range( )`, `file( )` and `transport( )` are new.
- The selection variants, the user parameters and the customizing are kept
  in ui-kit's `z2ui5_cl_utk_var_store` (table `Z2UI5_UTK3`), the ALV
  layouts in `z2ui5_cl_utk_layo_store` (tables `Z2UI5_UTK1` / `Z2UI5_UTK2`) -
  shared, protected, one owner each and a personal default layout as
  before, names of 40 characters. `set_variant_store( )` takes a
  `z2ui5_cl_utk_var_store`, `set_layout_store( )` a
  `z2ui5_cl_utk_layo_store` (a store of your own inherits from them); `z2ui5_cl_cgui_variant_db`,
  `z2ui5_cl_cgui_layout_db`, `z2ui5_if_cgui_variants` and
  `z2ui5_if_cgui_layouts` are gone, and the types of
  `z2ui5_cl_cgui_variant` and `z2ui5_cl_cgui_layout` are ui-kit's.
- The tables `Z2UI5_T_19` and `Z2UI5_T_18` and the data elements
  `Z2UI5_CGUI_VAR_*` are gone; the variants and layouts saved in them are
  not taken over.
- ui-kit is a dependency for its packages `01` (pop), `02` (layo) and `03` (var) too: the
  abaplint configs read these objects of it, the transpiled builds and the
  playground's `runtime.json` take them from `scripts/ui-kit.mjs`
  (`UI_KIT_OBJECTS`). `npm run unit` no longer stops at ui-kit's
  `src/util/abaplint.json` (now `src/00`).

**ALV: the Excel export writes typed cells (`z2ui5_cl_cgui_xlsx`)**

- The Excel export of the ALV wrote every value that is no number as text,
  the way the list shows it - a date arrived in Excel as `05.01.2026`, a
  text Excel does not sort or filter as a date. A date is a date cell now, a
  time a time cell and a flag a boolean (TRUE, or an empty cell); a packed
  number carries a number format with the decimals of the column; the header
  row is bold. Numbers, a NUMC with its leading zeros, the order of the
  columns and the sorting of the rows are as before.
- The file is written by `z2ui5_cl_cgui_xlsx`, a copy of abap-util's
  `zabaputil_cl_util_xlsx`, which also reads workbooks: `factory( )`,
  `add_sheet( )` and `get_xlsx( )` write one or more internal tables with a
  layout (columns, headers, number formats, a frozen header, filter buttons,
  an Excel table, a totals row, formula columns), `factory_by_xlsx( )` with
  `get_table( )`, `get_table_ref( )` and `get_cells( )` read a file. A report
  can use it for its own files; what the class takes from the system (ZIP,
  the XML reader) is in `z2ui5_cl_cgui_context`.
- `z2ui5_cl_cgui_context=>zip_unpack( )` raises `z2ui5_cx_cgui_error` for
  data that is no ZIP archive.

**Fixes**

- Samples: the toolbar of the grid in sample 03 answers its exports and its
  chart (`handle_event( )`); its search, filter and layout buttons, which
  only the report runtime answers, are off there. Sample 08 no longer offers
  an F4 on the airline that had no value help behind it.
- report2UI5 writes what the rules of the repository ask for since abaplint
  2.120.144 (`omit_parameter_name`, `select_add_order_by`), and its test is
  green again: a constructor of a stand-in called with its default parameter
  only takes it without the name (`NEW #( 'CC' )`); a call as that value goes
  into a variable first, which the 7.02 downport needs; a `SELECT` into a
  table without `ORDER BY` gets `ORDER BY PRIMARY KEY` where the statement
  allows it (one table, no join, aggregate, `GROUP BY`, `DISTINCT` or
  `FOR ALL ENTRIES`). The note on `SELECTION-SCREEN TAB ... USER-COMMAND`
  is back - abaplint parses the code as `UserCommand` now. `src/03` and the
  snapshots are written anew; `test/constructors.test.mjs` keeps the table
  of default parameters in step with `src/01`.
- The site's samples and playground run again: `runtime.json` carried
  ui-kit's `z2ui5_cl_utk_srt_aunit` (src/00/02), a FOR TESTING class, without
  its XML, and the abap2UI5 playground refused it ("CATEGORY is not 05 in the
  XML"), which stopped every Run. A class of category 05 stays out of
  `runtime.json` now, like the test includes. ui-kit is pinned at 54aa7f2:
  its `sys_fm_call( )` no longer calls through a destination, which the
  playground's abaplint (2.120.148) refuses below 7.57 (RFC with a parameter
  table).
- The branch `702` builds again (breaking for a caller of `handle_event( )`):
  `z2ui5_cl_cgui_alv=>handle_event( )` exports `result` instead of returning
  it, since 7.02 has no RETURNING next to CHANGING - write
  `alv->handle_event( EXPORTING client = client IMPORTING result = lv_handled
  CHANGING tab = mt_row )`, or leave `result` out where the answer is not
  read. The same for the private `filter_range( )`. abaplint 2.120.144 checks
  this for 7.02; `check:702` and the job `ci-702` had failed since the update
  to it, so `702` and `702-#z2ui5#` stood at the state before.
- `z2ui5_cl_cgui_memory` activates below 7.55 again: 13 methods declared
  ui-kit's `z2ui5_cx_utk_util_error`, a CX_NO_CHECK, in RAISING, which those
  releases refuse; the ABAP Doc names it instead.
- report2UI5: the refusal of `REUSE_ALV_POPUP_TO_SELECT` pointed at
  `z2ui5_cl_popup_to_select` of the popups addon, which this addon no longer
  depends on - it names `z2ui5_cl_cgui_popup=>select( )` now.
- The branch `702`: abaplint's 7.02 downport evaluated a cast or conversion
  inside a `COND` result before the `IF` - also when that branch was not
  taken. In the downported runtime every SAP GUI control event failed (the
  class of an instance handler was looked up by its empty name), every
  `WRITE` of a text that is no number raised `CX_SY_CONVERSION_NO_NUMBER`,
  and the decimals of a list value, the field length of the text editor, a
  related node of the SALV tree and the count of an ALV total could fail
  the same way. The seven places are `IF` / `CASE` in the source now; the
  unit tests pass on the downported code as well.
- CI green again with abaplint 2.120.125, which checks friendship and
  `VALUE` rows more strictly: the test classes reach the protected members
  of the report through a class that is their friend, and give typed rows.
- Selection variants, ALV layouts, the default layout and the SU3 / SPRO
  parameters are saved and deleted for good: abap2UI5 rolls back what an
  app leaves open after `main( )`, and the two stores never committed. The
  report runtime now commits at the end of every roundtrip, as the classic
  implicit commit at the end of a dialog step does, so a report's own
  database changes are kept too - not after a message of type `A` or `X`.
- ALV: Select All, print and export take the rows a filter of a column menu
  lets through. Paged (`set_paging( )`), that filter is a filter of the grid
  like the one of the toolbar - Delete Filter ends it; without paging the
  column menus offer no filter any more (it filtered the rows of the browser
  alone, the backend never heard of it) - the toolbar's filter is the one.
- The ALV and the list activate on NW 7.02 - 7.40 again: they named
  `cl_abap_typedescr=>typekind_int8`, which these releases do not have.
- The 7.02 build has no line of more than 255 characters any more: two
  conditions of the ALV and of the list came out of the downport as one line
  of 449 and of 371 characters, which a 7.02 system cuts on import. The 7.02
  gate reads the line length now (`line_length` in
  `.github/abaplint/abap_702.jsonc`).
- ALV totals and subtotals: a column with a currency or unit
  (`set_column_currency( )`, `set_column_quantity( )`) is totalled per
  currency or unit, as the classic ALV does - 100 EUR and 200 USD were a
  total of 300; the grid stacks the numbers, the printout has a totals line
  each. A paged grid (`set_paging( )`) adds up all rows its filter lets
  through, not only the first rows it holds (`render( sums = )`).
- `z2ui5_cl_cgui_frontend=>gui_upload( )` (GUI_UPLOAD) reads a date or a
  time back as `gui_download( )` writes it - in the user's format (and as
  `YYYYMMDD` / `HHMMSS`, 12-hour times too); a plain move took the first
  eight characters (`05.01.20` of `05.01.2026`) and kept an invalid date.
  A value that is no date stays initial.
- The multiple selection (a select-option, the ALV filter) takes a number
  as the user writes it: `1,5` and `1.234,50` with a decimal comma were
  refused as "enter a valid value".
- The standard F4 of a value table and of a CDS entity: the hit list is the
  first 500 values by the key, not any 500, and a value typed with `*` or
  `+` (`47*`) restricts it as in SAP GUI. The texts are read for the values
  shown only - the whole text table of the language was read and matched
  in a nested loop - and matched on every field the text table shares with
  the value table (a region's text belongs to its country too).
- The conversion exit `ALPHA` runs on input, as in SAP GUI: `4711` typed
  into a parameter or select-option of a data element with `ALPHA`
  (`KUNNR`, `MATNR`, `VBELN`, ...), into the multiple selection or the ALV
  filter of such a column is `0000004711`, so `WHERE kunnr = p_kunnr` finds
  it. The value is shown with its leading zeros afterwards.
- report2UI5 no longer writes wrong code where it used to: `HIDE` is
  `list( )->hide( )` at the statement - the value when `HIDE` runs, not at
  the `WRITE` before it - and works for a table with a header line and in a
  method of a local class (both did not compile); the one set of hidden
  fields is compared field by field (`gv_id2` was taken for `gv_id`). A
  `FORMAT` before a `PERFORM` is the FORM's too, and one left on at the end
  of a FORM is a TODO. `WRITE` passes `CURRENCY`, `UNIT`, `DECIMALS`,
  `ROUND`, `NO-ZERO`, `NO-SIGN`, `NO-GROUPING`, the justification, the
  edit mask, the date formats, `TIME ZONE`, `QUICKINFO`, `INTENSIFIED`,
  `INVERSE` and `INPUT` to `write( )` instead of dropping them.
  `DEFAULT abap_true` (or a constant) of a checkbox or radio button is
  kept; a `USING` parameter written through a field symbol or a reference
  is `CHANGING`; `sy-lisel` / `sy-lilli` in a FORM called from `AT
  LINE-SELECTION` read the clicked line, `sy-lisel(n)` compiles; `MESSAGE
  ... TYPE <variable>` returns on E and A; the `IF sy-subrc` after
  `F4IF_INT_TABLE_VALUE_REQUEST` that read `RETURN_TAB` (and cleared the
  field) is dropped; the SLIS / LVC line types are dropped with their
  tables. Sorts, aggregations, keys, widths, `set_optimize` and the stripes
  of `CL_SALV_TABLE`, and `IT_SORT`, `KEY`, `OUTPUTLEN`, `COL_POS` of
  `REUSE_ALV_*` are mapped. ABAP SQL puts `INTO` behind `WHERE` and `ORDER
  BY`, as strict mode wants; a dynamic `WHERE` is a TODO. The corpus report
  `zr2c_54_listdetails` (test set `src/03`) covers them.
- The XLSX export drops the control characters XML forbids (Excel
  repaired the workbook) and keeps the leading and trailing blanks of a
  cell; the SVG chart escapes the same way (`z2ui5_cl_cgui_context=>
  c_escape_xml( )`, copied from abap-util). Base64 goes through the kernel
  (`CL_WEB_HTTP_UTILITY`, `CL_HTTP_UTILITY`), the ABAP loop is the last
  resort; a data URI without `;base64` is percent-decoded; the MIME type of
  a download comes from abap-util's catalog (`file_get_mimetype( )`).
- The list writes `DD/MM/YY`, `MM/DD/YY`, `DD/MM/YYYY` and `MM/DD/YYYY`
  in the order of the user's date format, as the classic additions do
  (both pairs mean the same) - it put the day or the month first as the
  name said.
- Sample 05 built its flights anew on top of the old ones after Back and
  Execute; sample 09 branched on `sy-dynnr` and `sy-ucomm`, which the
  runtime does not set.
- report2UI5: a global field symbol that one event block, FORM or method
  assigns and another one reads is refused (`global-field-symbol`) - the
  class declared a local one in each, and the second read an unassigned
  one. Whether a block assigns it is read from its statements (an ASSIGN
  ... TO, an ... ASSIGNING), so a `.` inside an ASSIGN (`gt[ k = '1.5' ]`,
  a dynamic name, `->('A.B')`) no longer refuses a report that converts;
  an inline `ASSIGNING FIELD-SYMBOL(<fs>)` is the block's own field symbol
  and shadows the global, which is not declared there as well. A report `/abc/zrep` writes `#abc#cl_zrep.*`, as abapGit names the
  files, not a folder. A line over 255 characters is broken at a token
  boundary (a character literal in two joined with `&`), and refused
  (`long-line`) where it cannot be - it was a TODO, and abapGit's import
  left an empty class. A global renamed for a component of the runtime
  (`message`) is renamed in the bodies of the macros too, and where it is
  passed to a macro as an argument (`add message 1.`) - when the macro's
  body uses that placeholder as a field in every place; one it uses as a
  field and as a component (`ls-&1 = &1.`), or in a statement that does
  not parse, refuses the call (`reserved-name`). A FORM's USING
  parameter a field symbol or a reference is set to (ASSIGN, GET REFERENCE
  OF, REF #( )) is CHANGING. EXIT outside of a loop in an event block gets
  a TODO to check what runs after it. A long report converts in linear
  time. In a package, two reports that would give the same class
  (`ZREPORT`, `Z_REPORT`) get a name each, and SUBMIT starts the right one.
- The playground: a Run started while another one waits settles that one -
  its timer no longer reports two minutes later over the newer Run; a
  `?github=` link asks before it replaces your own report in the editor.
- The command field (`/nCLASS`, a transaction of the catalog) creates a
  class only when it inherits from `z2ui5_cl_cgui_report` - a class whose
  constructor wants parameters ended the app. The command field, the
  palette and `call_transaction( )` find a code of the catalog in any case,
  by one resolver (`z2ui5_cl_cgui_command=>tcode_find( )`).
- Variants and layouts: a user who saves over a shared variant or layout
  of another user keeps its sharing (it vanished for everyone with his
  unchecked box); Save as Variant refuses names of the draft scheme
  (`%...`) and names over 40 characters, and a draft is restored only for
  its owner; a saved layout picked in Change Layout and taken unchanged is
  applied, not saved again; OK in Change Layout keeps the sort order.
- Messages: W, E and A of a roundtrip that opened a popup open the
  message popover when the screen shows again; I messages and a box of
  `_msg_box( )` share the one box.
- The list counts and prints `SKIP n` as n lines; the ALV selection stays
  through a line selection and Back; the text of a transport request is
  read in the logon language; the intent navigation escapes control
  characters.
- ALV: `EDIT` of one column of a classic field catalog no longer makes
  the whole grid editable; a field catalog or sort table set again on the
  shown grid replaces the old one (flags switched off, old sort gone);
  `COLTEXT` heads a column before the DDIC texts; the tooltip of a column
  is on the column; namespaced columns (`/ABC/FIELD`) are bound relative to
  the row; dropdown texts are escaped once; subtotals follow the sort
  order; the CSV export is sorted as the layout; `to_text( )` prints the
  aggregation of a column, not always its total. The page buttons
  (`cs_page`, `get_page( )`, `get_page_offset( )`, `page_turn( )`) are
  deprecated - the grid scrolls through a window of rows.
- SAP GUI stand-ins: the SALV columns list the columns of an `.INCLUDE`;
  an expander of the SALV tree raises `EXPAND_EMPTY_FOLDER`; the SALV table
  finds its table by the attribute name after the draft; the text editor
  wraps a line longer than the field of the table instead of cutting it;
  the state of the tree, the SALV stand-ins, the text editor, the HTML
  viewer, the container, the demo output and the application log is
  PROTECTED, so the transpiled runtime restores it from the draft.
- The helpers of `z2ui5_cl_cgui_context` copied from abap-util follow
  its fixes: on ABAP Cloud the labels of a data element are read again
  (the XCO call failed on its parameter types, so every column and field
  fell back to its name), and an `INT8` is typed for the model without
  the typekind constant 7.02 lacks.

- The value help (`z2ui5_cl_cgui_select`) shows a column with a namespace
  (`/SCWM/...`) again: its cell bound `{/SCWM/...}`, an absolute path read
  from the model root, and stayed empty. The column name now goes through
  `z2ui5_cl_ui5_view_builder=>component_path( )`; every other name is
  unchanged. abaplint is 2.120.120.
- An obligatory list box (`AS LISTBOX` of the selection screen) no longer
  sets `required` on its `sap.m.Select`: the property exists from UI5 1.74
  on, and the floor is 1.71. The label still marks the field, and the
  obligatory check of the backend is unchanged.
- The abap2UI5-linter is 0.12.0 (`@abap2ui5/linter`). Its new warnings on
  `z2ui5_cl_cgui_report` are waived in `abap2ui5lint.jsonc` with the
  reason: `nonpublic-data-reference` for the protected copies of the grid's
  field catalog and layout, `nonserializable-attribute` for
  `mo_cgui_screen`, which no roundtrip carries.
- The abap2UI5-linter is 0.11.2 (`@abap2ui5/linter`,
  `@abap2ui5/linter-render`). It fixed the false positives 0.11.0 was
  written around, so the workarounds are gone: two string templates with a
  line-breaking expression are inline again (the right-aligned list text of
  the ALV, the owner of a saved layout), the input type of a parameter is
  an IF/ELSEIF again, and the selection screen is rendered by the gate
  again (no longer excluded from `render-error`). The tab bar of the
  selection screen hands its key over with `arg` instead of a one-row
  `t_arg`.
- The value help (`z2ui5_cl_cgui_select`) picked nothing in the browser on
  abap2UI5 1.149.0: its confirm read `selectedContexts[0]/sPath`, which a UI5
  event parameter cannot index, and the selection mark it fell back on never
  reached the backend for a windowed table. The confirm now hands over the
  path of the item picked.
- The HTML viewer asked for abap2UI5's HTMLFrame by a literal class name,
  which the namespace rename does not rewrite - the name is derived from the
  view builder's now (`npm run rename` was red).
- Tests: the unit tests, the runtime and the browser test of report2UI5
  build again on the 1.149.0 runtime (transpiler 2.14 - the host's
  `_ddic.mjs` and a program's `$main`), the HTML viewer tests follow the
  HTMLFrame that 1.149.0 brings, and a browser test picks a row of the value
  help.

- A link to the selection screen (`z2ui5_cl_cgui_command=>url_from_range( )`)
  wrote a select-option line with NB or NP as its low value only, and the
  link read it back as EQ or CP - the opposite selection. NB is written as
  the negated interval (`!A..B`), NP as the negated pattern (`!A*`).
- A tabstrip of a dynpro without an active tab selected the first tab
  found from a stale `sy-tabix` (the builder's last append), not the first
  tab of that tabstrip.
- The site showed the `.clas.xml` of a conversion with broken markup: the
  attribute highlighting matched the class of the tag highlighting.
- The pages workflow builds the site for a pull request that changes the
  corpus of report2UI5, whose reports are the site's examples.
- The gates run against abap2UI5 1.151.0 (`1.151.0-702` for 7.02), whose
  windowed table the addon needs - pinned to the tag again now that it is
  cut; the core pin moved from 1.149.0 over 1.150.0. The lint takes
  abap2UI5's packages `src/00` to `src/02` only: `src/03` is its
  installation package (the ICF handler and the BSP), which nothing here
  uses.
- The list levels follow the classic report: CALL SCREEN in
  `at_line_selection( )` (or a tree node) returns to the list - what
  follows the call is the secondary list, Back the list clicked - instead of
  an empty page and the selection screen; what `at_user_command( )` writes,
  shows as ALV or tree is a secondary list (`set_lsind( lsind( ) - 1 )`
  replaces the list shown), not lines appended to the list; SET PF-STATUS
  belongs to its list level and screen and comes back with them, a run
  starts with none; Back from a secondary list with a grid drops that grid -
  its double click and functions no longer took the events of the list
  below.
- A run that ends on the selection screen restarts the report as Back did:
  an E message, LEAVE LIST-PROCESSING, an empty list, the upload dialog or a
  cancelled popup kept what START-OF-SELECTION had collected, and the next
  Execute added to it. The output of the run is dropped with it.
- START-OF-SELECTION waits for CALL SCREEN and for a popup that answers
  with a user command (POPUP_TO_CONFIRM, POPUP_TO_DECIDE, the values, the
  transport request): END-OF-SELECTION, the page footer and "List contains
  no data" follow the dynpro and the answer, instead of running before them
  or never. `popup_to_confirm( )` and `popup_transport( )` without `then`
  answer a run too.
- The multiple selection and the F4 of the selection screen refuse a field
  the user cannot change - NO-DISPLAY (a switch SUBMIT sets) or not ready
  for input - and the multiple selection a parameter, as the URL does: a
  crafted event set such a field, or ended in an assignment error.
  `z2ui5_cl_cgui_selscreen=>ty_s_field` has `read_only`.
- CALL SELECTION-SCREEN ... AS WINDOW runs AT SELECTION-SCREEN OUTPUT, ON
  field and AT SELECTION-SCREEN for the screen called, as SAP GUI does for
  every selection screen - an E message keeps the dialog; its parameters
  are converted to upper case and ALPHA like those of the selection screen
  (`mat1` stayed lower case and found nothing).
- The checks of the selection screen run in the classic order: VALUE
  CHECK with OBLIGATORY before any AT SELECTION-SCREEN ON field; ON BLOCK
  after the last field of its block and ON RADIOBUTTON GROUP after the last
  button of its group, not after all fields. A block in a block: ON BLOCK
  of the outer one ran for none of its fields after the inner block (or not
  at all) - `ty_s_field` has `blocks`, the named blocks a field is in.
- The user command of a radio button group is wired from the selection AT
  SELECTION-SCREEN OUTPUT left, not from the one the group was declared
  with: a group the PBO switched raised no user command from the button
  just deselected.
- `popup_to_decide_list( )` leaves out the lines of its SPOPLI table with
  HIDE or INACTIVE - they were offered and could be picked; the answer is
  still the line of the table.
- `z2ui5_cl_cgui_popup=>get_values( )`: a required multi listbox can be
  confirmed - the check read its value, which a multi listbox never has,
  and not the keys picked.
- The CL_SALV_TABLE stand-in passes the sorts (`add_sort( )`, with their
  subtotals), the totals (`add_aggregation( )`), the column order
  (`set_column_position( )`), `set_zero( )`, `set_alignment( )` and the
  tooltip of a column on to the grid - they were taken without effect, so
  a kept SALV showed no totals and no initial sort. A minimum, maximum or
  average and `set_color_column( )` still have no counterpart. The field
  catalog of the ALV reads TOOLTIP.
- A control that is freed (`free( )`, the controls of the list of the run
  before, of a list level left, a custom control area filled anew) no
  longer travels with the draft and every response: its object, its text,
  HTML and buttons, its handlers and its grid are dropped - each Execute of
  a report with controls added them for good.
- The tree builds its view and takes the ticks over with an index, and the
  chart finds the category of a row with a hashed lookup - both scanned
  all nodes or categories per row, which a tree of thousands of nodes or a
  chart over a large ALV felt on every roundtrip.
- Found by a unit-test run on a system (S/4HANA), green in the transpiled
  runtime:
  - The fresh start of a report - its attributes back to their start
    values - ended in the runtime error `MOVE_TO_LIT_NOTALLOWED_NODATA` for
    a report class with a public `READ-ONLY` attribute: the runtime wrote
    it by name, and only the class that declares it may. Such an attribute
    is left as it is.
  - ``call_screen( `100` )`` showed a dynpro without its PBO: the screen
    number came back as `1000`, not `0100`. `cgui_dynnr_norm( )` writes the
    digits out, right-aligned in four places, without a move into a
    numeric text field.
  - The unit tests of `z2ui5_cl_cgui_classic` saved variants, ALV layouts
    and parameters into the table of ui-kit under names that are the same
    on every run, so the run of a second user met the rows of the first (a
    private layout it may not save over, customizing parameters set before
    the test set any). They use a store in memory now.

**Breaking: object names of at most 25 characters**

- Fifteen public classes and interfaces were longer than 25 characters, the
  limit a namespace rename of up to 10 characters needs (30 minus the 5 it
  adds). For one naming scheme all twelve `z2ui5_cl_cgui_gui_*` lose the
  `gui_`: `z2ui5_cl_cgui_gui_alv_grid` is `z2ui5_cl_cgui_alv_grid`, and the
  same for `_alv_toolbar`, `_column_tree`, `_container`, `_easy_split`,
  `_html_viewer`, `_list_tree`, `_picture`, `_simple_tree`, `_textedit`,
  `_toolbar` and `_view`. Further: `z2ui5_cl_cgui_salv_columns` ->
  `z2ui5_cl_cgui_salv_cols`, `z2ui5_cl_cgui_salv_settings` ->
  `z2ui5_cl_cgui_salv_config`, `z2ui5_cl_cgui_abap_browser` ->
  `z2ui5_cl_cgui_browser`, `z2ui5_if_cgui_tree_handler` ->
  `z2ui5_if_cgui_tree_events`, `z2ui5_if_cgui_variant_store` ->
  `z2ui5_if_cgui_variants`, `z2ui5_if_cgui_layout_store` ->
  `z2ui5_if_cgui_layouts`. Members are unchanged. report2UI5 writes the new
  names; a class converted before needs the names replaced (or converting
  again). Delete the old objects after the pull. A major release.
- `npm run rename` and the manual workflow `build-rename`: abap2UI5's
  namespace rename for this addon, references to abap2UI5 renamed along.
**A large ALV in pages, sorted and filtered over all rows**

- `set_paging( n )` shows n rows a page and the toolbar turns the pages
  (first, previous, next, last - `z2ui5_cl_cgui_alv=>cs_event-page` with a
  `cs_page` value). The report runtime cuts the page out of the order of
  all rows (`page_order( )` of the ALV: the filter of the grid, the search
  and the sort of the layout) into a copy the grid binds
  (`mr_cgui_alv_page`, the rows in all `mv_cgui_alv_total`), so a sort or a
  filter runs over all rows and not over the page shown; hotspots, line
  selection, cell clicks, input and F4 lead from the row the browser shows
  to the table's row through the copy. The columns of a paged grid have no
  sort in their menu - the layout sorts. abap2UI5's `window_bind_tab( )` is
  not used: the core removes it after 1.152.0, and this works on every core
  from the pin on.
- The table control of a dynpro binds all its lines and renders 50 at a
  time (`z2ui5_cl_cgui_view=>cv_tc_window`).

**report2UI5: a SALV with a GUI status of its own**

- `x->set_screen_status( pfstatus = 'S' ... )` of a SALV the stand-ins
  take over adds the report's functions of status S (from the `.prog.xml`)
  as buttons of the grid - each raises `added_function` as the classic
  toolbar did; the SALV functions of the status (`&ALL`, `&ILT`, ...) stay
  the grid's. Before, the call was kept and did nothing: the buttons were
  gone.
- A handler `FOR EVENT added_function OF cl_salv_events` - the class that
  declares the event - is taken over like one of `cl_salv_events_table`
  (refused for a SALV tree); `c_functions_none` / `_default` / `_all` are
  constants of `z2ui5_cl_cgui_salv_table`; a `FORM` parameter typed with a
  SALV type (`salv_de_function`, ...) gets the type of the stand-ins.
- The corpus report `zr2c_53_salvstatus` (test set `src/03`) covers the
  three. Found on `ZAFL_VIEWER` of abap-fm-logger, which converts now.

**Typed UI5 bindings from the ABAP type (`z2ui5_cl_cgui_context`)**

- `ui5_binding_typed( path val )` writes the binding of a field with the
  UI5 type of its ABAP type - Date and Time with the source pattern the
  model carries, Integer and Float with grouping and the decimals of a
  packed number, Currency / Unit with `currency_path` / `unit_path`;
  `ui5_binding_typed_comp( struc comp )` does the same for a cell of a
  table template and takes the reference field of an amount or a quantity
  from the DDIC (`rtti_get_ref_field`, on-premise only).
  `ui5_get_type_require( )` is the `core:require` the types need.
  `ui5_binding_by_kind`, `ui5_get_model_type` and `ui5_get_format_options`
  are the parts. The ALV's cell bindings use them now - unchanged output
  (abap2UI5/abap2UI5#2964).

**The site is VitePress**

- <https://abap2ui5-addons.github.io/abap-cloud-gui/> is built with VitePress
  (`site/.vitepress`): a home page, a guide (`/guide`) and the report2UI5
  playground on a page of its own (`/playground`), with search and a dark
  mode. The playground keeps its code (`site/playground.mjs`, bundled with
  esbuild as before) and is mounted by a Vue component; links to the old
  sections (`#samples`, `#playground`, `#package`) lead to it.
- Two pages for report2UI5: **Samples** (`/samples`) - the converted
  reports of the corpus, the report, its class and the running app; and
  **Playground** (`/playground`) - your own report, the package, and an
  **import from GitHub**: a link to a `.prog.abap` opens it in the editor
  with its text pool, a link to a repository or a folder converts its
  reports as a package (each one opens in the editor from the table).
  `?github=<link>` imports at once.
- The playground reads top to bottom: where to start from (your own
  source, a GitHub link, an abapGit zip - as tabs), the class report2UI5
  writes, the preview, and the conversion in detail in tabs (what
  happened, refused, to do, mapped, the migration report, the summary of
  a package). Run in the preview of your own report starts the app again
  - it did not start since the move to VitePress, whose root element has
  the id the frame had.
- `/playground#package` (and `#zip`) opens the zip tab, `#github` the
  GitHub tab - the old link `…/abap-cloud-gui/#package` lands there too.
  `npm run site` builds into `build/site` as before, `npm run site:dev`
  starts the dev server.

**report2cloud is report2UI5, and converts the user interface only**

- Renamed: `tools/report2ui5`, `npm run report2ui5` (and `report2ui5:coverage`,
  `:package`, `:web`, `:docs`, `test:report2ui5`), the workflows
  `report2ui5.yaml` and `report2ui5-web.yaml`. The ABAP objects keep their
  names (`z2ui5_cl_cgui_r2c_*` in `src/03`).
- It converts the selection screen, the event blocks, the list, the ALV,
  the messages and the popups. The logic of a report is copied as it is
  written, and whether it runs on the target system is the user's to check.
- Removed: the release check of tables and APIs for ABAP Cloud (the
  migration report no longer lists them), `--successors`, `--wrappers`,
  `--atc`, the ABAP Cloud lint of `--check` (v750 only), the call graph and
  migration order of a package (`estate.md` is now `summary.md`), the AI
  assistant of the site and `report2cloud:eval` with its workflow.
- `tools/report2cloud/lib/{convert,textpool,report}.mjs` stay as a
  re-export of the new path, and `convert( )` still answers `release` -
  always empty - for the consumers of 1.0.0 (abap2UI5/mcp-server's
  `migrate_report`).
- No longer refused, copied as written: `EXEC SQL`, `CALL TRANSACTION ...
  USING` and the `BDC_*` function modules, `GENERATE REPORT` /
  `SUBROUTINE POOL`, `INSERT REPORT`, `SUBMIT ... VIA JOB`.

## 1.0.0 - 2026-10-30

The first release: the report runtime, report2cloud and the tools around
them. Install it with abapGit - the repository at the tag, or the zip of the
GitHub release (`abap-cloud-gui-1.0.0.zip`, and `abap-cloud-gui-1.0.0-702.zip`
downported for NetWeaver 7.02). It needs abap2UI5 and nothing else.

From 1.0.0 on the public API of the classes in `src/01` follows semantic
versioning: a method, parameter, attribute, constant or type removed,
renamed or retyped is a major release; something added is a minor one;
a fix a patch. The views it renders and the texts it shows are not part of
it.

**The report runtime** (`z2ui5_cl_cgui_report` and its classes)

- The event blocks as methods: `INITIALIZATION`, `AT SELECTION-SCREEN`
  with `OUTPUT`, `ON field`, `ON BLOCK`, `ON RADIOBUTTON GROUP`,
  `ON VALUE-REQUEST` and `ON HELP-REQUEST`, `START-OF-SELECTION`,
  `END-OF-SELECTION`, `AT LINE-SELECTION`, `AT USER-COMMAND`, `AT PFnn`.
- The selection screen: `PARAMETERS`, `SELECT-OPTIONS` with the multiple
  selection, blocks, lines, comments, push buttons, checkboxes, radio
  buttons, listboxes, tabbed blocks, `LOOP AT SCREEN`, `MEMORY ID`, the
  screens of `BEGIN OF SCREEN` as a window or a subscreen; a phone layout.
- Value helps: fixed values, value and text tables, search helps,
  `MATCHCODE OBJECT`, CDS value helps (`value_help_entity`), F4 inside the
  range popup.
- Selection variants on the server (`Z2UI5_T_19`) or in the browser,
  shared and protected, dynamic dates; the last entries; a draft of a
  selection screen left without executing (`set_draft( )`).
- Parameters on three levels: the user's (`SU3`), the installation's
  customizing (`SPRO`) and the system's (`set_system_parameters( )`).
- The list: `WRITE` with positions, `UNDER`, colours, hotspots, `HIDE`,
  checkboxes and icons, `ULINE`, `NEW-PAGE`, secondary lists, `READ LINE` /
  `MODIFY LINE`; print as PDF, execute in background.
- The ALV (`CL_SALV_TABLE`): columns from RTTI and the DDIC, sort, filter,
  totals and subtotals, layouts on the server (`Z2UI5_T_18`), Excel
  export, editable cells, a toolbar of the report's own, a chart; the ALV
  tree (`CL_SALV_TREE`) and the tree lists of `RS_TREE_LIST_DISPLAY`.
- Messages in a status bar and a popover, the application log as their
  source, the popups of `POPUP_TO_CONFIRM`, `POPUP_TO_DECIDE`,
  `POPUP_GET_VALUES` and the transport request.
- `SUBMIT` with its values, a variant, another selection screen or as a
  window; `CALL SELECTION-SCREEN`; `CALL TRANSACTION` through a catalog of
  the installation; the command field and the command palette.
- Dynpros of fields: `CALL SCREEN` (of another class too), PBO and PAI,
  `SET SCREEN`, tabstrips, subscreens, table controls.
- Stand-ins of the SAP GUI controls (`z2ui5_cl_cgui_gui*`): the containers,
  the text editor with F1 and F4, the HTML viewer with SAPEVENT, the
  toolbar, the picture, the simple, column and list trees, `cl_gui_alv_grid`;
  `cl_demo_output` and `cl_abap_browser`.
- The Fiori launchpad: the shell title, the startup parameters on the
  selection screen, intent navigation (`call_intent( )`, the catalog).
- ABAP Cloud, Standard ABAP from 7.50 and, downported, NetWeaver 7.02; UI5
  from 1.71.

**report2cloud** (`tools/report2cloud`, Node.js, not part of the ABAP
package)

- A classic report into a class of the runtime - deterministic, and it
  refuses with `file:row:col` what has no counterpart, each refusal with a
  page of why and the rewrite. Includes inlined, macros expanded, header
  lines rewritten, the text pool and the GUI status of the `.prog.xml`.
- The migration report: the TODOs, the objects not released on ABAP Cloud
  with their successors, the ATC findings of the report (`--atc`), the
  target mapping of the launchpad tile.
- A whole package in one run, with the order to migrate in; the
  measurement over a folder (`report2cloud:coverage`) and over the
  open-source reports of the web (`report2cloud:web`).
- The AI loop of the site measured on the refused reports
  (`report2cloud:eval`).
- The site (<https://abap2ui5-addons.github.io/abap-cloud-gui/>): the
  converter in the browser, the samples running beside it, an AI assistant
  for the refused statements and for polishing the class.
- `migrate_report` of the abap2UI5 MCP server (since its 1.0.0) runs it
  for an agent.
