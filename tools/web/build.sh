#!/bin/bash
# Builds the browser version in a scratch copy, so the project's own import files stay as they are.
#   tools/web/build.sh OUT_DIR [release|debug]
# Makes two data packs: desktop.pck for computers and phone.pck for phones and tablets, which use a
# different kind of compressed picture. The page picks the right one. Needs godot 4.7 and its web
# export templates. Set SCRATCH to a dedicated local build cache for repeat exports.
set -euo pipefail
src=$(cd "$(dirname "$0")/../.." && pwd)
out=$(mkdir -p "$1" && cd "$1" && pwd)
kind=${2:-release}
# Keep temporary imports on the output volume. On Linux /tmp can be RAM-backed.
copy_paths=()
if [[ -n ${SCRATCH:-} ]]; then
	mkdir -p "$SCRATCH"
	cache=$(cd "$SCRATCH" && pwd)
	if [[ "$cache" == "$src" || "$cache" == "$src/"* ]]; then
		echo "SCRATCH must be outside the source project" >&2
		exit 2
	fi
	# Separate cache generations on added or deleted paths, changed assets
	# and engine upgrades. Never merge a stale file into a new release.
	exec 9>"$cache/.export.lock"
	flock -n 9 || { echo "Web build cache is busy" >&2; exit 2; }
	key=$(cd "$src" && {
		git ls-files -z -- .
		git ls-files -z -- . ':!scripts/*.gd' ':!tests/*.gd' ':!way/*.gd' | xargs -0 sha256sum
		godot --version
		sha256sum tools/web/shrink.py
	} | sha256sum | cut -d' ' -f1)
	work="$cache/project-$key"
	mkdir -p "$work"
	# Replacing even identical .import sidecars forces a scene reimport.
	# A warm generation already contains these assets and their Godot metadata.
	if [[ -f "$cache/$key.ready" && -d "$work/.godot/imported" ]]; then
		copy_paths=('scripts/*.gd' 'tests/*.gd' 'way/*.gd' export_presets.cfg)
		echo "Reusing imported assets"
	fi
else
	work=$(mktemp -d "$out/.godot-export.XXXXXXXX")
	trap 'python3 -I -c "import shutil, sys; shutil.rmtree(sys.argv[1])" "$work"' EXIT
fi
log="$out/export.log"
(cd "$src" && git ls-files -z -- "${copy_paths[@]}" | tar --null -T - -cf -) | tar -xf - -C "$work"
# Apply import settings before the first scan. All texture sidecars are tracked.
if (( ! ${#copy_paths[@]} )); then python3 -I "$src/tools/web/shrink.py" "$work"; fi
godot --headless --import --path "$work" > "$log" 2>&1
preset=$work/export_presets.cfg
for pack in phone desktop; do
	if [ $pack = phone ]; then d=false m=true; else d=true m=false; fi
	sed -i "s/for_desktop=.*/for_desktop=$d/; s/for_mobile=.*/for_mobile=$m/" "$preset"
	if [ $pack = phone ]; then
		godot --headless --path "$work" --export-pack Web "$out/phone.pck" >> "$log" 2>&1
	else
		godot --headless --path "$work" --export-$kind Web "$out/index.html" >> "$log" 2>&1
		mv "$out/index.pck" "$out/desktop.pck"
	fi
done
python3 -IB "$src/tools/web/compact.py" "$out"
if [[ -n ${SCRATCH:-} ]]; then touch "$cache/$key.ready"; fi
ls -l "$out"
