#!/bin/bash
# tools/run.sh maps            Karten neu bauen
# tools/run.sh shots|play …    Testläufe mit Bildern in /tmp/shots
cd "$(dirname "$0")/../godot"
if [ "$1" = maps ]; then python3 ../tools/maps/build.py && timeout 120 godot --headless -- --bot maps > /tmp/run.log 2>&1
else timeout ${T:-200} xvfb-run -a -s "-screen 0 1280x800x24" godot --rendering-driver opengl3 --audio-driver Dummy "${@:2}" -- --bot $1 > /tmp/run.log 2>&1; fi
grep -vE "^$|Godot Engine|OpenGL API|backtrace|^ +\[[0-9]" /tmp/run.log | sort | uniq -c | sort -rn | head -${N:-25}
