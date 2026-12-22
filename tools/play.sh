#!/bin/bash
cd "$(dirname "$0")/../godot"; timeout ${T:-280} godot --headless --fixed-fps 30 --audio-driver Dummy -- --bot play > /tmp/play.log 2>&1
grep -vE "^$|Godot Engine|backtrace" /tmp/play.log | uniq | grep -vE "^ +(at:|\[)" | head -${N:-400}
