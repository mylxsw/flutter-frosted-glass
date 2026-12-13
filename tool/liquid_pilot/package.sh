#!/bin/sh
# Package an existing --no-web-resources-cdn release build. Run from repo root.
set -eu
umask 077
dest="${1:-build/liquid-pilot.zip}"
test ! -e "$dest" || { echo "Output already exists: $dest" >&2; exit 1; }
mkdir -p "$(dirname "$dest")"
output="$(cd "$(dirname "$dest")" && pwd)/$(basename "$dest")"
src=example/build/web
grep -q '"useLocalCanvasKit":true' "$src/flutter_bootstrap.js"
test -s "$src/assets/packages/frosted_glass/shaders/liquid_lens.frag"
test -s "$src/canvaskit/chromium/canvaskit.wasm"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
mkdir "$stage/LiquidPilot"
cp -R "$src" "$stage/LiquidPilot/web"
cp tool/liquid_pilot/Start.command tool/liquid_pilot/launch.py tool/liquid_pilot/README.txt docs/licenses/liquid-glass-MIT.txt "$stage/LiquidPilot/"
cp example/assets/geist/OFL.txt "$stage/LiquidPilot/Geist-OFL.txt"
(cd "$stage" && zip -q -r "$output" LiquidPilot -x '*/.DS_Store')
unzip -tq "$output"
shasum -a 256 "$output"
