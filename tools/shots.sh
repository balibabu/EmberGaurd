#!/bin/bash
cd "$(dirname "$0")/.."
export DISPLAY=:99
if ! pgrep -f "Xvfb :99" >/dev/null; then
	~/.local/xvfb/usr/bin/Xvfb :99 -screen 0 1080x1920x24 -nolisten tcp >/tmp/xvfb.log 2>&1 &
	sleep 1.5
fi
godot --headless --path . --import >/tmp/eg_import.log 2>&1 || true
grep -qE "SCRIPT ERROR|Parse Error" /tmp/eg_import.log && { grep -E "SCRIPT ERROR|Parse Error" /tmp/eg_import.log; exit 1; }
mkdir -p screenshots
rm -f screenshots/*.png
timeout 180 godot --path . --resolution 1080x1920 --rendering-driver opengl3 -- --shots="$PWD/screenshots" 2>&1 | grep -vE "ALSA|snd_|Evaluate error|Unknown PCM|audio_driver_alsa|All audio drivers|audio_server.cpp|V-Sync|set_use_vsync|OpenGL API|Godot Engine|^\s*$"
