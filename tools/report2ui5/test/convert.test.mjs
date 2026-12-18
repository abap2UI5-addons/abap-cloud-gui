// The conversion of the corpus: snapshots of every generated file and of
// the migration report, the abapGit format of the files, and the mapping
// table construct by construct. UPDATE_SNAPSHOTS=1 writes the snapshots
// anew, and the test set src/03 - review the diff before committing it.
import { test } from "node:test";
import assert from "node:assert/strict";
import { existsSync, mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { convert, defaultClassName, FRONTEND, GUI, RESERVED_METHODS, SALV, UNCATALOGUED } from "../lib/convert.mjs";
import { corpus, convertEntry, inTestSet, SNAPSHOTS, TEST_SET } from "./corpus.mjs";
import { parseTextpool } from "../lib/textpool.mjs";
import { dependenciesOf, dependencyIndex } from "../lib/deps.mjs";
import { tmpdir } from "node:os";

const UPDATE = process.env.UPDATE_SNAPSHOTS === "1";
const entries = corpus();
const converted = new Map(entries.map((e) => [e.name, convertEntry(e)]));
const classOf = (name) => {
  const { result } = converted.get(name);
  return result.draft[`${result.className}.clas.abap`];
};

test("the corpus has ten reports and more", () => {
  assert.ok(entries.length >= 10, `${entries.length} reports in test/corpus`);
});

for (const e of entries) {
  test(`snapshot: ${e.name}`, () => {
    const { result, report } = converted.get(e.name);
    const dir = join(SNAPSHOTS, e.name);
    const actual = { ...result.files, [`${result.className}.migration.md`]: report };
    if (UPDATE) {
      rmSync(dir, { recursive: true, force: true });
      mkdirSync(dir, { recursive: true });
      for (const [name, text] of Object.entries(actual)) writeFileSync(join(dir, name), text);
      return;
    }
    assert.ok(existsSync(dir), `no snapshot for ${e.name} - run UPDATE_SNAPSHOTS=1 npm run test:report2ui5`);
    assert.deepEqual(readdirSync(dir).sort(), Object.keys(actual).sort(), "the generated files");
    for (const [name, text] of Object.entries(actual)) {
      assert.equal(text, readFileSync(join(dir, name), "utf8"), `${e.name}/${name} differs from its snapshot`);
    }
  });

  test(`test set src/03: ${e.name}`, () => {
    const c = converted.get(e.name);
    const mine = readdirSync(TEST_SET).filter((f) => f.startsWith(`${c.result.className}.`)).sort();
    if (UPDATE) {
      for (const f of mine) rmSync(join(TEST_SET, f));
      if (inTestSet(c)) for (const [name, text] of Object.entries(c.result.files)) writeFileSync(join(TEST_SET, name), text);
      return;
    }
    if (!inTestSet(c)) {
      assert.deepEqual(mine, [], `${e.name} is not in CLOUD_READY (test/corpus.mjs) - not in src/03, which activates on ABAP Cloud too`);
      return;
    }
    assert.deepEqual(mine, Object.keys(c.result.files).sort(), `src/03 holds the files of ${e.name} - run UPDATE_SNAPSHOTS=1 npm run test:report2ui5`);
    for (const [name, text] of Object.entries(c.result.files)) {
      assert.equal(readFileSync(join(TEST_SET, name), "utf8"), text, `src/03/${name} differs from the conversion`);
    }
  });

  test(`deterministic: ${e.name}`, () => {
    const again = convertEntry(e);
    assert.deepEqual(again.result.draft, converted.get(e.name).result.draft);
    assert.equal(again.report, converted.get(e.name).report);
  });

  test(`abapGit format: ${e.name}`, () => {
    const { result } = converted.get(e.name);
    for (const [name, text] of Object.entries(result.draft)) {
      if (name.endsWith(".xml")) {
        assert.ok(text.startsWith("﻿<?xml"), `${name}: the sidecar starts with the BOM`);
        assert.match(text, new RegExp(`<CLSNAME>${result.className.toUpperCase()}</CLSNAME>`));
        assert.ok(!/'/.test(text), `${name}: an apostrophe is written as &apos;`);
      } else {
        assert.ok(!text.startsWith("﻿"), `${name}: no BOM in ABAP source`);
      }
      assert.ok(!text.includes("\r"), `${name}: LF only`);
      assert.ok(!text.includes("\t"), `${name}: no tabs`);
      assert.ok(text.endsWith("\n") && !text.endsWith("\n\n"), `${name}: exactly one newline at the end`);
      text.split("\n").forEach((line, i) => {
        assert.ok(!/\s$/.test(line), `${name}:${i + 1}: trailing blank`);
        assert.ok(line.length <= 255, `${name}:${i + 1}: ${line.length} characters`);
      });
    }
  });
}

// ------------------------------------------------------------- mapping table

test("PARAMETERS: type, DEFAULT, OBLIGATORY, LOWER CASE, selection texts", () => {
  const abap = classOf("zr2c_01_hello");
  assert.match(abap, /DATA p_name {2}TYPE string\./);
  assert.match(abap, /p_times = 3\./);
  assert.match(abap, /screen->parameter\( val {8}= p_name\n {23}text {7}= `Your name`\n {23}obligatory = abap_true/);
  assert.match(abap, /set_title\( `Hello World` \)\./);
});

test("SELECT-OPTIONS FOR a TABLES field: range attribute, the TABLES work area dropped", () => {
  const { result } = converted.get("zr2c_02_flights");
  const abap = classOf("zr2c_02_flights");
  assert.match(abap, /DATA s_fldate TYPE RANGE OF sflight-fldate\./);
  assert.match(abap, /DATA p_carrid TYPE sflight-carrid\./, "LIKE a field of the dropped TABLES becomes TYPE");
  assert.ok(!/DATA sflight /.test(abap));
  assert.ok(result.mapped.some((m) => /^TABLES sflight/.test(m.classic) && /dropped/.test(m.target)));
});

test("the header line of a select-option becomes a work area", () => {
  const abap = classOf("zr2c_02_flights");
  assert.match(abap, /DATA ls_s_fldate LIKE LINE OF s_fldate\./);
  assert.match(abap, /ls_s_fldate-sign {3}= 'I'\./);
  assert.match(abap, /APPEND ls_s_fldate TO s_fldate\./);
});

test("BEGIN OF BLOCK WITH FRAME TITLE TEXT-001: the text of the text pool", () => {
  assert.match(classOf("zr2c_02_flights"), /screen->block_begin\( `Flights`/);
});

test("TOP-OF-PAGE, END-OF-SELECTION, HIDE and AT LINE-SELECTION", () => {
  const abap = classOf("zr2c_02_flights");
  // the global data starts fresh on its own - the runtime restarts the
  // report on Back from the list (set_fresh_start( )), no CLEAR is written
  assert.match(abap, /METHOD start_of_selection\.\n\n {4}SELECT /);
  assert.match(abap, /METHODS top_of_page REDEFINITION\./);
  // END-OF-SELECTION is the event of the runtime, which runs it after the
  // RETURN of START-OF-SELECTION as well
  assert.match(abap, /PROTECTED SECTION\.[\s\S]*METHODS end_of_selection REDEFINITION\.[\s\S]*PRIVATE SECTION/);
  assert.match(abap, /message\( lv_message \)\.\n {6}RETURN\./);
  assert.doesNotMatch(abap, /end_of_selection\( \)/);
  assert.match(abap, /METHOD end_of_selection\.\n\n {4}skip\( \)\./);
  // HIDE: a, b, c. is one call at the statement - the values as they are then
  assert.match(abap, /ENDIF\.\n {6}list\( \)->hide_field\( name = `GS_FLIGHT-CARRID`\n\s+val  = gs_flight-carrid\n\s+\)->hide_field\( name = `GS_FLIGHT-CONNID`\n\s+val  = gs_flight-connid\n\s+\)->hide_field\( name = `GS_FLIGHT-FLDATE`\n\s+val  = gs_flight-fldate \)\.\n {6}gv_total = /);
  assert.doesNotMatch(abap, /hide {4}=/);
  // the runtime restores the fields before at_line_selection( ) - nothing is written for it
  assert.match(abap, /METHOD at_line_selection\.\n\n {4}READ TABLE gt_flight INTO gs_flight/);
  assert.doesNotMatch(abap, /lt_hide|hide_restore/);
});

test("ABAP SQL in strict mode: host variables escaped, the lists separated", () => {
  const abap = classOf("zr2c_02_flights");
  assert.match(abap, /SELECT carrid, connid, fldate, price, currency, seatsmax, seatsocc/);
  // INTO and UP TO behind WHERE and ORDER BY, as strict mode wants them
  // and ORDER BY PRIMARY KEY in front of them (select_add_order_by)
  assert.match(abap, /\n {6}WHERE carrid = @p_carrid\n {8}AND fldate IN @s_fldate\n {6}ORDER BY PRIMARY KEY\n {6}INTO TABLE @gt_flight\n {6}UP TO @p_max ROWS\./);
  assert.match(classOf("zr2c_04_salv"), /ORDER BY carrid, connid\n {6}INTO TABLE @gt_spfli\n {6}UP TO @p_rows ROWS\./, "ORDER BY is a list as well");
  assert.match(classOf("zr2c_05_reuse"), /SELECT \* FROM scarr WHERE currcode = @p_curr ORDER BY PRIMARY KEY INTO TABLE @gt_scarr\./, "one line stays one line");
});

test("MESSAGE: literal, text symbol, message class short and long form, DISPLAY LIKE, sy-msgty", () => {
  const abap = classOf("zr2c_07_messages");
  assert.match(abap, /MESSAGE e010\(zr2c\) WITH p_type INTO DATA\(lv_message\)\.\n {6}message\( text = lv_message\n {15}type = `E` \)\.\n {6}RETURN\./);
  assert.match(abap, /MESSAGE ID 'ZR2C' TYPE 'E' NUMBER '011' WITH p_num 'is negative' INTO lv_message\./);
  assert.match(abap, /message\( 'A status message' \)\./);
  assert.match(abap, /message\( text = gv_text\n {17}type = `W` \)\./, "S DISPLAY LIKE E is a warning");
  assert.match(abap, /MESSAGE s013\(zr2c\) WITH p_num INTO gv_text\./, "MESSAGE ... INTO stays, with the class of MESSAGE-ID");
  assert.match(abap, /type = sy-msgty \)\./);
  const { result } = converted.get("zr2c_07_messages");
  assert.ok(result.todos.some((t) => /TEXT-001 is not in the text pool/.test(t.message)));
});

test("FORM / PERFORM: USING, CHANGING, TABLES STRUCTURE, VALUE( ), RANGES", () => {
  const abap = classOf("zr2c_03_forms");
  assert.match(abap, /METHODS build_items\n {6}IMPORTING\n {8}VALUE\(iv_count\) TYPE i\n {6}CHANGING\n {8}ct_items TYPE ty_items\./);
  assert.match(abap, /TYPES ty_t_gs_template LIKE STANDARD TABLE OF gs_template WITH DEFAULT KEY\./);
  assert.match(abap, /total\( EXPORTING\n {13}iv_discount = p_disc\n {11}CHANGING\n {13}it_items {4}= gt_items\n {13}cv_net {6}= gv_net \)\./);
  assert.match(abap, /write_item\( ls_item \)\./);
  assert.match(abap, /output\( \)\./);
  assert.match(abap, /DATA lr_big LIKE RANGE OF ls_item-quantity\./);
});

test("AT SELECTION-SCREEN ON field: CASE field, an E message returns", () => {
  assert.match(classOf("zr2c_03_forms"), /CASE field\.\n {6}WHEN `P_ITEMS`\./);
});

test("CL_SALV_TABLE: one alv( ) chain with title, column texts, hidden columns; TRY/CATCH cx_salv_* gone", () => {
  const abap = classOf("zr2c_04_salv");
  assert.match(abap, /alv\( gt_spfli\n {8}\)->set_title\( 'Flight connections'\n {8}\)->set_column_text\( name = `CITYFROM`\n {28}text = 'Departure city'\n {8}\)->set_column_hidden\( `MANDT`\n {8}\)->set_column_hidden\( `FLTIME` \)\./);
  assert.ok(!/salv/i.test(abap.replace(/report2ui5/g, "")), "no CL_SALV_* left");
  assert.ok(!/TRY\./.test(abap));
});

test("CL_SALV_TABLE: a column of an inline CAST - DATA(x) = CAST cl_salv_column_table( o->get_columns( )->get_column( ) )", () => {
  const src = "REPORT zt.\nTYPES: BEGIN OF ty, a TYPE i, b TYPE i, END OF ty.\nDATA gt TYPE STANDARD TABLE OF ty WITH DEFAULT KEY.\nDATA go TYPE REF TO cl_salv_table.\nSTART-OF-SELECTION.\n"
    + "  cl_salv_table=>factory( IMPORTING r_salv_table = go CHANGING t_table = gt ).\n"
    + "  DATA(lo_col) = CAST cl_salv_column_table( go->get_columns( )->get_column( 'A' ) ).\n"
    + "  lo_col->set_long_text( 'Amount' ).\n"
    + "  DATA(lo_print) = go->get_print( ).\n"
    + "  go->display( ).\n";
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals.map((x) => x.message), []);
  assert.match(r.files["zcl_t.clas.abap"], /alv\( gt\n {8}\)->set_column_text\( name = `A`\n {28}text = 'Amount' \)\./);
});

test("REUSE_ALV_GRID_DISPLAY: field catalog, title, USER_COMMAND callback as at_line_selection", () => {
  const abap = classOf("zr2c_05_reuse");
  assert.match(abap, /alv\( gt_scarr\n {8}\)->set_title\( 'Airlines'/);
  assert.match(abap, /set_column_text\( name = `CURRCODE`\n {28}text = 'Currency'/, "APPEND VALUE #( ) to the field catalog");
  assert.match(abap, /set_column_hidden\( `MANDT`/);
  assert.match(abap, /\)->set_line_selection\( \)\./);
  assert.match(abap, /METHOD at_line_selection\.[\s\S]*READ TABLE gt_scarr INTO gs_scarr INDEX row\./);
  assert.ok(!/slis_|fieldcat|build_fieldcat|sy-subrc <> 0/.test(abap), "field catalog, layout and the EXCEPTIONS check are gone");
});

test("dynamic selection screen: MODIF ID, USER-COMMAND, LOOP AT SCREEN, push button, F4", () => {
  const abap = classOf("zr2c_06_dynamic");
  assert.match(abap, /radiobutton\( val {10}= p_disp\n {24}text {9}= `Display material`\n {24}group {8}= `MODE`\n {24}user_command = `MODE`/);
  assert.match(abap, /checkbox\( val {10}= p_expert\n {21}text {9}= `Expert settings`\n {21}user_command = `EXPERT`/);
  assert.match(abap, /DATA\(lt_screen\) = screen->loop_at_screen\( \)\.\n {4}LOOP AT lt_screen INTO DATA\(ls_screen\)\./);
  assert.match(abap, /ls_screen-active = abap_false\./);
  assert.match(abap, /ls_screen-required = abap_true\./);
  assert.match(abap, /screen->modify_screen\( ls_screen \)\./);
  assert.match(abap, /\)->button\( text {2}= b_reset\n {19}event = `RESET`/);
  assert.match(abap, /parameter\( val        = p_plant\n {22}text       = `Plant`\n {22}value_help = abap_true/);
  assert.match(abap, /value_help_popup\( tab = gt_plant\n {26}col = `WERKS` \)\./);
  assert.match(abap, /METHOD at_user_command\.[\s\S]*at_selection_screen_ucomm\( ucomm \)\./);
  assert.match(abap, /METHOD at_selection_screen\.[\s\S]*at_selection_screen_ucomm\( `ONLI` \)\./);
  assert.match(abap, /METHOD at_selection_screen_ucomm\.\n\n {4}CASE ucomm\./, "sscrfields-ucomm became ucomm");
  assert.match(abap, /CLEAR: p_matnr, p_name, p_qty, p_plant, p_token\./);
});

test("list: FORMAT in a branch is a runtime color, AS CHECKBOX, AS ICON, NEW-PAGE, SKIP n", () => {
  const abap = classOf("zr2c_08_listformat");
  assert.match(abap, /DATA lv_color TYPE string\./);
  assert.match(abap, /lv_color = z2ui5_cl_cgui_list=>cs_color-positive\./);
  assert.match(abap, /list\( \)->write_as_checkbox\( gs_task-done \)\./);
  assert.match(abap, /list\( \)->write_as_icon\( `sap-icon:\/\/accept` \)\./);
  assert.match(abap, /list\( \)->new_page\( \)\./);
  assert.match(abap, /(^|\s)skip\( 2 \)\./);
  assert.match(abap, /color = z2ui5_cl_cgui_list=>cs_color-total/, "an explicit COLOR 3 wins over FORMAT");
});

test("local classes and interfaces: locals_def when the class is typed with them", () => {
  const { result } = converted.get("zr2c_09_localclass");
  assert.match(result.files["z2ui5_cl_cgui_r2c_09.clas.locals_def.abap"], /^INTERFACE lif_rounding\./);
  assert.match(result.files["z2ui5_cl_cgui_r2c_09.clas.locals_imp.abap"], /^CLASS lcl_calculator IMPLEMENTATION\./);
  assert.match(classOf("zr2c_09_localclass"), /DATA go_calc TYPE REF TO lif_rounding\./);
});

test("legacy statements: WRITE TO, global field symbols, SET PF-STATUS, AT USER-COMMAND", () => {
  const { result } = converted.get("zr2c_11_legacy");
  const abap = classOf("zr2c_11_legacy");
  assert.match(abap, /gv_text = \|\{ p_title \}\|\./);
  assert.match(abap, /METHOD start_of_selection\.\n\n {4}FIELD-SYMBOLS <gv_number> TYPE i\./);
  assert.match(abap, /s_range = VALUE #\( \( sign = `I` option = `BT` low = 1 high = 20 \) \)\./);
  assert.match(abap, /CASE ucomm\.\n {6}WHEN 'BACK'\.\n {8}leave_to_selection_screen\( \)\./);
  assert.ok(result.todos.some((t) => /SET PF-STATUS/.test(t.message)));
  assert.ok(!/PF-STATUS/.test(abap));
});

test("refusals: every statement without a counterpart, with file, row and column", () => {
  const { result } = converted.get("zr2c_10_refused");
  assert.equal(result.ok, false);
  assert.deepEqual(result.files, {}, "no class is written");
  assert.deepEqual(result.refusals.map((r) => `${r.row}:${r.col} ${r.message.split(" - ")[0]}`), [
    "26:3 ASSIGN of a field of another program ('(PROG)FIELD')",
    "36:3 CALL SCREEN",
    "38:1 MODULE",
    "42:1 MODULE",
  ]);
  assert.match(result.draft["z2ui5_cl_cgui_r2c_10.clas.abap"], /" report2UI5 refused \(line 36\): CALL SCREEN 100/);
});

test("CALL TRANSACTION [AND SKIP FIRST SCREEN] -> call_transaction( ), the class of the catalog; USING (batch input) is copied as it is", () => {
  const r = convert([
    "REPORT zt.",
    "DATA gv_tcode TYPE c LENGTH 20 VALUE 'ZFLY'.",
    "START-OF-SELECTION.",
    "  SET PARAMETER ID 'CAR' FIELD 'LH'.",
    "  CALL TRANSACTION 'ZFLY' AND SKIP FIRST SCREEN.",
    "  CALL TRANSACTION gv_tcode WITH AUTHORITY-CHECK.",
  ].join("\n"), { file: "zt.prog.abap", className: "zcl_t" });
  assert.equal(r.ok, true, r.refusals.map((x) => x.message).join("\n"));
  const cls = r.draft["zcl_t.clas.abap"];
  assert.match(cls, /call_transaction\( code       = 'ZFLY'\n\s+skip_first = abap_true \)\./);
  assert.match(cls, /call_transaction\( gv_tcode \)\./);
  assert.ok(r.todos.some((t) => /the transaction must be in the catalog/.test(t.message)));
  assert.ok(r.todos.some((t) => /the statements after CALL TRANSACTION ran when the transaction came back/.test(t.message)));
  const u = convert("REPORT zt.\nDATA gt TYPE STANDARD TABLE OF i WITH DEFAULT KEY.\nSTART-OF-SELECTION.\n  CALL TRANSACTION 'VA02' USING gt MODE 'N'.", { file: "zt.prog.abap", className: "zcl_t" });
  assert.equal(u.ok, true, u.refusals.map((x) => x.message).join("\n"));
  assert.match(u.files["zcl_t.clas.abap"], /CALL TRANSACTION 'VA02' USING gt MODE 'N'\./);
});

test("no part of the user interface - native SQL, generated programs, background jobs, batch input sessions - is copied as it is", () => {
  const r = convert([
    "REPORT zt.",
    "DATA gv_count TYPE i.",
    "DATA gt_code TYPE STANDARD TABLE OF string WITH DEFAULT KEY.",
    "DATA gv_prog TYPE string.",
    "DATA gv_job TYPE i.",
    "START-OF-SELECTION.",
    "  EXEC SQL.",
    "    SELECT COUNT(*) INTO :gv_count FROM scarr",
    "  ENDEXEC.",
    "  GENERATE SUBROUTINE POOL gt_code NAME gv_prog.",
    "  CALL FUNCTION 'BDC_OPEN_GROUP' EXPORTING group = 'X'.",
    "  SUBMIT zother VIA JOB 'X' NUMBER gv_job AND RETURN.",
    "  WRITE gv_count.",
  ].join("\n"), { file: "zt.prog.abap", className: "zcl_t" });
  assert.equal(r.ok, true, r.refusals.map((x) => x.message).join("\n"));
  const cls = r.files["zcl_t.clas.abap"];
  assert.match(cls, /EXEC SQL\.\n\s+SELECT COUNT\(\*\) INTO :gv_count FROM scarr\n\s+ENDEXEC\./);
  assert.match(cls, /GENERATE SUBROUTINE POOL gt_code NAME gv_prog\./);
  assert.match(cls, /CALL FUNCTION 'BDC_OPEN_GROUP'/);
  assert.match(cls, /SUBMIT zother VIA JOB 'X' NUMBER gv_job AND RETURN\./);
});

test("READ LINE / MODIFY LINE ... FIELD VALUE -> read_list( )->read_field( ) / modify_field( ) by the name of the WRITE, the checkbox ready for input", () => {
  const r = convert([
    "REPORT zt.",
    "DATA gv_check TYPE c LENGTH 1.",
    "DATA gv_carrid TYPE c LENGTH 3.",
    "DATA gv_line TYPE string.",
    "START-OF-SELECTION.",
    "  gv_carrid = 'LH'.",
    "  WRITE: / gv_check AS CHECKBOX, gv_carrid.",
    "AT USER-COMMAND.",
    "  DO.",
    "    READ LINE sy-index FIELD VALUE gv_check gv_carrid INTO gv_line.",
    "    IF sy-subrc <> 0.",
    "      EXIT.",
    "    ENDIF.",
    "    IF gv_check = 'X'.",
    "      MODIFY LINE sy-index FIELD VALUE gv_check FROM space LINE FORMAT COLOR 5.",
    "    ENDIF.",
    "  ENDDO.",
    "AT LINE-SELECTION.",
    "  READ CURRENT LINE LINE VALUE INTO gv_line.",
  ].join("\n"), { file: "zt.prog.abap", className: "zcl_t" });
  assert.equal(r.ok, true, r.refusals.map((x) => x.message).join("\n"));
  const cls = r.draft["zcl_t.clas.abap"];
  assert.match(cls, /write_as_checkbox\( val   = gv_check\n\s+input = abap_true\n\s+name  = `GV_CHECK`/);
  assert.match(cls, /write\( val  = gv_carrid\n\s+name = `GV_CARRID`/);
  assert.match(cls, /read_list\( \)->read_field\( EXPORTING  line    = sy-index\n\s+name    = `GV_CHECK`\n\s+CHANGING   value   = gv_check\n\s+EXCEPTIONS no_line = 4 \)\./);
  assert.match(cls, /name    = `GV_CARRID`\n\s+CHANGING   value   = gv_line\n/);
  assert.match(cls, /read_list\( \)->modify_field\( EXPORTING  line    = sy-index\n\s+name    = `GV_CHECK`\n\s+value   = space\n\s+EXCEPTIONS no_line = 4 \)\./);
  // CURRENT LINE of the line selection is row
  assert.match(cls, /gv_line = read_list\( \)->line_text\( row \)\.\n\s+read_list\( \)->read_field\( EXPORTING  line    = row\n\s+EXCEPTIONS no_line = 4 \)\./);
  // INDEX of another list level stays refused
  const u = convert("REPORT zt.\nDATA gv TYPE c LENGTH 1.\nSTART-OF-SELECTION.\n  READ LINE 2 INDEX 1 FIELD VALUE gv.", { file: "zt.prog.abap", className: "zcl_t" });
  assert.equal(u.ok, false);
});

test("no part of the user interface - native SQL, generated programs, background jobs, batch input sessions - is copied as it is", () => {
  const r = convert([
    "REPORT zt.",
    "DATA gv_count TYPE i.",
    "DATA gt_code TYPE STANDARD TABLE OF string WITH DEFAULT KEY.",
    "DATA gv_prog TYPE string.",
    "DATA gv_job TYPE i.",
    "START-OF-SELECTION.",
    "  EXEC SQL.",
    "    SELECT COUNT(*) INTO :gv_count FROM scarr",
    "  ENDEXEC.",
    "  GENERATE SUBROUTINE POOL gt_code NAME gv_prog.",
    "  CALL FUNCTION 'BDC_OPEN_GROUP' EXPORTING group = 'X'.",
    "  SUBMIT zother VIA JOB 'X' NUMBER gv_job AND RETURN.",
    "  WRITE gv_count.",
  ].join("\n"), { file: "zt.prog.abap", className: "zcl_t" });
  assert.equal(r.ok, true, r.refusals.map((x) => x.message).join("\n"));
  const cls = r.files["zcl_t.clas.abap"];
  assert.match(cls, /EXEC SQL\.\n\s+SELECT COUNT\(\*\) INTO :gv_count FROM scarr\n\s+ENDEXEC\./);
  assert.match(cls, /GENERATE SUBROUTINE POOL gt_code NAME gv_prog\./);
  assert.match(cls, /CALL FUNCTION 'BDC_OPEN_GROUP'/);
  assert.match(cls, /SUBMIT zother VIA JOB 'X' NUMBER gv_job AND RETURN\./);
});

test("cl_gui_simple_tree -> z2ui5_cl_cgui_simple_tree, MTREESNODE its node type, the handler of node_double_click set", () => {
  const r = convert([
    "REPORT zt.",
    "CLASS lcl_handler DEFINITION.",
    "  PUBLIC SECTION.",
    "    METHODS on_node FOR EVENT node_double_click OF cl_gui_simple_tree IMPORTING node_key.",
    "ENDCLASS.",
    "CLASS lcl_handler IMPLEMENTATION.",
    "  METHOD on_node.",
    "    MESSAGE node_key TYPE 'S'.",
    "  ENDMETHOD.",
    "ENDCLASS.",
    "DATA go_cont TYPE REF TO cl_gui_docking_container.",
    "DATA go_tree TYPE REF TO cl_gui_simple_tree.",
    "DATA go_handler TYPE REF TO lcl_handler.",
    "DATA gt_node TYPE STANDARD TABLE OF mtreesnode WITH DEFAULT KEY.",
    "DATA gs_node TYPE mtreesnode.",
    "DATA gt_events TYPE cntl_simple_events.",
    "DATA gs_event TYPE cntl_simple_event.",
    "START-OF-SELECTION.",
    "  CREATE OBJECT go_cont EXPORTING repid = sy-repid dynnr = '1000' extension = 300.",
    "  CREATE OBJECT go_tree EXPORTING parent = go_cont node_selection_mode = cl_gui_simple_tree=>node_sel_mode_single.",
    "  gs_event-eventid = cl_gui_simple_tree=>eventid_node_double_click.",
    "  APPEND gs_event TO gt_events.",
    "  go_tree->set_registered_events( EXPORTING events = gt_events ).",
    "  CREATE OBJECT go_handler.",
    "  SET HANDLER go_handler->on_node FOR go_tree.",
    "  gs_node-node_key = 'ROOT'. gs_node-isfolder = 'X'. gs_node-text = 'Carriers'.",
    "  APPEND gs_node TO gt_node.",
    "  go_tree->add_nodes( EXPORTING table_structure_name = 'MTREESNODE' node_table = gt_node ).",
    "  go_tree->expand_node( node_key = 'ROOT' ).",
    "  DATA(lv_key) = CONV tv_nodekey( 'ROOT' ).",
    "  go_tree->expand_node( node_key = lv_key ).",
  ].join("\n"), { file: "zt.prog.abap", className: "zcl_t" });
  assert.equal(r.ok, true, r.refusals.map((x) => x.message).join("\n"));
  const all = Object.values(r.draft).join("\n");
  assert.ok(!/cl_gui_simple_tree|TYPE (STANDARD TABLE OF )?mtreesnode/i.test(all), all);
  // the type of a constructor expression too
  assert.match(all, /CONV z2ui5_cl_cgui_simple_tree=>ty_node_key\( 'ROOT' \)/);
  assert.match(all, /TYPE REF TO z2ui5_cl_cgui_simple_tree/);
  assert.match(all, /TYPE STANDARD TABLE OF z2ui5_cl_cgui_simple_tree=>ty_s_node/);
  assert.match(all, /z2ui5_cl_cgui_simple_tree=>eventid_node_double_click/);
  assert.match(all, /set_handler\(/);
});

test("POPUP_TO_DECIDE_LIST -> popup_to_decide_list( ) with SPOPLI; an IF that also asks the answer stays after the popup", () => {
  const r = convert([
    "REPORT zt.",
    "DATA gt_sel TYPE STANDARD TABLE OF spopli WITH DEFAULT KEY.",
    "DATA gs_sel TYPE spopli.",
    "DATA gv_answer TYPE c LENGTH 1.",
    "START-OF-SELECTION.",
    "  gs_sel-varoption = 'Packages'.",
    "  APPEND gs_sel TO gt_sel.",
    "  CALL FUNCTION 'POPUP_TO_DECIDE_LIST' EXPORTING titel = 'Selection' textline1 = 'Which objects?' start_col = 20 IMPORTING answer = gv_answer TABLES t_spopli = gt_sel EXCEPTIONS OTHERS = 1.",
    "  IF sy-subrc <> 0 OR gv_answer = 'A'.",
    "    RETURN.",
    "  ENDIF.",
    "  READ TABLE gt_sel INDEX gv_answer INTO gs_sel.",
    "  WRITE gs_sel-varoption.",
  ].join("\n"), { file: "zt.prog.abap", className: "zcl_t" });
  assert.equal(r.ok, true, r.refusals.map((x) => x.message).join("\n"));
  const cls = r.draft["zcl_t.clas.abap"];
  assert.match(cls, /gt_sel\s+TYPE STANDARD TABLE OF z2ui5_cl_cgui_popup=>ty_s_spopli/);
  assert.match(cls, /popup_to_decide_list\( question = 'Which objects\?'\n\s+list     = gt_sel\n\s+then     = `ON_POPUP_1`\n\s+title    = 'Selection' \)\./);
  // the cancel check is kept - in the callback sy-subrc is 0
  assert.match(cls, /METHOD on_popup_1\.\n\n\s+gv_answer = answer\.\n\s+IF sy-subrc <> 0 OR gv_answer = 'A'\.\n\s+RETURN\./);
});

test("the HTML viewer's history and the container's visible_true / visible_false, get_gui_version, CALL SELECTION-SCREEN of a constant", () => {
  const r = convert([
    "REPORT zt.",
    "PARAMETERS p_a TYPE c LENGTH 10.",
    "SELECTION-SCREEN BEGIN OF SCREEN 1002 TITLE TEXT-001.",
    "PARAMETERS p_pass TYPE c LENGTH 30.",
    "SELECTION-SCREEN END OF SCREEN 1002.",
    "CONSTANTS c_dynnr TYPE c LENGTH 4 VALUE '1002'.",
    "DATA go_html TYPE REF TO cl_gui_html_viewer.",
    "DATA gv_url TYPE c LENGTH 250.",
    "DATA gv_visible TYPE c LENGTH 1.",
    "DATA gt_version TYPE STANDARD TABLE OF string WITH DEFAULT KEY.",
    "DATA gv_rc TYPE i.",
    "START-OF-SELECTION.",
    "  CREATE OBJECT go_html EXPORTING parent = cl_gui_container=>default_screen.",
    "  go_html->go_back( ).",
    "  go_html->get_current_url( IMPORTING url = gv_url ).",
    "  gv_visible = cl_gui_container=>visible_false.",
    "  go_html->set_visible( gv_visible ).",
    "  cl_gui_frontend_services=>get_gui_version( CHANGING version_table = gt_version rc = gv_rc EXCEPTIONS gui_no_version = 3 OTHERS = 4 ).",
    "  CALL SELECTION-SCREEN c_dynnr STARTING AT 5 5.",
  ].join("\n"), { file: "zt.prog.abap", className: "zcl_t" });
  assert.equal(r.ok, true, r.refusals.map((x) => x.message).join("\n"));
  const cls = r.draft["zcl_t.clas.abap"];
  assert.match(cls, /go_html->go_back\( \)\./);
  assert.match(cls, /go_html->get_current_url\( IMPORTING url = gv_url \)\./);
  assert.match(cls, /gv_visible = z2ui5_cl_cgui_container=>visible_false\./);
  assert.match(cls, /z2ui5_cl_cgui_frontend=>get_gui_version\(/);
  assert.match(cls, /call_selection_screen\( dynnr = `1002`/);
});

test("CALL METHOD cl_gui_frontend_services=>('CLIPBOARD_EXPORT') - a dynamic call of a literal name is the static one", () => {
  const r = convert("REPORT zt.\nDATA lt TYPE string_table.\nDATA lv_rc TYPE i.\nSTART-OF-SELECTION.\n  CALL METHOD cl_gui_frontend_services=>('CLIPBOARD_EXPORT') EXPORTING no_auth_check = abap_true IMPORTING data = lt CHANGING rc = lv_rc EXCEPTIONS cntl_error = 1 OTHERS = 2.\n  WRITE lv_rc.", { file: "zt.prog.abap", className: "zcl_t" });
  assert.equal(r.ok, true, r.refusals.map((x) => x.message).join("\n"));
  assert.match(r.draft["zcl_t.clas.abap"], /z2ui5_cl_cgui_frontend=>clipboard_export\( EXPORTING no_auth_check = abap_true IMPORTING data = lt CHANGING rc = lv_rc EXCEPTIONS cntl_error = 1 OTHERS = 2 \)\./);
  // a name the class does not have stays refused
  assert.equal(convert("REPORT zt.\nSTART-OF-SELECTION.\n  CALL METHOD cl_gui_frontend_services=>('REGISTRY_GET_VALUE').", { file: "zt.prog.abap", className: "zcl_t" }).ok, false);
});

test("SUBMIT ... USING SELECTION-SCREEN dynnr starts the called class on that screen; USING SELECTION-SETS OF PROGRAM stays refused", () => {
  const r = convert("REPORT zt.\nSTART-OF-SELECTION.\n  SUBMIT zother USING SELECTION-SCREEN '1100' VIA SELECTION-SCREEN AND RETURN.", { file: "zt.prog.abap", className: "zcl_t" });
  assert.equal(r.ok, true, r.refusals.map((x) => x.message).join("\n"));
  assert.match(r.files["zcl_t.clas.abap"], /submit\( report\s+= `ZCL_OTHER`\n\s+via_selection_screen\s+= abap_true\n\s+using_selection_screen = '1100' \)\./);
  const sets = convert("REPORT zt.\nSTART-OF-SELECTION.\n  SUBMIT zother USING SELECTION-SETS OF PROGRAM 'ZX' AND RETURN.", { file: "zt.prog.abap", className: "zcl_t" });
  assert.match(sets.refusals[0].message, /^SUBMIT \.\.\. USING SELECTION-SETS OF PROGRAM/);
});

test("SUBMIT ... AND RETURN starts the class of the called report with the values, CALL SELECTION-SCREEN goes on in after_call_selection_screen( )", () => {
  const cls = classOf("zr2c_15_submit");
  assert.match(cls, /DATA lt_r2c_submit_1 TYPE z2ui5_cl_cgui_variant=>ty_t_value\.\n\s+DATA lt_r2c_lines_1 TYPE z2ui5_cl_cgui_variant=>ty_t_value\.\n\s+CLEAR lt_r2c_submit_1\.\n\s+INSERT VALUE #\( name = `P_CARRID` kind = z2ui5_cl_cgui_variant=>cs_kind-parameter low = p_carrid \) INTO TABLE lt_r2c_submit_1\.\n\s+lt_r2c_lines_1 = z2ui5_cl_cgui_variant=>range_lines_get\( name = `S_FLDATE` range = s_fldate \)\.\n\s+APPEND LINES OF lt_r2c_lines_1 TO lt_r2c_submit_1\.\n\s+INSERT VALUE #\( name = `P_MAX` kind = z2ui5_cl_cgui_variant=>cs_kind-select_option sign = 'E' option = `NE` low = p_max \) INTO TABLE lt_r2c_submit_1\.\n\s+submit\( report = `Z2UI5_CL_CGUI_R2C_02`\n\s+values = lt_r2c_submit_1 \)\./);
  assert.match(cls, /lt_r2c_lines_2 = z2ui5_cl_cgui_variant=>selection_table_get\( gt_rspar \)\.\n\s+APPEND LINES OF lt_r2c_lines_2 TO lt_r2c_submit_2\.\n\s+submit\( report\s+= `Z2UI5_CL_CGUI_R2C_01`\n\s+values\s+= lt_r2c_submit_2\n\s+via_selection_screen = abap_true\n\s+using_variant\s+= 'DEFAULT' \)\./);
  // without AND RETURN the classic ended the caller
  assert.match(cls, /submit\( report = `Z2UI5_CL_CGUI_R2C_01`\n\s+values = VALUE #\( \( name = `P_NAME` kind = z2ui5_cl_cgui_variant=>cs_kind-parameter low = 'Bye' \) \) \)\.\n\s+RETURN\./);
  // the screen of its own, and the dialog
  assert.match(cls, /METHOD selection_screen_dynnr\.\n\n\s+CASE dynnr\.\n\s+WHEN `0100`\.\n\s+screen->parameter\( val\s+= p_seats\n\s+text\s+= `Seats`\n\s+obligatory = abap_true \)\.\n\s+ENDCASE\./);
  assert.match(cls, /WHEN 'BOOK'\.\n\s+call_selection_screen\( dynnr = `0100`\n\s+title = `Booking` \)\.\n\s+WHEN 'HELLO'\./);
  assert.match(cls, /METHOD after_call_selection_screen\.\n\n\s+CASE dynnr\.\n\s+WHEN `0100`\.\n\s+IF subrc = 0\.\n\s+gv_seats = p_seats\./);
  assert.ok(!/sy-subrc/.test(cls));
});

test("SUBMIT: a report that is not part of the input, a dynamic name, the forms without a counterpart", () => {
  const src = (stmt) => `REPORT zt.\nDATA gv TYPE string.\nDATA gt TYPE STANDARD TABLE OF string WITH DEFAULT KEY.\nSTART-OF-SELECTION.\n  ${stmt}\n`;
  const r = convert(src("SUBMIT zother WITH p_a = 'X' AND RETURN."), { file: "zt.prog.abap", className: "zcl_t" });
  assert.match(r.draft["zcl_t.clas.abap"], /submit\( report = `ZCL_OTHER`/);
  assert.ok(r.todos.some((t) => /SUBMIT ZOTHER: the report is not part of the input/.test(t.message)));
  const d = convert(src("SUBMIT (gv) AND RETURN."), { file: "zt.prog.abap", className: "zcl_t" });
  assert.match(d.draft["zcl_t.clas.abap"], /submit\( report = gv \)\./);
  assert.ok(d.todos.some((t) => /SUBMIT \(name\)/.test(t.message)));
  assert.deepEqual(refusalOf(src("SUBMIT zother EXPORTING LIST TO MEMORY AND RETURN.")).map((x) => x.split(" - ")[0]), ["5:3 SUBMIT ... EXPORTING LIST TO MEMORY"]);
  assert.deepEqual(refusalOf(src("CALL SELECTION-SCREEN 200.")).map((x) => x.split(" - ")[0]), ["5:3 CALL SELECTION-SCREEN 0200"]);
});

// --------------------------------------------------- refusals, one at a time

const refusalOf = (source) => convert(source, { file: "zt.prog.abap", className: "zcl_t" }).refusals.map((r) => `${r.row}:${r.col} ${r.message}`);

test("refused: MESSAGE of a message class without MESSAGE-ID", () => {
  assert.match(refusalOf("REPORT zt.\nSTART-OF-SELECTION.\n  MESSAGE e001.\n")[0], /^3:3 MESSAGE without a message class/);
});

test("LOOP AT SCREEN outside of AT SELECTION-SCREEN OUTPUT loops at current_screen( ) - with a TODO", () => {
  const r = convert("REPORT zt.\nPARAMETERS p TYPE i.\nAT SELECTION-SCREEN.\n  LOOP AT SCREEN.\n    screen-input = '0'.\n    MODIFY SCREEN.\n  ENDLOOP.\n", { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals, []);
  const cls = r.files["zcl_t.clas.abap"];
  assert.match(cls, /DATA\(lt_screen\) = current_screen\( \)->loop_at_screen\( \)\./);
  assert.match(cls, /current_screen\( \)->modify_screen\( ls_screen \)\./);
  assert.ok(r.todos.some((t) => t.row === 4 && /its changes are not shown/.test(t.message)));
});

test("LOOP AT SCREEN in a method of a local class: the screen through current_screen( ) of the report", () => {
  const r = convert("REPORT zt.\nPARAMETERS p TYPE i MODIF ID a.\nCLASS lcl DEFINITION.\n  PUBLIC SECTION.\n    CLASS-METHODS pbo.\nENDCLASS.\nCLASS lcl IMPLEMENTATION.\n  METHOD pbo.\n    LOOP AT SCREEN.\n      IF screen-group1 = 'A'.\n        screen-active = '0'.\n        MODIFY SCREEN.\n      ENDIF.\n    ENDLOOP.\n  ENDMETHOD.\nENDCLASS.\nAT SELECTION-SCREEN OUTPUT.\n  lcl=>pbo( ).\n", { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals, []);
  const imp = r.files["zcl_t.clas.locals_imp.abap"];
  assert.match(imp, /DATA\(lt_screen\) = lcl_r2c=>app->current_screen\( \)->loop_at_screen\( \)\./);
  assert.match(imp, /IF ls_screen-group1 = 'A'\./);
  assert.match(imp, /lcl_r2c=>app->current_screen\( \)->modify_screen\( ls_screen \)\./);
});

test("LOOP AT SCREEN in a FORM of AT SELECTION-SCREEN OUTPUT: the FORM gets the screen", () => {
  const src = "REPORT zt.\nPARAMETERS: p_a TYPE c AS CHECKBOX, p_b TYPE i MODIF ID b.\nAT SELECTION-SCREEN OUTPUT.\n  PERFORM hide.\nFORM hide.\n  PERFORM inner.\nENDFORM.\nFORM inner.\n  LOOP AT SCREEN.\n    IF screen-group1 = 'B' AND p_a = abap_true.\n      screen-active = '0'.\n      MODIFY SCREEN.\n    ENDIF.\n  ENDLOOP.\nENDFORM.\n";
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals, []);
  const cls = r.files["zcl_t.clas.abap"];
  assert.match(cls, /METHODS hide\s+IMPORTING\s+screen TYPE REF TO z2ui5_cl_cgui_selscreen\./);
  assert.match(cls, /METHODS inner\s+IMPORTING\s+screen TYPE REF TO z2ui5_cl_cgui_selscreen\./);
  assert.match(cls, /^\s+hide\( screen \)\.$/m);
  assert.match(cls, /^\s+inner\( screen \)\.$/m);
  assert.match(cls, /DATA\(lt_screen\) = screen->loop_at_screen\( \)\./);
  // performed from elsewhere, the FORM changes a screen built afresh
  const elsewhere = convert(src.replace("AT SELECTION-SCREEN OUTPUT.", "AT SELECTION-SCREEN."), { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(elsewhere.refusals, []);
  assert.match(elsewhere.files["zcl_t.clas.abap"], /^\s+hide\( current_screen\( \) \)\.$/m);
  assert.ok(elsewhere.todos.some((t) => t.row === 4 && /PERFORM hide outside of AT SELECTION-SCREEN OUTPUT/.test(t.message)));
});

test("a global named like a component of the report class is renamed - components and keywords are not", () => {
  const r = convert("REPORT zt.\nTYPES: BEGIN OF ty, message TYPE string, END OF ty.\nDATA message TYPE string.\nDATA ls TYPE ty.\nSTART-OF-SELECTION.\n  message = 'Hello'.\n  ls-message = message.\n  WRITE: / message, ls-message.\n  MESSAGE message TYPE 'S'.\n", { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals, []);
  const cls = r.files["zcl_t.clas.abap"];
  assert.match(cls, /DATA gv_message TYPE string\./);
  assert.match(cls, /ls-message = gv_message\./);
  assert.match(cls, /^\s+message TYPE string,$/m);
  assert.match(cls, /message\( gv_message \)\./);
  assert.ok(r.notes.some((n) => /renamed to gv_message/.test(n.text)));
});

test("DYNP_VALUES_READ / _UPDATE: the field names name attributes - ASSIGN (fieldname)", () => {
  const src = "REPORT zt.\nPARAMETERS: p_dir TYPE string LOWER CASE, p_file TYPE string LOWER CASE.\nAT SELECTION-SCREEN ON VALUE-REQUEST FOR p_file.\n  DATA lt_fields TYPE STANDARD TABLE OF dynpread WITH DEFAULT KEY.\n  lt_fields = VALUE #( ( fieldname = 'P_DIR' ) ).\n  CALL FUNCTION 'DYNP_VALUES_READ'\n    EXPORTING\n      dyname     = sy-repid\n      dynumb     = sy-dynnr\n    TABLES\n      dynpfields = lt_fields\n    EXCEPTIONS\n      OTHERS     = 1.\n  p_file = lt_fields[ 1 ]-fieldvalue && '/a.txt'.\n  CALL FUNCTION 'DYNP_VALUES_UPDATE'\n    EXPORTING\n      dyname     = sy-repid\n      dynumb     = sy-dynnr\n    TABLES\n      dynpfields = lt_fields.\n";
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals, []);
  const cls = r.files["zcl_t.clas.abap"];
  assert.match(cls, /LOOP AT lt_fields ASSIGNING FIELD-SYMBOL\(<ls_r2c_dynp1>\)\.\s+ASSIGN \(<ls_r2c_dynp1>-fieldname\) TO FIELD-SYMBOL\(<lv_r2c_dynp1>\)\.\s+IF sy-subrc = 0\.\s+<ls_r2c_dynp1>-fieldvalue = <lv_r2c_dynp1>\./);
  assert.match(cls, /<lv_r2c_dynp2> = <ls_r2c_dynp2>-fieldvalue\./);
  assert.ok(r.todos.some((t) => t.row === 6 && /EXCEPTIONS are gone/.test(t.message)));
  assert.ok(!r.todos.some((t) => t.row === 15));
});

test("declarations: the same DATA in two event blocks once, SELECT-OPTIONS FOR <fs>-comp typed by the field symbol", () => {
  const r = convert("REPORT zt.\nTYPES: BEGIN OF ty, d TYPE d, END OF ty.\nFIELD-SYMBOLS <fs> TYPE ty.\nSELECT-OPTIONS s_d FOR <fs>-d.\nAT SELECTION-SCREEN OUTPUT.\n  DATA: lv_key TYPE string,\n        lv_err TYPE string.\n  lv_key = 'a'.\nAT SELECTION-SCREEN.\n  DATA: lv_key TYPE string,\n        lv_err TYPE string.\n  lv_err = lv_key.\n", { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals, []);
  const cls = r.files["zcl_t.clas.abap"];
  assert.equal(cls.match(/^\s+lv_key TYPE string,$/gm).length, 1);
  assert.match(cls, /DATA s_d TYPE RANGE OF ty-d\./);
  assert.ok(r.notes.some((n) => /lv_key is declared twice the same way/.test(n.text)));
});

test("local classes: a chained DEFINITION DEFERRED copied once, a class a macro writes as it expands", () => {
  const r = convert("REPORT zt.\nDEFINE gen.\n  CLASS lcl_&1 DEFINITION.\n    PUBLIC SECTION.\n      DATA value TYPE &2.\n  ENDCLASS.\nEND-OF-DEFINITION.\ngen: x i, y string.\nCLASS: lcl_a DEFINITION DEFERRED,\n       lcl_b DEFINITION DEFERRED.\nCLASS lcl_a DEFINITION.\n  PUBLIC SECTION.\n    CLASS-METHODS run.\nENDCLASS.\nCLASS lcl_b DEFINITION.\nENDCLASS.\nCLASS lcl_a IMPLEMENTATION.\n  METHOD run.\n    WRITE / 'a'.\n  ENDMETHOD.\nENDCLASS.\nDATA go_x TYPE REF TO lcl_x.\nSTART-OF-SELECTION.\n  lcl_a=>run( ).\n", { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals, []);
  const all = `${r.files["zcl_t.clas.locals_def.abap"] ?? ""}\n${r.files["zcl_t.clas.locals_imp.abap"]}`;
  assert.equal(all.match(/CLASS: lcl_a\s+DEFINITION DEFERRED,\n\s+lcl_b\s+DEFINITION DEFERRED\./g).length, 1);
  assert.match(all, /CLASS lcl_x DEFINITION\.\n\s+PUBLIC SECTION\.\n\s+DATA value TYPE i\./);
  assert.match(all, /CLASS lcl_y DEFINITION\.\n\s+PUBLIC SECTION\.\n\s+DATA value TYPE string\./);
  assert.doesNotMatch(all, /gen:/);
});

test("the ALV USER_COMMAND callback: fieldname is the hotspot column, value its cell, refresh is moot", () => {
  const src = "REPORT zt.\nDATA gt_out TYPE STANDARD TABLE OF i WITH DEFAULT KEY.\nSTART-OF-SELECTION.\n  CALL FUNCTION 'REUSE_ALV_GRID_DISPLAY'\n    EXPORTING\n      i_callback_program      = sy-repid\n      i_callback_user_command = 'USER_COMMAND'\n    TABLES\n      t_outtab                = gt_out.\nFORM user_command USING r_ucomm LIKE sy-ucomm rs_selfield TYPE slis_selfield.\n  IF rs_selfield-fieldname = 'CARRID'.\n    WRITE / rs_selfield-value.\n  ENDIF.\n  rs_selfield-refresh = 'X'.\n  rs_selfield-row_stable = abap_true.\nENDFORM.\n";
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals, []);
  const cls = r.files["zcl_t.clas.abap"];
  assert.match(cls, /READ TABLE gt_out INDEX row ASSIGNING FIELD-SYMBOL\(<ls_r2c_row>\)\./);
  assert.match(cls, /ASSIGN COMPONENT hide OF STRUCTURE <ls_r2c_row> TO FIELD-SYMBOL\(<lv_r2c_value>\)\./);
  assert.match(cls, /IF hide = 'CARRID'\./);
  assert.match(cls, /write\( lv_r2c_value \)/);
  assert.doesNotMatch(cls, /refresh|row_stable/);
  assert.ok(r.todos.some((t) => /column of a hotspot click/.test(t.message)));
  assert.match(refusalOf(src.replace("rs_selfield-refresh = 'X'.", "WRITE / rs_selfield-sumindex."))[0], /rs_selfield-sumindex has no counterpart/);
});

test("the toolbar handler of the grid: MOVE ... TO ls_button-function is an assignment like any other", () => {
  const src = readFileSync(new URL("./corpus/zr2c_19_grid.prog.abap", import.meta.url), "utf8");
  const moved = src.replace("ls_button-function = 'FULL'.", "MOVE 'FULL' TO ls_button-function.").replace("ls_button-text = 'Full flights'.", "MOVE 'Full flights' TO ls_button-text.");
  assert.notEqual(moved, src);
  const a = convert(src, { file: "z.prog.abap", className: "zcl_t" });
  const b = convert(moved, { file: "z.prog.abap", className: "zcl_t" });
  assert.deepEqual(b.refusals, []);
  assert.equal(b.files["zcl_t.clas.abap"], a.files["zcl_t.clas.abap"]);
});

test("the grid handlers: e_row_id, e_column_id used as a whole are rebuilt from row and column", () => {
  const src = readFileSync(new URL("./corpus/zr2c_19_grid.prog.abap", import.meta.url), "utf8");
  const v = src.replace("    READ TABLE gt_flight INDEX e_row_id-index INTO gs_flight.\n    IF e_column_id-fieldname = 'CONNID'.\n      MESSAGE |Connection { gs_flight-connid }| TYPE 'S'.\n    ENDIF.",
    "    PERFORM show USING e_row_id e_column_id.\n    CASE e_column_id.\n      WHEN 'CONNID'.\n        MESSAGE 'Connection' TYPE 'S'.\n    ENDCASE.") +
    "\nFORM show USING is_row TYPE lvc_s_row is_col TYPE lvc_s_col.\n  READ TABLE gt_flight INDEX is_row-index INTO gs_flight.\nENDFORM.\n";
  assert.notEqual(v.indexOf("PERFORM show"), -1);
  const r = convert(v, { file: "z.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals, []);
  const cls = r.files["zcl_t.clas.abap"];
  assert.match(cls, /DATA\(e_row_id\) = VALUE z2ui5_cl_cgui_alv=>ty_s_lvc_row\( index = row \)\./);
  assert.match(cls, /DATA\(e_column_id\) = VALUE z2ui5_cl_cgui_alv=>ty_s_lvc_col\( fieldname = column \)\./);
  assert.match(cls, /is_row TYPE z2ui5_cl_cgui_alv=>ty_s_lvc_row\n\s+is_col TYPE z2ui5_cl_cgui_alv=>ty_s_lvc_col\./);
});

test("SELECT COUNT(*) without INTO is no short form; itab[] is a variable for a CHANGING parameter", () => {
  const r = convert("REPORT zt.\nPARAMETERS p TYPE c LENGTH 40.\nDATA lr TYPE RANGE OF i.\nSTART-OF-SELECTION.\n  SELECT COUNT(*) FROM reposrc WHERE progname = p.\n  PERFORM fill CHANGING lr[].\nFORM fill CHANGING ct LIKE lr.\n  CLEAR ct.\nENDFORM.\n", { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals, []);
  const cls = r.files["zcl_t.clas.abap"];
  assert.match(cls, /SELECT COUNT\(\*\) FROM reposrc WHERE progname = @p\./);
  assert.match(cls, /ct = lr\[\] \)\./);
});

test("ON VALUE-REQUEST FOR s_x-low and FOR s_x-high: one WHEN, value_request_part( ) tells them apart", () => {
  const src = "REPORT zt.\nDATA gv TYPE c LENGTH 10.\nSELECT-OPTIONS s_x FOR gv.\nAT SELECTION-SCREEN ON VALUE-REQUEST FOR s_x-low.\n  s_x-low = `A`.\nAT SELECTION-SCREEN ON VALUE-REQUEST FOR s_x-high.\n  s_x-high = `Z`.\n";
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals, []);
  assert.match(r.files["zcl_t.clas.abap"], /WHEN `S_X`\.\n\s+IF value_request_part\( \) = z2ui5_cl_cgui_selscreen=>cs_part-high\.\n\s+ls_s_x-high = `Z`\.\n\s+ELSE\.\n\s+ls_s_x-low = `A`\.\n\s+ENDIF\./);
  assert.ok(r.todos.some((t) => t.row === 4 && /wrote the line on the screen/.test(t.message)));
  assert.match(refusalOf(`${src}AT SELECTION-SCREEN ON VALUE-REQUEST FOR s_x-high.\n  s_x-high = 'Y'.\n`)[0], /^8:1 a second ON VALUE-REQUEST for S_X/);
});

test("the files of the user: cl_gui_frontend_services and GUI_UPLOAD as z2ui5_cl_cgui_frontend, EXCEPTIONS kept", () => {
  const cls = classOf("zr2c_22_files");
  const { result } = converted.get("zr2c_22_files");
  assert.equal(result.ok, true, result.refusals.map((x) => x.message).join("\n"));
  assert.match(cls, /z2ui5_cl_cgui_frontend=>gui_upload\( EXPORTING  filename            = p_file\n(.*\n)*?\s+CHANGING   data_tab            = gt_seats\n\s+EXCEPTIONS file_open_error     = 1\n\s+OTHERS              = 2 \)\./);
  assert.match(cls, /^\s+z2ui5_cl_cgui_frontend=>file_open_dialog\(\n\s+EXPORTING\n/m);
  assert.match(cls, /lt_files  TYPE z2ui5_cl_cgui_frontend=>ty_t_file_table,/);
  assert.match(cls, /lv_action = z2ui5_cl_cgui_frontend=>action_ok/);
  assert.match(cls, /z2ui5_cl_cgui_frontend=>gui_download\(\n/);
  assert.doesNotMatch(cls, /cl_gui_frontend_services|filetable/i);
});

test("cl_gui_frontend_services: a member or a parameter the browser has no counterpart for is refused", () => {
  const src = "REPORT zt.\nDATA lv TYPE string.\nSTART-OF-SELECTION.\n  cl_gui_frontend_services=>registry_get_value( EXPORTING root = 1 key = lv CHANGING reg_value = lv ).\n  cl_gui_frontend_services=>gui_upload( EXPORTING filename = lv check_bom = abap_true CHANGING data_tab = lv ).\n  CALL FUNCTION 'GUI_UPLOAD' EXPORTING filename = lv no_auth_check = 'X' TABLES data_tab = lv.\n  cl_gui_cfw=>flush( ).\n";
  assert.deepEqual(refusalOf(src).map((x) => x.split(";")[0]), [
    "4:3 cl_gui_frontend_services - registry_get_value has no counterpart in the browser",
    "5:3 cl_gui_frontend_services - gui_upload( check_bom = ... ) is not supported",
    "6:3 CALL FUNCTION 'GUI_UPLOAD' - EXPORTING no_auth_check has no counterpart in z2ui5_cl_cgui_frontend=>gui_upload( )",
  ]);
});

test("the table of z2ui5_cl_cgui_frontend in the converter is the class - its constants, methods, parameters, exceptions", () => {
  const text = readFileSync(new URL("../../../src/01/z2ui5_cl_cgui_frontend.clas.abap", import.meta.url), "utf8");
  const def = text.slice(0, text.indexOf("PROTECTED SECTION"));
  const methods = {};
  // a signature ends with the period at the end of its line - not at the one of DEFAULT '*.*'
  for (const m of def.matchAll(/^\s*CLASS-METHODS\s+(\w+)([\s\S]*?)\.\s*$/gim)) {
    let section;
    const params = [];
    const exceptions = [];
    for (const line of m[2].split("\n").map((l) => l.trim()).filter(Boolean)) {
      if (/^(IMPORTING|EXPORTING|CHANGING|RETURNING|EXCEPTIONS)$/.test(line)) section = line;
      else if (section === "EXCEPTIONS") exceptions.push(line.toLowerCase());
      else if (section && section !== "RETURNING") params.push(line.split(/\s+/)[0].toLowerCase());
    }
    methods[m[1].toLowerCase()] = { params, exceptions };
  }
  const constants = [...def.matchAll(/^\s*CONSTANTS\s+(\w+)\s/gim)].map((m) => m[1].toLowerCase());
  assert.deepEqual({ constants, methods }, FRONTEND);
});

test("a TABLES parameter used with its header line gets a work area of the method", () => {
  const r = convert("REPORT zt.\nDATA gt TYPE STANDARD TABLE OF i.\nSTART-OF-SELECTION.\n  PERFORM f TABLES gt.\nFORM f TABLES tt STRUCTURE gt.\n  LOOP AT tt.\n    WRITE tt.\n  ENDLOOP.\n  CLEAR tt.\n  tt = 7.\n  APPEND tt.\nENDFORM.\n", { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals, []);
  const cls = r.draft["zcl_t.clas.abap"];
  assert.match(cls, /DATA ls_tt LIKE LINE OF tt\./);
  assert.match(cls, /LOOP AT tt INTO ls_tt\./);
  assert.match(cls, /write\( ls_tt \)/);
  assert.match(cls, /CLEAR ls_tt\./);
  assert.match(cls, /ls_tt = 7\./);
  assert.match(cls, /APPEND ls_tt TO tt\./);
});

test("refused: PERFORM IN PROGRAM - a table with a header line, a popup and a function key no longer", () => {
  const r = refusalOf([
    "REPORT zt.",
    "DATA gt TYPE i OCCURS 0.",
    "SELECTION-SCREEN FUNCTION KEY 1.",
    "START-OF-SELECTION.",
    "  PERFORM x IN PROGRAM zother.",
  ].join("\n"));
  assert.deepEqual(r.map((x) => x.split(" - ")[0]), [
    "5:3 PERFORM of a FORM of another program, dynamic or ON COMMIT",
  ]);
});

test("the selection screen of a grown report: tabs on subscreens, function keys with text and icon, an own F1", () => {
  const cls = classOf("zr2c_20_tabs");
  const { result } = converted.get("zr2c_20_tabs");
  assert.equal(result.ok, true, result.refusals.map((x) => x.message).join("\n"));
  assert.match(cls, /screen->function_key\( number = 1\n\s+text   = 'Today'\n\s+\)->function_key\( number = 2\n\s+text   = 'Reset'\n\s+icon   = `sap-icon:\/\/refresh`/);
  assert.match(cls, /\)->tabbed_block_begin\(\n\s+\)->tab\( tab_main\n\s+\)->parameter\( val  = p_carrid\n(.*\n)*?\s+\)->tab\( tab_opt\n\s+\)->parameter\( val          = p_max\n\s+text         = `Maximum flights`\n\s+help_request = abap_true\n(.*\n)*?\s+\)->tabbed_block_end\( \)\./);
  assert.match(cls, /DATA tab_main TYPE c LENGTH 20\./);
  assert.match(cls, /tab_main = 'Flights'\./);
  assert.match(cls, /METHOD at_selection_screen_on_help\.\n\n\s+CASE field\.\n\s+WHEN `P_MAX`\.\n(.*\n)*?\s+WHEN OTHERS\.\n\s+super->at_selection_screen_on_help\( field \)\./);
  // FC01 / FC02 arrive as user commands, AT SELECTION-SCREEN reads them as ucomm
  assert.match(cls, /at_selection_screen_ucomm\( ucomm \)\./);
  assert.match(cls, /WHEN 'FC02'\./);
  assert.ok(!/sscrfields|smp_dyntxt|ls_text|tabs-activetab/i.test(cls));
  assert.ok(result.todos.some((t) => /tabs-activetab/.test(t.message)));
});

test("a tab without DEFAULT SCREEN, a subscreen on no tab, a FUNCTION KEY without text", () => {
  const r = convert([
    "REPORT zt.",
    "SELECTION-SCREEN FUNCTION KEY 3.",
    "SELECTION-SCREEN BEGIN OF TABBED BLOCK tb FOR 5 LINES.",
    "SELECTION-SCREEN TAB (10) t1 USER-COMMAND u1.",
    "SELECTION-SCREEN END OF BLOCK tb.",
    "SELECTION-SCREEN BEGIN OF SCREEN 300 AS SUBSCREEN.",
    "PARAMETERS p_x TYPE i.",
    "SELECTION-SCREEN END OF SCREEN 300.",
  ].join("\n"), { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals.map((x) => x.message.split(" - ")[0]), ["SELECTION-SCREEN TAB t1 without DEFAULT SCREEN"]);
  assert.ok(r.todos.some((t) => /FUNCTION KEY 3: no sscrfields-functxt_03/.test(t.message)));
  assert.ok(r.todos.some((t) => /subscreen 0300 is on no tab/.test(t.message)));
});

test("the synchronous popups: popup_to_decide( ) / popup_get_values_sval( ), the block cut at the call and continued in the callback on_popup_n( answer )", () => {
  const cls = classOf("zr2c_16_popups");
  const { result } = converted.get("zr2c_16_popups");
  assert.equal(result.ok, true);
  // POPUP_TO_DECIDE in AT LINE-SELECTION: the two lines joined, the options, the CASE on the answer continued
  assert.match(cls, /METHOD at_line_selection\.\n\n(.*\n)*?\s+popup_to_decide\( question = 'Book the flight' && ` ` && gs_flight-connid\n\s+options  = VALUE #\( \( `Book now` \) \( `Waiting list` \) \)\n\s+then     = `ON_POPUP_1`\n\s+title    = 'Booking' \)\.\n\n\s+ENDMETHOD\./);
  // the callbacks are public methods - the runtime calls them by name
  assert.match(cls, /PUBLIC SECTION\.\n(.*\n)*?\s+METHODS on_popup_1\n\s+IMPORTING\n\s+answer TYPE string\.\n(.*\n)*?\s+PROTECTED SECTION\./);
  assert.ok(!/METHODS at_user_command REDEFINITION/.test(cls) || /CASE ucomm/.test(cls));
  assert.match(cls, /METHOD on_popup_1\.\n\n\s+lv_answer = answer\.\n\s+CASE lv_answer\.\n\s+WHEN '1'\.\n\s+book\( gs_flight \)\./);
  // POPUP_TO_CONFIRM inside a WHEN: the branch continued, the IF sy-subrc of the EXCEPTIONS dropped, the other WHEN kept
  assert.match(cls, /WHEN 'CANCEL'\.\n\s+popup_to_decide\( question = 'Cancel all bookings of this run\?'\n\s+options  = VALUE #\( \( `Cancel them` \) \( `Keep them` \) \)\n\s+then     = `ON_POPUP_2`\n\s+title    = 'Cancel bookings' \)\.\n\s+WHEN 'PASSENGER'\./);
  assert.match(cls, /METHOD on_popup_2\.\n\n\s+gv_answer = answer\.\n\s+IF gv_answer = '1'\./);
  assert.ok(!/sy-subrc/.test(cls));
  assert.ok(!/could not be shown/.test(cls));
  // POPUP_GET_VALUES in a FORM: converted, not cut - the ucomm, a TODO, the answer lines as TODOs
  assert.match(cls, /popup_get_values_sval\( sval  = lt_fields\n\s+ucomm = `POPUP_3`\n\s+title = 'Passenger' \)\.\n\s+" TODO in at_user_command\( \) with ucomm POPUP_3: lv_rc = /);
  assert.ok(result.todos.some((t) => /POPUP_GET_VALUES' in FORM passenger/.test(t.message)));
  assert.ok(result.mapped.some((m) => /dropped - the IF sy-subrc after POPUP_TO_CONFIRM/.test(m.target)));
});

test("a popup at the top of an event block: the answer and the SVAL values first, a local declared inline gets a TODO", () => {
  const r = convert([
    "REPORT zt.",
    "TYPES: BEGIN OF ty_sval, fieldname TYPE c LENGTH 30, value TYPE c LENGTH 132, END OF ty_sval.",
    "DATA lt_fields TYPE STANDARD TABLE OF ty_sval WITH DEFAULT KEY.",
    "DATA lv_rc TYPE c LENGTH 1.",
    "START-OF-SELECTION.",
    "  DATA(lv_n) = 1.",
    "  CALL FUNCTION 'POPUP_GET_VALUES' EXPORTING popup_title = 'T' IMPORTING returncode = lv_rc TABLES fields = lt_fields.",
    "  IF lv_rc = 'A'.",
    "    RETURN.",
    "  ENDIF.",
    "  WRITE: / lt_fields[ 1 ]-value, lv_n.",
    "  CALL FUNCTION 'POPUP_TO_CONFIRM_STEP' EXPORTING textline1 = 'Go on?' titel = 'T' IMPORTING answer = lv_rc.",
    "  IF lv_rc = 'J'.",
    "    WRITE 'yes'.",
    "  ENDIF.",
  ].join("\n"), { file: "zt.prog.abap", className: "zcl_t" });
  const cls = r.draft["zcl_t.clas.abap"];
  assert.match(cls, /METHOD on_popup_1\.\n\n(.*\n)*?\s+lv_rc = SWITCH #\( answer WHEN 'A' THEN 'A' ELSE space \)\.\n\s+popup_values_sval\( CHANGING sval = lt_fields \)\.\n\s+IF lv_rc = 'A'\./);
  // the second popup is cut out of the first continuation
  assert.match(cls, /then\s+= `ON_POPUP_2`/);
  assert.match(cls, /METHOD on_popup_2\.\n\n\s+lv_rc = SWITCH #\( answer WHEN '1' THEN 'J' WHEN '2' THEN 'N' ELSE 'A' \)\.\n\s+IF lv_rc = 'J'\./);
  assert.ok(r.todos.some((t) => /lv_n was declared inline before the call/.test(t.message)));
});

// ------------------------------------------------------- cl_gui_alv_grid

test("cl_gui_alv_grid on a screen: alv( ) with the field catalog, the handlers as methods, the PAI module as at_user_command( )", () => {
  const cls = classOf("zr2c_19_grid");
  const { result } = converted.get("zr2c_19_grid");
  assert.equal(result.ok, true, result.refusals.map((r) => r.message).join("\n"));
  assert.ok(!/cl_gui_|TYPE REF TO lcl_handler|go_grid|go_cont|ok_code|save_ok|\blvc_[ts]_/i.test(cls), "no grid, container, handler, OK code or LVC type is left");
  assert.equal(result.draft["z2ui5_cl_cgui_r2c_19.clas.locals_imp.abap"], undefined, "the handler class is gone");
  // the PBO module in place of CALL SCREEN, the chain from the field catalog, the layout and the toolbar handler
  assert.match(cls, /ORDER BY PRIMARY KEY\n\s+INTO TABLE @gt_flight\.\n\n\s+set_pf_status\( functions = VALUE #\( \( name = `REFRESH`/);
  assert.match(cls, /alv\( gt_flight\n\s+\)->set_title\( 'Flights'\n\s+\)->set_column_text\( name = `CONNID`\n\s+text = 'Flight'/);
  assert.match(cls, /\)->set_column_hidden\( `MANDT`\n\s+\)->set_column_hotspot\( `CONNID`\n\s+\)->set_column_sum\( `SEATSOCC`\n\s+\)->add_function\( name    = `FULL`\n\s+text    = 'Full flights'\n\s+icon    = `sap-icon:\/\/accept`\n\s+tooltip = 'Count the full flights'\n\s+\)->add_function\( name = `ALL`\n\s+text = 'All flights'\n\s+\)->set_line_selection\( \)\./);
  // the handlers
  assert.match(cls, /METHOD at_line_selection\.\n\n\s+" the DOUBLE_CLICK handler of the grid - lcl_handler->on_double_click\n\s+READ TABLE gt_flight INDEX row INTO gs_flight\./);
  assert.match(cls, /METHOD at_link_click\.\n\n(.*\n)*?\s+IF column = 'CONNID'\./);
  // the PAI module: the OK code is ucomm, LEAVE TO SCREEN 0 the selection screen; then the USER_COMMAND handler
  assert.match(cls, /" the PAI module of the screen - the OK code is ucomm\n\s+CASE ucomm\.\n\s+WHEN 'BACK' OR 'EXIT' OR 'CANCEL'\.\n\s+leave_to_selection_screen\( \)\./);
  assert.equal(result.todos.length, 0, result.todos.map((t) => t.message).join("\n"));
});

test("cl_gui_alv_grid: get_selected_rows( ) - the selection column, LVC_T_ROW the row type of the runtime", () => {
  const r = convert([
    "REPORT zt.",
    "DATA gt TYPE STANDARD TABLE OF i WITH DEFAULT KEY.",
    "DATA gt_rows TYPE lvc_t_row.",
    "DATA gt_ids TYPE lvc_t_roid.",
    "DATA go_grid TYPE REF TO cl_gui_alv_grid.",
    "START-OF-SELECTION.",
    "  CREATE OBJECT go_grid EXPORTING i_parent = cl_gui_container=>default_screen.",
    "  go_grid->set_table_for_first_display( CHANGING it_outtab = gt ).",
    "  go_grid->get_selected_rows( IMPORTING et_index_rows = gt_rows et_row_no = gt_ids ).",
  ].join("\n"), { file: "zt.prog.abap", className: "zcl_t" });
  const cls = r.draft["zcl_t.clas.abap"];
  assert.equal(r.ok, true, r.refusals.map((x) => x.message).join("\n"));
  assert.match(cls, /gt_rows TYPE z2ui5_cl_cgui_alv=>ty_t_lvc_row/);
  assert.match(cls, /gt_ids\s+TYPE z2ui5_cl_cgui_alv=>ty_t_lvc_roid/);
  assert.match(cls, /alv\( gt\n\s+\)->set_selection_mode\( \)\./);
  assert.match(cls, /gt_rows = VALUE #\( FOR lv_r2c_row IN get_selected_rows\( \) \( index = lv_r2c_row \) \)\.\n\s+gt_ids = VALUE #\( FOR lv_r2c_row IN get_selected_rows\( \) \( row_id = lv_r2c_row \) \)\./);
  assert.ok(!/go_grid|cl_gui_/.test(cls));
});

test("cl_gui_alv_grid: what has no counterpart is refused", () => {
  const head = [
    "REPORT zt.",
    "DATA gt TYPE STANDARD TABLE OF i WITH DEFAULT KEY.",
    "DATA go_grid TYPE REF TO cl_gui_alv_grid.",
  ];
  const r = refusalOf([...head,
    "CLASS lcl_h DEFINITION.",
    "  PUBLIC SECTION.",
    "    METHODS on_changed FOR EVENT data_changed OF cl_gui_alv_grid IMPORTING er_data_changed.",
    "ENDCLASS.",
    "CLASS lcl_h IMPLEMENTATION.",
    "  METHOD on_changed.",
    "  ENDMETHOD.",
    "ENDCLASS.",
    "START-OF-SELECTION.",
    "  CREATE OBJECT go_grid EXPORTING i_parent = cl_gui_container=>default_screen.",
    "  go_grid->set_table_for_first_display( CHANGING it_outtab = gt ).",
    "  go_grid->set_drop_down_table( it_drop_down = gt ).",
    "  WRITE space.",
  ].join("\n")).map((x) => x.split(" - ")[0]);
  assert.deepEqual(r, ["6:5 the DATA_CHANGED handler of the grid", "15:3 set_drop_down_table( ) of cl_gui_alv_grid"]);
  // two screens: the modules stay refused
  const two = refusalOf([...head, "START-OF-SELECTION.", "  CALL SCREEN 100.", "  CALL SCREEN 200.", "MODULE pbo OUTPUT.", "ENDMODULE."].join("\n"));
  assert.ok(two.some((x) => /MODULE - the report calls more than one screen/.test(x)));
  assert.ok(two.some((x) => /CALL SCREEN/.test(x)));
});

// ------------------------------------------- columns and secondary lists

test("WRITE AT pos(len), UNDER, NO-GAP, POSITION, RESERVE, sy-linno / sy-colno, sy-lsind and WINDOW", () => {
  const cls = classOf("zr2c_18_columns");
  const { result } = converted.get("zr2c_18_columns");
  assert.equal(result.ok, true);
  assert.match(cls, /write\( val  = 'Flight'\n\s+pos  = 1\n\s+name = `Flight`/);
  assert.match(cls, /write\( val   = gs_flight-connid\n\s+under = `Flight`/);
  assert.match(cls, /write\( val    = gs_flight-seatsmax\n\s+pos    = gv_col\n\s+len    = 6\n\s+no_gap = abap_true/);
  assert.match(cls, /list\( \)->reserve\( 2 \)\./);
  assert.match(cls, /list\( \)->position\( 25 \)\./);
  assert.match(cls, /write\( list\( \)->current_line\( \) \)/);
  assert.match(cls, /write\( list\( \)->current_column\( \) \)/);
  assert.match(cls, /IF lsind\( \) > 2\.\n\s+set_lsind\( 2 \)\./);
  assert.match(cls, /window\( columns = 60\n\s+lines   = 10 \)\./);
  assert.ok(!/sy-(lsind|colno|linno)/.test(cls));
  assert.ok(!result.notes.some((n) => /position|NO-GAP|UNDER/i.test(n.text)), result.notes.map((n) => n.text).join("\n"));
});

test("SKIP TO LINE, WRITE /(len) and (*), WINDOW outside of AT LINE-SELECTION", () => {
  const r = convert([
    "REPORT zt.",
    "DATA gv TYPE i.",
    "START-OF-SELECTION.",
    "  SKIP TO LINE 5.",
    "  WRITE /(10) gv.",
    "  WRITE AT (*) gv.",
    "  WINDOW STARTING AT 1 1.",
  ].join("\n"), { file: "zt.prog.abap", className: "zcl_t" });
  const cls = r.draft["zcl_t.clas.abap"];
  assert.match(cls, /list\( \)->skip_to_line\( 5 \)\./);
  assert.match(cls, / new_line\(\n\s+\)->write\( val = gv\n\s+len = 10 \)\./);
  assert.deepEqual(r.refusals.map((x) => x.message.split(" - ")[0]), ["WINDOW outside of AT LINE-SELECTION"]);
});

// ------------------------------------------------------- the GUI status

test("SET PF-STATUS: the buttons and function keys of the status in the .prog.xml, EXCLUDING, SET TITLEBAR WITH", () => {
  const cls = classOf("zr2c_17_status");
  const { result } = converted.get("zr2c_17_status");
  assert.equal(result.ok, true);
  assert.match(cls, /set_pf_status\( functions = VALUE #\( \( name = `REFRESH` icon = `sap-icon:\/\/refresh` tooltip = `Read the flights again \(F5\)` \)\n\s+\( name = `DELE` text = `Delete` icon = `sap-icon:\/\/delete` tooltip = `Delete empty flights \(Shift\+F2\)` \) \)\n\s+shortcuts = VALUE #\( \( key = `F5` ucomm = `REFRESH` \)\n\s+\( key = `Shift\+F2` ucomm = `DELE` \) \)\n\s+excluding = gt_excl \)\./);
  assert.match(cls, /excluding = VALUE string_table\( \( `DELE` \) \) \)\./);
  assert.match(cls, /set_title\( \|Flights of airline \{ p_carrid \}\| \)\./);
  // Back is the runtime's own
  assert.ok(!/`BACK`/.test(cls));
  assert.ok(!result.todos.some((t) => /PF-STATUS|TITLEBAR|sy-ucomm/.test(t.message)), result.todos.map((t) => t.message).join("\n"));
});

test("SET PF-STATUS without the .prog.xml, of another program, by a field, space; AT PFnn", () => {
  const conv = (src) => convert(src, { file: "zt.prog.abap", className: "zcl_t", commandField: false });
  const r = conv("REPORT zt.\nDATA gv TYPE string.\nSTART-OF-SELECTION.\n  SET PF-STATUS 'MAIN'.\n  SET PF-STATUS gv.\n  SET PF-STATUS 'X' OF PROGRAM 'ZOTHER'.\n  SET PF-STATUS space.\n  SET TITLEBAR 'T01'.\n");
  assert.deepEqual(r.todos.map((t) => t.message.split(" - ")[0].split(":")[0]), [
    "SET PF-STATUS 'MAIN' dropped",
    "SET PF-STATUS gv",
    "SET PF-STATUS 'X' OF PROGRAM",
    "SET TITLEBAR 'T01' dropped",
  ]);
  assert.match(r.draft["zcl_t.clas.abap"], /set_pf_status\( VALUE #\( \) \)\./);
  const pf = conv("REPORT zt.\nSTART-OF-SELECTION.\n  WRITE 'x'.\nAT PF05.\n  WRITE sy-ucomm.\nAT PF13.\n  WRITE 'y'.\n");
  const cls = pf.draft["zcl_t.clas.abap"];
  assert.equal(pf.ok, true);
  assert.match(cls, /METHOD initialization\.\n\n\s+" no command field[^\n]*\n\s+set_command_field\( abap_false \)\.\n\n\s+" AT PFnn - the function keys of the standard list status\n\s+set_pf_status\( functions = VALUE #\( \( name = `PF05` text = `F5` \)\n\s+\( name = `PF13` text = `Shift\+F1` \) \)\n\s+shortcuts = VALUE #\( \( key = `F5` ucomm = `PF05` \)\n\s+\( key = `Shift\+F1` ucomm = `PF13` \) \) \)\./);
  assert.match(cls, /CASE ucomm\.\n\s+WHEN `PF05`\.\n\s+write\( ucomm \)\.\n\s+WHEN `PF13`\./);
});

// ------------------------------------------------ tables with a header line

test("a global table with a header line is a table and a work area attribute, and every short form is written out", () => {
  const src = [
    "REPORT zt.",
    "DATA gt_num TYPE i OCCURS 0 WITH HEADER LINE.",
    "DATA: BEGIN OF gt_sum OCCURS 0,",
    "        key TYPE c LENGTH 2,",
    "        val TYPE i,",
    "      END OF gt_sum,",
    "      gt_car TYPE TABLE OF scarr WITH HEADER LINE,",
    "      gv_n TYPE i.",
    "START-OF-SELECTION.",
    "  REFRESH gt_num.",
    "  gt_num = 1.",
    "  APPEND gt_num.",
    "  gt_sum-key = 'A'. gt_sum-val = 2.",
    "  COLLECT gt_sum.",
    "  INSERT gt_sum INDEX 1.",
    "  LOOP AT gt_num.",
    "    gt_num = gt_num * 2.",
    "    MODIFY gt_num.",
    "    INSERT gt_num.",
    "  ENDLOOP.",
    "  READ TABLE gt_sum WITH KEY key = 'A'.",
    "  SELECT * FROM scarr INTO TABLE gt_car.",
    "  SELECT SINGLE * FROM scarr INTO gt_car WHERE carrid = 'LH'.",
    "  MOVE-CORRESPONDING gt_car TO gt_sum.",
    "  IF gt_sum IS INITIAL. ENDIF.",
    "  DESCRIBE TABLE gt_num LINES gv_n.",
    "  SORT gt_num.",
    "  PERFORM show TABLES gt_num USING gt_sum.",
    "  CLEAR gt_sum. CLEAR gt_sum[].",
    "FORM show TABLES tt USING us TYPE any.",
    "  DATA lt TYPE i OCCURS 0.",
    "  lt = 1.",
    "  APPEND lt.",
    "  LOOP AT lt.",
    "    WRITE lt.",
    "  ENDLOOP.",
    "ENDFORM.",
  ].join("\n");
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals.map((x) => x.message), []);
  const cls = r.draft["zcl_t.clas.abap"];
  // the declarations
  assert.match(cls, /DATA gt_num TYPE STANDARD TABLE OF i WITH DEFAULT KEY\.\n\s+DATA wa_gt_num LIKE LINE OF gt_num\./);
  assert.match(cls, /BEGIN OF wa_gt_sum,\n\s+key TYPE c LENGTH 2,\n\s+val TYPE i,\n\s+END OF wa_gt_sum,/);
  assert.match(cls, /DATA gt_sum LIKE STANDARD TABLE OF wa_gt_sum WITH DEFAULT KEY\./);
  assert.match(cls, /gt_car TYPE STANDARD TABLE OF scarr WITH DEFAULT KEY,/);
  assert.match(cls, /DATA wa_gt_car LIKE LINE OF gt_car\./);
  // the short forms
  assert.match(cls, /CLEAR gt_num\.\n\s+wa_gt_num = 1\.\n\s+APPEND wa_gt_num TO gt_num\./);
  assert.match(cls, /wa_gt_sum-key = 'A'\.\n\s+wa_gt_sum-val = 2\./);
  assert.match(cls, /COLLECT wa_gt_sum INTO gt_sum\./);
  assert.match(cls, /INSERT wa_gt_sum INTO gt_sum INDEX 1\./);
  assert.match(cls, /LOOP AT gt_num INTO wa_gt_num\.\n\s+wa_gt_num = wa_gt_num \* 2\.\n\s+MODIFY gt_num FROM wa_gt_num\.\n\s+INSERT wa_gt_num INTO gt_num INDEX sy-tabix\./);
  assert.match(cls, /READ TABLE gt_sum WITH KEY key = 'A' INTO wa_gt_sum\./);
  // the table stays the table, the header line is the structure
  assert.match(cls, /INTO TABLE @gt_car/);
  assert.match(cls, /INTO @wa_gt_car/);
  assert.match(cls, /MOVE-CORRESPONDING wa_gt_car TO wa_gt_sum\./);
  assert.match(cls, /IF wa_gt_sum IS INITIAL\./);
  assert.match(cls, /DESCRIBE TABLE gt_num LINES gv_n\./);
  assert.match(cls, /SORT gt_num\./);
  assert.match(cls, /show\( EXPORTING\n\s+us = wa_gt_sum\n\s+CHANGING\n\s+tt = gt_num \)\./);
  assert.match(cls, /CLEAR wa_gt_sum\.\n\s+CLEAR gt_sum\./);
  // a FORM's own table: the work area right after it
  assert.match(cls, /DATA lt TYPE STANDARD TABLE OF i WITH DEFAULT KEY\.\n\s+DATA ls_lt LIKE LINE OF lt\.\n\s+ls_lt = 1\.\n\s+APPEND ls_lt TO lt\.\n\s+LOOP AT lt INTO ls_lt\.\n\s+write\( ls_lt \)/);
});

// ------------------------------------- the list, the FORMs and the ALV in detail

const conv = (src) => convert(src, { file: "zt.prog.abap", className: "zcl_t" });
const todos = (r) => r.todos.map((x) => x.message).join("\n");

test("HIDE: list( )->hide_field( ) where HIDE runs, a header line as its work area, in a local class through the instance", () => {
  const abap = classOf("zr2c_54_listdetails");
  const locals = converted.get("zr2c_54_listdetails").result.draft["z2ui5_cl_cgui_r2c_54.clas.locals_imp.abap"];
  assert.equal(converted.get("zr2c_54_listdetails").result.ok, true);
  assert.match(abap, /quickinfo {3}= 'Due date' \)\.\n {6}list\( \)->hide_field\( name = `WA_GT_ITEM-ID`\n\s+val  = wa_gt_item-id\n\s+\)->hide_field\( name = `WA_GT_ITEM-NAME`\n\s+val  = wa_gt_item-name \)\./);
  assert.match(abap, /METHOD at_line_selection\.\n\n {4}detail\( \)\./);
  assert.match(locals, /LOOP AT lcl_r2c=>app->gt_item INTO lcl_r2c=>app->wa_gt_item\./);
  assert.match(locals, /lcl_r2c=>app->list\( \)->hide_field\( name = `WA_GT_ITEM-ID`\n\s+val  = lcl_r2c=>app->wa_gt_item-id\n/);
  // the value when HIDE runs - not the one of the WRITE before it
  const r = conv("REPORT zt.\nDATA gv_line TYPE i.\nSTART-OF-SELECTION.\n  DO 5 TIMES.\n    WRITE: / 'Line', sy-index.\n    gv_line = sy-index.\n    HIDE gv_line.\n  ENDDO.\nAT LINE-SELECTION.\n  WRITE gv_line.\n");
  assert.match(r.files["zcl_t.clas.abap"], /gv_line = sy-index\.\n {6}list\( \)->hide_field\( name = `GV_LINE`\n\s+val  = gv_line \)\./);
  assert.doesNotMatch(r.files["zcl_t.clas.abap"], /hide {4}=/);
  // HIDE after a PERFORM that writes the line
  const p = conv("REPORT zt.\nDATA gv_id TYPE i.\nSTART-OF-SELECTION.\n  PERFORM line.\n  HIDE gv_id.\nAT LINE-SELECTION.\n  WRITE gv_id.\nFORM line.\n  WRITE / gv_id.\nENDFORM.\n");
  assert.equal(p.ok, true, p.refusals.map((x) => x.message).join("\n"));
});

test("HIDE: any fields on any line, a HIDE apart from the one before it; a local field is refused", () => {
  const prefix = conv("REPORT zt.\nDATA: gv_id TYPE i, gv_id2 TYPE i.\nSTART-OF-SELECTION.\n  WRITE / gv_id.\n  HIDE gv_id.\n  WRITE / gv_id2.\n  HIDE gv_id2.\n");
  assert.equal(prefix.ok, true, prefix.refusals.map((x) => x.message).join("\n"));
  assert.match(prefix.files["zcl_t.clas.abap"], /hide_field\( name = `GV_ID`[\s\S]*hide_field\( name = `GV_ID2`/);
  const apart = conv("REPORT zt.\nDATA: gv_a TYPE i, gv_b TYPE i.\nSTART-OF-SELECTION.\n  WRITE / gv_a.\n  HIDE gv_a.\n  WRITE gv_b.\n  HIDE gv_b.\n");
  assert.equal(apart.ok, true, apart.refusals.map((x) => x.message).join("\n"));
  assert.match(apart.files["zcl_t.clas.abap"], /hide_field\( name = `GV_A`[\s\S]*write\( gv_b \)\.\n\s+list\( \)->hide_field\( name = `GV_B`/);
  const local = conv("REPORT zt.\nSTART-OF-SELECTION.\n  PERFORM x.\nFORM x.\n  DATA lv TYPE i.\n  WRITE / lv.\n  HIDE lv.\nENDFORM.\n");
  assert.ok(local.refusals.some((x) => /HIDE lv - the field is not a global field/.test(x.message)));
});

test("FORMAT before a PERFORM is the FORM's too; FORMAT left on at the end of a FORM is a TODO", () => {
  const abap = classOf("zr2c_54_listdetails");
  assert.match(abap, /list\( \)->format\( color = z2ui5_cl_cgui_list=>cs_color-key \)\.\n {4}header\( \)\.\n {4}list\( \)->format\( reset = abap_true \)\./);
  const r = conv("REPORT zt.\nSTART-OF-SELECTION.\n  FORMAT COLOR COL_HEADING.\n  PERFORM header.\n  WRITE / 'body'.\n  PERFORM set_red.\n  WRITE / 'red in classic'.\nFORM header.\n  FORMAT INTENSIFIED.\n  WRITE / 'Header'.\n  FORMAT COLOR OFF.\n  WRITE 'plain'.\n  FORMAT INTENSIFIED OFF.\nENDFORM.\nFORM set_red.\n  FORMAT COLOR COL_NEGATIVE.\nENDFORM.\n");
  const cls = r.files["zcl_t.clas.abap"];
  // the FORM's own FORMAT is passed even when off - the caller's is on the list
  assert.match(cls, /write\( val {9}= 'Header'\n {18}intensified = abap_true \)/);
  assert.match(cls, /write\( val {9}= 'plain'\n\s+color {7}= z2ui5_cl_cgui_list=>cs_color-none\n\s+intensified = abap_true \)/);
  // a FORM that writes nothing needs no format around its call
  assert.match(cls, /\n {4}set_red\( \)\.\n/);
  assert.match(todos(r), /FORMAT is still in effect at the end of FORM set_red/);
  assert.doesNotMatch(todos(r), /end of FORM header/);
});

test("WRITE: the format additions are parameters of write( ), INTENSIFIED / INVERSE / INPUT of FORMAT too", () => {
  const r = conv("REPORT zt.\nDATA: gv_amount TYPE p LENGTH 8 DECIMALS 2, gv_cur TYPE c LENGTH 5, gv_n TYPE i, gv_t TYPE t, gv_tz TYPE c LENGTH 6.\nSTART-OF-SELECTION.\n"
    + "  FORMAT INVERSE INPUT ON.\n"
    + "  WRITE: / gv_amount CURRENCY gv_cur NO-SIGN LEFT-JUSTIFIED, gv_n NO-ZERO NO-GROUPING DECIMALS 1 ROUND 2 CENTERED, sy-datum MM/DD/YY, gv_n USING EDIT MASK '__:__', gv_t TIME ZONE gv_tz, gv_n INPUT OFF.\n"
    + "  FORMAT RESET.\n  WRITE gv_n EXPONENT 2.\n");
  const cls = r.files["zcl_t.clas.abap"];
  assert.match(cls, /currency = gv_cur\n\s+no_sign {2}= abap_true\n\s+justify {2}= z2ui5_cl_cgui_list=>cs_justify-left/);
  assert.equal(r.todos.length, 0);
  assert.match(cls, /no_zero {5}= abap_true\n\s+no_grouping = abap_true\n\s+decimals {4}= 1\n\s+round {7}= 2\n\s+justify {5}= z2ui5_cl_cgui_list=>cs_justify-center/);
  assert.match(cls, /date_format = z2ui5_cl_cgui_list=>cs_date_format-mm_dd_yy/);
  assert.match(cls, /edit_mask = '__:__'/);
  assert.match(cls, /time_zone = gv_tz/);
  assert.match(cls, /inverse {2}= abap_true\n\s+input {4}= abap_true\n\s+currency = gv_cur/, "FORMAT INVERSE INPUT ON");
  assert.match(cls, /val {5}= gv_n\n\s+inverse = abap_true\n\s+input {3}= abap_false \)/, "INPUT OFF of the WRITE wins over FORMAT");
  assert.match(cls, /\n {4}write\( gv_n \)\./, "FORMAT RESET");
  assert.ok(r.notes.some((n) => n.text === "WRITE ... EXPONENT - the list writes the value in its default format"));
  assert.ok(!r.notes.some((n) => /CURRENCY|DD\/MM|INTENSIFIED \/ INVERSE/.test(n.text)));
});

test("sy-lisel / sy-lilli in a FORM called from AT LINE-SELECTION, sy-lisel with an offset", () => {
  const abap = classOf("zr2c_54_listdetails");
  assert.match(abap, /METHOD detail\.\n\n {4}DATA lv_lisel TYPE c LENGTH 1023\.\n\n {4}lv_lisel = lisel\( \)\.\n {4}gv_key = lv_lisel\(4\)\./);
  assert.match(abap, /write\( get_cursor\( \)-line/);
  const r = conv("REPORT zt.\nDATA gv TYPE c LENGTH 10.\nSTART-OF-SELECTION.\n  WRITE / 'x'.\nAT LINE-SELECTION.\n  gv = sy-lisel+2(3).\n  WRITE: / sy-lisel, sy-lilli.\n");
  assert.match(r.files["zcl_t.clas.abap"], /gv = lv_lisel\+2\(3\)\./);
  assert.match(r.files["zcl_t.clas.abap"], /write\( lisel\( \)\n\s+\)->write\( row \)/);
});

test("PARAMETERS AS CHECKBOX / RADIOBUTTON DEFAULT abap_true or a constant", () => {
  const abap = classOf("zr2c_54_listdetails");
  assert.match(abap, /p_cb = abap_true\.\n {4}p_total = abap_true\./);
  assert.doesNotMatch(abap, /p_list = /, "the radio group has its default - not its first button");
  const r = conv("REPORT zt.\nCONSTANTS gc_on TYPE abap_bool VALUE abap_true.\nPARAMETERS: p_a AS CHECKBOX DEFAULT gc_on, p_b AS CHECKBOX DEFAULT abap_false, p_c AS CHECKBOX DEFAULT space.\nSTART-OF-SELECTION.\n  WRITE p_a.\n");
  assert.match(r.files["zcl_t.clas.abap"], /p_a = gc_on\./);
  assert.doesNotMatch(r.files["zcl_t.clas.abap"], /p_[bc] = /);
});

test("FORM USING written through a field symbol, a reference, ASSIGN: a CHANGING parameter", () => {
  assert.match(classOf("zr2c_54_listdetails"), /METHODS mark_due\n {6}CHANGING\n {8}ut_item TYPE ty_t_item\./);
  const r = conv("REPORT zt.\nTYPES ty_t TYPE STANDARD TABLE OF i WITH DEFAULT KEY.\nDATA: gt TYPE ty_t, gv TYPE i, gr TYPE REF TO i.\nSTART-OF-SELECTION.\n  PERFORM a USING gt gv gv gt.\n"
    + "FORM a USING ut TYPE ty_t uv TYPE i uw TYPE i ur TYPE ty_t.\n  READ TABLE ut ASSIGNING FIELD-SYMBOL(<l>) INDEX 1.\n  GET REFERENCE OF uv INTO gr.\n  ASSIGN uw TO FIELD-SYMBOL(<w>).\n  LOOP AT ur INTO DATA(lv).\n  ENDLOOP.\nENDFORM.\n");
  const cls = r.files["zcl_t.clas.abap"];
  assert.match(cls, /METHODS a\n {6}IMPORTING\n {8}ur TYPE ty_t\n {6}CHANGING\n {8}ut TYPE ty_t\n {8}uv TYPE i\n {8}uw TYPE i\./, "LOOP AT ... INTO only reads");
});

test("MESSAGE: a type in a variable returns on E and A; E in a method of a local class is a TODO", () => {
  assert.match(classOf("zr2c_54_listdetails"), /type = gv_type \)\.\n {4}IF gv_type CA 'EA'\.\n {6}RETURN\.\n {4}ENDIF\./);
  const r = conv("REPORT zt.\nCLASS lcl DEFINITION.\n  PUBLIC SECTION.\n    METHODS run.\nENDCLASS.\nSTART-OF-SELECTION.\n  NEW lcl( )->run( ).\nCLASS lcl IMPLEMENTATION.\n  METHOD run.\n    MESSAGE 'too big' TYPE 'E'.\n  ENDMETHOD.\nENDCLASS.\n");
  assert.match(todos(r), /MESSAGE TYPE E in method run of lcl: the classic message ended the event block/);
});

test("F4IF_INT_TABLE_VALUE_REQUEST: the IF sy-subrc after it that reads RETURN_TAB is dropped", () => {
  const abap = classOf("zr2c_54_listdetails");
  assert.match(abap, /value_help_popup\( tab = gt_value\n {26}col = `ID` \)\.\n {6}WHEN OTHERS\./);
  assert.doesNotMatch(abap, /ls_ret-id/);
  const r = conv("REPORT zt.\nTYPES: BEGIN OF ty, id TYPE c LENGTH 3, END OF ty.\nDATA: gt TYPE STANDARD TABLE OF ty, gt_ret TYPE STANDARD TABLE OF ty.\nPARAMETERS p TYPE c LENGTH 3.\nAT SELECTION-SCREEN ON VALUE-REQUEST FOR p.\n"
    + "  CALL FUNCTION 'F4IF_INT_TABLE_VALUE_REQUEST' EXPORTING retfield = 'ID' TABLES value_tab = gt return_tab = gt_ret.\n  p = gt_ret[ 1 ]-id.\n");
  assert.match(todos(r), /RETURN_TAB gt_ret stays empty; drop the code after the call that reads it/);
});

test("ABAP SQL: a dynamic WHERE in strict mode is a TODO", () => {
  const r = conv("REPORT zt.\nDATA: gt TYPE STANDARD TABLE OF sflight, gv_where TYPE string.\nSTART-OF-SELECTION.\n  SELECT * FROM sflight INTO TABLE gt WHERE (gv_where).\n");
  assert.match(r.files["zcl_t.clas.abap"], /SELECT \* FROM sflight WHERE \(gv_where\) ORDER BY PRIMARY KEY INTO TABLE @gt\./);
  assert.equal(r.todos.filter((x) => /dynamic WHERE/.test(x.message)).length, 1);
});

test("CL_SALV_TABLE: sorts, aggregations, optimize, striped, key and output length in the alv( ) chain", () => {
  const src = "REPORT zt.\nTYPES: BEGIN OF ty, a TYPE c LENGTH 3, b TYPE i, END OF ty.\nDATA gt TYPE STANDARD TABLE OF ty WITH DEFAULT KEY.\nDATA go TYPE REF TO cl_salv_table.\nSTART-OF-SELECTION.\n"
    + "  cl_salv_table=>factory( IMPORTING r_salv_table = go CHANGING t_table = gt ).\n"
    + "  go->get_sorts( )->add_sort( columnname = 'A' sequence = if_salv_c_sort=>sort_down subtotal = abap_true ).\n"
    + "  DATA(lo_aggr) = go->get_aggregations( ).\n"
    + "  lo_aggr->add_aggregation( columnname = 'B' ).\n"
    + "  go->get_aggregations( )->add_aggregation( columnname = 'A' aggregation = if_salv_c_aggregation=>count ).\n"
    + "  go->get_columns( )->set_optimize( abap_false ).\n"
    + "  go->get_display_settings( )->set_striped_pattern( abap_true ).\n"
    + "  DATA(lo_col) = CAST cl_salv_column_table( go->get_columns( )->get_column( 'A' ) ).\n"
    + "  lo_col->set_key( ).\n"
    + "  lo_col->set_output_length( 10 ).\n"
    + "  go->display( ).\n";
  const r = conv(src);
  assert.deepEqual(r.refusals.map((x) => x.message), []);
  assert.deepEqual(r.todos.map((x) => x.message), []);
  const cls = r.files["zcl_t.clas.abap"];
  assert.match(cls, /set_sort\( name {7}= `A`\n\s+descending = abap_true\n\s+subtotal {3}= abap_true/);
  assert.match(cls, /set_column_sum\( `B`\n/);
  assert.match(cls, /set_column_aggregation\( name {8}= `A`\n\s+aggregation = z2ui5_cl_cgui_alv=>cs_aggregation-count/);
  assert.match(cls, /set_optimize\( abap_false\n/);
  assert.doesNotMatch(cls, /set_striped/, "striped is the default");
  assert.match(cls, /set_column_key\( `A`\n/);
  assert.match(cls, /set_column_width\( name {2}= `A`\n\s+width = `6\.0em` \)/);
  assert.doesNotMatch(cls, /lo_aggr|lo_col/);
});

test("REUSE_ALV_GRID_DISPLAY: IT_SORT as set_sort( ), the SLIS line types dropped with their tables, KEY / OUTPUTLEN / COL_POS", () => {
  const abap = classOf("zr2c_05_reuse");
  assert.match(abap, /set_column_key\( `CARRID`/);
  assert.match(abap, /set_column_width\( name {2}= `CARRNAME`\n\s+width = `15\.0em`\n/);
  const src = "REPORT zt.\nTYPE-POOLS slis.\nTYPES: BEGIN OF ty, a TYPE c LENGTH 3, b TYPE i, END OF ty.\nDATA: gt TYPE STANDARD TABLE OF ty WITH DEFAULT KEY,\n      gt_sort TYPE slis_t_sortinfo_alv,\n      gs_sort LIKE LINE OF gt_sort,\n      gs_head TYPE slis_listheader,\n      gt_head TYPE slis_t_listheader.\nSTART-OF-SELECTION.\n"
    + "  gs_sort-fieldname = 'A'.\n  gs_sort-down = 'X'.\n  gs_sort-subtot = 'X'.\n  APPEND gs_sort TO gt_sort.\n  CLEAR gs_sort.\n  gs_sort-fieldname = 'B'.\n  gs_sort-up = 'X'.\n  APPEND gs_sort TO gt_sort.\n"
    + "  gs_head-typ = 'H'.\n  APPEND gs_head TO gt_head.\n"
    + "  CALL FUNCTION 'REUSE_ALV_GRID_DISPLAY' EXPORTING it_sort = gt_sort TABLES t_outtab = gt.\n";
  const r = conv(src);
  assert.deepEqual(r.refusals.map((x) => x.message), []);
  const cls = r.files["zcl_t.clas.abap"];
  assert.match(cls, /set_sort\( name {7}= `A`\n\s+descending = abap_true\n\s+subtotal {3}= abap_true\n\s+\)->set_sort\( `B` \)/);
  assert.doesNotMatch(cls, /gs_sort|gt_sort|gs_head|slis/i);
  assert.doesNotMatch(todos(r), /IT_SORT/);
});

// ------------------------------------------- the catalogue of refusals

test("every refusal of the corpus and of the cases above has its entry in the catalogue (lib/refusals.mjs)", () => {
  assert.deepEqual([...UNCATALOGUED], [], "add an entry, or widen the pattern of one");
  const { result } = converted.get("zr2c_10_refused");
  assert.ok(result.refusals.every((r) => r.code !== "other"));
});

test("a dynpro of fields: the screens of the .prog.xml, the modules as methods, CALL SCREEN and what follows it", () => {
  const cls = classOf("zr2c_23_dynpro");
  const { result } = converted.get("zr2c_23_dynpro");
  assert.equal(result.ok, true, result.refusals.map((x) => x.message).join("\n"));
  assert.match(cls, /call_screen\( `0100` \)\.\n\n\s+ENDMETHOD\./);
  assert.match(cls, /METHOD after_call_screen\.\n\n\s+CASE dynnr\.\n\s+WHEN `0100`\.\n\s+IF gv_booked = 'X'\./);
  // the fields: a frame a block, a text before an input its label, an output field read-only
  assert.match(cls, /screen->block_begin\( `Booking`\n\s+\)->parameter\( val {7}= p_carrid\n\s+text {6}= `Airline`\n\s+read_only = abap_true\n/);
  assert.match(cls, /\)->parameter\( val {8}= gv_connid\n\s+text {7}= `Connection`\n\s+obligatory = abap_true\n/);
  assert.match(cls, /\)->line_begin\(\n\s+\)->parameter\( val {6}= gv_seats\n(.*\n){2}\s+\)->button\( text {2}= `Check`\n\s+event = `CHECK`\n\s+\)->line_end\(/);
  assert.match(cls, /\)->radiobutton\( val {3}= gv_bus\n\s+text {2}= `Business`\n\s+group = `RB_GV_ECO`\n\s+\)->block_end\( \)\./);
  assert.match(cls, /screen->comment\( `Book the seats now\?`\n/);
  // the flow logic: the PBO module gets the screen, the PAI the OK code and the order of the modules
  assert.match(cls, /METHOD dynpro_pbo\.\n\n\s+CASE dynnr\.\n\s+WHEN `0100`\.\n\s+status_0100\( current_screen\( \) \)\./);
  assert.match(cls, /WHEN `0100`\.\n\s+ok_code = ucomm\.\n\s+" AT EXIT-COMMAND - the functions that leave\n\s+IF ucomm = `BACK` OR ucomm = `EXIT` OR ucomm = `CANC` OR ucomm = `CANCEL`\.\n\s+exit_0100\( \)\.\n(.*\n){4}\s+IF gv_connid IS NOT INITIAL\.\n\s+check_connid\( \)\.\n\s+ENDIF\.\n\s+IF screen_left\( \) = abap_true\.\n\s+RETURN\.\n\s+ENDIF\.\n\s+user_command_0100\( \)\./);
  // SET SCREEN, LEAVE TO SCREEN, sy-ucomm of a PAI module
  assert.match(cls, /set_screen\( `0200` \)\./);
  assert.match(cls, /METHOD user_command_0200\.\n\n\s+CASE ok_code\.\n\s+WHEN 'BOOK'\.\n\s+gv_booked = 'X'\.\n\s+leave_to_screen\( `0000` \)\.\n\s+RETURN\./);
  assert.match(cls, /leave_to_screen\( `0100` \)\./);
  assert.deepEqual(result.todos.map((t) => t.message), []);
});

test("a dynpro the converter does not build is refused at its modules - a control, LOOP, a screen in a variable, no .prog.xml", () => {
  const xml = (container, flow) => `<abapGit><asx:abap><asx:values><DYNPROS><item><HEADER><PROGRAM>ZT</PROGRAM><SCREEN>0100</SCREEN><TYPE>N</TYPE></HEADER>
<CONTAINERS><RPY_DYCATT><TYPE>SCREEN</TYPE><NAME>SCREEN</NAME></RPY_DYCATT>${container}</CONTAINERS>
<FIELDS><RPY_DYFATC><CONT_TYPE>SCREEN</CONT_TYPE><TYPE>OKCODE</TYPE><NAME>OK_CODE</NAME></RPY_DYFATC></FIELDS>
<FLOW_LOGIC>${flow.map((l) => `<RPY_DYFLOW><LINE>${l}</LINE></RPY_DYFLOW>`).join("")}</FLOW_LOGIC></item></DYNPROS></asx:values></asx:abap></abapGit>`;
  const src = "REPORT zt.\nDATA ok_code TYPE sy-ucomm.\nSTART-OF-SELECTION.\n  CALL SCREEN 100.\nMODULE user_command_0100 INPUT.\n  LEAVE TO SCREEN 0.\nENDMODULE.\n";
  const refused = (source, x) => convert(source, { file: "zt.prog.abap", className: "zcl_t", textpool: parseTextpool(x) }).refusals.map((r) => `${r.row}:${r.col} ${r.message.split(" - a dynpro of fields")[0]}`);
  const pai = ["PROCESS AFTER INPUT.", "  MODULE user_command_0100."];
  assert.deepEqual(refused(src, xml("", pai)), []);
  assert.deepEqual(refused(src, xml("<RPY_DYCATT><TYPE>CUST_CTRL</TYPE><NAME>CONT</NAME></RPY_DYCATT>", pai)), [
    "4:3 CALL SCREEN - the dynpro is not converted (a dynpro of fields is, from the .prog.xml - see the MODULE refusals); else build the screen as an abap2UI5 view or a popup",
    "5:1 MODULE - screen 0100 has a custom control (a SAP GUI control) CONT",
  ]);
  assert.deepEqual(refused(src, xml("", ["PROCESS AFTER INPUT.", "  LOOP AT gt_x.", "  ENDLOOP.", "  MODULE user_command_0100."])), [
    "4:3 CALL SCREEN - the dynpro is not converted (a dynpro of fields is, from the .prog.xml - see the MODULE refusals); else build the screen as an abap2UI5 view or a popup",
    "5:1 MODULE - screen 0100: LOOP AT GT_X in the flow logic; screen 0100: ENDLOOP in the flow logic",
  ]);
  assert.match(refused(src.replace("CALL SCREEN 100", "CALL SCREEN gv_dynnr"), xml("", pai)).find((x) => x.startsWith("5:1")), /^5:1 MODULE - CALL SCREEN with a variable/);
  assert.match(refused(src, undefined).find((x) => x.startsWith("5:1")), /^5:1 MODULE - the screens are in the \.prog\.xml \(--texts\), which was not passed/);
  assert.match(refused(src, xml("", ["PROCESS AFTER INPUT.", "  MODULE user_command_0200."])).find((x) => x.startsWith("5:1")), /^5:1 MODULE - screen 0100 calls MODULE user_command_0200, which is not in the report/);
  // a table control stays refused; a subscreen of another program, an area the screen does not have too
  assert.match(refused(src, xml("<RPY_DYCATT><TYPE>TABLE_CTRL</TYPE><NAME>TC</NAME></RPY_DYCATT>", pai)).find((x) => x.startsWith("5:1")), /^5:1 MODULE - screen 0100 has a table control TC/);
  const area = "<RPY_DYCATT><TYPE>SUBSCREEN</TYPE><NAME>SUB</NAME><ELEMENT_OF>SCREEN</ELEMENT_OF></RPY_DYCATT>";
  assert.match(refused(src, xml(area, ["PROCESS BEFORE OUTPUT.", "  CALL SUBSCREEN sub INCLUDING 'ZOTHER' '0110'.", ...pai])).find((x) => x.startsWith("5:1")),
    /^5:1 MODULE - screen 0100: CALL SUBSCREEN SUB INCLUDING 'ZOTHER' - a subscreen of another program/);
  assert.match(refused(src, xml("", ["PROCESS AFTER INPUT.", "  CALL SUBSCREEN sub.", "  MODULE user_command_0100."])).find((x) => x.startsWith("5:1")),
    /^5:1 MODULE - screen 0100 calls SUBSCREEN SUB, which is no subscreen area of it/);
});

test("a table control on a dynpro: CONTROLS TYPE TABLEVIEW, its columns, LOOP WITH CONTROL in PBO and PAI a line at a time", () => {
  const cls = classOf("zr2c_52_tablecontrol");
  const { result } = converted.get("zr2c_52_tablecontrol");
  assert.equal(result.ok, true, result.refusals.map((x) => x.message).join("\n"));
  assert.match(cls, /DATA tc_seats +TYPE z2ui5_cl_cgui_report=>ty_s_tableview\./);
  assert.match(cls, /screen->table_control\( name    = `TC_SEATS`\n\s+title   = `Seats per connection`\n\s+columns = VALUE #\( \( text = `Flight` width = 4 \)\n\s+\( text = `Seats` input = abap_true width = 10 \) \) \)\./);
  // PBO: the modules of the loop for each line, then its values
  assert.match(cls, /tablecontrol_begin\( `TC_SEATS` \)\.\n\s+DO tc_seats-lines TIMES\.\n\s+tc_seats-current_line = sy-index\.\n\s+fill_0100\( \)\.\n\s+tablecontrol_row\( name   = `TC_SEATS`\n\s+values = VALUE #\( \( \|\{ gs_seat-connid \}\| \) \( \|\{ gs_seat-seats \}\| \) \) \)\.\n\s+ENDDO\./);
  // PAI: every field of the line from the browser, then the modules
  assert.match(cls, /DO tablecontrol_count\( `TC_SEATS` \) TIMES\.\n\s+tc_seats-current_line = sy-index\.\n\s+gs_seat-connid = tablecontrol_cell\( name = `TC_SEATS` row = sy-index col = 1 \)\.\n\s+gs_seat-seats = tablecontrol_cell\( name = `TC_SEATS` row = sy-index col = 2 \)\.\n\s+read_0100\( \)\.\n\s+ENDDO\./);
});

test("LOOP AT itab INTO wa WITH CONTROL: the table read into the work area; a header line, another field type in a table control refused", () => {
  const xml = (field, flow) => `<abapGit><asx:abap><asx:values><DYNPROS><item><HEADER><PROGRAM>ZT</PROGRAM><SCREEN>0100</SCREEN><TYPE>N</TYPE></HEADER>
<CONTAINERS><RPY_DYCATT><TYPE>SCREEN</TYPE><NAME>SCREEN</NAME></RPY_DYCATT><RPY_DYCATT><TYPE>TABLE_CTRL</TYPE><NAME>TC</NAME><ELEMENT_OF>SCREEN</ELEMENT_OF><LINE>001</LINE><COLUMN>001</COLUMN></RPY_DYCATT></CONTAINERS>
<FIELDS><RPY_DYFATC><CONT_TYPE>TABLE_CTRL</CONT_TYPE><CONT_NAME>TC</CONT_NAME><TYPE>${field}</TYPE><NAME>GS-A</NAME><LINE>001</LINE><COLUMN>001</COLUMN><LENGTH>005</LENGTH><INPUT_FLD>X</INPUT_FLD></RPY_DYFATC>
<RPY_DYFATC><CONT_TYPE>SCREEN</CONT_TYPE><TYPE>OKCODE</TYPE><NAME>OK_CODE</NAME></RPY_DYFATC></FIELDS>
<FLOW_LOGIC>${flow.map((l) => `<RPY_DYFLOW><LINE>${l}</LINE></RPY_DYFLOW>`).join("")}</FLOW_LOGIC></item></DYNPROS></asx:values></asx:abap></abapGit>`;
  const src = "REPORT zt.\nTYPES: BEGIN OF ty, a TYPE c LENGTH 5, END OF ty.\nCONTROLS tc TYPE TABLEVIEW USING SCREEN 100.\nDATA gt TYPE STANDARD TABLE OF ty WITH DEFAULT KEY.\nDATA gs TYPE ty.\nDATA ok_code TYPE sy-ucomm.\n" +
    "START-OF-SELECTION.\n  CALL SCREEN 100.\nMODULE keep INPUT.\n  MODIFY gt FROM gs INDEX tc-current_line.\nENDMODULE.\n";
  const flow = (loop) => ["PROCESS BEFORE OUTPUT.", `  ${loop}.`, "  ENDLOOP.", "PROCESS AFTER INPUT.", `  ${loop}.`, "    MODULE keep.", "  ENDLOOP."];
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t", textpool: parseTextpool(xml("TEMPLATE", flow("LOOP AT gt INTO gs WITH CONTROL tc CURSOR tc-top_line"))) });
  assert.deepEqual(r.refusals.map((x) => x.message), []);
  const cls = r.files["zcl_t.clas.abap"];
  assert.match(cls, /LOOP AT gt INTO gs\.\n\s+tc-current_line = sy-tabix\.\n\s+tablecontrol_row\(/);
  assert.match(cls, /DO tablecontrol_count\( `TC` \) TIMES\.\n\s+tc-current_line = sy-index\.\n\s+READ TABLE gt INTO gs INDEX sy-index\.\n\s+gs-a = tablecontrol_cell\(/);
  const refused = (field, loop) => convert(src, { file: "zt.prog.abap", className: "zcl_t", textpool: parseTextpool(xml(field, flow(loop))) }).refusals.map((x) => x.message).join("\n");
  assert.match(refused("TEMPLATE", "LOOP AT gt WITH CONTROL tc"), /LOOP AT GT WITH CONTROL without INTO - a table with a header line/);
  assert.match(refused("CHECK", "LOOP WITH CONTROL tc"), /a field GS-A of type CHECK in the table control TC/);
  assert.match(refused("TEMPLATE", "LOOP WITH CONTROL tx"), /loops WITH CONTROL TX, which is no table control of it/);
});

test("a tabstrip on a dynpro: CONTROLS TYPE TABSTRIP, its tabs with function code and area, CALL SUBSCREEN in PBO and PAI, the subscreens of the report", () => {
  const cls = classOf("zr2c_51_tabstrip");
  const { result } = converted.get("zr2c_51_tabstrip");
  assert.equal(result.ok, true, result.refusals.map((x) => x.message).join("\n"));
  assert.match(cls, /DATA tabstr +TYPE z2ui5_cl_cgui_report=>ty_s_tabstrip\./);
  assert.match(cls, /\)->tabbed_block_begin\( `TABSTR`\n\s+\)->tab\( text  = `Airline`\n\s+fcode = `TAB1`\n\s+area  = `SUB`\n\s+\)->tab\( text  = `Seats`\n(.*\n){2}\s+\)->subscreen\( `SUB`\n\s+\)->tabbed_block_end\( \)\./);
  // the subscreens are screens of their own; the PBO calls the one of the variable, the PAI its PAI
  assert.match(cls, /WHEN `0110`\.\n\s+screen->parameter\( val  = gv_carrid/);
  assert.match(cls, /status_0100\( \)\.\n\s+call_subscreen\( area = `SUB` dynnr = gv_dynnr \)\./);
  assert.match(cls, /call_subscreen_pai\( area = `SUB` ucomm = ucomm \)\.(.*\n){4}\s+user_command_0100\( \)\./);
  assert.match(cls, /WHEN `0110`\.\n\s+check_0110\( \)\./);
});

test("a grid created inline, a VALUE field catalog, no selection screen: alv( ) in start_of_selection( ), the IF sy-subrc around CALL SCREEN gone", () => {
  const cls = classOf("zr2c_24_gridinline");
  const { result } = converted.get("zr2c_24_gridinline");
  assert.equal(result.ok, true, result.refusals.map((x) => x.message).join("\n"));
  // INITIALIZATION went straight on with START-OF-SELECTION - its statements are there
  assert.match(cls, /METHOD initialization\.\n\n\s+set_title\( `Connections in a grid` \)\.\n\n\s+ENDMETHOD\./);
  assert.match(cls, /METHOD start_of_selection\.\n\n\s+SELECT \* FROM spfli INTO TABLE @DATA\(connections\)/);
  assert.match(cls, /alv\( connections\n\s+\)->set_column_text\( name = `CARRID`\n\s+text = 'Airline'\n(.*\n){4}\s+\)->set_column_text\( name = `CITYTO`\n\s+text = 'To'\n\s+\)->set_column_hidden\( `MANDT` \)\./);
  assert.doesNotMatch(cls, /cl_gui_|DATA\(grid\)|DATA\(fcat\)|IF sy-subrc/i);
  assert.ok(result.mapped.some((m) => /no selection screen: INITIALIZATION went straight on/.test(m.target)));
});

test("a report with a selection screen keeps its INITIALIZATION; an IF of the source that is empty stays", () => {
  const src = "REPORT zt.\nPARAMETERS p TYPE i.\nINITIALIZATION.\n  p = 1.\nSTART-OF-SELECTION.\n  IF p = 2.\n  ENDIF.\n  WRITE p.\n";
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t", commandField: false });
  assert.match(r.files["zcl_t.clas.abap"], /METHOD initialization\.\n\n\s+" no command field[^\n]*\n\s+set_command_field\( abap_false \)\.\n\n\s+p = 1\./);
  // by default nothing is written: the command field is on in z2ui5_cl_cgui_classic
  const on = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.match(on.files["zcl_t.clas.abap"], /METHOD initialization\.\n\n\s+p = 1\./);
  assert.match(r.files["zcl_t.clas.abap"], /IF p = 2\.\n\s+ENDIF\./);
});

test("the grid of REUSE_ALV_GRID_DISPLAY_LVC: GET_GLOBALS_FROM_SLVC_FULLSCR, CHECK on the grid and check_changed_data( ) go", () => {
  const src = `REPORT zt.
DATA gt TYPE STANDARD TABLE OF scarr WITH DEFAULT KEY.
START-OF-SELECTION.
  SELECT * FROM scarr INTO TABLE gt.
  CALL FUNCTION 'REUSE_ALV_GRID_DISPLAY_LVC'
    EXPORTING
      i_structure_name = 'SCARR'
    TABLES
      t_outtab         = gt.
FORM flush_alv.
  DATA lo_grid TYPE REF TO cl_gui_alv_grid.
  CALL FUNCTION 'GET_GLOBALS_FROM_SLVC_FULLSCR'
    IMPORTING
      e_grid = lo_grid.
  CHECK: lo_grid IS NOT INITIAL.
  IF ( lo_grid IS INITIAL ).
    RETURN.
  ENDIF.
  lo_grid->check_changed_data( ).
ENDFORM.
`;
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals.map((x) => x.message), []);
  const cls = r.files["zcl_t.clas.abap"];
  assert.doesNotMatch(cls, /lo_grid|GET_GLOBALS_FROM_SLVC_FULLSCR|check_changed_data/i);
  assert.ok(r.mapped.some((m) => /GET_GLOBALS_FROM_SLVC_FULLSCR - the grid of the ALV display is alv\( \)/.test(m.target)));
  assert.ok(r.mapped.some((m) => /CHECK on the grid object/.test(m.target)));
});

test("cl_gui_frontend_services=>directory_list_files( files_only ) is z2ui5_cl_cgui_frontend's, with its EXCEPTIONS", () => {
  const src = "REPORT zt.\nDATA gt TYPE STANDARD TABLE OF file_info WITH DEFAULT KEY.\nDATA gv_n TYPE i.\nSTART-OF-SELECTION.\n  cl_gui_frontend_services=>directory_list_files( EXPORTING directory = 'C:\\' files_only = abap_true CHANGING file_table = gt count = gv_n EXCEPTIONS cntl_error = 1 OTHERS = 2 ).\n  WRITE gv_n.\n";
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals.map((x) => x.message), []);
  assert.match(r.files["zcl_t.clas.abap"], /z2ui5_cl_cgui_frontend=>directory_list_files\(/);
});

test("the table of the SAP GUI stand-ins in the converter is the classes - their constants, attributes, methods, parameters, exceptions", () => {
  for (const [cls, members] of Object.entries(GUI.members)) {
    const text = readFileSync(new URL(`../../../src/01/${cls}.clas.abap`, import.meta.url), "utf8");
    const def = text.slice(text.indexOf("PUBLIC SECTION"), text.indexOf("PROTECTED SECTION"));
    const methods = {};
    for (const m of def.matchAll(/^\s*(?:CLASS-)?METHODS\s+(\w+)([\s\S]*?)\.\s*$/gim)) {
      let section;
      const params = [];
      const exceptions = [];
      for (const line of m[2].split("\n").map((l) => l.trim()).filter(Boolean)) {
        if (/^(IMPORTING|EXPORTING|CHANGING|RETURNING|EXCEPTIONS)$/.test(line)) section = line;
        else if (/^PREFERRED/.test(line)) continue;
        else if (section === "EXCEPTIONS") exceptions.push(line.toLowerCase());
        else if (section && section !== "RETURNING") params.push(line.split(/\s+/)[0].toLowerCase());
      }
      methods[m[1].toLowerCase()] = { params, exceptions };
    }
    const parent = (/INHERITING FROM\s+(\w+)/i.exec(text) ?? [])[1]?.toLowerCase();
    const constants = [...def.matchAll(/^\s*CONSTANTS\s+(\w+)\s/gim)].map((m) => m[1].toLowerCase());
    const attributes = [...def.matchAll(/^\s*(?:CLASS-)?DATA\s+(\w+)\s/gim)].map((m) => m[1].toLowerCase());
    const events = [...def.matchAll(/^\s*EVENTS\s+(\w+)\s*(?:\.|\n\s*EXPORTING)/gm)].map((m) => m[1].toLowerCase());
    assert.deepEqual({ ...(parent ? { parent } : {}), constants, attributes, events, methods }, members, cls);
  }
  for (const standin of [...Object.values(GUI.classes), ...Object.values(SALV.classes)]) assert.ok(GUI.members[standin], standin);
});

test("SAP GUI controls: the containers, the text editor and the HTML viewer become their stand-ins, CREATE OBJECT is NEW", () => {
  const cls = classOf("zr2c_25_textedit");
  const { result } = converted.get("zr2c_25_textedit");
  assert.equal(result.ok, true, result.refusals.map((x) => x.message).join("\n"));
  assert.match(cls, /DATA go_notes\s+TYPE REF TO z2ui5_cl_cgui_container\./);
  assert.match(cls, /DATA go_editor\s+TYPE REF TO z2ui5_cl_cgui_textedit\./);
  assert.match(cls, /DATA go_html\s+TYPE REF TO z2ui5_cl_cgui_html_viewer\./);
  // the preferred parameter of the container without its name (omit_parameter_name)
  assert.match(cls, /go_notes = NEW #\( 'NOTES' \)\./);
  assert.match(cls, /go_html = NEW #\( go_preview \)\./);
  assert.match(cls, /go_editor = NEW #\( parent {21}= go_notes\n\s+wordwrap_mode {14}= z2ui5_cl_cgui_textedit=>wordwrap_at_fixed_position/);
  assert.match(cls, /go_editor->set_toolbar_mode\( z2ui5_cl_cgui_textedit=>false \)\./);
  assert.match(cls, /go_html->load_data\( IMPORTING assigned_url = lv_url\n\s+CHANGING {2}data_table {3}= lt_html \)\./);
  // the custom control areas of the screen, after the line of the buttons
  assert.match(cls, /\)->line_end\(\n\s+\)->custom_control\( `NOTES`\n\s+\)->custom_control\( `PREVIEW` \)\./);
  assert.doesNotMatch(cls, /cl_gui_/i);
});

test("SAP GUI controls: a member, a parameter or an event the stand-ins do not have is refused; other controls are", () => {
  const head = "REPORT zt.\nDATA go_c TYPE REF TO cl_gui_custom_container.\nDATA go_e TYPE REF TO cl_gui_textedit.\nSTART-OF-SELECTION.\n  CREATE OBJECT go_c EXPORTING container_name = 'CC'.\n";
  const refused = (body) => refusalOf(`${head}${body}`).map((x) => x.replace(/^\d+:\d+ /, ""));
  assert.deepEqual(refused("  CREATE OBJECT go_e EXPORTING parent = go_c.\n  go_e->set_textstream( 'x' ).\n"), []);
  // NEW #( ) of a control: the constructor of the class it is assigned to
  assert.deepEqual(refused("  go_e = NEW #( parent = go_c wordwrap_mode = cl_gui_textedit=>wordwrap_at_windowborder ).\n"), []);
  assert.deepEqual(refused("  go_e = NEW #( parent = go_c colour = 1 ).\n"), ["SAP GUI controls: colour is no parameter of the method called in the stand-in - port this statement by hand"]);
  assert.deepEqual(refused("  go_e->set_comments_string( ).\n"), ["SAP GUI controls: go_e->set_comments_string has no counterpart in z2ui5_cl_cgui_textedit - port this statement by hand"]);
  assert.deepEqual(refused("  go_e->set_textstream( text = 'x' colour = 1 ).\n"), ["SAP GUI controls: colour is no parameter of the method called in the stand-in - port this statement by hand"]);
  assert.deepEqual(refusalOf(`${head}DATA go_p TYPE REF TO cl_gui_calendar.\n`).map((x) => x.replace(/^\d+:\d+ /, "")), ["SAP GUI controls: cl_gui_calendar has no counterpart - the containers, cl_gui_textedit, cl_gui_html_viewer, cl_gui_toolbar, cl_gui_picture, cl_gui_simple_tree, cl_gui_column_tree, cl_gui_list_tree and cl_gui_alv_grid have (z2ui5_cl_cgui_gui*)"]);
});

test("SAP GUI controls: F1 of the text editor - the registered event, SET HANDLER and the cursor of get_selection_pos( )", () => {
  const src = `REPORT zt.
CLASS lcl DEFINITION.
  PUBLIC SECTION.
    DATA mo_e TYPE REF TO cl_gui_textedit.
    METHODS run.
    METHODS on_f1 FOR EVENT f1 OF cl_gui_textedit IMPORTING sender.
ENDCLASS.
CLASS lcl IMPLEMENTATION.
  METHOD run.
    DATA lt_event TYPE cntl_simple_events.
    DATA ls_event TYPE cntl_simple_event.
    CREATE OBJECT mo_e EXPORTING parent = cl_gui_container=>default_screen.
    ls_event-eventid = cl_gui_textedit=>event_f1.
    APPEND ls_event TO lt_event.
    mo_e->set_registered_events( events = lt_event ).
    SET HANDLER me->on_f1 FOR mo_e.
  ENDMETHOD.
  METHOD on_f1.
    DATA lv_line TYPE i.
    sender->get_selection_pos( IMPORTING from_line = lv_line ).
    MESSAGE |line { lv_line }| TYPE 'S'.
  ENDMETHOD.
ENDCLASS.
START-OF-SELECTION.
  NEW lcl( )->run( ).
`;
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals.map((x) => x.message), []);
  const text = Object.values(r.files).join("\n");
  assert.match(text, /FOR EVENT f1 OF z2ui5_cl_cgui_textedit/i);
  assert.match(text, /z2ui5_cl_cgui_textedit=>event_f1/i);
  assert.match(text, /event {3}= `F1` \)\./);
  assert.doesNotMatch(text, /cl_gui_textedit\b/);
});

test("SAP GUI controls: SET HANDLER of a local class's method is set_handler( ) of the stand-in; what it cannot call is refused", () => {
  const cls = (decl, body) => `REPORT zt.\nCLASS lcl DEFINITION.\n  PUBLIC SECTION.\n    DATA mo_t TYPE REF TO cl_gui_toolbar.\n    DATA mo_c TYPE REF TO cl_gui_custom_container.\n    METHODS run.\n${decl}ENDCLASS.\nCLASS lcl IMPLEMENTATION.\n  METHOD run.\n    CREATE OBJECT mo_c EXPORTING container_name = 'CC'.\n    CREATE OBJECT mo_t EXPORTING parent = mo_c.\n${body}  ENDMETHOD.\n  METHOD on_f.\n  ENDMETHOD.\nENDCLASS.\nSTART-OF-SELECTION.\n  NEW lcl( )->run( ).\n`;
  const handler = "    METHODS on_f FOR EVENT function_selected OF cl_gui_toolbar IMPORTING fcode.\n";
  const r = convert(cls(handler, "    SET HANDLER me->on_f FOR mo_t.\n    SET HANDLER on_f FOR mo_t ACTIVATION abap_false.\n"), { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals.map((x) => x.message), []);
  const text = Object.values(r.files).join("\n");
  assert.match(text, /mo_t->set_handler\( handler = me\n\s+method {2}= `ON_F`\n\s+event {3}= `FUNCTION_SELECTED` \)\./);
  assert.match(text, /activation = abap_false \)\./);
  // the handler object is in the session: serializable
  assert.match(text, /CLASS lcl DEFINITION[^.]*\.\n\s+PUBLIC SECTION\.\n\s+INTERFACES if_serializable_object\./);
  assert.match(text, /METHODS on_f FOR EVENT function_selected OF z2ui5_cl_cgui_toolbar/);

  const refused = (decl, body) => convert(cls(decl, body), { file: "zt.prog.abap", className: "zcl_t" }).refusals.map((x) => x.message.split(" - ")[0]);
  assert.deepEqual(refused(handler, "    SET HANDLER on_f FOR ALL INSTANCES.\n"), ["SAP GUI controls: SET HANDLER ... FOR ALL INSTANCES"]);
  // a static method: called through an object of its local class (RTTI
  // finds the class by the object), with a constructor that takes
  // parameters by the absolute name of the class
  const statics = (ctor) => convert(cls(`    CLASS-METHODS on_f FOR EVENT function_selected OF cl_gui_toolbar IMPORTING fcode.\n${ctor}`, "    SET HANDLER lcl=>on_f FOR mo_t.\n"), { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(statics("").refusals.map((x) => x.message), []);
  assert.match(Object.values(statics("").files).join("\n"), /mo_t->set_handler\( handler = NEW lcl\( \)\n\s+method {2}= `ON_F`/);
  assert.match(Object.values(statics("    METHODS constructor IMPORTING iv_x TYPE i.\n").draft).join("\n"), /mo_t->set_handler\( class {2}= `\\CLASS-POOL=ZCL_T\\CLASS=LCL`/);
  // an event the stand-in does not raise
  assert.deepEqual(refused("    METHODS on_f FOR EVENT dropdown_clicked OF cl_gui_toolbar IMPORTING fcode.\n", "    SET HANDLER on_f FOR mo_c.\n"), ["SAP GUI controls: SET HANDLER on_f"]);
});

test("TYPE (name) / FOR (name) of a fixed name - a literal or a DATA with a VALUE nothing else names - is typed statically; a name set at runtime is refused", () => {
  const src = "REPORT zt.\nTABLES vbak.\nDATA selectiontext TYPE string VALUE 'VBAK-VBELN'.\nSELECT-OPTIONS: so_vbeln FOR (selectiontext).\nSELECT-OPTIONS s_subj FOR ('STRING') NO INTERVALS.\nPARAMETERS p_mat TYPE ('MATNR').\nSTART-OF-SELECTION.\n  WRITE: / lines( so_vbeln ), lines( s_subj ), p_mat.\n";
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals.map((x) => x.message), []);
  const cls = r.files["zcl_t.clas.abap"];
  assert.match(cls, /DATA so_vbeln_type TYPE vbak-vbeln\./);
  assert.match(cls, /DATA s_subj_type\s+TYPE string\./);
  assert.match(cls, /DATA so_vbeln LIKE RANGE OF so_vbeln_type\./);
  assert.match(cls, /DATA p_mat\s+TYPE matnr\./);
  // the name is a parameter - its value is known at runtime only
  const dyn = "REPORT zt.\nPARAMETERS p_type TYPE c LENGTH 30 DEFAULT 'MATNR'.\nPARAMETERS p_data LIKE (p_type).\n";
  assert.match(convert(dyn, { file: "zt.prog.abap", className: "zcl_t" }).refusals[0].message, /^P_DATA is typed at runtime/);
  // a DATA with a VALUE that is changed is no fixed name
  const set = "REPORT zt.\nDATA gv_name TYPE string VALUE 'MATNR'.\nSELECT-OPTIONS s_x FOR (gv_name).\nINITIALIZATION.\n  gv_name = 'WERKS'.\n";
  assert.match(convert(set, { file: "zt.prog.abap", className: "zcl_t" }).refusals[0].message, /^S_X is typed at runtime/);
});

test("SAP GUI controls: a grid in a local class is the grid stand-in - VALUE #( ) of a generic parameter takes the classic type, refresh_table_display( ) is passed the table", () => {
  const src = (refresh) => `REPORT zt.\nCLASS lcl DEFINITION.\n  PUBLIC SECTION.\n    DATA mt TYPE STANDARD TABLE OF spfli WITH DEFAULT KEY.\n    DATA mo_grid TYPE REF TO cl_gui_alv_grid.\n    METHODS show.\n    METHODS on_cmd FOR EVENT user_command OF cl_gui_alv_grid IMPORTING e_ucomm sender.\nENDCLASS.\nCLASS lcl IMPLEMENTATION.\n  METHOD show.\n    mo_grid = NEW cl_gui_alv_grid( i_parent = NEW cl_gui_custom_container( container_name = 'CC' ) ).\n    SET HANDLER on_cmd FOR mo_grid.\n    mo_grid->set_table_for_first_display( EXPORTING is_layout = VALUE #( zebra = abap_true ) it_toolbar_excluding = VALUE #( ( cl_gui_alv_grid=>mc_fc_excl_all ) ) CHANGING it_outtab = mt ).\n  ENDMETHOD.\n  METHOD on_cmd.\n    ${refresh}\n  ENDMETHOD.\nENDCLASS.\nSTART-OF-SELECTION.\n  NEW lcl( )->show( ).\n`;
  const r = convert(src("sender->refresh_table_display( is_stable = VALUE #( row = abap_true ) )."), { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals.map((x) => x.message), []);
  const text = Object.values(r.files).join("\n");
  // the container first, in a variable: the 7.02 downport of NEW #( NEW #( ... ) ) without names loses the inner one
  assert.match(text, /DATA\(lo_parent\) = NEW z2ui5_cl_cgui_container\( 'CC' \)\.\n\s+mo_grid = NEW z2ui5_cl_cgui_alv_grid\( lo_parent \)\./);
  assert.match(text, /is_layout = VALUE lvc_s_layo\( zebra = abap_true \)/);
  assert.match(text, /it_toolbar_excluding = VALUE ui_functions\( \( z2ui5_cl_cgui_alv_grid=>mc_fc_excl_all \) \)/);
  assert.match(text, /sender->refresh_table_display\( EXPORTING is_stable = VALUE lvc_s_stbl\( row = abap_true \) CHANGING it_outtab = mt \)\./);
  assert.match(convert(src("mo_grid->refresh_table_display( )."), { file: "zt.prog.abap", className: "zcl_t" }).files["zcl_t.clas.locals_imp.abap"], /mo_grid->refresh_table_display\( CHANGING it_outtab = mt \)\./);
  // a grid of another object: its table is not in reach here
  const other = src("DATA(lo) = NEW lcl( ).\n    lo->mo_grid->refresh_table_display( ).");
  assert.match(convert(other, { file: "zt.prog.abap", className: "zcl_t" }).refusals[0]?.message ?? "", /refresh_table_display\( \) - the grid shows a copy of its table/);
});

test("what the syntax check of the web corpus found: MESSAGE of an exception of a multi-line CATCH or a local class, DATA( ) in a local class, the fields a SELECTION-SCREEN declares, a label set at runtime", () => {
  const src = [
    "REPORT zt.",
    "DATA lv_result TYPE i.",
    "SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE b1_title.",
    "SELECTION-SCREEN COMMENT 1(20) sc_t001.",
    "PARAMETERS p_x TYPE c.",
    "SELECTION-SCREEN END OF BLOCK b1.",
    "CLASS lcl DEFINITION.",
    "  PUBLIC SECTION.",
    "    DATA error TYPE REF TO cx_root.",
    "    METHODS run.",
    "ENDCLASS.",
    "CLASS lcl IMPLEMENTATION.",
    "  METHOD run.",
    "    DATA(lv_result) = 2.",
    "    b1_title = 'Title'.",
    "    %_p_x_%_app_%-text = 'Mark'.",
    "    TRY.",
    "      CATCH cx_sy_zerodivide INTO error.",
    "        MESSAGE error TYPE 'W'.",
    "    ENDTRY.",
    "  ENDMETHOD.",
    "ENDCLASS.",
    "INITIALIZATION.",
    "  NEW lcl( )->run( ).",
    "START-OF-SELECTION.",
    "  TRY.",
    "    CATCH cx_sy_zerodivide",
    "          cx_sy_arithmetic_overflow",
    "    INTO DATA(lx).",
    "      MESSAGE lx TYPE 'E'.",
    "  ENDTRY.",
    "",
  ].join("\n");
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals.map((x) => x.message), []);
  const cls = r.files["zcl_t.clas.abap"];
  const imp = r.files["zcl_t.clas.locals_imp.abap"];
  assert.match(cls, /message\( text = lx->get_text\( \)/);
  assert.match(imp, /lcl_r2c=>app->message\( text = error->get_text\( \)/);
  // the local variable of the method, not the report's global
  assert.match(imp, /DATA\(lv_result\) = 2\./);
  assert.match(imp, /lcl_r2c=>app->b1_title = 'Title'\./);
  // a comment field is c LENGTH 83, as in the classic
  assert.match(cls, /DATA sc_t001\s+TYPE c LENGTH 83\./);
  // the label set at runtime: a global, shown while set
  assert.match(cls, /DATA gv_label_p_x\s+TYPE string\./);
  assert.match(imp, /lcl_r2c=>app->gv_label_p_x = 'Mark'\./);
  assert.match(cls, /text\s*= gv_label_p_x/);
  // a comment in a chain of TYPES does not cut it in two
  const chain = convert("REPORT zt.\nTYPES: BEGIN OF ty_s,\n         a TYPE i, \"one\n         b TYPE string, \"two\n       END OF ty_s.\nDATA gs TYPE ty_s.\nSTART-OF-SELECTION.\n  WRITE gs-b.\n", { file: "zt.prog.abap", className: "zcl_t" });
  assert.match(chain.files["zcl_t.clas.abap"], /BEGIN OF ty_s,\n\s+a TYPE i,\n\s+b TYPE string,\n\s+END OF ty_s\./);
});

test("MESSAGE of an exception object is its text; MODULE x OUTPUT and MODULE x INPUT are two methods", () => {
  const r = convert("REPORT zt.\nSTART-OF-SELECTION.\n  TRY.\n      RAISE EXCEPTION TYPE cx_sy_zerodivide.\n    CATCH cx_root INTO DATA(lx).\n      MESSAGE lx TYPE 'I'.\n  ENDTRY.\n", { file: "zt.prog.abap", className: "zcl_t" });
  assert.match(r.files["zcl_t.clas.abap"], /message\( text = lx->get_text\( \)\n\s+type = `I` \)\./);
  const xml = `<abapGit><asx:abap><asx:values><DYNPROS><item><HEADER><PROGRAM>ZT</PROGRAM><SCREEN>0100</SCREEN><TYPE>N</TYPE></HEADER>
<CONTAINERS><RPY_DYCATT><TYPE>SCREEN</TYPE><NAME>SCREEN</NAME></RPY_DYCATT></CONTAINERS><FIELDS></FIELDS>
<FLOW_LOGIC><RPY_DYFLOW><LINE>PROCESS BEFORE OUTPUT.</LINE></RPY_DYFLOW><RPY_DYFLOW><LINE>MODULE init_0100.</LINE></RPY_DYFLOW><RPY_DYFLOW><LINE>PROCESS AFTER INPUT.</LINE></RPY_DYFLOW><RPY_DYFLOW><LINE>MODULE init_0100.</LINE></RPY_DYFLOW></FLOW_LOGIC></item></DYNPROS></asx:values></asx:abap></abapGit>`;
  const src = "REPORT zt.\nDATA gv TYPE i.\nSTART-OF-SELECTION.\n  CALL SCREEN 100.\nMODULE init_0100 OUTPUT.\n  gv = 1.\nENDMODULE.\nMODULE init_0100 INPUT.\n  LEAVE TO SCREEN 0.\nENDMODULE.\n";
  const d = convert(src, { file: "zt.prog.abap", className: "zcl_t", textpool: parseTextpool(xml) });
  assert.deepEqual(d.refusals.map((x) => x.message), []);
  const cls = d.files["zcl_t.clas.abap"];
  assert.match(cls, /METHOD dynpro_pbo\.\n\n\s+CASE dynnr\.\n\s+WHEN `0100`\.\n\s+init_0100\( \)\./);
  assert.match(cls, /METHOD dynpro_pai\.(.*\n)*?\s+init_0100_pai\( \)\./);
  assert.match(cls, /METHOD init_0100_pai\.\n\n\s+leave_to_screen\( `0000` \)\./);
});

test("SAP GUI controls: a control handed to a class of the report's own is refused - it takes a cl_gui_* object", () => {
  const src = "REPORT zt.\nDATA go_c TYPE REF TO cl_gui_custom_container.\nSTART-OF-SELECTION.\n  CREATE OBJECT go_c EXPORTING container_name = 'CC'.\n  zcl_my_button=>create( parent = go_c ).\n";
  assert.deepEqual(refusalOf(src).map((x) => x.replace(/^\d+:\d+ /, "")), ["SAP GUI controls: go_c, a SAP GUI control, is handed to a method that is no stand-in - it takes a cl_gui_* object - port this statement by hand"]);
});

test("a local class with a method named like one of the runtime's writes the list of the report", () => {
  const src = "REPORT zt.\nCLASS lcl_f DEFINITION.\n  PUBLIC SECTION.\n    CLASS-METHODS list.\nENDCLASS.\nCLASS lcl_f IMPLEMENTATION.\n  METHOD list.\n    WRITE / 'x'.\n  ENDMETHOD.\nENDCLASS.\nSTART-OF-SELECTION.\n  lcl_f=>list( ).\n";
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals, []);
  const imp = r.files["zcl_t.clas.locals_imp.abap"];
  assert.match(imp, /lcl_r2c=>app->new_line\(/);
});

test("a class of the repository a SAP GUI control is handed to is converted beside the report", () => {
  const src = "REPORT zt.\nDATA go_c TYPE REF TO cl_gui_docking_container.\nSTART-OF-SELECTION.\n  go_c = NEW #( ratio = 50 ).\n  zcl_my_view=>show( go_c ).\n";
  const view = [
    "CLASS zcl_my_view DEFINITION PUBLIC FINAL CREATE PUBLIC.",
    "  PUBLIC SECTION.",
    "    CLASS-METHODS show IMPORTING io_parent TYPE REF TO cl_gui_container.",
    "    CLASS-METHODS on_close FOR EVENT close OF cl_gui_dialogbox_container.",
    "  PRIVATE SECTION.",
    "    CLASS-DATA go_text TYPE REF TO cl_gui_textedit.",
    "ENDCLASS.",
    "CLASS zcl_my_view IMPLEMENTATION.",
    "  METHOD show.",
    "    CREATE OBJECT go_text EXPORTING parent = io_parent.",
    "    go_text->set_textstream( `hello` ).",
    "  ENDMETHOD.",
    "  METHOD on_close.",
    "  ENDMETHOD.",
    "ENDCLASS.",
  ].join("\n");
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t", deps: [{ name: "zcl_my_view.clas.abap", text: view }] });
  assert.deepEqual(r.refusals, []);
  const cls = r.files["zcl_my_view.clas.abap"];
  assert.ok(cls, Object.keys(r.files).join(", "));
  assert.ok(r.files["zcl_my_view.clas.xml"]);
  // its header as it was, its controls the stand-ins
  assert.match(cls, /^CLASS zcl_my_view DEFINITION PUBLIC FINAL CREATE PUBLIC\./m);
  assert.match(cls, /io_parent TYPE REF TO z2ui5_cl_cgui_container/);
  assert.match(cls, /go_text TYPE REF TO z2ui5_cl_cgui_textedit/);
  assert.doesNotMatch(cls, /cl_gui_|lcl_r2c|z2ui5_cl_cgui_r2c_gui_class/i);
  // the report calls it as it did
  assert.match(r.files["zcl_t.clas.abap"], /zcl_my_view=>show\( go_c \)/);

  // a class whose method writes the list needs the report - refused, at its file
  const writer = view.replace("go_text->set_textstream( `hello` ).", "WRITE / 'x'.");
  const w = convert(src, { file: "zt.prog.abap", className: "zcl_t", deps: [{ name: "zcl_my_view.clas.abap", text: writer }] });
  assert.match(w.refusals[0].message, /^zcl_my_view\.clas\.abap(:\d+)? - its methods use the report/);
});

test("the inline target of a SELECT read in another event block: the row of its table, the columns read, COUNT( * )", () => {
  const all = convert("REPORT zt.\nSTART-OF-SELECTION.\n  SELECT * FROM sflight INTO TABLE @DATA(flights).\nEND-OF-SELECTION.\n  WRITE lines( flights ).\n", { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(all.refusals, []);
  assert.match(all.files["zcl_t.clas.abap"], /DATA flights TYPE STANDARD TABLE OF sflight WITH EMPTY KEY\./);

  const cols = convert("REPORT zt.\nSTART-OF-SELECTION.\n  SELECT bname, gltgv AS valid_from FROM usr02 INTO TABLE @DATA(users).\nEND-OF-SELECTION.\n  WRITE lines( users ).\n", { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(cols.refusals, []);
  const cls = cols.files["zcl_t.clas.abap"];
  assert.match(cls, /TYPES: BEGIN OF ty_users,\n\s+bname\s+TYPE usr02-bname,\n\s+valid_from\s+TYPE usr02-gltgv,\n\s+END OF ty_users\./);
  assert.match(cls, /DATA users TYPE STANDARD TABLE OF ty_users WITH EMPTY KEY\./);

  const count = convert("REPORT zt.\nINITIALIZATION.\n  SELECT COUNT( * ) AS count FROM zlogs INTO @DATA(n).\nSTART-OF-SELECTION.\n  WRITE n.\n", { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(count.refusals, []);
  assert.match(count.files["zcl_t.clas.abap"], /DATA n TYPE i\./);

  // a join is not told - refused as before
  const join = convert("REPORT zt.\nSTART-OF-SELECTION.\n  SELECT a~carrid FROM sflight AS a INNER JOIN scarr AS b ON a~carrid = b~carrid INTO TABLE @DATA(j).\nEND-OF-SELECTION.\n  WRITE lines( j ).\n", { file: "zt.prog.abap", className: "zcl_t" });
  assert.match(join.refusals[0].message, /^j is declared inline in an event block/);
});

test("an inline declaration typed by a DDIC type the repository does not carry is declared with that type", () => {
  const src = "REPORT zt.\nINITIALIZATION.\n  DATA(h) = zcl_hash=>of( `x` ).\nSTART-OF-SELECTION.\n  WRITE h.\n";
  const hash = "CLASS zcl_hash DEFINITION PUBLIC CREATE PUBLIC.\n  PUBLIC SECTION.\n    CLASS-METHODS of IMPORTING v TYPE string RETURNING VALUE(r) TYPE hash160.\nENDCLASS.\nCLASS zcl_hash IMPLEMENTATION.\n  METHOD of.\n  ENDMETHOD.\nENDCLASS.\n";
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t", deps: [{ name: "zcl_hash.clas.abap", text: hash }] });
  assert.deepEqual(r.refusals, []);
  assert.match(r.files["zcl_t.clas.abap"], /DATA h TYPE hash160\./);
});

test("the dependencies of a report type what it reads of them - an inline declaration of an event block read in another one", () => {
  const src = "REPORT zt.\nINITIALIZATION.\n  DATA(lo_log) = zcl_app_factory=>create_logger( ).\nSTART-OF-SELECTION.\n  lo_log->add( `x` ).\n";
  const factory = "CLASS zcl_app_factory DEFINITION PUBLIC CREATE PUBLIC.\n  PUBLIC SECTION.\n    CLASS-METHODS create_logger RETURNING VALUE(result) TYPE REF TO zcl_app_log.\nENDCLASS.\nCLASS zcl_app_factory IMPLEMENTATION.\n  METHOD create_logger.\n  ENDMETHOD.\nENDCLASS.\n";
  const log = "CLASS zcl_app_log DEFINITION PUBLIC CREATE PUBLIC.\n  PUBLIC SECTION.\n    METHODS add IMPORTING t TYPE string.\nENDCLASS.\nCLASS zcl_app_log IMPLEMENTATION.\n  METHOD add.\n  ENDMETHOD.\nENDCLASS.\n";
  assert.match(convert(src, { file: "zt.prog.abap", className: "zcl_t" }).refusals[0].message, /^lo_log is declared inline in an event block/);

  const dir = join(tmpdir(), `r2c-deps-${process.pid}`);
  mkdirSync(join(dir, "src", "sub"), { recursive: true });
  try {
    writeFileSync(join(dir, "src", "zcl_app_factory.clas.abap"), factory);
    writeFileSync(join(dir, "src", "sub", "zcl_app_log.clas.abap"), log);
    writeFileSync(join(dir, "src", "zcl_app_factory.clas.testclasses.abap"), "CLASS ltcl DEFINITION FOR TESTING. ENDCLASS.\n");
    writeFileSync(join(dir, "src", "zcl_unused.clas.abap"), "CLASS zcl_unused DEFINITION PUBLIC. ENDCLASS.\n");
    const index = dependencyIndex([dir]);
    // what the report names, and what that names in turn - no test class, nothing unnamed
    const deps = dependenciesOf(src, index);
    assert.deepEqual(deps.map((d) => d.name).sort(), ["zcl_app_factory.clas.abap", "zcl_app_log.clas.abap"]);
    assert.deepEqual(dependenciesOf(src, index, 1).map((d) => d.name), ["zcl_app_factory.clas.abap"]);
    const r = convert(src, { file: "zt.prog.abap", className: "zcl_t", deps });
    assert.deepEqual(r.refusals, []);
    assert.match(r.files["zcl_t.clas.abap"], /DATA lo_log TYPE REF TO zcl_app_log\./);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test("a library installed beside the report's repository types what the report reads of it; the report's own objects come first", () => {
  const src = "REPORT zt.\nINITIALIZATION.\n  DATA(lo_log) = zcl_lib_factory=>logger( ).\nSTART-OF-SELECTION.\n  lo_log->add( `x` ).\n";
  const factory = (ret) => `CLASS zcl_lib_factory DEFINITION PUBLIC CREATE PUBLIC.\n  PUBLIC SECTION.\n    CLASS-METHODS logger RETURNING VALUE(result) TYPE REF TO ${ret}.\nENDCLASS.\nCLASS zcl_lib_factory IMPLEMENTATION.\n  METHOD logger.\n  ENDMETHOD.\nENDCLASS.\n`;
  const intf = (name) => `INTERFACE ${name} PUBLIC.\n  METHODS add IMPORTING t TYPE string.\nENDINTERFACE.\n`;
  const dir = join(tmpdir(), `r2c-libs-${process.pid}`);
  mkdirSync(join(dir, "app", "src"), { recursive: true });
  mkdirSync(join(dir, "lib", "src"), { recursive: true });
  try {
    writeFileSync(join(dir, "lib", "src", "zcl_lib_factory.clas.abap"), factory("ZIF_LIB_LOG"));
    writeFileSync(join(dir, "lib", "src", "zif_lib_log.intf.abap"), intf("zif_lib_log"));
    const r = convert(src, { file: "zt.prog.abap", className: "zcl_t", deps: dependenciesOf(src, dependencyIndex([join(dir, "app"), join(dir, "lib")])) });
    assert.deepEqual(r.refusals, []);
    // the name as the report writes names
    assert.match(r.files["zcl_t.clas.abap"], /DATA lo_log TYPE REF TO zif_lib_log\./);

    // the report's repository has a class of the same name: that one, not the library's
    writeFileSync(join(dir, "app", "src", "zcl_lib_factory.clas.abap"), factory("zif_app_log"));
    writeFileSync(join(dir, "app", "src", "zif_app_log.intf.abap"), intf("zif_app_log"));
    const deps = dependenciesOf(src, dependencyIndex([join(dir, "app"), join(dir, "lib")]));
    assert.equal(deps.filter((d) => d.name === "zcl_lib_factory.clas.abap").length, 1);
    assert.match(convert(src, { file: "zt.prog.abap", className: "zcl_t", deps }).files["zcl_t.clas.abap"], /DATA lo_log TYPE REF TO zif_app_log\./);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test("an inline declaration of an event block: an attribute or a parameter of a local class of that name is no read of it", () => {
  // the definition declares params and side, the implementation reads them -
  // the inline declarations stay where they are
  const src = "REPORT zt.\nCLASS lcl DEFINITION.\n  PUBLIC SECTION.\n    METHODS run IMPORTING side TYPE i.\n    METHODS get RETURNING VALUE(r) TYPE i.\n    DATA params TYPE i.\nENDCLASS.\nCLASS lcl IMPLEMENTATION.\n  METHOD run.\n    params = side.\n  ENDMETHOD.\n  METHOD get.\n    r = params.\n  ENDMETHOD.\nENDCLASS.\nINITIALIZATION.\n  DATA(params) = zcl_unknown=>get( ).\n  DATA(side) = zcl_unknown=>side( ).\n  WRITE: params, side.\n";
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals.map((x) => x.message), []);
  assert.match(r.files["zcl_t.clas.abap"], /DATA\(params\) = zcl_unknown=>get\( \)\./);
});

test("an inline declaration of an event block that takes a constant of a class: LIKE the constant - the stand-in's for a SAP GUI class", () => {
  const src = "REPORT zt.\nPARAMETERS p_left AS CHECKBOX.\nAT SELECTION-SCREEN.\n  IF p_left = abap_true.\n    DATA(side) = cl_gui_docking_container=>dock_at_left.\n  ENDIF.\nSTART-OF-SELECTION.\n  DATA go_dock TYPE REF TO cl_gui_docking_container.\n  CREATE OBJECT go_dock EXPORTING side = side.\n";
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals.map((x) => x.message), []);
  assert.match(r.files["zcl_t.clas.abap"], /DATA side +LIKE z2ui5_cl_cgui_container=>dock_at_left\./);
  const own = convert(src.replace("cl_gui_docking_container=>dock_at_left", "zcl_sides=>left").replace(/  DATA go_dock[^]*$/, "  WRITE side.\n"), { file: "zt.prog.abap", className: "zcl_t" });
  assert.match(own.files["zcl_t.clas.abap"], /DATA side LIKE zcl_sides=>left\./);
});

test("a name every JavaScript object has - constructor, toString - is no SAP GUI class, icon or ALV type", () => {
  const src = "REPORT zt.\nDATA go_c TYPE REF TO cl_gui_custom_container.\nCLASS lcl DEFINITION.\n  PUBLIC SECTION.\n    METHODS constructor.\n    METHODS tostring RETURNING VALUE(r) TYPE string.\nENDCLASS.\nCLASS lcl IMPLEMENTATION.\n  METHOD constructor.\n  ENDMETHOD.\n  METHOD tostring.\n    r = `x`.\n  ENDMETHOD.\nENDCLASS.\nSTART-OF-SELECTION.\n  go_c = NEW #( container_name = 'CC' ).\n  WRITE NEW lcl( )->tostring( ).\n";
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals.map((x) => x.message), []);
  const text = Object.values(r.files).join("\n");
  assert.doesNotMatch(text, /native code|function Object/);
  assert.match(text, /METHODS constructor\./);
});

test("cl_demo_output and if_demo_output are the stand-in that writes into the list - a method it does not have stays", () => {
  const r = convert(`REPORT zdemo.
DATA itab TYPE STANDARD TABLE OF i WITH DEFAULT KEY.
DATA out TYPE REF TO if_demo_output.
START-OF-SELECTION.
  APPEND 1 TO itab.
  cl_demo_output=>begin_section( 'Numbers' ).
  cl_demo_output=>write( itab ).
  out = cl_demo_output=>new( ).
  out->write_text( 'x' )->line( )->display( ).
  cl_demo_output=>display( itab ).
  cl_demo_output=>write_xml( '<a/>' ).`, { file: "zdemo.prog.abap" });
  assert.equal(r.ok, true);
  const cls = r.files["zcl_demo.clas.abap"];
  assert.match(cls, /DATA out\s+TYPE REF TO z2ui5_if_cgui_demo_output\./);
  assert.match(cls, /z2ui5_cl_cgui_demo_output=>begin_section\( 'Numbers' \)\./);
  assert.match(cls, /out = z2ui5_cl_cgui_demo_output=>new\( \)\./);
  assert.match(cls, /z2ui5_cl_cgui_demo_output=>display\( itab \)\./);
  assert.match(cls, /cl_demo_output=>write_xml/);
});

test("the converter runs in the browser too - no node: import in convert.mjs and what it imports (the playground of the site)", () => {
  const lib = new URL("../lib/", import.meta.url);
  const seen = new Set();
  const walk = (file) => {
    if (seen.has(file)) return;
    seen.add(file);
    const text = readFileSync(new URL(file, lib), "utf8");
    for (const m of text.matchAll(/^import\s[^;]*?from\s+"([^"]+)"/gms)) {
      assert.ok(!m[1].startsWith("node:"), `${file} imports ${m[1]}`);
      if (m[1].startsWith("./")) walk(m[1].slice(2));
    }
  };
  walk("convert.mjs");
  walk("report.mjs");
  assert.ok(seen.has("abap.mjs") && seen.has("refusals.mjs"));
});

test("a function module the converter has no counterpart for is copied as it is - the EXCEPTIONS and sy-subrc kept", () => {
  const src = "REPORT zt.\nDATA lv TYPE string.\nDATA lt TYPE STANDARD TABLE OF string.\nSTART-OF-SELECTION.\n" +
    "  CALL FUNCTION 'Z_LEGACY_READ'\n    EXPORTING\n      iv_key = 'A'\n    IMPORTING\n      ev_text = lv\n    TABLES\n      et_lines = lt\n    EXCEPTIONS\n      not_found = 1\n      OTHERS = 2.\n" +
    "  WRITE lv.\n";
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.equal(r.ok, true, r.refusals.map((x) => x.message).join("\n"));
  assert.match(r.files["zcl_t.clas.abap"], /CALL FUNCTION 'Z_LEGACY_READ'[\s\S]*not_found = 1/);
  assert.deepEqual(Object.keys(r.files).sort(), ["zcl_t.clas.abap", "zcl_t.clas.xml"]);
});

test("the path before the rename - tools/report2cloud/lib - still answers, with an empty release list (abap2UI5/mcp-server imports it)", async () => {
  const old = await import("../../report2cloud/lib/convert.mjs");
  const { parseTextpool } = await import("../../report2cloud/lib/textpool.mjs");
  const { migrationReport } = await import("../../report2cloud/lib/report.mjs");
  const r = old.convert("REPORT zt.\nPARAMETERS p TYPE i.\nSTART-OF-SELECTION.\n  WRITE p.", { file: "zt.prog.abap" });
  assert.equal(r.ok, true);
  assert.deepEqual(r.release, []);
  assert.equal(typeof parseTextpool, "function");
  assert.match(migrationReport(r, { source: "zt.prog.abap" }), /^# report2UI5: ZT/);
});

test("SALV stand-in: set_screen_status( ) adds the report's functions of its GUI status, added_function OF cl_salv_events, c_functions_all", () => {
  const abap = classOf("zr2c_53_salvstatus");
  const locals = converted.get("zr2c_53_salvstatus").result.draft["z2ui5_cl_cgui_r2c_53.clas.locals_def.abap"];
  assert.match(abap, /set_functions = gr_alv->c_functions_all/);
  assert.match(abap, /gr_alv->get_functions\( \)->add_function\( name = `PROCESS` text = `Process` tooltip = `Process selected calls \(Shift\+F1\)` \)\./);
  assert.match(abap, /gr_alv->get_functions\( \)->add_function\( name = `REFRESH` icon = `sap-icon:\/\/refresh` tooltip = `Refresh \(F5\)` \)\./);
  // the SALV functions of the status are the grid's own
  assert.ok(!/name = `&/.test(abap), "no &-function as a button");
  assert.match(locals, /on_user_command FOR EVENT added_function OF z2ui5_cl_cgui_salv_table/);
  assert.equal(converted.get("zr2c_53_salvstatus").result.ok, true);
});

test("SALV stand-in: a tree's handler of added_function OF cl_salv_events is refused - the stand-in of the table declares it", () => {
  const src = readFileSync(join(import.meta.dirname, "corpus", "zr2c_47_salvtree.prog.abap"), "utf8")
    .replace("    CLASS-METHODS on_double_click FOR EVENT", "    CLASS-METHODS on_function FOR EVENT added_function OF cl_salv_events\n      IMPORTING e_salv_function.\n    CLASS-METHODS on_double_click FOR EVENT")
    .replace("  METHOD on_double_click.", "  METHOD on_function.\n  ENDMETHOD.\n\n  METHOD on_double_click.")
    .replace("  SET HANDLER lcl_handler=>on_double_click FOR lo_events.", "  SET HANDLER lcl_handler=>on_double_click FOR lo_events.\n  SET HANDLER lcl_handler=>on_function FOR lo_events.");
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.equal(r.ok, false);
  assert.ok(r.refusals.some((x) => /SET HANDLER on_function/.test(x.message)), r.refusals.map((x) => x.message).join("\n"));
});

// ------------------------------------------------ findings of a review

test("a global field symbol one block assigns and another reads is refused - one every user assigns itself is declared in each", () => {
  const shared = "REPORT zt.\nDATA gt TYPE STANDARD TABLE OF i WITH DEFAULT KEY.\nFIELD-SYMBOLS <line> TYPE i.\nSTART-OF-SELECTION.\n  APPEND 1 TO gt.\n  READ TABLE gt ASSIGNING <line> INDEX 1.\n  PERFORM bump.\n  WRITE / <line>.\nFORM bump.\n  <line> = <line> + 1.\nENDFORM.\n";
  const r = convert(shared, { file: "zt.prog.abap", className: "zcl_t" });
  assert.equal(r.ok, false);
  assert.deepEqual(r.refusals.map((x) => [x.row, x.code]), [[3, "global-field-symbol"]]);
  assert.match(r.refusals[0].message, /^FIELD-SYMBOLS <LINE> is global and used in start_of_selection\( \), bump\( \) - bump\( \) uses it without assigning it/);
  assert.deepEqual(r.files, {});

  // every block assigns it before it uses it - a field symbol of its own each
  const own = shared.replace("\nFORM bump.\n", "\nFORM bump.\n  LOOP AT gt ASSIGNING <line>.\n  ENDLOOP.\n");
  const ok = convert(own, { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(ok.refusals, []);
  assert.equal(ok.files["zcl_t.clas.abap"].match(/FIELD-SYMBOLS <line> TYPE i\./g).length, 2);
});

test("a global field symbol is assigned by what the statements say - a '.' inside an ASSIGN ends no statement", () => {
  const conv = (src) => convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  // a decimal key in a table expression: converted as at 1d77ea9, a field symbol of its own in each method
  const key = conv("REPORT zt.\nTYPES: BEGIN OF ty, k TYPE p DECIMALS 1, v TYPE i, END OF ty.\nDATA gt TYPE STANDARD TABLE OF ty WITH DEFAULT KEY.\nFIELD-SYMBOLS <fs> TYPE ty.\nSTART-OF-SELECTION.\n  LOOP AT gt ASSIGNING <fs>. WRITE / <fs>-v. ENDLOOP.\n  PERFORM f.\nFORM f.\n  ASSIGN gt[ k = '1.5' ] TO <fs>.\n  IF sy-subrc = 0. WRITE / <fs>-v. ENDIF.\nENDFORM.\n");
  assert.deepEqual(key.refusals, []);
  assert.match(key.files["zcl_t.clas.abap"], /METHOD f\.\n\n {4}FIELD-SYMBOLS <fs> TYPE ty\.\n\n {4}ASSIGN gt\[ k = '1\.5' \] TO <fs>\.\n/);
  assert.equal(key.files["zcl_t.clas.abap"].match(/FIELD-SYMBOLS <fs> TYPE ty\./g).length, 2);
  // READ TABLE ... ASSIGNING; a dynamic component ->('A.B'); CASTING after a "." in a comment
  for (const assign of ["READ TABLE gt INDEX 1 ASSIGNING <fs>.", "ASSIGN go->('A.B') TO <fs>.", "ASSIGN ('GV') TO <fs> CASTING TYPE i. \" note. more"]) {
    const r = conv(`REPORT zt.\nDATA gt TYPE STANDARD TABLE OF i WITH DEFAULT KEY.\nDATA gv TYPE i.\nDATA go TYPE REF TO object.\nFIELD-SYMBOLS <fs> TYPE any.\nSTART-OF-SELECTION.\n  LOOP AT gt ASSIGNING <fs>. WRITE / <fs>. ENDLOOP.\n  PERFORM f.\nFORM f.\n  ${assign}\n  IF sy-subrc = 0. WRITE / <fs>. ENDIF.\nENDFORM.\n`);
    assert.deepEqual(r.refusals, [], assign);
  }
  // an ASSIGN in a comment assigns nothing
  const commented = conv("REPORT zt.\nDATA gv TYPE i.\nFIELD-SYMBOLS <fs> TYPE any.\nSTART-OF-SELECTION.\n  ASSIGN gv TO <fs>.\n  PERFORM f.\nFORM f.\n  \" ASSIGN gv TO <fs>.\n  WRITE / <fs>.\nENDFORM.\n");
  assert.deepEqual(commented.refusals.map((x) => x.code), ["global-field-symbol"]);
});

test("an inline FIELD-SYMBOL(<fs>) is a local of the method - it shadows the global, which is not declared there", () => {
  const r = convert("REPORT zt.\nDATA gt TYPE STANDARD TABLE OF i WITH DEFAULT KEY.\nFIELD-SYMBOLS <fs> TYPE i.\nSTART-OF-SELECTION.\n  LOOP AT gt ASSIGNING <fs>. WRITE / <fs>. ENDLOOP.\n  PERFORM f.\nFORM f.\n  LOOP AT gt ASSIGNING FIELD-SYMBOL(<fs>).\n    WRITE / <fs>.\n  ENDLOOP.\n  READ TABLE gt INDEX 1 ASSIGNING FIELD-SYMBOL(<fs2>).\nENDFORM.\n", { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals, []);
  const cls = r.files["zcl_t.clas.abap"];
  assert.equal(cls.match(/FIELD-SYMBOLS <fs> TYPE i\./g).length, 1, "start_of_selection( ) only");
  assert.match(cls, /METHOD f\.\n\n {4}LOOP AT gt ASSIGNING FIELD-SYMBOL\(<fs>\)\./);
});

test("a global renamed for a component of the runtime is renamed where a macro call passes it - or the call is refused", () => {
  const conv = (src) => convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  const r = conv("REPORT zt.\nTYPES: BEGIN OF ty, message TYPE i, END OF ty.\nDATA message TYPE i.\nDATA total TYPE i.\nDATA ls TYPE ty.\nDEFINE add.\n  &1 = &1 + &2.\nEND-OF-DEFINITION.\nDEFINE comp.\n  ls-&1 = &2.\nEND-OF-DEFINITION.\nSTART-OF-SELECTION.\n  add message 1.\n  add total message.\n  add: message 2, ls-message message.\n  comp message 3.\n  WRITE / message.\n  WRITE / 'message'.\n");
  assert.deepEqual(r.refusals, []);
  const cls = r.files["zcl_t.clas.abap"];
  assert.match(cls, /gv_message = gv_message \+ 1\.\n\s+total = total \+ gv_message\.\n\s+gv_message = gv_message \+ 2\.\n\s+ls-message = ls-message \+ gv_message\.\n\s+ls-message = 3\./);
  assert.match(cls, /->write\( 'message' \)/);
  assert.doesNotMatch(cls, /(^|[^-_\w'])message\b(?! TYPE i,)/m, "no field MESSAGE is left");

  // the body uses &1 both as a component and as a field: refused, not half renamed
  const both = conv("REPORT zt.\nTYPES: BEGIN OF ty, message TYPE i, END OF ty.\nDATA message TYPE i.\nDATA ls TYPE ty.\nDEFINE both.\n  ls-&1 = &1.\nEND-OF-DEFINITION.\nSTART-OF-SELECTION.\n  both message.\n");
  assert.deepEqual(both.refusals.map((x) => [x.row, x.code]), [[9, "reserved-name"]]);
  assert.match(both.refusals[0].message, /passed to the macro BOTH, whose &1/);
});

test("a namespaced report: the files are named as abapGit names them - #abc#, no folder", () => {
  const r = convert("REPORT /abc/zrep.\nSTART-OF-SELECTION.\n  WRITE / 'x'.\n", { file: "#abc#zrep.prog.abap", programName: "/abc/zrep" });
  assert.equal(r.className, "/abc/cl_zrep");
  assert.deepEqual(Object.keys(r.files).sort(), ["#abc#cl_zrep.clas.abap", "#abc#cl_zrep.clas.xml"]);
  assert.match(r.files["#abc#cl_zrep.clas.abap"], /^CLASS \/abc\/cl_zrep DEFINITION PUBLIC/);
  assert.match(r.files["#abc#cl_zrep.clas.xml"], /<CLSNAME>\/ABC\/CL_ZREP<\/CLSNAME>/);
});

test("a global renamed for a component of the runtime is renamed in the bodies of the macros too - not the keyword, not a component", () => {
  const src = "REPORT zt.\nTYPES: BEGIN OF ty_s,\n         message TYPE i,\n       END OF ty_s.\nDATA message TYPE i.\nDATA ls TYPE ty_s.\n\nDEFINE bump.\n  message = message + &1.\n  ls-message = &1.\n  IF message > 100.\n    MESSAGE 'big' TYPE 'I'.\n  ENDIF.\nEND-OF-DEFINITION.\n\nSTART-OF-SELECTION.\n  bump 1.\n  bump 22.\n  WRITE / message.\n";
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals, []);
  const cls = r.files["zcl_t.clas.abap"];
  assert.match(cls, /gv_message = gv_message \+ 1\.\n\s+ls-message = 1\.\n\s+IF gv_message > 100\./);
  assert.match(cls, /gv_message = gv_message \+ 22\./);
  assert.doesNotMatch(cls, /\bmessage = message\b|ls-gv_message/);
  // the keyword stays a MESSAGE, converted as one
  assert.match(cls, /message\( text = 'big'/);
});

test("a long report converts in linear time - the declarations deduplicated through a Set, BEGIN OF depths in one pass", () => {
  const n = 4000;
  const src = ["REPORT zbig.", ...Array.from({ length: n }, (_, i) => `DATA gv_${i} TYPE i.`), "PARAMETERS p_a TYPE i.", "START-OF-SELECTION.",
    ...Array.from({ length: n }, (_, i) => `  gv_${i} = p_a + ${i}.\n  IF gv_${i} > 3. WRITE: / gv_${i}. ENDIF.`), ""].join("\n");
  const started = Date.now();
  const r = convert(src, { file: "zbig.prog.abap", className: "zcl_big" });
  const ms = Date.now() - started;
  assert.equal(r.ok, true);
  // 14 000 lines: about a second - quadratic, it took twenty
  assert.ok(ms < 8000, `${ms} ms for ${src.split("\n").length} lines`);
});

test("a line over 255 characters is broken at a token boundary, a literal in two joined with & - a template that cannot be broken is refused", () => {
  const x = "x".repeat(240);
  const src = `REPORT zt.\nDATA gv_s TYPE string.\nDATA gt TYPE STANDARD TABLE OF i WITH DEFAULT KEY.\nSTART-OF-SELECTION.\n  PERFORM f.\nFORM f.\n  LOOP AT gt INTO DATA(lv).\n    IF lv > 0.\n      DO 2 TIMES.\n        gv_s = 'it''s ${x}'. " a comment\n      ENDDO.\n    ENDIF.\n  ENDLOOP.\nENDFORM.\n`;
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals, []);
  const cls = r.files["zcl_t.clas.abap"];
  for (const l of cls.split("\n")) assert.ok(l.length <= 255, `${l.length}: ${l.slice(0, 60)}`);
  // the same literal: the two parts joined again
  const m = /gv_s =\n\s+('[^\n]*') &\n\s+('[^\n]*')\. +" a comment/.exec(cls);
  assert.ok(m, cls);
  assert.equal(m[1].slice(0, -1) + m[2].slice(1), `'it''s ${x}'`);

  const template = convert(src.replace(`'it''s ${x}'`, `|${"y".repeat(300)}|`), { file: "zt.prog.abap", className: "zcl_t" });
  assert.equal(template.ok, false);
  assert.deepEqual(template.refusals.map((x) => [x.code, x.file]), [["long-line", "zcl_t.clas.abap"]]);
  assert.match(template.refusals[0].message, /^a line over 255 characters: zcl_t\.clas\.abap:\d+ is \d+ characters long/);
  assert.deepEqual(template.files, {});
});

test("wrapLongLines: never between the quotes of an escaped quote, comments go on in comment lines", async () => {
  const { wrapLongLines } = await import("../lib/abapgit.mjs");
  // the cut would fall between the two quotes of ''
  const lit = `'${"a".repeat(248)}''${"b".repeat(20)}'`;
  const { text, failed } = wrapLongLines(`    lv = ${lit}.`);
  assert.deepEqual(failed, []);
  const [, ...rest] = text.split("\n");
  const parts = rest.map((l) => l.trim().replace(/ &$/, "").replace(/\.$/, ""));
  assert.equal(parts.map((p) => p.slice(1, -1)).join(""), lit.slice(1, -1));
  for (const l of text.split("\n")) assert.ok(l.length <= 255);
  const comment = wrapLongLines(`    " ${"word ".repeat(80)}`);
  assert.deepEqual(comment.failed, []);
  assert.ok(comment.text.split("\n").every((l) => l.length <= 255 && /^ {4}" /.test(l)), comment.text);
});

test("a USING parameter a field symbol or a reference is set to - ASSIGN, GET REFERENCE OF, REF #( ) - is CHANGING, as one written to", () => {
  const src = "REPORT zt.\nDATA gv TYPE i.\nSTART-OF-SELECTION.\n  PERFORM viafs USING gv.\n  PERFORM viaref USING gv.\n  PERFORM vianew USING gv.\n  PERFORM read USING gv.\nFORM viafs USING iv TYPE i.\n  FIELD-SYMBOLS <fs> TYPE i.\n  ASSIGN iv TO <fs>.\n  <fs> = 5.\nENDFORM.\nFORM viaref USING iv TYPE i.\n  DATA lr TYPE REF TO i.\n  GET REFERENCE OF iv INTO lr.\n  lr->* = 6.\nENDFORM.\nFORM vianew USING iv TYPE i.\n  DATA(lr) = REF #( iv ).\n  lr->* = 7.\nENDFORM.\nFORM read USING iv TYPE i.\n  WRITE / iv.\nENDFORM.\n";
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.deepEqual(r.refusals, []);
  const cls = r.files["zcl_t.clas.abap"];
  for (const m of ["viafs", "viaref", "vianew"]) assert.match(cls, new RegExp(`METHODS ${m}\\n\\s+CHANGING\\n\\s+iv TYPE i\\.`), m);
  assert.match(cls, /METHODS read\n\s+IMPORTING\n\s+iv TYPE i\./);
});

test("EXIT outside of a loop in an event block is kept, with a TODO to check what runs after it - not in a loop, not in a FORM", () => {
  const src = "REPORT zt.\nPARAMETERS p_x TYPE i.\nSTART-OF-SELECTION.\n  DO 3 TIMES.\n    EXIT.\n  ENDDO.\n  IF p_x = 0.\n    EXIT.\n  ENDIF.\n  PERFORM f.\nEND-OF-SELECTION.\n  WRITE / 'end'.\nFORM f.\n  EXIT.\nENDFORM.\n";
  const r = convert(src, { file: "zt.prog.abap", className: "zcl_t" });
  assert.equal(r.ok, true);
  const cls = r.files["zcl_t.clas.abap"];
  assert.equal(cls.match(/\bEXIT\./g).length, 3, "the behaviour is kept");
  assert.match(cls, /IF p_x = 0\.\n\s+" TODO report2UI5: EXIT outside of a loop leaves start_of_selection\( \) - [^\n]*end_of_selection\( \)[^\n]*\n\s+EXIT\./);
  assert.equal(cls.match(/TODO report2UI5: EXIT/g).length, 1);
  assert.deepEqual(r.todos.filter((t) => /^EXIT/.test(t.message)).map((t) => t.row), [8]);
});

test("BASE_METHODS names every PUBLIC and PROTECTED method of z2ui5_cl_cgui_report and z2ui5_cl_cgui_classic", () => {
  const missing = [];
  for (const cls of ["z2ui5_cl_cgui_report", "z2ui5_cl_cgui_classic"]) {
    const src = readFileSync(new URL(`../../../src/01/${cls}.clas.abap`, import.meta.url), "utf8");
    const open = src.slice(0, src.indexOf("  PRIVATE SECTION."));
    for (const m of open.matchAll(/^ {4}(?:CLASS-)?METHODS ([a-z_0-9]+)/gm)) {
      if (!RESERVED_METHODS.has(m[1])) missing.push(`${cls}->${m[1]}`);
    }
  }
  assert.deepEqual(missing, [], "a FORM or a global of a report could take these names - add them to BASE_METHODS of lib/convert-shared.mjs");
});
