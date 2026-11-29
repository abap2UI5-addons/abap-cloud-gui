#!/usr/bin/env bash
# The 7.02 gate. Downports a scratch copy of src/ in build/702 and checks it
# with the v702 syntax - src/ itself is never rewritten.
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
build="$root/build/702"

# constants 7.02 does not have, which abaplint cannot see: its 7.02 check
# runs against the cl_abap_typedescr of open-abap-core, which has them all
if grep -rniF --include='*.abap' '=>typekind_int8' "$root/src"; then
  echo "check-702: typekind_int8 does not exist before 7.50 - write \`8\` (z2ui5_cl_cgui_context)" >&2
  exit 1
fi

rm -rf "$build"
mkdir -p "$build"
cp -r "$root/src" "$build/src"
cp "$root/.github/abaplint/abap_702.jsonc" "$build/abaplint.jsonc"

# ui-toolkit's main is v750 code; its 7.02 form, the branch 702, is built for
# main only. The gate downports the commit .github/deps.json pins itself, with
# ui-toolkit's own 7.02 config, and abap_702.jsonc reads that copy as a local
# dependency (folder /ui-toolkit, no url)
sha="$(node -e 'const d=require(process.argv[1]);process.stdout.write(d["abap2UI5-addons/ui-toolkit"].sha)' "$root/.github/deps.json")"
utk="$build/ui-toolkit"
git clone --quiet --filter=blob:none --no-checkout https://github.com/abap2UI5-addons/ui-toolkit "$utk"
git -C "$utk" checkout --quiet "$sha"
(
  cd "$utk"
  cp .github/abaplint/abap_702.jsonc abaplint.jsonc 2>/dev/null || true
  "$root/node_modules/.bin/abaplint" --fix abaplint.jsonc > /dev/null 2>&1 || true
  find src -type f -name '*.abap' -exec sed -i -e 's/ RAISE EXCEPTION TYPE cx_sy_itab_line_not_found/ ASSERT 1 = 0/g' {} +
)

cd "$build"
# --fix exits non-zero while findings remain; the check below decides
npx abaplint --fix abaplint.jsonc > /dev/null 2>&1 || true
# what auto_downport publishes: `npm run syfixes` turns the downport's
# RAISE EXCEPTION TYPE cx_sy_itab_line_not_found into ASSERT 1 = 0. From
# abaplint 2.120.120 on the check reports that RAISE in a method with classic
# EXCEPTIONS (the stand-ins of z2ui5_cl_cgui_frontend and _html_viewer) - the
# published branch never has it, so the gate checks the same code
find src -type f -name '*.abap' -exec sed -i -e 's/ RAISE EXCEPTION TYPE cx_sy_itab_line_not_found/ ASSERT 1 = 0/g' {} +
npx abaplint abaplint.jsonc
