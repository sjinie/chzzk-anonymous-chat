#!/usr/bin/env bash
# Build the distributable ZIP with runtime files only (no tests, docs, or design sources).
# Usage: scripts/package.sh            -> dist/chzzk-anonymous-reader-v<version>.zip
set -euo pipefail
cd "$(dirname "$0")/.."

version=$(node -p "require('./manifest.json').version")
name="chzzk-anonymous-reader-v${version}"
files=(
  manifest.json background.js content.js chat-client.mjs
  popup.html popup.css popup.js
  viewer.html viewer.css viewer.js
  icons/icon16.png icons/icon32.png icons/icon48.png icons/icon128.png
)

# Fail if the manifest references a file that is not packaged.
node -e '
  const m = require("./manifest.json"), listed = new Set(process.argv.slice(1));
  const refs = [m.background.service_worker, ...m.content_scripts.flatMap(c => c.js || []),
    ...m.web_accessible_resources.flatMap(w => w.resources), m.action.default_popup,
    ...Object.values(m.icons), ...Object.values(m.action.default_icon || {})];
  const missing = refs.filter(f => !listed.has(f));
  if (missing.length) { console.error("not packaged:", missing.join(", ")); process.exit(1); }
' "${files[@]}"

rm -rf "dist/${name}" "dist/${name}.zip"
mkdir -p "dist/${name}"
# Portable across GNU and BSD/macOS install: BSD `install -D` takes a destdir argument.
for f in "${files[@]}"; do
  mkdir -p "dist/${name}/$(dirname "$f")"
  install -m 644 "$f" "dist/${name}/$f"
done
(cd dist && zip -qrX "${name}.zip" "${name}")
echo "dist/${name}.zip"
if command -v sha256sum >/dev/null; then sha256sum "dist/${name}.zip"; else shasum -a 256 "dist/${name}.zip"; fi
