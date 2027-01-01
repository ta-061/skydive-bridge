#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export DEVELOPER_DIR="$tmp/no-developer-tools"
dest="$tmp/test skills"
./install.sh --local-binary "$dest"
cli="$dest/skydive-bridge/scripts/bridge"
"$cli" --version
test "$(find "$dest" -type f | wc -l | tr -d ' ')" = 5
test ! -d "$dest/skydive-bridge/scripts/src"
test ! -d "$dest/skydive-bridge/scripts/.build"
if ./install.sh --local-binary "$dest" 2>/dev/null; then exit 1; fi
mkdir "$tmp/test" "$tmp/test/dist"
cp install.sh "$tmp/test/"
cp -R skills "$tmp/test/"
cp dist/{SHA256SUMS,skydive-bridge-macos-universal} "$tmp/test/dist/"
printf '\n' >> "$tmp/test/dist/skydive-bridge-macos-universal"
if "$tmp/test/install.sh" --local-binary "$tmp/rejected"; then exit 1; fi
test ! -e "$tmp/rejected/skydive-bridge"
echo 'Minimal install, compiler independence and checksum failure checks passed.'
