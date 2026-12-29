# The map: how it is made, and what is left to dress

Brandonn's player map is now one continuous ground: Harim, the Burned Heights and the ravine
inside them, the pine forest, the jungle and the swamp. Shapes, heights and positions are done.
Dressing is not.

## Coordinates
Map point = `x` east, `z` south, height above the swamp, all in metres, the same numbers as
`way/layout.json`. World position = `PineForestBase.MAP_OFFSET + Vector3(x, height, z)`.
To place something: `Land.place("Naos")` for a named place, `Land.spot(Vector2(x, z))` for any
point. Both return a world position standing on the ground.

## How the ground is made
| File | What it does |
| --- | --- |
| `tools/map/plan.py` | Trails, streams, ponds, swamp islands and the map edge, traced from the picture |
| `tools/map/build.py` | Shapes the ground from those and `way/layout.json`, writes `way/map/`. About 15 s. Needs numpy, scipy, scikit-image |
| `tools/map/bake.gd` | Remakes `way/map/paths.res`, the surface people and infected walk on |
| `tools/map/preview.py` | Draws the result at the angle of the picture. Its paths point at `/tmp/w` |
| `way/land.gd`, `land.gdshader`, `land_water.gdshader` | Draw it, make it solid, answer questions about it |

The ground is 553 by 505 heights, one per metre. `land.json` lists every named place with its
position, height and the radius that is already level.

**After changing the ground, the trees or any solid prop, run the bake** or infected and trail
markers will walk through the new thing:

    XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://tools/map/bake.gd -- --bake-map

## Do not move
- Named places, the trails, the river and the heights. They match the picture to about two pixels.
- The start (`WRECK`), supply truck, camp, medical truck and `LAIR` in `way/farangi.gd`. The ravine
  floor is about 10 m either side of that line, so keep props within 8 m of it and leave a path.
- Story spots at the top of `scripts/story/forest_story.gd` and in its `TRUCK`, `HELI`, `PACK` and
  `NEST` lines, and the two stores in `way/west_valley.gd`.
- The gully under the west lip of the heights by Foggy Pass. It makes the pass the way down.
- The four shallow crossings: Rope Bridge (249, 251), Fallen Log (140, 252), (100, 270), (30, 345).
  The first two are waded until the bridge and the log are placed.

## Where things went
| Place | Now holds |
| --- | --- |
| Ravine floor | Start, evacuation camp, both searchable trucks, Jones's bunker |
| Pir (296, 196) | Top of the mine lift |
| Oplo (296, 146) | Gun trailer |
| Pyrgos (284, 40) | Radio tower and the last stand |
| Shaar (58, 74), Dendro (94, 218) | The two clothing stores |
| Fylakas (278, 296) | Camp, generator, where people wake up |
| Telos (386, 308), Campsite 1 (262, 352) | Chapter 6 trucks |
| Ptosi (160, 105) | Helicopter |
| Horvot (182, 340) | Salvage boards |
| Above Bolan (332, 424) | Army survey sign |
| School (62, 398) | The school. It is not on the picture; it stands at the jungle's edge beside the swamp, with a waist-deep channel from its bank to the swamp at (20, 408) |

## Needs dressing
Level and empty: Naos temple, Kfar stilt village, Vythos, Xylo logging camp, Horvot ruins, Livadi
meadow, Agam boathouse, both campsites, the Telos parking lot, the ranger station building, the
rope bridge, the fallen log, the ten benches (`bench_view` in `land.json` says which way each one
looks), rocks, undergrowth, flowers and falls spray. Trees are the models already in the game,
scattered by region from `way/map/trees.bin`.

The earlier dressing of the smaller map (falls banks, meadow, jetty, undergrowth) was tied to
ground that no longer exists, so it was taken out. It is all in commit `2003f5f`: `way/harim.gd`,
`way/mapal.gd`, `way/park_habitats.gd`, `scripts/map/pine_forest_base.gd`. The models are still here.

## The swamp
It can be walked now, knee deep between the islands. Brandonn's plan is that draining the school
reveals it. `SWAMP_NEEDS_SCHOOL` at the top of `way/land.gd` shuts it until `run.school_passed` is
set; nothing sets that yet, so it stays `false` until the drain is built. The seven story steps in
draft pull request 3 use the old marsh and have to be moved here.

## Checks
All need `XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX)`.
- `tests/walk_map.gd` walks a player to every named place and pushes them at the edges
- `tests/farangi.gd`, `tests/clothing_stores.gd`, `tests/story_playthrough.gd`
- `tests/landscape_views.gd` takes pictures; `-- above` is the whole map
- `tests/draw_load.gd` counts what is drawn on phone settings
