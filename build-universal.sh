#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p dist
tmp=$(mktemp -d "$PWD/dist/build.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
sdk=$(xcrun --sdk macosx --show-sdk-path)
for cpu in arm64 x86_64; do
    xcrun --sdk macosx swiftc -swift-version 5 -O -whole-module-optimization \
        -sdk "$sdk" -target "$cpu-apple-macosx26.0" \
        skills/skydive-bridge/scripts/src/*.swift -o "$tmp/$cpu"
done
xcrun lipo -create "$tmp/arm64" "$tmp/x86_64" -output "$tmp/bridge"
xcrun strip -S -x "$tmp/bridge"
for arch in arm64 x86_64; do
    xcrun lipo -archs "$tmp/bridge" | tr " " "\n" | grep -qx "$arch"
done
# Ad hoc signing supports local builds. It does not provide a Developer ID.
if [[ -n "${DEVELOPER_ID_APPLICATION:-}" ]]; then
    codesign --force --options runtime --timestamp --sign "$DEVELOPER_ID_APPLICATION" "$tmp/bridge"
else
    codesign --force --sign - "$tmp/bridge"
fi
codesign --verify --strict --all-architectures "$tmp/bridge"
"$tmp/bridge" --version
mv -f "$tmp/bridge" dist/bridge
