#!/bin/bash
set -e
cd "$(dirname "$0")/.."
mkdir -p build
rev="$(git rev-parse --short HEAD)"
[ -z "$(git status --porcelain --untracked-files=no)" ] || rev="$rev-dirty"
version="$(grep -oP '^config/version="\K[^"]+' project.godot)"
printf 'extends RefCounted\n\nconst ID := "%s"\n' "$rev" > scripts/build_info.gd
cp export_presets.cfg /tmp/eg_presets.bak
trap 'cp /tmp/eg_presets.bak export_presets.cfg' EXIT
sed -i "s|^version/name=.*|version/name=\"$version ($rev)\"|" export_presets.cfg
godot --headless --path . --import >/tmp/eg_import.log 2>&1
godot --headless --path . --export-debug "Android" build/emberguard-debug.apk 2>&1 | grep -E "Signing|ERROR|failed" || true
if [ -f "$HOME/.android/emberguard-release.keystore" ]; then
	godot --headless --path . --export-release "Android" build/emberguard-release.apk 2>&1 | grep -E "Signing|ERROR|failed" || true
fi
godot --headless --path . --export-debug "Linux" build/emberguard-linux.x86_64 2>&1 | grep -E "ERROR|failed" || true
ls -la build/ | grep -E "apk|x86_64"
echo "version $version build $rev"
