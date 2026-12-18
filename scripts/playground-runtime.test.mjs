// What the site hands the abap2UI5 playground beside a converted class
// (scripts/playground-runtime.mjs): only files it takes, the app's runtime
// whole, no data element it would not know.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readdirSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { RUNTIME_PACKAGES, runtimeFiles } from "./playground-runtime.mjs";

const ROOT = join(fileURLToPath(import.meta.url), "..", "..");
const files = runtimeFiles(ROOT);
const names = files.map((f) => f.name);

test("every class and interface of src/01 goes, its unit tests do not", () => {
  const wanted = RUNTIME_PACKAGES.flatMap((p) => readdirSync(join(ROOT, "src", p))).filter((f) => /^[a-z0-9_]+\.(clas|intf)\.abap$/.test(f));
  for (const f of wanted) assert.ok(names.includes(f), f);
  assert.ok(names.includes("z2ui5_cl_cgui_report.clas.abap"));
  assert.ok(!names.some((n) => n.includes("testclasses")));
});

test("only files the playground takes: classes with their local classes, interfaces, tables", () => {
  for (const n of names) assert.match(n, /^[a-z0-9_]+\.(clas\.abap|clas\.locals_(imp|def)\.abap|intf\.abap|tabl\.xml)$/, n);
  assert.equal(new Set(names).size, names.length, "a file twice");
  for (const t of ["scarr", "spfli", "sflight", "snodetext"]) assert.ok(names.includes(`${t}.tabl.xml`), t);
});

test("the runtime has no data element and no table - the playground takes none of them", () => {
  const ddic = RUNTIME_PACKAGES.flatMap((p) => readdirSync(join(ROOT, "src", p))).filter((f) => /\.(dtel|tabl)\.xml$/.test(f));
  assert.deepEqual(ddic, []);
  for (const f of files) assert.doesNotMatch(f.source, /^\uFEFF/, `${f.name} starts with a BOM`);
});

test("ui-kit's ajson goes along unchanged, its local classes included", () => {
  for (const f of ["z2ui5_cl_utk_ajs.clas.abap", "z2ui5_cl_utk_ajs.clas.locals_imp.abap", "z2ui5_if_utk_ajs.intf.abap"]) assert.ok(names.includes(f), f);
  // every locals include beside its class, which the playground needs open
  for (const n of names.filter((x) => /\.clas\.locals_(imp|def)\.abap$/.test(x))) {
    assert.ok(names.includes(n.replace(/\.locals_(imp|def)\.abap$/, ".abap")), n);
  }
  const context = files.find((f) => f.name === "z2ui5_cl_utk_util_context.clas.abap").source;
  assert.match(context, /z2ui5_cl_utk_ajs/i);
  assert.doesNotMatch(context, /not available in the playground/);
});

test("no FOR TESTING class - the playground lints it without its XML and stops every Run", async () => {
  // ui-kit's z2ui5_cl_utk_srt_aunit (src/00/02) is one: CATEGORY 05 in its XML
  assert.ok(!names.includes("z2ui5_cl_utk_srt_aunit.clas.abap"));
  // the rules of the playground that judge a file by itself (abap2UI5/browser-playground,
  // src/editor/registry-core.mjs) - the others need the abap2UI5 core and open-abap beside it
  const { Config, Registry, MemoryFile } = await import("@abaplint/core");
  const conf = Config.getDefault().get();
  conf.syntax.version = "v750";
  for (const rule of Object.keys(conf.rules)) conf.rules[rule] = false;
  Object.assign(conf.rules, { parser_error: true, global_class: true, begin_end_names: true, method_implemented_twice: true });
  const reg = new Registry(new Config(JSON.stringify(conf)));
  for (const f of files) reg.addFile(new MemoryFile(f.name, f.source));
  const issues = reg.parse().findIssues().map((i) => `${i.getFilename()}:${i.getStart().getRow()} ${i.getKey()} ${i.getMessage()}`);
  assert.deepEqual(issues, []);
});
