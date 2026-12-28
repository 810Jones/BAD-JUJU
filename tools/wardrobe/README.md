# Fitting clothes to the survivors

Only needed to add or refit an item. The game does not use these files.

1. Download the packs named in `way/SOURCES.md` from files.makehumancommunity.org, plus the MPFB add-on from extensions.blender.org, and unzip each into its own folder, all inside one folder (`shirts01/`, `pants01/`, `mpfb/` and so on).
2. `pip install numpy scipy pillow`
3. Add or change a line in `items.py`.
4. From the repository root, run:

```
export MAKEHUMAN_PACKS=/path/to/that/folder
python3 tools/wardrobe/bake.py m
python3 tools/wardrobe/bake.py f
python3 tools/wardrobe/merge.py
godot --headless --path . --import
godot --headless --path . --script res://tests/wardrobe.gd
```

A texture that already exists is only rewritten by the man's bake. Set `WARDROBE_OUT` to try a bake in another folder.

Before using a new item, read the notice at the top of its `.mhclo` file as well as the pack page. Some items in CC0 packs carry AGPL or CC BY notices, and those are left out. The survivors have no body under their own clothes, so `skin.glb` fills in arms, legs and neck.
