#!/bin/bash
# Builds the browser version in a scratch copy, so the project's own import files stay as they are.
#   tools/web/build.sh OUT_DIR [release|debug]
# Makes two data packs: desktop.pck for computers and phone.pck for phones and tablets, which use a
# different kind of compressed picture. The page picks the right one. Needs godot 4.7 and its web
# export templates. Set SCRATCH to reuse an earlier copy.
set -eu
src=$(cd "$(dirname "$0")/../.." && pwd)
out=$(mkdir -p "$1" && cd "$1" && pwd)
kind=${2:-release}
work=${SCRATCH:-$(mktemp -d)}
mkdir -p "$work"
(cd "$src" && git ls-files -z | tar --null -T - -cf -) | tar -xf - -C "$work"
[ -d "$work/.godot" ] || godot --headless --import --path "$work" > "$work.log" 2>&1
python3 -I "$src/tools/web/shrink.py" "$work"
godot --headless --import --path "$work" >> "$work.log" 2>&1
preset=$work/export_presets.cfg
for pack in phone desktop; do
	if [ $pack = phone ]; then d=false m=true; else d=true m=false; fi
	sed -i "s/for_desktop=.*/for_desktop=$d/; s/for_mobile=.*/for_mobile=$m/" "$preset"
	if [ $pack = phone ]; then
		godot --headless --path "$work" --export-pack Web "$out/phone.pck" >> "$work.log" 2>&1
	else
		godot --headless --path "$work" --export-$kind Web "$out/index.html" >> "$work.log" 2>&1
		mv "$out/index.pck" "$out/desktop.pck"
	fi
done
python3 -I "$src/tools/web/compact.py" "$out"
ls -l "$out"
