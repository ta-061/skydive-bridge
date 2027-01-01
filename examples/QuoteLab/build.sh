#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
out=.build/QuoteLab.app/Contents
mkdir -p "$out/MacOS"
xcrun swiftc Price.swift Test.swift -o .build/price-tests
.build/price-tests
xcrun swiftc Price.swift QuoteLab.swift -o "$out/MacOS/QuoteLab"
cat > "$out/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>QuoteLab</string>
<key>CFBundleName</key><string>QuoteLab</string>
<key>CFBundleIdentifier</key><string>dev.skydivebridge.quotelab</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
</dict></plist>
PLIST
codesign -s - -f .build/QuoteLab.app
