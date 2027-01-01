#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
src=skills/skydive-bridge/scripts/src
xcrun swiftc -swift-version 5 "$src"/{State,Desktop,Language,Store}.swift tests/main.swift -o "$tmp/tests"
"$tmp/tests"
./install.sh "$tmp/mock home/skills"
if ./install.sh "$tmp/mock home/skills" 2>/dev/null; then exit 1; fi
cli="$tmp/mock home/skills/skydive-bridge/scripts/bridge"
help_text=$("$cli" --help)
[[ "$help_text" == *"--keep-open"* && "$help_text" == *"finish ID --checked"* ]]
for lang in en ja zh ko es; do
    out=$(printf '%s\n' '日本語 中文 한국어 español ✅ $(false)' | SKYDIVE_LANG="$lang" "$cli" preview)
    [[ "$out" == *'"language":"'"$lang"'"'* && "$out" == *'"submission":"none"'* && "$out" == *'$(false)'* ]]
done
if printf 'one\ntwo\n' | "$cli" preview; then exit 1; else [[ $? == 2 ]]; fi
echo 'Install, overwrite protection and CLI checks passed'
