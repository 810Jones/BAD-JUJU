#!/bin/bash
# Builds the browser version in a scratch copy, so the project's own import files stay as they are.
#   tools/web/build.sh OUT_DIR [release|debug]
# Makes two data packs: desktop.pck for computers and phone.pck for phones and tablets, which use a
# different kind of compressed picture. The page picks the right one. Needs godot 4.7 and its web
# export templates. Set SCRATCH to reuse an earlier copy.
set -euo pipefail
src=$(cd "$(dirname "$0")/../.." && pwd)
out=$(mkdir -p "$1" && cd "$1" && pwd)
kind=${2:-release}
# Keep temporary imports on the output volume. On Linux /tmp can be RAM-backed.
if [[ -n ${SCRATCH:-} ]]; then
	mkdir -p "$SCRATCH"
	work=$(cd "$SCRATCH" && pwd)
else
	work=$(mktemp -d "$out/.godot-export.XXXXXXXX")
	trap 'python3 -I -c "import shutil, sys; shutil.rmtree(sys.argv[1])" "$work"' EXIT
fi
if [[ "$work" == "$src" ]]; then
	echo "SCRATCH must be separate from the source project" >&2
	exit 2
fi
log="$out/export.log"
(cd "$src" && git ls-files -z | tar --null -T - -cf -) | tar -xf - -C "$work"
[ -d "$work/.godot" ] || godot --headless --import --path "$work" > "$log" 2>&1
python3 -I "$src/tools/web/shrink.py" "$work"
godot --headless --import --path "$work" >> "$log" 2>&1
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
python3 -I "$src/tools/web/compact.py" "$out"
ls -l "$out"
