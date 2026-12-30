#!/bin/bash
# Runs the game's tests and says plainly which passed. GitHub runs this on every upload.
#   tools/check.sh          the quick tests
#   tools/check.sh full     the whole story and every rock, before a version goes live
# Needs godot 4.7 on the PATH (or GODOT=/path/to/godot) and an imported project:
#   godot --headless --import --path .
# Set JOBS to change how many run at once, and LOGS to choose where the logs go.
set -u
export ROOT=$(cd "$(dirname "$0")/.." && pwd)
export GODOT=${GODOT:-godot}
export LOGS=${LOGS:-$(mktemp -d)}
mkdir -p "$LOGS"
# Each line: most seconds allowed, test, then what the test itself is told.
if [ "${1:-quick}" = full ]; then
	list='1500 story_playthrough
1500 rock_traps --part=0
1500 rock_traps --part=1
1500 rock_traps --part=2
1500 rock_traps --part=3'
else
	list='180 clothing_stores
180 farangi
180 player_moves
420 walk_map
180 lake_access
180 temple_access
180 play_hud
180 wardrobe
180 lab_walk
180 swamp
180 park_loot
180 outings
180 recovery
180 roamer_hearing
180 trading
180 return_trip
180 watch_handoff'
fi

one() {
	local limit=$1 name=$2 part=${3:-}
	local log=$LOGS/$name${part:+-${part#--part=}}.log
	local start=$SECONDS code why=
	: > "$log"
	# Some tests write a save and refuse to run outside a folder with this name.
	XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX) timeout "$limit" stdbuf -oL "$GODOT" --headless --fixed-fps 60 \
		--path "$ROOT" --script "res://tests/$name.gd" ${part:+-- "$part"} > "$log" 2>&1 &
	local pid=$!
	# A broken script leaves the game waiting for ever, so stop at the first script error.
	while kill -0 $pid 2>/dev/null; do
		if grep -q 'SCRIPT ERROR' "$log"; then sleep 1; kill $pid 2>/dev/null; break; fi
		sleep 1
	done
	wait $pid 2>/dev/null
	code=$?
	[ $code = 124 ] && why="took longer than $limit seconds"
	[ $code != 0 ] && [ -z "$why" ] && why="stopped with code $code"
	# A test can finish happily while a script it used was broken.
	grep -q 'SCRIPT ERROR' "$log" && why="script error"
	if [ -z "$why" ]; then
		echo "ok    $name $part ($((SECONDS - start))s)"
	else
		printf 'FAIL  %s %s (%ss): %s\n%s\n' "$name" "$part" $((SECONDS - start)) "$why" \
			"$(grep -E -A3 'SCRIPT ERROR|^FAIL|^ERROR' "$log" | grep -v 'leaked at exit' | head -30 | sed 's/^/      /')"
		return 1
	fi
}
export -f one

if echo "$list" | xargs -P "${JOBS:-2}" -L1 bash -c 'one "$@"' _; then
	echo "Everything passed. Logs: $LOGS"
else
	echo "Something failed. Logs: $LOGS"
	exit 1
fi
