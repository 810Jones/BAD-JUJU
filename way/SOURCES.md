# The Way Through asset register

## Used locally

- [Wooden Garage v2](https://tevy.dev/models/garage), Tevy, CC0 1.0. Complete LOD0 ranger equipment depot with the source door raised, three decoded textures and a uniform 1.15 scale.

- [Twin-Engine Utility Helicopter v1](https://tevy.dev/models/utility-helicopter), Tevy, CC0 1.0. Complete LOD1 model with three decoded source maps at Ptosi. The summit uses the existing [Radio Mast Camp](https://tevy.dev/models/radio-mast-camp) with the original shelter, radio and generator.

- [Burnt-Out Sedan v1](https://tevy.dev/models/wrecked-sedan), Tevy, CC0 1.0. Complete LOD1 model and three decoded source maps at Road’s End.

- [Ruined Colonnade v1](https://tevy.dev/models/ruined-colonnade), Tevy, CC0 1.0. Complete LOD0 asset replaces the assembled above-ground temple. Original geometry and seven textures decoded for Godot. Scaled uniformly to fit the clearing, with a weathering tint.

- [Frontier Notice Board v1](https://tevy.dev/models/frontier-notice-board), Tevy, CC0 1.0. Complete LOD0 model replaces the four assembled park sign structures. All eleven source textures decoded from KTX2 to PNG, mesh compression decoded with glTF Transform. Location names remain game text.

- [Falu Red Boathouse v2](https://tevy.dev/models/boathouse), Tevy, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Mirror Lake uses the complete [LOD0 source](https://tevy.dev/models/boathouse/v2/lod0.glb). Meshopt and quantization were decoded with glTF Transform. The three original KTX2 textures were decoded to PNG with Basis Universal.

- [3TD Starter Pack 1](https://opengameart.org/content/3td-starter-pack-1), Ron Kapaun / 3TD Studios, CC0. Old Logging Camp uses the original windmill and broken wagon in assets/env/3td with their supplied textures and a local weathering tint.

- [Outhouse v2](https://tevy.dev/models/outhouse), Tevy, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Both camps use the complete [LOD0 source](https://tevy.dev/models/outhouse/v2/lod0.glb). Meshopt and quantization decoded with glTF Transform, original KTX2 textures decoded to PNG with Basis Universal, tinted in engine.

- [Terrain 002](https://ambientcg.com/view?id=Terrain002), ambientCG, CC0. The 1K OBJ was reduced to 73,257 faces in Blender. Harim uses the original summit at the proposed tower coordinates. Park and mountain share a walkable boundary in the foothills.
- [Pine Forest](https://polyhaven.com/), Poly Haven, CC0. The existing project import supplies park terrain, river, stone and plants. The close pine, fir and shrub are simplified copies of the original models. See the Poly Haven manifest under assets/env/polyhaven.
- [Wooden Crate 01](https://polyhaven.com/a/wooden_crate_01), Poly Haven, CC0. Used for supplies and dropped gear.

- [Tropical Environment Pack v2.0](https://opengameart.org/content/3td-tropical-environment-pack-v20), Ron Kapaun / 3TD, CC0. Converted the original Collada assets to glTF, relinked original textures and selected one detail level per asset. Cecropia, bamboo, banana, elephant ear and fern are in the forest. The covered jetty is on the west shore of Mirror Lake. Hut and overhang are staged for placement.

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

## Opening terrain

[Loafbrr, Canyon Terrain Asset](https://opengameart.org/content/canyon-terrain-asset), CC0, Godot archive, asset_demo_2. Farangi uses the existing Terrain3D CanyonStorage.res height samples from x −89 through 40 and z −151 through −48. Converted to Wavefront OBJ at native sample spacing, scaled and oriented for the wreck and lair coordinates. The imported floor is locally leveled at the vehicle, camp and lair footprints. The rock cut material uses rock wall, trail and moss textures in place of the original CanyonGround maps. The Tevy cave entrance frames the blast door. No terrain add-on or scatter add-on is required at runtime.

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

## Survivor clothing, hair and accessories

Finished CC0 assets from the [MakeHuman community asset packs](https://static.makehumancommunity.org/assets/assetpacks.html). Both the pack listing and the notice inside each item's own file say CC0; items where the two disagree were left out. Nothing was modelled for the game. Each item was carried from the MakeHuman body onto the man's and woman's existing skeletons, moved clear of the body and the other layers, and given smaller WebP textures. The camisole, bob, army helmet and motorcycle helmet have fewer triangles than the originals. The bare skin that shows under short clothes is the CC0 MakeHuman body from makehuman_system_assets, coloured from each survivor's own skin texture. The scripts are in `tools/wardrobe`.

| In game | Source item | Author | Pack |
| --- | --- | --- | --- |
| T-shirt | elvs_crude_t-shirt_male | Makehuman edited by Elvaerwyn | [shirts01](https://static.makehumancommunity.org/assets/assetpacks/shirts01.html) |
| Pocket T-shirt | male_casualsuit06 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Knit sweater | toigo_fisherman_sweater | MRT (toigo) | [shirts01](https://static.makehumancommunity.org/assets/assetpacks/shirts01.html) |
| Striped shirt | male_casualsuit03 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Field jacket | male_casualsuit05 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Suit jacket | male_elegantsuit01 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Chainmail tunic | rehmanpolanski_viking_tunic | Rehman Polanski | [suits02](https://static.makehumancommunity.org/assets/assetpacks/suits02.html) |
| Tank top | toigo_keyhole_tank_top | MRT (toigo) | [shirts01](https://static.makehumancommunity.org/assets/assetpacks/shirts01.html) |
| Camisole | toigo_camisole_top | MRT (toigo) | [shirts01](https://static.makehumancommunity.org/assets/assetpacks/shirts01.html) |
| Overalls | male_worksuit01 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Jeans | male_casualsuit02 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Cargo pants | cortu_cargo_pants | Cortu Johnstone | [pants01](https://static.makehumancommunity.org/assets/assetpacks/pants01.html) |
| Wool pants | toigo_wool_pants | MRT (toigo) | [pants01](https://static.makehumancommunity.org/assets/assetpacks/pants01.html) |
| Canvas pants | rehmanpolanski_viking_pants | Rehman Polanski | [suits02](https://static.makehumancommunity.org/assets/assetpacks/suits02.html) |
| Leggings | female_sportsuit01 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Denim shorts | cortu_jeans_shorts | Cortu Johnstone | [pants01](https://static.makehumancommunity.org/assets/assetpacks/pants01.html) |
| Brown shoes | shoes01 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Camo sneakers | shoes02 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Black shoes | shoes04 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Trainers | shoes05 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Blue sneakers | shoes06 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Ankle boots | toigo_ankle_boots_male | MRT (toigo) | [shoes01](https://static.makehumancommunity.org/assets/assetpacks/shoes01.html) |
| Short | short02 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Crop | short01 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Swept | short03 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Slick | short04 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Bob | bob01 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Long | long01 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Ponytail | ponytail01 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Braid | braid01 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Afro | afro01 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Full beard | rehmanpolanski_beard_viking | Rehman Polanski | [bodyparts05](https://static.makehumancommunity.org/assets/assetpacks/bodyparts05.html) |
| Moustache | rehmanpolanski_moustache_viking | Rehman Polanski | [bodyparts05](https://static.makehumancommunity.org/assets/assetpacks/bodyparts05.html) |
| Fedora | fedora01 | MakeHuman team | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |
| Army helmet | mrgreaterthan_m1_helmet | MrGreaterThan | [hats02](https://static.makehumancommunity.org/assets/assetpacks/hats02.html) |
| Motorcycle helmet | culturalibre_motorcycle_helmet | culturalibre | [hats02](https://static.makehumancommunity.org/assets/assetpacks/hats02.html) |
| Bucket hat | aethelraed_unraed_cloche_hat | AEthelraed_Unraed | [hats01](https://static.makehumancommunity.org/assets/assetpacks/hats01.html) |
| Santa hat | joepal_xmas_cap | Joel Palmius | [hats01](https://static.makehumancommunity.org/assets/assetpacks/hats01.html) |
| Black frames | spamrakuen_tbm_glasses_frames_01 | spamrakuen | [glasses01](https://static.makehumancommunity.org/assets/assetpacks/glasses01.html) |
| Round shades | toigo_round_glasses_leopard | MRT (toigo) | [glasses01](https://static.makehumancommunity.org/assets/assetpacks/glasses01.html) |
| Gloves | toigo_gloves_short | MRT (toigo) | [gloves01](https://static.makehumancommunity.org/assets/assetpacks/gloves01.html) |
| Long gloves | toigo_gloves_medium | MRT (toigo) | [gloves01](https://static.makehumancommunity.org/assets/assetpacks/gloves01.html) |
| Medical mask | joepal_medical_mouth_protection | Joel Palmius | [masks01](https://static.makehumancommunity.org/assets/assetpacks/masks01.html) |

## Clothing stores (the west valley)

| In the game | Source | Author | License |
| --- | --- | --- | --- |
| `clan/thatched_shack.glb`, the tree people's store | [Old Medieval House](https://opengameart.org/content/old-medieval-house) | Spiral | CC0 |
| `clan/clan_tree.glb`, the Mother Tree and the trees around the clan | [Amazon Inspired Tree](https://opengameart.org/content/amazon-inspired-tree), the "BigTree" file | FabinhoSC | CC0 |

Both are the finished models, exported to GLB with textures at 1024 pixels. The Gate House is the game's own cottage. The ground is the existing mountain mesh. `way/west_valley.gd` levels two spots on it and paints the trail.

## Burned Heights ground cover

The project’s Poly Haven Pine Forest import supplies the fallen trunk and rock scans in `assets/env/polyhaven/glb/dead_tree_lod1.glb` and `rock_b_lod1.glb`. The plateau reuses these CC0 meshes with darker materials, varied orientation and scale. The contact shapes use the imported geometry.

## Harim and western valley

Harim keeps ambientCG Terrain 002 and the project's Poly Haven Pine Forest surfaces. The mountain uses the supplied rocky trail, mossy rock and forest ground textures with the original pine, fir, rock, fern and grass models. The lower faces of Loafbrr's platform are fitted to the slopes. The valley reuses Pine Forest roots, shrubs and the existing CC0 fern_02 and nettle_plant imports. No new artwork is required.

## Livadi, dry creek and Mirror Lake

[Poly Haven Grass Ground](https://polyhaven.com/a/grass_ground) and [Cracked Dry Riverbed](https://polyhaven.com/a/mud_cracked_dry_riverbed_002) supply the 1K diffuse and OpenGL normal maps in `way/soil`. The downloads match the checksums in Poly Haven's asset API. [CC0 license](https://polyhaven.com/license).

The existing [3TD Starter Pack 1](https://opengameart.org/content/3td-starter-pack-1) by Ron Kapaun supplies the prairie flowers, field grass and stones, as credited in the project. Poly Haven's imported trunk, tree stump, roots, forest grass and ferns supply the rest. Mirror Lake uses the project's Pine Forest river mesh and terrain, widened together at the bend. Its reflections sample the same imported sky panorama as Harim.

## Mapal and the overlook

The cascade uses the western reach of Poly Haven's existing Pine Forest river mesh. The reach is rotated, stretched through the lower bend and fitted to ambientCG Terrain 002. The imported mountain vertices supply both the visible bed and the ground collision. Poly Haven rock scans, roots, ferns and mossy rock maps dress the banks. The moving whitewater uses the luminance of Kenney's CC0 Particle Pack smoke_04. These are the same sources linked above.

## Places on the full map

`way/places.gd` sets these down. Everything is CC0.

- [Wooden Bridge](https://opengameart.org/content/wooden-bridge-0), OpenGameArt, CC0. The rope bridge, `way/places/rope_bridge.obj`, unchanged.
- [Low Poly Camping Assets](https://opengameart.org/content/low-poly-camping-assets), OpenGameArt, CC0. The tent. Its canvas colours are faded in the game.
- Montaigle ruins from Poly Haven's Pine Forest, CC0. `way/places/ruin_wall.glb` is `montaigle_ruins_01.obj` reduced from 29,342 to 11,149 triangles with gltfpack.
- Poly Haven stools, fire pit, crates, trunks and stumps, the 3TD jetty, flowers and rocks, and the weathered bench, barrier, dumpster and pallet were already in the project.

## Continuous landscape materials and vegetation

- Poly Haven, [Snow 02](https://polyhaven.com/a/snow_02) and [Burned Ground 01](https://polyhaven.com/a/burned_ground_01), [CC0](https://polyhaven.com/license). The files in `way/soil/` are the publisher's 1K JPG diffuse and OpenGL normal maps. Harim blends snow into exposed rock by slope. The burn scar blends ash into the trail above the ravine.
- The ravine ledges use the existing Pine Forest rock scans and the same rock wall color and normal maps as the surrounding cliff. Young firs use the existing `assets/env/trees/fir_b` model and its matching distant image. The tree positions and navigation bake are deterministic.
- Bank and school vegetation reuse the existing Poly Haven ferns and roots, 3TD field grass, stones, elephant ears and tropical ferns. The timber surfaces use the original 3TD hut and jetty textures with lower reflectivity. The school retains the Tevy model and textures.
- The Fallen Bird keeps its original helicopter geometry. Worn paint and metal use the existing ambientCG Metal032 diffuse and normal maps. The bare trees in the burn and swamp retain the fir model's original bark and branch geometry with the leaf surface omitted.
