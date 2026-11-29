// The ui-kit checkout the transpiled builds take the shared utilities from
// (z2ui5_cl_gui_util_context, _xlsx, z2ui5_cx_gui_util_error and what they
// call): its src/util, at the commit .github/deps.json pins - the one CI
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
const URL_ = "https://github.com/abap2UI5-addons/ui-kit";

/** The pin of ui-kit in .github/deps.json: { branch, sha }. */
export function uiKitPin() {
  const deps = JSON.parse(readFileSync(join(ROOT, ".github", "deps.json"), "utf8"));
  const pin = deps["abap2UI5-addons/ui-kit"];
  if (!pin?.sha) throw new Error("ui-kit: .github/deps.json pins no commit of abap2UI5-addons/ui-kit");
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

/** src/util of ui-kit - the package the builds copy beside src/01. */
export function uiKitUtil() {
  return join(uiKitDir(), "src", "util");
}
