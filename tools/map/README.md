# The map: how it is made and where everything is

Brandonn's player map is now one continuous ground: Harim, the Burned Heights and the ravine
inside them, the pine forest, the jungle and the swamp. Ground, places and
story are all in and can be walked and played from start to end.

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
  The bridge and the log cross the first two; the fords beside them stay open.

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

## The places
| Where | What stands there | Code |
|---|---|---|
| Naos | The temple ruin above ground, seven rings on its floor. Its stairs down are walled over | `Places._temple` |
| Fylakas | Ranger cabin you can walk into, facing the camp | `_ranger_station` |
| Telos | Cracked parking lot, wrecks, barriers at the road's end | `_parking_lot` |
| Horvot | Broken stone walls around an open court with the salvage | `_ruins` |
| Livadi | Flower drifts in tall grass | `_meadow` |
| Agam | Cabin, roofed jetty and rowing boats | `_boathouse` |
| Xylo | Cabin, log stacks, stumps, workbench | `_logging_camp` |
| Campsites | Tents, fire pit, stools, supplies | `_campsite` |
| Rope Bridge, Fallen Log | Both can be crossed; the ford beside each still works | `_bridge`, `_fallen_log` |
| Benches | One at each spot in `bench_view` in `land.json` | `_benches` |
| Kfar, Vythos and the rest of the swamp | Stilt village, survey truck, drum island, the Drowned End | `way/marsh.gd` |

`way/places.gd` holds the first eleven rows and scatters rocks, plants and falls spray. `way/set_piece.gd`
has the shared tools for setting models down. `CLEAR` in both files keeps trees and plants out of the
places. Anything solid that moves needs `tools/map/bake.gd` run again.

## The swamp
Shut until the school is finished: `SWAMP_NEEDS_SCHOOL` in `way/land.gd` checks `run.school_passed`.
On the school's third level down the valve drains the flooded rooms to the waist
(`way/school_drain.gd`), and the storm drain leads out to the swamp at (25, 407). The seven story steps
are in `way/marsh_story.gd`. The game ends after the last one.

## Checks
All need `XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX)`.
- `tests/walk_map.gd` walks a player to every named place, into every cabin, checks every crate, and pushes them at the edges
- `tests/swamp.gd` is the way in through the drain, saving and waking up there
- `tests/farangi.gd`, `tests/clothing_stores.gd`, `tests/story_playthrough.gd`
- `tests/landscape_views.gd` takes pictures; `-- above` is the whole map
- `tests/draw_load.gd` counts what is drawn on phone settings

### Landscape verification

The tree records in `way/map/trees.bin` seed a second, shorter fir layer in `Land._young_firs`. Changes to its placement or trunk sizes require a navigation bake. Its near and far models share one position and height. The scattered ground cover in `Places` and `Marsh` stays out of navigation. The ravine ledges sit on the steep region between the canyon floor and the rim.

Use the isolated storage and landscape camera instructions in `tests/landscape_views.gd`. Compare `start ravine lair` for cut walls and rock contact, `heights pass summit shelf` for ash and snow, `bridge at_woods at_camp1 at_meadow` for understory and trail clearance, and `lake village school landing` for reflections and ground cover at the waterline. The camera sets its own light and fog. Inspect day and night separately during play.
