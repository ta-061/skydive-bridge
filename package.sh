#!/bin/bash
# Publish only the executable as an asset. The tag holds the metadata and sources.
set -euo pipefail
cd "$(dirname "$0")"
./build-universal.sh
asset=skydive-bridge-macos-universal
mv -f dist/bridge "dist/$asset"
(
  cd skills/skydive-bridge
  shasum -a 256 SKILL.md LICENSE NOTICE agents/openai.yaml
  shasum -a 256 < "../../dist/$asset" | awk '{print $1 "  scripts/bridge"}'
) > dist/SHA256SUMS
printf '%s\n' 'For a new release, review and copy dist/SHA256SUMS to release.sha256 before tagging.'
