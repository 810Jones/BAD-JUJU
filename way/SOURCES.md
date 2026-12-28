# The Way Through asset register

## Used locally

- [Terrain 002](https://ambientcg.com/view?id=Terrain002), ambientCG, CC0. The 1K OBJ was reduced to 73,257 faces in Blender. Harim uses the original summit at the proposed tower coordinates. Park and mountain share a walkable boundary in the foothills.
- [Pine Forest](https://polyhaven.com/), Poly Haven, CC0. The existing project import supplies park terrain, river, stone and plants. The close pine, fir and shrub are simplified copies of the original models. See the Poly Haven manifest under assets/env/polyhaven.
- [Wooden Crate 01](https://polyhaven.com/a/wooden_crate_01), Poly Haven, CC0. Used for supplies and dropped gear.

- [Tropical Environment Pack v2.0](https://opengameart.org/content/3td-tropical-environment-pack-v20), Ron Kapaun / 3TD, CC0. Converted the original Collada assets to glTF, relinked original textures and selected one detail level per asset. Cecropia, bamboo, banana, elephant ear and fern are in the forest. Hut, jetty and overhang are staged for placement.

## PDF candidates

Checked publisher pages from Bad-Juju-Asset-Links.pdf. Selection does not imply a download or permission to redistribute under CC0. For attribution assets, show the creator, source, [license](https://creativecommons.org/licenses/by/4.0/) and changes in game credits before release.

| Model | Creator | Terms |
|---|---|---|
| [3td-tropical-environment-pack-v20](https://opengameart.org/content/3td-tropical-environment-pack-v20) | OpenGameArt | CC0 |
| [free-palm-treez-v3](https://opengameart.org/content/free-palm-treez-v3) | OpenGameArt | CC0 |
| [Crashed Abandoned Truck Game Ready](https://sketchfab.com/3d-models/crashed-abandoned-truck-game-ready-1e9afcb999814bcfa2ea27b22df14059) | Rashad Ibrahimli | CC BY 4.0 |
| [Fire Lookout Tower](https://sketchfab.com/3d-models/fire-lookout-tower-f7b4e5e0c64a4ec5a5331609c943ef2f) | k1llreal | CC BY 4.0 |
| [Helicopter Wreck](https://sketchfab.com/3d-models/helicopter-wreck-293277dd22814a5e95837d1299341e5e) | divertom80 | CC BY 4.0 |
| [National Park Visitors Center](https://sketchfab.com/3d-models/national-park-visitors-center-3f75b73c2a1b46e1b28c8afafd04726b) | novusod | CC BY 4.0 |
| [Repeater Radio Tower Updated](https://sketchfab.com/3d-models/repeater-radio-tower-updated-f17b20e7e13546efac44aff1f097ef25) | Veterock | CC BY 4.0 |
| [Waterton Lakes National Park Visitors Center](https://sketchfab.com/3d-models/waterton-lakes-national-park-visitors-center-93b88033c96841439bd13be0931264f3) | pcdawson | CC BY 4.0 |

## The marsh

No new downloads. The ground is the Poly Haven Pine Forest scan, mirrored along the park edge and flooded. The hut, jetty, overhang and tropical plants are from the Tropical Environment Pack above, the truck is Tevy's pickup wreck and the drums are Poly Haven barrel_03, all CC0. The water shader and lily pads come from the first swamp. way/marsh_seal.gdshader draws the seven rings.

## Opening terrain

[Loafbrr, Canyon Terrain Asset](https://opengameart.org/content/canyon-terrain-asset), CC0, Godot archive, asset_demo_2. Farangi uses the existing Terrain3D CanyonStorage.res height samples from x −89 through 40 and z −151 through −48. Converted to Wavefront OBJ at native sample spacing, scaled and oriented for the wreck and lair coordinates. CanyonGround diffuse and normal textures are from the same pack. No terrain add-on or scatter add-on is required at runtime.

## Farangi and Burned Heights

- [Canyon Terrain Asset](https://opengameart.org/content/canyon-terrain-asset), Loafbrr, CC0. Burned Heights uses the rock_platforms_2 scene scaled onto the mountain, with Poly Haven rocky trail maps. Collision comes from the supplied mesh. The dead trees are the existing Poly Haven forest import.
- [Mine elevator cage](https://grab3d.com/models/buildings/mine-elevator-cage/), Grab3D, CC0 1.0. Original GLB. The game animates the supplied car and rope pivots.
- Tevy, CC0 1.0. Original LOD0 GLBs converted for Godot by decoding meshopt geometry and Basis textures with glTF Transform and Basis Universal. Textures limited to 1024 pixels. [Burnt cab](https://tevy.dev/models/burnt-truck-cab), [pickup wreck](https://tevy.dev/models/wrecked-pickup), [campfire ring](https://tevy.dev/models/campfire-ring), [radio mast camp](https://tevy.dev/models/radio-mast-camp), [blast door](https://tevy.dev/models/cold-war-bunker-blast-door), [control room](https://tevy.dev/models/cold-war-bunker-control-room), [cave entrance](https://tevy.dev/models/cave-entrance).
- [Sci-Fi Reactor Room](https://tevy.dev/models/scifi-reactor-room), Tevy, CC0 1.0. Same glTF conversion as the other Tevy assets. Its two original raised catwalks, reactor, console, walls, stairs and ladder supply the three-level lab.

## Miklat furnishings

Tevy, CC0 1.0. Same LOD0 conversion as the other Tevy props. The supplied clock hands and safe hinges run in game. No separate texture pack required.

- [Salvage workbench](https://tevy.dev/models/salvage-workbench), [rumpled single bed](https://tevy.dev/models/rumpled-single-bed), [armchair](https://tevy.dev/models/armchair) and [wall clock](https://tevy.dev/models/wall-clock)
- [Specimen jars](https://tevy.dev/models/specimen-jar-shelf), [lab island](https://tevy.dev/models/lab-island-bench) and [double door safe](https://tevy.dev/models/double-door-office-safe)

Reactor hall changes for traversal include moving the supplied front wall outward, removing 118 triangles of railing across the east laboratory entrance, and using a collision hull fitted to the stair treads.

## Fire and ash

[Particle Pack](https://kenney.nl/assets/particle-pack), Kenney, CC0 1.0, downloaded from the [publisher’s OpenGameArt listing](https://opengameart.org/content/particle-pack-80-sprites). The fire, flame, smoke and dirt textures are unchanged. Sprite placement, tints, animation and drift are applied in Godot. Original license accompanies the textures.
