#!/bin/bash
# Parse-check, then run the game on a hidden workspace: tools/check.sh <output folder> <seconds> [game arguments]
out=$1; limit=$2; shift 2
cd "$(dirname "$0")/.." || exit 1
mkdir -p "$out"; rm -f "$out/run.log"
bad=$(timeout 60 godot --headless --import 2>&1 | grep -E 'Parse Error|SCRIPT ERROR|Compile Error' -A2)
[ -n "$bad" ] && { echo "$bad" | head -20; exit 1; }
cmd="timeout $limit godot --path $PWD --audio-driver Dummy --disable-vsync -- --quiet --shots=$out $* > $out/run.log 2>&1; echo finished exit=\$? >> $out/run.log"
printf '%s\n' "$cmd" > "$out/run.sh"
hyprctl dispatch "hl.dsp.exec_cmd('bash $out/run.sh', {workspace = 'special:ginti silent'})" >/dev/null
for _ in $(seq $((limit * 2 + 6))); do grep -q '^finished' "$out/run.log" 2>/dev/null && break; grep -q 'SCRIPT ERROR' "$out/run.log" 2>/dev/null && { sleep 1; break; }; sleep 0.5; done
grep -E 'SHOT|TEST|MISSION|SCRIPT ERROR|at: .*res://|no wall|finished' "$out/run.log" | sort -u | head -60
