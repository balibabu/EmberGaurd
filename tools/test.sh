#!/bin/bash
cd "$(dirname "$0")/.."
godot --headless --path . --import >/tmp/eg_import.log 2>&1 || { cat /tmp/eg_import.log; exit 1; }
if grep -qE "SCRIPT ERROR|Parse Error" /tmp/eg_import.log; then grep -E "SCRIPT ERROR|Parse Error|\[37m" /tmp/eg_import.log; exit 1; fi
godot --headless --path . -- --autotest 2>&1 | grep -vE "ALSA|snd_|Evaluate error|Unknown PCM|audio_driver_alsa|All audio drivers|audio_server.cpp|ERR_CANT_OPEN|status < 0|init_output_device|^\s*$|Godot Engine"
exit ${PIPESTATUS[0]}
