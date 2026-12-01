// The ui-kit checkout the transpiled builds take the shared utilities from
// (z2ui5_cl_utk_util_context, _xlsx, z2ui5_cx_utk_util_error and what they
// call) and the popups and stores the report runtime uses (UI_KIT_OBJECTS):
// its src/00 and those files of src/01, src/02 and src/03, at the commit .github/deps.json pins - the one CI
// lints against. abaplint clones it by itself; the unit tests
// (scripts/unit.mjs), the runtime tests of report2UI5
// (tools/report2ui5/test/runtime/backend.mjs) and the playground's
// runtime.json (scripts/playground-runtime.mjs) build with this checkout.
//
//   UI_KIT_HOME=<dir>   a local ui-kit checkout, taken as it is
//
// Otherwise .deps/ui-kit (git-ignored), fetched on first use and moved to
// the pin when it changes.
import { execFileSync } from "node:child_process";
import { existsSync, mkdirSync, readFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = resolve(fileURLToPath(new URL("..", import.meta.url)));
const URL_ = "https://github.com/abap2UI5-addons/ui-toolkit";

/** The pin of ui-kit in .github/deps.json: { branch, sha }. */
export function uiKitPin() {
  const deps = JSON.parse(readFileSync(join(ROOT, ".github", "deps.json"), "utf8"));
  const pin = deps["abap2UI5-addons/ui-toolkit"];
  if (!pin?.sha) throw new Error("ui-kit: .github/deps.json pins no commit of abap2UI5-addons/ui-toolkit");
  return pin;
}

/** The directory of a ui-kit checkout at the pin. */
export function uiKitDir() {
  if (process.env.UI_KIT_HOME) return resolve(process.env.UI_KIT_HOME);
  const { sha } = uiKitPin();
  const dir = join(ROOT, ".deps", "ui-kit");
  const git = (args) => execFileSync("git", args, { cwd: dir, encoding: "utf8", stdio: ["ignore", "pipe", "pipe"] }).trim();
  if (!existsSync(join(dir, ".git"))) {
    mkdirSync(dir, { recursive: true });
    git(["init", "--quiet"]);
    git(["remote", "add", "origin", URL_]);
  }
  let head = "";
  try {
    head = git(["rev-parse", "HEAD"]);
  } catch {
    // an empty checkout - fetched below
  }
  if (head !== sha) {
    git(["fetch", "--quiet", "--depth", "1", "origin", sha]);
    git(["-c", "advice.detachedHead=false", "checkout", "--quiet", "--force", "FETCH_HEAD"]);
  }
  return dir;
}

/** src/00 of ui-kit - the package the builds copy beside src/01. */
export function uiKitUtil() {
  return join(uiKitDir(), "src", "00");
}

/**
 * The objects of ui-kit beside src/00 the report runtime uses - the popups
 * z2ui5_cl_cgui_popup creates, the stores of the
 * selection variants and of the ALV layouts with their tables. Only these of
 * src/01 (pop), src/03 (var) and src/02 (layo) go
 * into the transpiled builds and the playground: the others call what the
 * runtime does not need. The abaplint configs name the same in their files
 * glob of ui-kit.
 */
export const UI_KIT_OBJECTS = [
  "01/z2ui5_cl_utk_pop_confirm.clas",
  "01/z2ui5_cl_utk_pop_decide.clas",
  "01/z2ui5_cl_utk_pop_inform.clas",
  "01/z2ui5_cl_utk_pop_values.clas",
  "01/z2ui5_cl_utk_pop_show_tr.clas",
  "01/z2ui5_cl_utk_pop_file_ul.clas",
  "01/z2ui5_cl_utk_pop_select.clas",
  "01/z2ui5_cl_utk_pop_range.clas",
  "01/z2ui5_cl_utk_pop_messages.clas",
  "01/z2ui5_cl_utk_pop_popover.clas",
  "03/z2ui5_cl_utk_var_store.clas",
  "03/z2ui5_cl_utk_var_sel.clas",
  "03/z2ui5_cl_utk_var_pop_edit.clas",
  "03/z2ui5_if_utk_var_source.intf",
  "03/z2ui5_utk_s_var_head.tabl",
  "02/z2ui5_cl_utk_layo_store.clas",
  "02/z2ui5_cl_utk_layo_db.clas",
  "02/z2ui5_utk1.tabl",
  "02/z2ui5_utk_s_layo_pos.tabl",
];

/** The files of UI_KIT_OBJECTS in ui-kit's src - sources and XML, never tests. */
export function uiKitObjects() {
  const dir = join(uiKitDir(), "src");
  const files = [];
  for (const name of UI_KIT_OBJECTS) {
    for (const ext of name.endsWith(".tabl") ? [".xml"] : [".abap", ".xml"]) {
      const file = join(dir, name + ext);
      if (!existsSync(file)) throw new Error(`ui-kit: src/${name}${ext} is not in the pinned commit`);
      files.push(file);
    }
  }
  return files;
}
