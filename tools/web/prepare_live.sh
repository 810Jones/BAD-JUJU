#!/usr/bin/env bash
# Build a verified static release in a clean copy of an imported project.
# Arguments are imported project directory, empty output path, version.
set -euo pipefail
src=$(git rev-parse --show-toplevel)
cd "$src"
base=$(realpath "$1")
out=$(realpath -m "$2")
version=$3
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ && -d "$base/.godot/imported" ]]
mkdir "$out"
work=$out/warm
mkdir "$out/raw"
cp -a --reflink=auto "$base" "$work"
git ls-files -z -- '*.gd' way/map/paths.res credits.json export_presets.cfg |tar --null -T - -cf - |tar -xf - -C "$work"
export XDG_CACHE_HOME="$out/cache" XDG_CONFIG_HOME="$out/config"
python3 -I tools/web/shrink.py "$work"
godot --headless --import --path "$work" >"$out/export.log" 2>&1
for pack in phone desktop; do
 if [[ "$pack" == phone ]]; then d=false; m=true; else d=true; m=false; fi
 sed -i "s/for_desktop=.*/for_desktop=$d/;s/for_mobile=.*/for_mobile=$m/" "$work/export_presets.cfg"
 if [[ "$pack" == phone ]]; then
  godot --headless --path "$work" --export-pack Web "$out/raw/phone.pck" >>"$out/export.log" 2>&1
 else
  godot --headless --path "$work" --export-release Web "$out/raw/index.html" >>"$out/export.log" 2>&1
  mv "$out/raw/index.pck" "$out/raw/desktop.pck"
 fi
done
python3 -IB tools/web/compact.py "$out/raw"
python3 -IB tools/web/pack.py "$out/raw" "$out/site" "$version"
python3 -I tools/web/verify.py "$out/raw" "$out/site" >"$out/release.sha256"
node tools/web/download_test.cjs "$out/raw" "$out/site"
