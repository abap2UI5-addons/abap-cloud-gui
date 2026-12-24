#!/usr/bin/env node
// The ABAP Unit tests of src/ in the transpiled abap2UI5 backend - no SAP
// system. The classes and interfaces of src/01 and src/99 are transpiled with
// their test includes, beside the objects of ui-kit the runtime calls
// (scripts/ui-kit.mjs), against @abap2ui5/node-runtime selected by backend.mjs
// (1.152.0 for the ABAP-only 1.153.0 tag); ui-kit's table Z2UI5_UTK1 is created in the runtime's
// SQLite before the tests start, so the variant and layout stores work
// there as well. The build is the one the runtime test of report2UI5
// uses (tools/report2ui5/test/runtime/backend.mjs), the runner and the
// report of its results are the abap2UI5 MCP server's (lib/runtime.mjs) - it
// needs an mcp-server checkout at MCP_SERVER_HOME or ../mcp-server. The MCP server's own unit action
// deploys classes and interfaces only, no tables - hence this script.
//
//   npm run unit
import { pathToFileURL } from "node:url";
import { join } from "node:path";
import { rmSync } from "node:fs";
import { buildBackend, resolveMcpServer } from "../tools/report2ui5/test/runtime/backend.mjs";

const onLine = (line) => console.log(line);

const mcp = resolveMcpServer();
if (mcp.missing) {
  console.error(`unit: ${mcp.missing}`);
  process.exit(2);
}

const build = await buildBackend({ sources: ["src/01", "src/99"], withTests: true, onLine });
if (!build.ok) {
  console.error(`unit: the build failed - ${build.reason}`);
  process.exit(2);
}

const { runUnitTests } = await import(pathToFileURL(join(mcp.dir, "lib", "runtime.mjs")).href);
let result;
try {
  result = await runUnitTests({ appsDir: build.apps, onLine: () => {} });
} finally {
  if (!process.env.UNIT_KEEP) rmSync(build.dir, { recursive: true, force: true });
}

const lines = [];
for (const t of result.tests) {
  lines.push(`${t.skipped ? "SKIP" : "ok  "}  ${t.object} ${t.localClass}->${t.method}${t.skipped ? ` (${t.skipped})` : ""}`);
}
if (result.failed) {
  const f = result.failed;
  lines.push("", `FAIL  ${f.object} ${f.localClass || ""}->${f.method}${f.fixture ? " (its fixture, before the test ran)" : ""}`, "", f.error || "");
} else if (!result.ok && result.error) {
  lines.push("", "FAIL", result.error);
}
const objects = new Set(result.tests.map((t) => t.object));
lines.push("", `${result.ran} test method(s) of ${objects.size} class(es) ran${result.skipped ? `, ${result.skipped} skipped` : ""} - ${result.ok ? "all green" : "a test failed"}`);
console.log(lines.join("\n"));
process.exit(result.ok && result.ran > 0 ? 0 : 1);
