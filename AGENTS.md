# AGENTS.md — abap-cloud-gui

Single source of truth for agents working on this repository.

## What it is

An addon for [abap2UI5](https://github.com/abap2UI5/abap2UI5) that lets an app
be written like a classic ABAP report: selection screen, event blocks, `WRITE`
list, ALV grid, messages. Language of code, comments, commits and docs:
**English**.

## Layout

| Path | Content |
|---|---|
| `src/01` | the framework: `z2ui5_cl_cgui_report` (report runtime - what a report written by hand inherits), `z2ui5_cl_cgui_classic` (its classic layer - what a converted report inherits, see "Two layers" below), `_selscreen`, `_list`, `_alv`, `_tree`, `_layout` (the layout dialog of the ALV), `_popup` (the types of the popups and the factory of ui-kit's popups with this addon's texts), `_variant` (selection variants on the selection screen; their store is ui-kit's). No table and no data element: the stores are ui-kit's |
| `src/99` | samples `z2ui5_cl_cgui_app_smp_01` … `_11` |
| `src/03` | the test set: the corpus reports of report2UI5 as converted (`z2ui5_cl_cgui_r2c_NN`), generated - never edit by hand, `UPDATE_SNAPSHOTS=1 npm run test:report2ui5` writes it. Only the reports of `CLOUD_READY` in `tools/report2ui5/test/corpus.mjs` - those that read no table and call no API ABAP Cloud lacks, so the package activates there too; the gate test's scratch copy leaves it out and lints the conversion of now under `src/r2c` |
| `tools/report2ui5` | `report2UI5`, a Node CLI (no ABAP object) that converts a classic report into a report class of this addon - THE generator of this repository, see below |
| `tools/report2cloud/lib` | the path of the converter before its rename - three re-exports of `tools/report2ui5/lib/{convert,textpool,report}.mjs` for abap2UI5/mcp-server's `migrate_report`; nothing else goes there |
| `scripts/unit.mjs` | `npm run unit` - the ABAP Unit tests in the transpiled backend, ui-kit's tables included |
| `site/`, `scripts/build-site.mjs` | `npm run site` - the GitHub Pages site, a VitePress site (`site/.vitepress`: config, theme, the `Playground` component): `index.md` (home), `guide.md`, `samples.md` - the converted reports of the corpus, `playground.md` - top to bottom: (1) start from your own source, a GitHub link or an abapGit zip (tabs; a folder or a zip lists its reports, each opens as your own source), (2) the class, (3) the preview (Run), (4) the conversion in detail (tabs: what happened, refused, to do, mapped, migration report, package summary) (`<Playground part="samples|playground" />`). Its code is `site/playground.mjs` (plain DOM by element id, `export mount( { go } )`: it sets up the sections the page has and answers the function that takes its window listeners down - VitePress navigates without a reload; "Edit it in the playground" keeps the sample as your own report and navigates with `go`). The GitHub import is `site/github.mjs` (`node --test scripts/site-github.test.mjs`): a file from raw.githubusercontent.com, the report files of a folder found with the GitHub API without a login (60 requests an hour) - both answer cross-origin, nothing goes through a server of ours; `?github=<link>` on the playground imports at once. No element id `app`: it is VitePress' root (the preview frame is `own-app`), bundled with esbuild into `site/public/r2u/` with `examples.json` and `runtime.json` (generated, git-ignored, fetched relative to the bundle), which `Playground.vue` imports when mounted; then VitePress builds into `build/site` (`.github/workflows/pages.yaml` deploys it from main). `npm run site:dev` is the dev server. The page styles of the playground are `site/.vitepress/theme/playground.css`, under `.r2u` and on the theme's colors. The converter stays browser-safe: no `node:` import in `tools/report2ui5/lib/convert*.mjs` and what they import (`report.mjs`, `refusals.mjs`, `abap.mjs`, `abapgit.mjs`, `textpool.mjs`, `includes.mjs`, `package.mjs`) - file access belongs to the CLI |
| `scripts/playground-runtime.mjs` | `runtime.json` of the site: what the abap2UI5 playground (https://abap2ui5.github.io/browser-playground/) needs beside a converted class - the classes and interfaces of `src/01` (it has no data element - the playground knows none), the objects of ui-kit the runtime calls, the demo tables SCARR, SPFLI, SFLIGHT and the structure SNODETEXT of `tools/report2ui5/test/ddic` (their rows: `test/runtime/seed.mjs`, filled in by the page). The page frames the playground's app-only view (`?embed=1&view=app`) with these files in the URL's fragment and follows its `postMessage`s: `status`, and `problems` (the abaplint errors that stopped a Run). Never a test class: the playground lints a `.clas.abap` without its XML, so a FOR TESTING class (CATEGORY 05, ui-kit's `z2ui5_cl_utk_srt_aunit`) fails `global_class` and stops every Run - `isTestClass( )` leaves it out. The playground carries nothing of reports - keep it that way. Messages of the report's own message class show as their key there (its T100 is a table of open-abap and cannot be seeded). `node --test scripts/playground-runtime.test.mjs` |
| `.github/abaplint` | the Cloud and 7.02 gate configs; `abaplint.jsonc` at the root is the v750 inner loop |

Packages: the runtime in `src/01`, samples in `src/99` - no utilities of its own (they are ui-kit's).

Naming: every class is `Z2UI5_CL_CGUI_*` / `Z2UI5_CX_CGUI_*`, every interface
`Z2UI5_IF_CGUI_*` (abaplint `object_naming`), at most 25 characters (namespace
rename, see below). Only `CLAS`, `INTF` and `DEVC` objects
(`allowed_object_types`) - no tables (what the runtime keeps lives in
ui-kit's tables), no programs, no function groups, no tooling that runs on
the stack: everything under `src/` is ABAP Cloud ready, transpilable to Node
and downportable to 7.02. Report and class generation runs in Node only
(`tools/report2ui5`).

## Dependencies

- abap2UI5 — only its public API: `z2ui5_if_app`, `z2ui5_if_client`,
  `z2ui5_cl_ui5_view_builder`. Never the frozen `z2ui5_cl_xml_view` or
  anything under its `src/99`, never core internals such as
  `z2ui5_cl_ui5_util_context` (take a helper from ui-kit's util context, or
  ask for it in ui-kit's util context - see the rules below).
- [ui-kit](https://github.com/abap2UI5-addons/ui-toolkit) — its `src/00` (util):
  `z2ui5_cl_utk_util_context` (ZIP, the XML reader, type kinds, time
  zones, conversion exits, the UI5 binding helpers, ...), `z2ui5_cl_utk_util_xlsx`
  (the Excel workbooks of the ALV export) and `z2ui5_cx_utk_util_error`;
  the popups of its `src/01` (pop) - `z2ui5_cl_utk_pop_decide`, `_confirm`,
  `_values`, `_inform` (the F1 help), `_select` (the value help, the variant
  catalog), `_range` (the multiple selection), `_file_ul` (the upload) and
  `_show_tr` (the transport request), every one created by
  `z2ui5_cl_cgui_popup` with this addon's texts and the report's event,
  and `_messages` with its `_popover` (the log of `log_display( )`); and
  the two stores: `z2ui5_cl_utk_var_store` of its
  `src/03` (var) (the selection variants, with `_var_sel`, `_var_pop_edit`,
  `z2ui5_if_utk_var_source`) and
  `z2ui5_cl_utk_layo_store` of its `src/02` (layo) (the ALV layouts, with
  `z2ui5_cl_utk_layo_db`) - both in its one table
  `Z2UI5_UTK1` (ui-kit's `Z2UI5_UTK2` / `Z2UI5_UTK3` are gone since 2026-11-29). Pinned by commit in
  `.github/deps.json`; the abaplint configs read the same branch (`main`) with a
  files glob that names these objects one by one - the other objects of
  `src/01` (pop), `src/03` (var) and `src/02` (layo) call each other and do not lint alone,
  and the namespace rename lints what the glob takes. ui-toolkit's `main` is
  v750 code; the 7.02 gate (`.github/scripts/check-702.sh`) clones the pinned
  commit into `build/702/ui-toolkit`, downports it with ui-toolkit's own
  `abap_702.jsonc` and reads it as a local dependency (no `url`). The published branch `702` has no such copy: `npm run auto_downport`
  rewrites its `abaplint.jsonc` with `.github/scripts/config-702.mjs` to read
  ui-toolkit's own branch `702`. The transpiled builds
  - `npm run unit`, the runtime tests of report2UI5, the playground's
  `runtime.json` - take ui-kit's `src/00` (util) and the objects of
  `UI_KIT_OBJECTS` from `scripts/ui-kit.mjs` (a checkout at the pin under
  `.deps/ui-kit`, or `UI_KIT_HOME`); a further object of ui-kit goes into
  that list and into the three globs together. A feature a popup or a store
  lacks is added in ui-kit (7.02 there, `npm run downport`), never as a
  copy here.
Nothing else. Do not bring a dependency on abap2UI5-addons/popups back.

abaplint resolves abap2UI5 as a git dependency. The core is **pinned to a
release tag** (the `"branch"` key of the abap2UI5 dependency, abap2UI5
CONVENTIONS §9): users install a release next to this addon, so the gates
run against that release and not against the framework's `main`. Three
configs carry the pin (`abaplint.jsonc`, `.github/abaplint/abap_cloud.jsonc`,
and the downported `<tag>-702` form in `.github/abaplint/abap_702.jsonc`);
read and move them only with `scripts/core-pin.mjs` (`get` fails when they
disagree). `bump-deps.yaml` moves the pin monthly to the newest release, in
its one pull request whose checks run the three abaplint gates on it
(`bump-core.yaml` by hand), and the scheduled `ci` run lints
once against the core's `main` as the canary (`core-pin.mjs set main`, never
committed). Do not drop the key: abaplint then clones `main` silently.

CI comes from the shared CI template of abap2UI5-addons (reusable workflows in
[rap-runtime](https://github.com/abap2UI5-addons/rap-runtime/blob/main/.github/ci/README.md),
pinned by commit, moved by `bump-deps`): `ci` (abaplint Standard and Cloud,
`check:regex`, `check:702`, unit, rename, the abap2UI5-linter - one job
each), `ci-702` (writes and lints the branch `702`), `build-rename` and
`bump-deps`. `release`, `pages`, `bump-core` and the report2UI5 workflows
are this repository's own.

## Targets

Three release targets and one runtime, every one a CI gate with no excludes:

- **ABAP Cloud** - released APIs only, `npm run check:cloud`;
- **Standard ABAP** - 7.50 syntax that downports, `npm run lint` (its
  API set is the intersection of ABAP Cloud and 7.02);
- **NW 7.02** - a downported copy, `npm run check:702` (it also refuses
  `=>typekind_int8`, which its API set has and 7.02 does not - write `` `8` ``,
  and a downported line of more than 255 characters, which 7.02 cuts on
  import: the downport writes `xsdbool( a OR b OR ... )` and a `&&` chain
  inside an INSERT or a VALUE on one line - use a `CASE`, or one piece per
  statement);
- **the transpiled Node runtime** - `npm run unit` runs every ABAP Unit test
  there, the DANGEROUS ones of the two stores against SQLite.

No regular expressions (`npm run check:regex`). UI5 1.71 is the floor -
`npm run check:abap2ui5` (the abap2UI5-linter). `npm run check` runs the
static gates.

## Releases

A release is an annotated tag `vX.Y.Z` on `main` - RELEASING.md has the
steps, CHANGELOG.md a section per release (`## Unreleased` collects what a
pull request adds). `.github/workflows/release.yaml` refuses a tag that
package.json or the CHANGELOG disagree with, runs `npm run check` on it and
publishes the GitHub release with the abapGit zip and the 7.02 zip. From
1.0.0 on the public API of `src/01` follows semantic versioning - a change
that removes or retypes something public is a major release.

## Two layers

`z2ui5_cl_cgui_report` is the engine and the API of a report written by
hand; `z2ui5_cl_cgui_classic` inherits from it and adds the API only a
classic report has (dynpros, table controls, the list read back, SAP
memory, the command field, the log). What follows from it:

- **A new method goes where its user is.** What a report on ABAP Cloud
  written by hand would call belongs to `z2ui5_cl_cgui_report`; what only a
  converted report needs to `z2ui5_cl_cgui_classic`. `report2UI5` writes
  against `z2ui5_cl_cgui_classic`, and both sets are `BASE_METHODS`.
- **The engine stays in `z2ui5_cl_cgui_report`** - the dispatcher, the
  dynpro and table control rendering, the levels. Where it has to call
  something of the classic layer it calls a PROTECTED hook named `cgui_*`
  (`cgui_dynpro_pbo`, `cgui_on_block`, `cgui_end_of_page`, ...), empty in the
  report class and redefined FINAL in `z2ui5_cl_cgui_classic`, which calls
  the event block of the classic name (`dynpro_pbo`, ...). A report never
  redefines or calls a `cgui_*` method, with two exceptions that are made
  for it: `cgui_statics_keep / _restore( )` and `cgui_report_new( )`.
  `super->` reaches only the method being redefined, so an event block with
  a default behaviour (`at_selection_screen_on_help`, `at_link_click`)
  stays in `z2ui5_cl_cgui_report`.
- **A helper the classic layer needs is PROTECTED with the `cgui` infix**
  (`cgui_level_push( )`, `cgui_dynnr_norm( )`, `cs_cgui_pending`), like the
  state: it cannot collide with a name of the report that inherits.
- **The unit tests of both are `z2ui5_cl_cgui_classic`'s.** The report the
  tests drive (`ltcl_report`) uses both layers, and a test class in
  `z2ui5_cl_cgui_report` that inherits from its own subclass is an import
  cycle the transpiled runtime does not load (`npm run unit` hangs on an
  unsettled top-level await). `ltcl_test` reaches PROTECTED members through
  references typed `ltcl_report` only - a report of another class
  (`z2ui5_cl_cgui_app_smp_04`) is no such reference.
- **A dynamic class name resolves in the class pool of the statement.**
  `submit( )` and `call_transaction( )` create the report in
  `cgui_report_new( )` of `z2ui5_cl_cgui_report`; a report that is a local
  class (the tests' `LTCL_REPORT`) is created by a redefinition in its own
  class pool.

## Frozen stand-ins

`z2ui5_cl_cgui_picture`, `_simple_tree`, `_column_tree` and
`_list_tree` are frozen since 1.0.0: kept, tested, bugs fixed, no new
members. Each stands in for a control one or two reports of the web corpus
use; a report that needs more of `cl_gui_picture` or the trees ports that
control by hand. The containers, the text editor, the HTML viewer, the
toolbar and the grid are not frozen.

## Rules learned the hard way

- **No PRIVATE instance attributes on an app class or on an object an app
  keeps.** The draft persists the app with `CALL TRANSFORMATION id`, and the
  transpiled runtime reaches PROTECTED attributes but not PRIVATE ones. The
  report runtime keeps its state PROTECTED with a `cgui` infix so it cannot
  collide with the attributes of the report that inherits.
- **Bound data is found by reference.** A field method of the selection
  screen gets the attribute itself (pass by reference) and hands it to
  `client->_bind( )`; `z2ui5_cl_utk_util_context=>attri_name_by_ref( )` finds its
  name the same way. A copy (a `VALUE( )` parameter, a local variable) binds
  nothing.
- **No data reference to data of a type without a name in what the draft
  keeps** - a table declared `DATA ... TYPE STANDARD TABLE OF`, a `TYPE
  RANGE OF`, a copy made with `CREATE DATA ... LIKE` of one. abap2UI5
  dissolves the data references that are PUBLIC attributes of the app into
  S-RTTI; one in a row of a table, or in an object the app holds, goes into
  the asXML as it is and is refused there (`CX_REFERENCE_NOT_SERIALIZABLE`,
  the request ends in `APP_SERIALIZATION_ERROR`). Keep such a copy as text:
  asXML where an attribute gives the type back (`mt_cgui_fresh`), S-RTTI
  where nothing does (`z2ui5_cl_cgui_alv_grid`, `keep( )` / `kept( )`). The
  transpiled runtime refuses it from abap2UI5 1.152.0 on, as a system does;
  `ltcl_test->draft_serializable` and the runtime tests of report2UI5 find it.
- **Prefer an attribute name over a data reference** for state that
  survives a roundtrip: a `REF TO data` with an anonymous type is rebuilt with
  RTTI when the draft loads (`cl_abap_elemdescr=>get_p` is a stub in the
  transpiled runtime). `alv( )` stores the attribute name when it can.
- **Read `sy-tabix` / `sy-index` arguments first.** `write( hide = sy-tabix )`
  is read before anything else in the method: the transpiled runtime passes
  even a `VALUE( )` of type `any` by reference, and its RTTI loops.
- **Dates and times reach the model formatted**: `2026-01-05`, `12:00:00`, an
  initial one as empty. DatePicker and TimePicker use `valueFormat`
  `yyyy-MM-dd` and `HH:mm:ss`.
- **`IN` in the transpiled runtime** only knows `I EQ`, `E EQ`, `I CP`; the
  samples use `z2ui5_cl_utk_util_context=>range_check( )`.
- **A radio button's `select` fires at the button it deselects too** — before
  that button's `false` reaches the model, so a roundtrip from there carries
  two selected buttons. The user command of a group is wired only to the
  buttons not selected at render time; the screen is rendered anew after
  every roundtrip, so the wiring follows the selection.
- **The standard F4 reads the DDIC dynamically.** `GET_DDIC_FIXED_VALUES`
  is called with a local copy of `DDFIXVALUE` (as abap2UI5 core does), and
  the value table goes through `DFIES` / `DDFIELDS`, which raise on ABAP
  Cloud - every lookup sits in a `TRY` and an error means "no F4". In tests
  use `XSDBOOLEAN`: it is the one data element with fixed values that both
  the abaplint API set and the transpiled runtime know.
- **`z2ui5_cl_utk_pop_select` preselects through `ZZSELKZ`.** It copies the
  rows with `MOVE-CORRESPONDING` into its own table, whose `ZZSELKZ` is bound
  to `selected` - so a table that brings a `ZZSELKZ` comes up checked. The
  popup heads a column with the DDIC label of its type, and with `STRING`
  for a string: give value lists character types.
- **Variants live in ui-kit's table `Z2UI5_UTK1` by default**
  (`z2ui5_cl_utk_var_store`, created by `z2ui5_cl_cgui_variant=>store( )`:
  shared and protected variants, one owner each, HANDLE01 the report,
  HANDLE04 `SELSCREEN`; set after `initialization( )` unless it chose
  otherwise); `set_variant_store( store )` plugs in another
  `z2ui5_cl_utk_var_store` (a subclass), `set_variant_store( )` without one keeps them in
  the browser's local
  storage. For the browser's storage, the invisible `z2ui5:Storage` control reads the catalog
  into the PUBLIC `mv_cgui_variants` and fires `finished` while the first
  view still renders - the wire needs `check_queue_last`, or the event is
  dropped. `STORE_DATA` is called from a handler with a payload composed as
  JSON (`z2ui5_cl_cgui_variant=>storage_json( )`), never with
  `${ _bind( ) }`: a handler's binding argument arrives as text, and an
  empty VALUE deletes the key. Keep bound and stored value equal after a
  write, or the control reports again on the next render. A variant in the
  URL is read after `initialization( )`, so it wins over `set_variant( )`.
- **The report commits at the end of its `main( )`.** abap2UI5 runs
  `ROLLBACK WORK` before and after `main( )` of an app that is not
  stateful, so nothing a report writes survives the roundtrip unless it is
  committed. `z2ui5_if_app~main` of the report runtime ends with `COMMIT
  WORK` - the classic implicit commit at the end of a dialog step - except
  after a message of type `A` or `X` (an exception never gets there, the
  core rolls back). The two stores commit after their own `MODIFY` /
  `DELETE` as well, so they stay persistent when used without the report;
  their DANGEROUS tests commit the cleanup in `teardown`.
- **ALV layouts live in ui-kit's table `Z2UI5_UTK1` by default**
  (`z2ui5_cl_utk_layo_store`, created by `z2ui5_cl_cgui_layout=>store( )`:
  CONTROL `ALV`, one namespace per report class and ALV handle - the
  attribute `alv( )` shows - a row per column): shared and protected like
  the variants, and the default layout is personal - the store keeps one per
  user and counts the flag for its owner only. `set_layout_store( store )`
  plugs in another `z2ui5_cl_utk_layo_store` (a subclass); `set_layout_store( )` without
  one keeps the layouts with the selection variants (`#L#` names). The
  report tests plug in an in-memory store, so only the store's own DANGEROUS
  test (in ui-kit) writes the tables.
- **ABAP Cloud has no `WRITE ... TO`, no spool, no SAP memory, no background
  job API that is also on 7.02.** The list formats with string templates
  (the edit mask `text_edit_mask( )` of ui-kit's util context, the date
  formats from the user's separator, a currency's decimals from
  `currency_get_decimals( )` - TCURX on premise, I_Currency on ABAP Cloud,
  ISO 4217 where neither can be read, as in the transpiled runtime); Print hands the
  output to the browser as a text file; SET / GET PARAMETER ID live in the
  browser's local storage; `cgui_run_in_background( )` runs a report without
  a browser, from an application job of the customer's. UTF-8, base64 and
  URL escaping are `z2ui5_cl_utk_util_context=>conv_*( )` / `url_escape( )` -
  the codepage classes named as strings, as abap2UI5 does it.
- **The transpiled runtime differs - write what runs on both.** `CREATE DATA
  r LIKE tab` copies the rows along (`CLEAR` the new table); `SORT ... BY
  (otab)` and `SORT ... BY (name)` sort nothing (the ALV sorts with the merge
  sort of ui-kit's util context, `itab_sort_index( )`); `WIDTH`/`ALIGN`/`PAD` and `CURRENCY` of a string template
  are ignored or not implemented (`z2ui5_cl_utk_util_context=>text_align( )`, a
  NUMC); `cl_abap_structdescr=>get( )` and `cl_abap_tabledescr=>get( )` are
  stubs (`create( )`); a parameter named like a reserved JavaScript word
  (`protected`) breaks the module; `round( )` takes `dec = 0` only. A data
  element with fixed values in a test is `XSDBOOLEAN` (see above), a typed
  test field one of the data elements both the API set and the runtime know
  (`LAND1`).
- **The message popover is part of the screen and opens in a roundtrip of
  its own.** It is a dependent of the page; the footer button toggles it in
  the browser (`control_by_id` `toggleBy`, no roundtrip). Opened by the
  response that builds the screen - `openBy` as a follow-up action, or a
  popover through `popover_display( )` - it stayed open without ever being
  rendered after the first time, because the frontend holds the rendering
  back while it swaps the view. So a run with W or E arms `start_timer`
  with 0 ms and `CGUI_MESSAGES_OPEN` opens it without drawing the screen
  again. The click on a message reaches the backend with the item as its
  argument (`${$parameters>/item}` arrives as JSON with the item's id),
  whose `cgui_msg_<n>` is the index into the log; the field control has the
  id `z2ui5_cl_cgui_selscreen=>field_id( )` for `SET_FOCUS`.
- **ABAP Doc goes after the colon of a chained declaration.** `"!` in
  front of `TYPES:` / `CONSTANTS:` is "in the wrong position" for the
  extended check; write `TYPES:` and the `"!` lines below it, in front of
  `BEGIN OF`. abaplint `wrong_abapdoc_position` checks it in all three gates.
- **No regular expressions.** POSIX (`FIND REGEX`, `matches( regex = )`,
  `cl_abap_regex`) is deprecated from 7.55 on and warns in the extended
  check; PCRE (`FIND PCRE`, `pcre =`) does not exist on 7.02. Use `FIND`,
  `CS` / `CN` / `CA` / `NA` and `substring( )`. abaplint has no rule for it:
  `npm run check:regex` (`scripts/check-regex.mjs`) fails on any regex in
  `src`.
- **HIDE is restored by name.** `z2ui5_cl_cgui_list=>hide_field( name val )`
  appends `NAME:length:value` to the hide of the line behind
  `cv_hide_fields`; `hide_fields_restore( )` of the report writes each value
  into the PUBLIC attribute of that name (a component after `-`) before
  `at_line_selection( )` - with a dynamic ASSIGN, so the attribute has to be
  PUBLIC, which the globals of a converted report are. A hide that does not
  start with the marker is a value of `hide( )` and is passed on untouched.
- **The report dispatcher is one IF/ELSEIF chain** over `check_on_init`,
  `check_on_navigated`, `check_on_event`, and every branch that shows the
  screen calls `view_display( )` — unless a popup app was called in the same
  roundtrip (`mv_cgui_nav`).

- **Every utility is ui-kit's.** This repository keeps no utility class
  of its own (until 2026-11 `z2ui5_cl_cgui_context` and `z2ui5_cx_cgui_error`):
  the Excel workbooks (`z2ui5_cl_utk_util_xlsx`), every helper - ZIP, the XML
  reader, type kinds, conversion exits, the field catalog of a table
  (`rtti_get_t_comp`), select-options as text and as a check (`range_to_text`,
  `range_check`), the value helps (`rtti_get_fixed_values`, `entity_select`,
  `value_table_select`, `search_help_select`), the F1 texts - and the exception
  (`z2ui5_cx_utk_util_error`) are ui-kit's copies of abap-util. A helper this
  repository needs and ui-kit has not goes into abap-util (with its tests),
  then into ui-kit, then it is called here - never a copy here (abap-util's
  AGENTS.md, the rule both ways). `conv_alpha_in_by_type( )` is the ALPHA exit
  of a field's data element (abap-util's `conv_alpha_in` pads to a length).

## report2UI5

`tools/report2ui5` converts a classic report (`.prog.abap`, its text pool
from the `.prog.xml`, its includes from the `.prog.abap` files beside it)
into a class inheriting from `z2ui5_cl_cgui_report`:
`npm run report2ui5 -- zreport.prog.abap [--class zcl_x] [--out dir]`. It
inlines the includes before the parse (`lib/includes.mjs` - no `node:fs`
in it, the site bundles it; the reader over folders is `lib/includes-fs.mjs`
- every line of the
result knows its file and row), parses with `@abaplint/core` at the version
of `@abaplint/cli` - which expands the macros at their calls - writes the
class in abapGit format plus a migration report, and refuses with
`file:row:col` what of the user interface has no counterpart (dynpros it
cannot build, reading the list back by index, ...). The mapping table and
the refusals are in its README.

**It converts the user interface and nothing else** - the selection
screen, the event blocks, the list, the ALV, the messages, the popups. The
logic of a report (its tables, function modules, classes, native SQL,
batch input, background jobs) is copied as it is written; whether it runs
on the target system is the user's business. Do not add a release check of
tables or APIs, successor rewrites, wrapper classes, ATC imports, migration
planning or an AI step back - they were removed after 1.0.0 on purpose.
It is the only converter and the only generator of this repository - there
is no ABAP tooling on the stack. `npm run report2ui5:coverage -- <dir>`
(`coverage.mjs`) is the measurement over a folder of reports: converted,
refused and why, ranked - the README's roadmap is ordered by it, so run it
on a real corpus before picking the next construct to map. `npm run
report2ui5:web` (`web.mjs`) is that corpus: the reports of the
open-source ABAP repositories of the dotabap list, cloned sparse into
`build/web-corpus` (read, never run, never committed - a test case taken
from it is rewritten by hand), measured weekly by
`.github/workflows/report2ui5-web.yaml`.

- **It writes against the API of `src/01` as it is.** A change to a
  signature of `z2ui5_cl_cgui_report`, `_selscreen`, `_list` or `_alv`
  (a parameter renamed, a method dropped) breaks the generated classes:
  `npm run test:report2ui5` lints every class of its corpus in a scratch
  copy of this repository - v750 with every rule of `abaplint.jsonc` (no
  finding in a generated class; `test/ddic` has stubs of the flight
  tables), ABAP Cloud with `.github/abaplint/abap_cloud.jsonc` (no finding
  in a class of the test set `src/03`, `CLOUD_READY` of `test/corpus.mjs`),
  the 7.02 gate and the
  abap2UI5 linter (no finding). Findings in `src/` itself are `npm run
  check`'s business and only counted. A new PUBLIC or PROTECTED method of
  `z2ui5_cl_cgui_report` or `z2ui5_cl_cgui_classic` goes into `BASE_METHODS` of `lib/convert-shared.mjs` (a
  test compares them). Change the converter with the API, then
  `UPDATE_SNAPSHOTS=1 node --test tools/report2ui5/test/convert.test.mjs`
  and review the snapshot diff.
- **A class that lints is not a class that runs.**
  `npm run test:report2ui5:runtime` (opt-in; needs an mcp-server checkout
  at `MCP_SERVER_HOME` or `../mcp-server`, git and network) transpiles the
  corpus classes with `src/01` (and ui-kit's objects and tables)
  and the seeded flight table stubs
  against `@abap2ui5/node-runtime` and operates every report through the
  JSON protocol of the frontend (mcp-server's app client): fields, Execute,
  hotspots, grid rows, the F4 popup (a table of the agent snapshot, picked
  with `app_act({ event, row })`), the message popover (`snapshot.messages`,
  source `popover`), Back and a second run, each against expectations
  written by hand from what the classic report prints. It found, past a
  green lint: report globals that grew from one Execute to the next (the
  classic report restarts after its list - `start_of_selection( )` now
  clears them), END-OF-SELECTION skipped after a RETURN, a TOP-OF-PAGE
  header shown as a list of its own (both are events of
  `z2ui5_cl_cgui_report` now - the class redefines `end_of_selection( )`
  and `top_of_page( )` and never calls them), the `LOWER CASE` the converter
  dropped (the runtime converts a character field to upper case without
  `lower_case`), `MESSAGE s013 ... INTO` without the class of
  MESSAGE-ID, `sy-repid` (undefined in the runtime, the class pool on a
  system), a generic `TYPE p` parameter (the transpiler cannot describe it -
  the class fails before its first screen) and `IN` on a select-option
  (the runtime's `IN` knows `I EQ`, `E EQ`, `I CP` - `range_check( )`, the
  rule above). Run it after a change to the converter or to `src/01`.
  `npm run test:report2ui5:browser` runs the same classes as the real app
  in headless Chromium (UI5 from the `@openui5` devDependencies): boot,
  render, Execute, no page error - what the JSON protocol cannot see (a
  property value UI5 rejects ends the app before its first screen).
  Both clear the `CLASS-DATA` of the reports' local classes before every
  request, as a system does - the Node process would keep it.
- **It follows the rules above**: report globals become PUBLIC attributes
  (never PRIVATE), the selection screen binds them by reference, ABAP SQL is
  written in strict mode, chains follow the house layout of the samples.
- **The generated files are abapGit's format** - BOM in the sidecar, LF,
  no trailing blanks, no line over 255 characters; the tests check every
  generated file.
- **A corpus include is a `.prog.abap` without a `REPORT` statement**, lying
  beside the report that names it (`corpus.mjs` tells the two apart that
  way); a token of an expanded macro stands at the call's position and
  keeps its body position as `vrow` / `vcol`, which `renderTokens( )` reads
  the spacing from.
- CI: `.github/workflows/report2ui5.yaml`; the weekly web corpus
  `.github/workflows/report2ui5-web.yaml`.

## Verifying at runtime

The views can be driven without an SAP system: transpile `src` against
`@abap2ui5/node-runtime` (the mcp-server's
`lib/npm-backend.mjs` `buildNpm`), start `lib/npm-host.mjs`, and drive the
app with Playwright. The unit tests run the same way, in CI
(the `unit` job of `.github/workflows/ci.yaml`) and locally: `npm run unit`
(`scripts/unit.mjs`, the build of the report2UI5 runtime test with the test
includes; mcp-server at `MCP_SERVER_HOME` or `../mcp-server`). The MCP server's own unit action deploys classes and
interfaces only - no tables - hence the script.
Where the UI5 CDN (`sdk.openui5.org`) is not reachable, serve the
`@openui5/*/src` packages the linter installs in `node_modules` through a
Playwright `page.route( )`, with `bypassCSP: true` for the source bootstrap.

## Namespace rename

`npm run rename` (CI: the `rename` job of `ci`) and the manual `build-rename` workflow
are abap2UI5's namespace rename for this addon - `.github/scripts/rename.mjs`,
the same file in every addon that has one. Every `z2ui5_` object becomes
`<name>_...`, for a customer name such as `ZMYUI5` or a registered namespace
such as `/CA2UI5/` (at most 10 characters), and so does every reference to
abap2UI5: the branch `rename_<name>` runs on an abap2UI5 renamed with
the same name by its own `build-rename`. What follows from it:

- Every object name has at most 25 characters (a transparent table 11, an
  ICF node 10) - 30 minus what the longest new name adds.
- No literal names a `z2ui5_` object: the rename rewrites references, never a
  literal. Derive the name - from a typed reference, or behind the prefix of
  the class's own name.
- A change that spans several repositories: `RENAME_DEPS_FROM=<dir> npm run
  rename` takes the dependencies from the clones in `<dir>`.
