#!/bin/bash
# Run from a checkout for a local Swift build. --prebuilt also works standalone.
set -euo pipefail
umask 077
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
version=0.2.0
repository=ta-061/skydive-bridge
asset=skydive-bridge-macos-universal
mode=source
case "${1:-}" in
    --prebuilt) mode=prebuilt; shift ;;
    --local-binary) mode=local; shift ;;
    --source) shift ;;
esac
die() { printf '%s\n' "$1" >&2; exit 1; }
[[ $# -le 1 && "${1:-}" != -* ]] || die 'Usage: install.sh [--prebuilt | --source | --local-binary] [absolute-skills-directory]'
[[ $(uname -s) == Darwin ]] || die 'macOS 26 or later is required.'
os=$(sw_vers -productVersion)
[[ ${os%%.*} -ge 26 ]] || die 'macOS 26 or later is required.'
root=${1:-"${CODEX_HOME:-$HOME/.codex}/skills"}
[[ "$root" = /* ]] || die 'Use an absolute skills path.'
dest="$root/skydive-bridge"
[[ ! -e "$dest" && ! -L "$dest" ]] || die "Existing installation preserved: $dest"
cd "$(dirname "$0")"
source_dir=skills/skydive-bridge
if [[ "$mode" == source ]]; then
    xcode-select -p >/dev/null 2>&1 && xcrun --find swiftc >/dev/null 2>&1 ||
        die 'Swift compiler unavailable. Use --prebuilt or install Apple Command Line Tools.'
fi
mkdir -p "$root"
stage=$(mktemp -d "$root/.skydive-install.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
payload=$stage/payload
mkdir -p "$payload/agents" "$payload/scripts"
fetch() {
    curl -q --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
        --retry 2 --connect-timeout 10 --max-time 90 --output "$2" "$1"
}
base="https://raw.githubusercontent.com/$repository/v$version"
for item in SKILL.md LICENSE NOTICE agents/openai.yaml; do
    if [[ "$mode" == prebuilt ]]; then
        fetch "$base/$source_dir/$item" "$payload/$item"
    else
        cp "$source_dir/$item" "$payload/$item"
    fi
done
cli=$payload/scripts/bridge
if [[ "$mode" == source ]]; then
    mkdir "$payload/scripts/src"
    cp "$source_dir/scripts/bridge" "$cli"
    cp "$source_dir"/scripts/src/{Desktop,Language,State,Store,main}.swift "$payload/scripts/src/"
else
    if [[ "$mode" == prebuilt ]]; then
        fetch "$base/release.sha256" "$stage/checksums"
        fetch "https://github.com/$repository/releases/download/v$version/$asset" "$cli"
    else
        cp dist/SHA256SUMS "$stage/checksums"
        cp "dist/$asset" "$cli"
    fi
    # Check exactly the allowed files. Never use arbitrary paths from a manifest.
    for item in SKILL.md LICENSE NOTICE agents/openai.yaml scripts/bridge; do
        expected=$(awk -v file="$item" '$2==file {print $1}' "$stage/checksums")
        [[ "$expected" =~ ^[a-f0-9]{64}$ ]] || die "Invalid checksum entry for $item"
        actual=$(shasum -a 256 < "$payload/$item" | cut -d ' ' -f1)
        [[ "$expected" == "$actual" ]] || die "Checksum mismatch for $item"
    done
    codesign --verify --strict --all-architectures "$cli"
fi
chmod 700 "$cli"
[[ $("$cli" --version) == "skydive-bridge $version" ]] || die 'CLI version check failed.'
printf '%s\n' 'Offline setup check' | "$cli" preview | grep -q '"state":"preview"' || die 'Preview failed.'
# Reserve the final path only after all checks. Never merge with another install.
mkdir "$dest" || die 'Destination already exists or cannot be created.'
mv "$payload"/{agents,scripts,SKILL.md,LICENSE,NOTICE} "$dest/"
printf 'Installed skydive-bridge %s (%s) at %s\n' "$version" "$mode" "$dest"
printf 'Next: open a new Codex chat and ask $skydive-bridge to check readiness.\n'
