#!/usr/bin/env bash
# Rewrites the summary only when Rosetta.lua is newer, and through a temporary
# file, because homepage may serve OUTPUT while this runs.
set -euo pipefail
cd "${APP_DIR:?}"
: "${FOREVER_DATA_DIR:?}" "${OUTPUT:?}" "${STATUS:?}"

shopt -s nullglob
files=("$FOREVER_DATA_DIR"/WTF/Account/*/SavedVariables/Rosetta.lua)
if (( ${#files[@]} != 1 )); then
  echo "Expected one account Rosetta.lua under $FOREVER_DATA_DIR/WTF/Account, found ${#files[@]}" >&2
  exit 1
fi
rosetta_lua=${files[0]}

if [[ -f "$OUTPUT" && "$OUTPUT" -nt "$rosetta_lua" && -f "$STATUS" ]]; then
  exit 0
fi
mkdir -p "$(dirname "$OUTPUT")"
python3 tools/journey_summary.py "$rosetta_lua" --latest > "$OUTPUT.tmp"
chmod 644 "$OUTPUT.tmp"
mv "$OUTPUT.tmp" "$OUTPUT"
python3 hearth/tasks/azeroth-atlas-rosetta-summary/status.py "$OUTPUT" "$STATUS"
