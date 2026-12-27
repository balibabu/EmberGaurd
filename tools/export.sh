#!/bin/bash
set -e
cd "$(dirname "$0")/.."
mkdir -p build
godot --headless --path . --import >/tmp/eg_import.log 2>&1
godot --headless --path . --export-debug "Android" build/emberguard-debug.apk 2>&1 | grep -E "Signing|ERROR|failed" || true
if [ -f "$HOME/.android/emberguard-release.keystore" ]; then
	godot --headless --path . --export-release "Android" build/emberguard-release.apk 2>&1 | grep -E "Signing|ERROR|failed" || true
fi
godot --headless --path . --export-debug "Linux" build/emberguard-linux.x86_64 2>&1 | grep -E "ERROR|failed" || true
ls -la build/ | grep -E "apk|x86_64"
