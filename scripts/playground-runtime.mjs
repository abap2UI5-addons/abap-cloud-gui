// The files the abap2UI5 playground needs beside a converted class to run it:
// the report runtime of src/01, the utilities, popups and stores of ui-kit it
// calls (src/00, UI_KIT_OBJECTS - scripts/ui-kit.mjs), the demo tables SCARR, SPFLI and SFLIGHT and
// the structure SNODETEXT (tools/report2ui5/test/ddic; their rows come from the page, see
// site/playground.mjs). scripts/build-site.mjs writes them to runtime.json.
// Never a test: no .clas.testclasses.abap, no FOR TESTING class (isTestClass).
//
// The playground takes classes, interfaces and database tables - not data
// elements. src/01 has neither (its stores are ui-kit's, their tables use
// built-in types); a data element or a table there fails here, by name,
// rather than on the page.
import { existsSync, readFileSync, readdirSync, statSync } from "node:fs";
import { join } from "node:path";
import { uiKitObjects, uiKitUtil } from "./ui-kit.mjs";

const read = (file) => readFileSync(file, "utf8").replace(/^﻿/, "");

/**
 * A class of category 05 in its .clas.xml - a FOR TESTING class, such as
 * ui-kit's z2ui5_cl_utk_srt_aunit. The playground lints the .clas.abap alone,
 * without the XML, and abaplint's global_class then refuses the FOR TESTING
 * ("CATEGORY is not 05 in the XML"), which stops every Run. Nothing of the
 * runtime calls a test class - it stays out, like the test includes.
 */
export function isTestClass(file) {
  const xml = file.replace(/\.clas(\.locals_(imp|def))?\.abap$/, ".clas.xml");
  return xml !== file && existsSync(xml) && /<CATEGORY>05<\/CATEGORY>/.test(read(xml));
}

// SNODETEXT is a structure: the node of a tree list (zr2c_46_treelist)
const DEMO_TABLES = ["scarr", "spfli", "sflight", "snodetext"];

/** the packages of the report runtime - its utilities are ui-kit's (uiKitUtil( )) */
export const RUNTIME_PACKAGES = ["01"];

export function runtimeFiles(root) {
  const sources = [];
  // the runtime (src/01) - its utilities are ui-kit's
  for (const pkg of RUNTIME_PACKAGES) {
    const dir = join(root, "src", pkg);
    for (const f of readdirSync(dir).sort()) {
      if (/\.(clas|intf|devc)\.xml$/.test(f) || f.endsWith(".clas.testclasses.abap")) continue;
      if (!/^[a-z0-9_]+\.(clas|intf)\.abap$/.test(f)) throw new Error(`playground runtime: ${f} is no file the playground takes`);
      if (isTestClass(join(dir, f))) continue;
      sources.push({ name: f, source: read(join(dir, f)) });
    }
  }
  // the utilities of ui-kit: their classes, interfaces and table as they are
  // (built-in types only), never their tests or test classes - its ajson copy (src/00/01)
  // with the local classes of its locals_imp include, a file of its class the
  // playground takes like the class itself
  const walk = (d) => readdirSync(d).sort().flatMap((f) => (statSync(join(d, f)).isDirectory() ? walk(join(d, f)) : [join(d, f)]));
  for (const file of walk(uiKitUtil())) {
    const f = file.split(/[\\/]/).pop();
    if (!/^[a-z0-9_]+\.(clas|intf)\.abap$/.test(f) && !/^[a-z0-9_]+\.clas\.locals_(imp|def)\.abap$/.test(f) && !/^[a-z0-9_]+\.tabl\.xml$/.test(f)) continue;
    if (isTestClass(file)) continue;
    sources.push({ name: f, source: read(file) });
  }
  // the popups and stores of ui-kit the report runtime uses, as they are
  for (const file of uiKitObjects()) {
    const f = file.split(/[\\/]/).pop();
    if (isTestClass(file)) continue;
    if (/\.(clas|intf)\.abap$/.test(f) || /\.tabl\.xml$/.test(f)) sources.push({ name: f, source: read(file) });
  }
  const demo = DEMO_TABLES.map((t) => ({ name: `${t}.tabl.xml`, source: read(join(root, "tools", "report2ui5", "test", "ddic", `${t}.tabl.xml`)) }));
  return [...sources, ...demo];
}
