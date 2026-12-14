#!/usr/bin/env bash
# Runs every test as fast as the computer can (--fixed-fps: game seconds, not real ones). From the project folder:
#   bash tests/run_all.sh "C:/path/to/Godot_console.exe"
for f in tests/test_*.gd; do
  fast="--fixed-fps 60"
  [ "$f" = tests/test_camera.gd ] && fast=""   # it measures the camera from one drawn frame to the next
  out=$(timeout 900 "$1" --headless --path . $fast --script "res://$f" 2>&1); code=$?
  echo "$f exit=$code fail=$(grep -c '^FAIL' <<<"$out") errors=$(grep -c 'SCRIPT ERROR' <<<"$out")"
  grep -E '^FAIL|SCRIPT ERROR' -A1 <<<"$out" | head -8
done
