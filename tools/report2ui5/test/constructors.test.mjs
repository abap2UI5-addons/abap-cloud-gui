// CONSTRUCTOR_DEFAULT (lib/convert-shared.mjs) against the classes of src/01:
// the converter writes `NEW cls( value )` for the parameter the table names,
// so it has to be the one abaplint's omit_parameter_name takes as the default
// importing parameter of the constructor - read here from src/01 with
// abaplint itself.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import * as abaplint from "@abaplint/core";
import { CONSTRUCTOR_DEFAULT, omitConstructorNames } from "../lib/convert-shared.mjs";
import { REPO } from "../lib/gate.mjs";

/** { class: default importing parameter of its constructor } of src/01 */
function defaultsOfSrc01() {
  const dir = join(REPO, "src", "01");
  const config = abaplint.Config.getDefault().get();
  config.syntax.version = abaplint.Version.v750;
  const reg = new abaplint.Registry(new abaplint.Config(JSON.stringify(config)));
  for (const f of readdirSync(dir).filter((f) => /\.clas\.abap$/.test(f))) {
    reg.addFile(new abaplint.MemoryFile(f, readFileSync(join(dir, f), "utf8")));
  }
  reg.parse();
  const out = {};
  for (const o of reg.getObjects()) {
    if (o.getType() !== "CLAS") continue;
    const scope = new abaplint.SyntaxLogic(reg, o).run().spaghetti;
    const def = scope.getTop().findClassDefinition(o.getName()) ?? scope.getFirstChild()?.findClassDefinition(o.getName());
    const param = def?.getMethodDefinitions()?.getByName("CONSTRUCTOR")?.getParameters().getDefaultImporting();
    if (param) out[o.getName().toLowerCase()] = param.toLowerCase();
  }
  return out;
}

test("CONSTRUCTOR_DEFAULT names the default importing parameter of every constructor of src/01", () => {
  assert.deepEqual(CONSTRUCTOR_DEFAULT, defaultsOfSrc01());
});

test("omitConstructorNames: the name dropped, a call as the value in a variable of its own first", () => {
  const files = {
    "a.clas.abap": [
      "CLASS a DEFINITION.",
      "  DATA go_html TYPE REF TO z2ui5_cl_cgui_html_viewer.",
      "ENDCLASS.",
      "CLASS a IMPLEMENTATION.",
      "  METHOD run.",
      "    go_html = NEW #( parent = go_dock ).",
      "    go_tool = NEW z2ui5_cl_cgui_toolbar( parent = split->get_container( row = 1 column = 1 ) ).",
      "    go_tool->set_handler( handler = me",
      "                          method  = `ON_FUNCTION` ).",
      "    go_tree = NEW z2ui5_cl_cgui_toolbar( parent = split->get_container( row = 2 column = 1 ) ).",
      "    go_text = NEW z2ui5_cl_cgui_textedit( parent = go_dock wordwrap_mode = 1 ).",
      "    go_cont = NEW z2ui5_cl_cgui_container( parent = go_dock ).",
      "  ENDMETHOD.",
      "ENDCLASS.",
    ].join("\n"),
  };
  omitConstructorNames(files);
  assert.deepEqual(files["a.clas.abap"].split("\n").slice(5, 13), [
    "    go_html = NEW #( go_dock ).",
    "    DATA(lo_parent) = split->get_container( row = 1 column = 1 ).",
    "    go_tool = NEW z2ui5_cl_cgui_toolbar( lo_parent ).",
    "    go_tool->set_handler( handler = me",
    "                          method  = `ON_FUNCTION` ).",
    "    DATA(lo_parent2) = split->get_container( row = 2 column = 1 ).",
    "    go_tree = NEW z2ui5_cl_cgui_toolbar( lo_parent2 ).",
    // two parameters, and a parameter that is not the default: as they are
    "    go_text = NEW z2ui5_cl_cgui_textedit( parent = go_dock wordwrap_mode = 1 ).",
  ]);
  assert.equal(files["a.clas.abap"].split("\n")[13], "    go_cont = NEW z2ui5_cl_cgui_container( parent = go_dock ).");
});
