#!/usr/bin/env node
// config-702 - the abaplint.jsonc of the published branch 702. The 7.02 gate
// (check-702.sh) reads ui-toolkit as a local copy it downports itself (no
// url); the branch 702 has no such copy, so its config reads ui-toolkit's
// own branch 702 instead, which ui-toolkit's ci-702 publishes from its main.
//
//   node .github/scripts/config-702.mjs <config>   (npm run auto_downport)
import { readFileSync, writeFileSync } from "node:fs";

const file = process.argv[2] ?? "abaplint.jsonc";
const text = readFileSync(file, "utf8");
const local = /"folder":\s*"\/ui-toolkit",/;
if (!local.test(text)) throw new Error(`${file}: no local ui-toolkit dependency`);
writeFileSync(file, text.replace(local,
  '"url": "https://github.com/abap2UI5-addons/ui-toolkit",\n      "branch": "702",\n      "folder": "/ui-toolkit",'));
console.log(`config-702: ${file} reads ui-toolkit's branch 702`);
