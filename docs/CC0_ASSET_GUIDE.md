# Bad Juju: free asset guide

A shopping list of free assets for the game. Compiled 28 December 2026.

**Status: nothing here has been downloaded, opened or added to the project.** Licences, triangle counts and contents come from web search listings, not from the pages themselves. Open each page and confirm before using anything.

## Rules

1. **Art direction is realistic.** Use the sections marked Realistic first. The low-poly section at the end is a fallback only.
2. **Only two licences are allowed.** CC0 / Public Domain needs no credit. CC BY (Sketchfab calls it "CC Attribution") needs a credit, which goes in `credits.json`.
3. **Skip everything else,** even if it is free: NonCommercial (NC), ShareAlike (SA), NoDerivatives (ND), Editorial, Sketchfab "Free Standard", custom licences, and any page where the licence is unclear. "Free" or "royalty free" alone is not enough.
4. Save a screenshot or PDF of the licence with each download. Mint.gg says its GLB files carry no licence information inside them.
5. Add an entry to `credits.json` for every asset added (asset, author, license, link). For CC BY, also say if we changed it, for example "CC BY 4.0, modified".
6. CC0 does not cover trademarks. Remove real car badges, brand names and logos.
7. Some sources are AI-generated or AI-assisted (noted below). Some stores require this to be disclosed, so pick a handmade or scanned model when there is one.

## Download these first

| # | Asset | Use in game | Link |
|---|---|---|---|
| 1 | Wrecked and rusty vehicles (Mint) | Replace the toy-style cars | [Post-apocalyptic set](https://mint.gg/free-3d-post-apocalyptic-models) |
| 2 | Military transport helicopter (Mint) | Replace the 732-triangle crashed helicopter | [Model page](https://mint.gg/free-3d-models/military-transport-helicopter) |
| 3 | Abandoned buildings (Mint) | Village, town and roadside structures | [Abandoned set](https://mint.gg/free-3d-abandoned-models) |
| 4 | Modular Wood Structures (loafbrr) | Lootable forest cabins: 260 pieces, 10 ready-made houses, Godot format | [Pack page](https://loafbrr.itch.io/modular-wood-structures) |
| 5 | 16 rigged zombies (Polyy.AI) | More zombie variety | [Pack page](https://polyyai.itch.io/3d-zombies-pack) |
| 6 | Vests, backpacks, hats (Mint) | Replace the placeholder boxes players wear | [Apparel](https://mint.gg/free-3d-models/collection/blank-apparel-and-clothing) |

**About Mint.gg:** its library is listed as CC0, with about 9,600 models. Most are around 19,000 triangles and 2-4 MB. Its fire station page says Mint generated that model, so treat the library as AI-generated unless a page says otherwise. Check the undersides, interiors and wheels before relying on a model. Models are static.

## Vehicles: Realistic

### Damaged and abandoned

| Vehicle | Triangles | Where |
|---|---|---|
| Wrecked Car | 18,758 | [Cars](https://mint.gg/free-3d-models/category/cars) |
| Rusty Abandoned Car | about 19,000 | [Post-apocalyptic](https://mint.gg/free-3d-post-apocalyptic-models) |
| Rusty Abandoned SUV | 18,678 | [Jeeps and SUVs](https://mint.gg/free-3d-jeep-models) |
| Rusty Old Pickup Truck | 19,028 | [Off-road and utility](https://mint.gg/free-3d-models/collection/off-road-and-utility-vehicles) |
| Other rusty or weathered pickups (21 pickups in the set) | not listed | [Pickups](https://mint.gg/free-3d-models/collection/pickup-trucks) |
| Rusty Old Van | 19,104 | [Trucks and vans](https://mint.gg/free-3d-models/collection/trucks-vans-and-commercial-vehicles) |
| Rusty Abandoned Bus | 19,766 | [Post-apocalyptic](https://mint.gg/free-3d-post-apocalyptic-models) |
| Post-Apocalyptic Armored Car | 19,160 | [Post-apocalyptic](https://mint.gg/free-3d-post-apocalyptic-models) |
| Demolition Derby Car | not listed | [Model page](https://mint.gg/free-3d-models/demolition-derby-car) |
| Muddy Off-Road 4x4 | 19,434 | [Off-road and 4x4](https://mint.gg/free-3d-models/collection/off-road-and-4x4-vehicles) |
| Covered Car (dusty fabric cover) | about 13,000 | [Poly Haven](https://polyhaven.com/a/covered_car) |
| Old Tyre (prop) | not listed | [Poly Haven](https://polyhaven.com/a/old_tyre) |

### Intact, to damage ourselves

| Vehicle | Notes | Where |
|---|---|---|
| Jeeps | 7 jeeps, 18,756-19,980 triangles | [Jeeps](https://mint.gg/free-3d-jeep-models) |
| Military Utility 4x4 | 19,980 triangles | [Military](https://mint.gg/free-3d-models/collection/military-and-tactical-assets) |
| Off-road vehicles | 108 models | [Off-road and 4x4](https://mint.gg/free-3d-models/collection/off-road-and-4x4-vehicles) |
| Vans, campers and buses | 79 models | [Vans and buses](https://mint.gg/free-3d-models/collection/vans-campers-buses) |
| Helicopters | 16 models, 18,818-19,942 triangles | [Helicopters](https://mint.gg/free-3d-models/collection/helicopters) |
| Attack helicopter | about 19,600-19,900 triangles | [Model page](https://mint.gg/free-3d-models/attack-helicopter) |
| Tandem-rotor cargo helicopter | about 19,600-19,900 triangles | [Model page](https://mint.gg/free-3d-models/tandem-rotor-cargo-helicopter) |
| Black Hawk style helicopter | about 25,000 polygons, Blender file | [BlendSwap](https://blendswap.com/blend/4383) |

**Not found as CC0:** a realistic helicopter that is already crashed, or a wrecked jeep. Plan: take an intact model, separate the rotor and tail in Blender, bend the body, and add rust and burn textures.

## Forest structures

Goal: most buildings should be lootable. There are two ways to get there.

### Way 1: build them with our own system (best for most buildings)

The game already makes lootable houses from floor plans. Each plan lists rooms, walls, doors, windows, furniture, loot spots and zombie hiding places. The `shack` and `cabin` plans in `scripts/env/env_plans.gd` are good ones to copy.

A new plan gives us an enterable building with working loot, at the right scale, with no download. Good candidates: ranger station, hunting cabin, park store, campground washroom, sawmill office, bunkhouse.

To make them look realistic, use CC0 wood textures from Poly Haven: [Raw Plank Wall](https://polyhaven.com/a/raw_plank_wall), [Weathered Brown Planks](https://polyhaven.com/a/weathered_brown_planks), [Brown Planks 04](https://polyhaven.com/a/brown_planks_04). Wall and floor materials are set in `scripts/buildings/building_materials.gd`.

For a fire lookout, `scripts/map/tower_station.gd` already builds a tower with stairs and a deck.

### Way 2: downloaded models

A downloaded building is only scenery until someone adds collision, a doorway players fit through, and loot spots. Allow time for that on each one.

**Enterable, or listed with an interior:**

| Asset | Author | Licence | Triangles | Notes |
|---|---|---|---|---|
| [Modular Wood Structures](https://loafbrr.itch.io/modular-wood-structures) | loafbrr | CC0 | 48,864 for the whole pack | **Best find.** 260 pieces plus 10 ready-made houses. Comes in Godot and GLB formats. Western frontier style, 1K textures |
| [Building Kit 3](https://loafbrr.itch.io/building-kit-3) | loafbrr | CC0 | not listed | 166 pieces with floors, ceilings and stairs |
| [Old Wooden Shed](https://sketchfab.com/3d-models/old-wooden-shed-761c0879b18041e1a42bc10de88d2228) | donnichols | CC BY | not listed | Listed as enterable, separate door |
| [Worn Shed](https://sketchfab.com/3d-models/worn-shed-pbr-game-ready-be6edd62e55a4f9a99da940fc164a5b9) | donnichols | CC BY | 2,100 | PBR, separate door. Interior not confirmed |
| [Log Cabin + Ruined Version](https://sketchfab.com/3d-models/log-cabin-ruined-version-f00cf20dcb394724a4f42221ca09b1b6) | Edmund 3D | CC BY | 87,600 | Intact and ruined pair, with items inside the intact one |
| [Log Cabin Interior](https://sketchfab.com/3d-models/log-cabin-interior-b53e349e8e0e4714b4a40c02e9a411c9) | ollimoisio | CC BY | not listed | Inside of a Finnish log cabin |
| [Log Cabin](https://sketchfab.com/3d-models/log-cabin-07363bec96644674baa5877b63268e50) | Luis Gustavo | CC BY | not listed | Simple interior |
| [Horror House modular kit](https://sketchfab.com/3d-models/modular-kit-horror-housev2-update-95ff4d6976954485bc1b2add71eecdeb) | Pieter Ferreira | CC BY | not listed | 62 pieces for houses and interiors |
| [Abandoned Building modular kit](https://sketchfab.com/3d-models/abandoned-building-modular-environment-kit-376aead6cd3d41bda715cbab99c440fa) | olegolegperepelica | CC BY | 1,900 | Rooms and corridors |
| [Furnished Abandoned House](https://sketchfab.com/3d-models/low-poly-furnished-abandoned-house-ab6c142e1c494c8e84dd82c852138501) | NeoKG | CC BY | 108,000 | Furnished rooms. Titled low-poly, so check the look |
| [Post-Apocalyptic House](https://sketchfab.com/3d-models/abandoned-post-apocalyptic-house-865820a9abe1484a95e7cd4da9ffbd15) | C01L3D | CC BY | 524,000 | Fully enterable survivor hideout. Must be reduced a lot. Author notes texture problems |
| [Caravan with interior](https://sketchfab.com/3d-models/realistic-caravan-caravelle-3d-model-90e7ba7a6b954fd5824c170bb0de8c98) | ARTEL_3D | CC BY | not listed | Clean, needs dirt and damage |
| [School Bus](https://sketchfab.com/3d-models/school-bus-9fd02ae207d340d08f00d28cf233982c) | Jay0123 | CC BY | 28,633 | Full interior. Clean, needs rust |
| [Shipping container with moving doors](https://sketchfab.com/3d-models/20ft-shipping-container-model-f95ba47208db4641aa3b9296ac957ef0) | CommieTommy | CC BY | not listed | Doors open. Good loot spot |
| [Wooden Outhouse](https://sketchfab.com/3d-models/wooden-outhouse-c7574e33980f40a3b694cd91c696507f) | Dreamwood Studio | CC BY | 1,700 | Interior included |

**Park and ranger:**

| Asset | Author | Licence | Triangles | Notes |
|---|---|---|---|---|
| [Fire lookout tower](https://sketchfab.com/3d-models/fire-lookout-tower-f7b4e5e0c64a4ec5a5331609c943ef2f) | k1llreal | CC BY | 7,100 | Made for a game. Interior not confirmed |
| [National Park Visitors Center](https://sketchfab.com/3d-models/national-park-visitors-center-3f75b73c2a1b46e1b28c8afafd04726b) | novusod | CC BY | not listed | Small rest-area building |
| [Waterton Lakes visitor centre](https://sketchfab.com/3d-models/waterton-lakes-national-park-visitors-center-93b88033c96841439bd13be0931264f3) | pcdawson | CC BY | not listed | Laser scan of a real one after a wildfire |
| [A Park Structure](https://sketchfab.com/3d-models/a-park-structure-c2ec82db2bf8450e93d9e59b691db417) | VertaScan | CC BY | not listed | Park pavilion scan |
| [Gazebo for the park](https://sketchfab.com/3d-models/gazebo-for-the-park-76b07068ed1c47798f51b609d303ace7) | smolaaa | CC BY | 14,000 | Picnic shelter |
| [Wooden Sign](https://sketchfab.com/3d-models/wooden-sign-256975ecc4a947a79ffe2a0e963e8bbd) | Carlos | CC BY | not listed | Realistic trail sign |
| [Hunting blind](https://sketchfab.com/3d-models/hunting-blind-4770d11522614c398936df090d829a70) | Piotr Lezanski | CC BY | not listed | Photo scan, background needs trimming |

**Cabins and barns, interior not confirmed:**

| Asset | Author | Licence | Triangles | Notes |
|---|---|---|---|---|
| [Scandinavian Log Cabin](https://sketchfab.com/3d-models/scandinavian-log-cabin-e89718f746484189902162a91ae0b504) | rivetech | CC BY | not listed | PBR, made for games |
| [Forest Cabin](https://sketchfab.com/3d-models/forest-cabin-game-ready-3d-environment-asset-6549da49369145cf852b2d4e7554b176) | Sampreeth Yadav | CC BY | not listed | PBR, made for games |
| [Wooden Log Cabin](https://sketchfab.com/3d-models/wooden-log-cabin-21bf3df011b147598cdb43fea839cef7) | donnichols | CC BY | not listed | PBR, separate door |
| [Old wooden barn](https://sketchfab.com/3d-models/old-wooden-barn-4887c7e3de244a9db3eb5b4974418b1b) | Elizabeth Watts | CC BY | 24,000 | Made for games |
| [Village shed](https://sketchfab.com/3d-models/village-shed-cd809f1bab2b4fa29f2e5b5f96637df2) | Scans Planet | CC BY | not listed | Photo scan |
| [Tree House](https://sketchfab.com/3d-models/tree-house-494788a17a7e4c6d9ea62b43e2730607) | Grigorii Ischenko | CC BY | 38,000 | High in the forest |

**Work and military:**

| Asset | Author | Licence | Triangles | Notes |
|---|---|---|---|---|
| [Old Sawmill](https://sketchfab.com/3d-models/old-sawmill-industrial-building-39e4cd568ce74dd3a58118d3a5b94471) | simple and extensive design | CC BY | 41,500 | PBR |
| [Sawmill in Trenta](https://sketchfab.com/3d-models/sawmill-in-trenta-slovenia-6c28f95f49d1480f923acb60ea18fc30) | fotogram | CC BY | 199,000 | Scan of a real wooden sawmill in a national park |
| [Mine entrance](https://sketchfab.com/3d-models/mine-entrance-4b5cb8b903754de4a3665b841090347b) | almarudjord | CC BY | 3,900 | Tagged low-poly |
| [Mine Entrance](https://sketchfab.com/3d-models/mine-entrance-d9302e6171db4db1875047241ba95387) | Jen S Abbott | CC BY | 11,100 | Check the art style |
| [Wooden Support Beam](https://sketchfab.com/3d-models/wooden-support-beam-93e44ade0d8548d3afcd5c2ce01203c8) | Cianon | CC BY | 172 | Repeat it to make a mine tunnel |
| [Old Bunker](https://sketchfab.com/3d-models/old-bunker-6e1dfcb207b34c6b9ffaa3c9f07125eb) | PionX | CC BY | not listed | Scan of a bunker entry, already cleaned up |
| [Bunker entrance](https://sketchfab.com/3d-models/bunker-entrance-99bd1d22370244b08488a607ffd8ddb6) | Scans Planet | CC BY | not listed | Photo scan |
| [Bunker LO36, outside only](https://sketchfab.com/3d-models/bunker-lo36-exterior-32fd5fba0fd94884a14e5ac6db202768) | matousekfoto | CC BY | not listed | Scan of a concrete pillbox |
| [Military Tent](https://sketchfab.com/3d-models/military-tent-d0d6d9a9f5ab4939932dd27bbaa5ca7d) | Khata | CC BY | 15,000 | PBR |
| [Small Military Base](https://sketchfab.com/3d-models/small-military-base-2c5bea48650c4f1b989bf716512daaf2) | Jungle Jim | CC BY | 25,000 | Tents and towers |
| [Guard Tower](https://sketchfab.com/3d-models/guard-tower-free-asset-963071f5fe404970a40b166bcee430b8) | Lex713 | CC BY | not listed | PBR, 2K textures |
| [Security Booth](https://sketchfab.com/3d-models/security-booth-cabina-de-seguridad-b15e6647ee434bcea57b2d965d3a1b30) | claudio | CC BY | not listed | Has a barrier. Park gate or checkpoint |
| [Repeater Radio Tower](https://sketchfab.com/3d-models/repeater-radio-tower-updated-f17b20e7e13546efac44aff1f097ef25) | Veterock | CC BY | 180,000 | Players can walk on it. Must be reduced |
| [Brick Substation](https://sketchfab.com/3d-models/brick-substation-7f9407d4c2e64df489ef4d9f33190f2a) | CommonSpence | CC BY | not listed | Small power building, 4K textures |
| [Plane crash](https://sketchfab.com/3d-models/plane-crash-by-a-brothel-in-nevada-9931703442a14a3db2cd53c368706c64) | Azad Balabanian | CC BY | not listed | Scan of a real wreck |
| [Abandoned Old Bus](https://sketchfab.com/3d-models/abandoned-old-bus-7acca98c959a4740b5aa8a42647dfc58) | dylanheyes | CC BY | 110,600 | Rusty |

**Ruins and creepy places:**

| Asset | Author | Licence | Triangles | Notes |
|---|---|---|---|---|
| [Forest house ruin](https://sketchfab.com/3d-models/forest-house-ruin-d19549af2c6c45638cedaa70f805414b) | matousekfoto | CC BY | not listed | Photo scan with three 8K textures. Must be reduced |
| [Collapsed Gothic Chapel Ruin](https://sketchfab.com/3d-models/collapsed-gothic-chapel-ruin-993a5bada2bd4f34846051f497eb38b3) | Pigcraft | CC BY | not listed | No roof, stone floor, ivy. Use the Sketchfab download, not the Fab one, which can have a different licence |
| [Abandoned chapel](https://sketchfab.com/3d-models/hapel-abandoned-objects-ff6ff22d970d4ee1a70da47f5527a014) | SKMT | CC BY | 272,000 | Must be reduced |
| [Ruined Church](https://sketchfab.com/3d-models/ruined-church-85968ae9da6941bea41614cedfcd3e11) | andreidrmb | CC BY | 330,000 | Drone scan. Must be reduced |
| [Tombstone](https://sketchfab.com/3d-models/cc0-tombstone-3990a38c91c5435f84bd2f8c05dfb189) | plaggy | CC0 | not listed | 4K PBR, for graveyards |
| [Old Forest Well](https://sketchfab.com/3d-models/old-forest-well-d1c0a5293ff94b5c8edd62cd4d1ef902) | Adam Glachan | CC BY | not listed | Made to suit a dense forest |
| [Stone Well](https://sketchfab.com/3d-models/stone-well-d142bc12e1264a67976bae0dba9c81fc) | ridgie_std | CC BY | not listed | 4K textures, realistic style |

**Checked and rejected (licence does not allow it, or is unclear):** Firewatch Tower by WhySoloco, Abandoned Chapel by GoldenCanaria, Ruined Medieval Church by Cryptic3D, Hunting tower by p.wb, Gatehouse by monkeypunk.studio, Forest Hut by ScanMe, Static Caravan by Lady Lion Studios (its textures have separate terms). Jurassic Park visitor centres are also out: the design belongs to a film studio.

**Still not found:** a ready-made realistic ranger station with an interior, a root cellar. Build these with Way 1.

## Structures: Realistic

| Structure | Triangles | Best area | Where |
|---|---|---|---|
| Abandoned House | 19,056 | Village, forest | [Abandoned](https://mint.gg/free-3d-abandoned-models) |
| Ruined House | 19,020 | Village | [Abandoned](https://mint.gg/free-3d-abandoned-models) |
| Destroyed Building Ruins | 19,238 | Town | [Abandoned](https://mint.gg/free-3d-abandoned-models) |
| Abandoned Apartment Building | not listed | Town | [Abandoned](https://mint.gg/free-3d-abandoned-models) |
| Abandoned Mansion | not listed | Forest edge | [Abandoned](https://mint.gg/free-3d-abandoned-models) |
| Abandoned Gas Station | 18,780 | Roads | [Abandoned](https://mint.gg/free-3d-abandoned-models) |
| Wooden Log Cabin | 19,954 | National park, forest | [Cabins](https://mint.gg/free-3d-models/collection/cabins-and-cottages) |
| Other cabins (17 in the set) | not listed | National park | [Cabins](https://mint.gg/free-3d-models/collection/cabins-and-cottages) |
| Houses and cabins | 292 models | Any | [Houses](https://mint.gg/free-3d-models/collection/houses-and-cabins) |
| Red Wooden Barn | 18,754 | Countryside | [Buildings](https://mint.gg/free-3d-models/category/buildings) |
| Round Barn | 19,916 | Countryside | [Buildings](https://mint.gg/free-3d-models/category/buildings) |
| Jungle Temple Ruins | 18,952 | Jungle | [Medieval and historic](https://mint.gg/free-3d-models/collection/medieval-and-historic-buildings) |
| Rope Bridge | 19,280 | Jungle, park | [Bridges](https://mint.gg/free-3d-bridge-models) |
| Stone Arch Bridge | 18,902 | Forest, park | [Bridges](https://mint.gg/free-3d-bridge-models) |
| Concrete Bunker, Underground Bunker Room | not listed | Forest, military | [Military](https://mint.gg/free-3d-models/collection/military-and-tactical-assets) |
| Bridges, towers and landmarks | 82 models | Any | [Towers](https://mint.gg/free-3d-models/collection/bridges-towers-landmarks) |
| Modular Fort | 28,000 | Forest, jungle ruins | [Poly Haven](https://polyhaven.com/a/modular_fort_01) |
| Modular Factory Facade | not listed | Factory | [Poly Haven](https://polyhaven.com/a/modular_factory_facade) |
| Modular Wooden Pier | 85,000 | Swamp, lake | [Poly Haven](https://polyhaven.com/a/modular_wooden_pier) |
| Facades and modules (14 items) | varies | Town | [Poly Haven](https://polyhaven.com/models/architecture/facades-modules) |
| Road barriers, power boxes, pipes | varies | Roads, factory | [Poly Haven](https://polyhaven.com/models/industrial-infrastructure) |
| Overgrown two-storey house, 2K PBR | not listed | Forest | [Tag page](https://itch.io/game-assets/free/tag-3d/tag-house): find "Abandoned House - Free Realistic Overgrown 3D House (CC0)" |
| Abandoned Factory, 117 assets | not listed | Factory | [itch.io post](https://itch.io/t/7913055/-my-christmas-gift-117-free-3d-assets-abandoned-factory-cc0); some textures may be AI-generated |
| Destroyed City, 3 buildings plus road | listed as "not low-poly" | Town | [OpenGameArt](https://opengameart.org/content/destroyed-city-assets) |

Mint buildings are single models, so assume there is no usable interior until checked.

**Not found as realistic CC0:** fire lookout tower, ranger station, cave or mine entrance. See [Forest structures](#forest-structures) for versions that need credit.

## Clothing and character customization

### How it works in our code

- `scripts/worn_visuals.gd` attaches worn items to the head, neck, hand and torso bones. **The items are currently plain coloured boxes.** Rigid models can replace them with position and scale adjustments.
- `scripts/wardrobe.gd` handles body, skin, hair and eyes. Shirt and pants only change colour, so there is no outfit swapping yet.
- The survivors use Mixamo skeletons. The game renames their bones on load (`Spine2` becomes `UpperChest`, for example).
- From reading the code, torso items end up on the low `Spine` bone because the list in `worn_visuals.gd` has no `UpperChest`. Add `UpperChest` before fitting vests and backpacks.

### What fits easily and what does not

| Type | Effort | Why |
|---|---|---|
| Hats, helmets, gas masks, glasses, backpacks, vests | **Low** | Rigid, so they follow one bone. Vests and backpacks belong on `UpperChest`. |
| Shirts, jackets, hoodies, pants, boots, gloves | **High** | They must bend with the body. Each needs fitting to both survivors and weight painting in Blender, plus new outfit-swap code. |

**No CC0 clothing found will drop straight onto the current characters.** Start with rigid gear.

### Rigid gear: start here

| Item | Where |
|---|---|
| Military tactical backpack, green hiking backpack, tactical vest | [Mint apparel](https://mint.gg/free-3d-models/collection/blank-apparel-and-clothing) (115 models) |
| Hats and helmets | [Mint headwear](https://mint.gg/free-3d-models/collection/hats-helmets-and-headwear) (83 models) |
| Helmets (motorcycle, skull and others) | [MakeHuman hats02](https://static.makehumancommunity.org/assets/assetpacks/hats02.html) |
| Caps and hats | [MakeHuman hats01](https://static.makehumancommunity.org/assets/assetpacks/hats01.html) |
| Masks and hoods | [MakeHuman masks01](https://static.makehumancommunity.org/assets/assetpacks/masks01.html) |
| Military kit with helmet, boots and pouches | [Sketchfab](https://sketchfab.com/3d-models/military-character-kit-textured-cc0-7103a15d0c0141d6b3372e781e2f4e92): 270,000 triangles, so it needs heavy reduction |

### Fitted clothing: needs Blender work

| Item | Where |
|---|---|
| Hoodies, bomber, leather and denim jackets | [Mint jackets](https://mint.gg/free-3d-jacket-models) (18 models) |
| Cargo pants, jeans | [Mint pants](https://mint.gg/free-3d-models/collection/jeans-and-pants) |
| Hazmat suit, uniforms, workwear | [Mint uniforms](https://mint.gg/free-3d-uniform-models) |
| T-shirts, polo, sweater | [MakeHuman shirts01](https://static.makehumancommunity.org/assets/assetpacks/shirts01.html) |
| Cargo pants, wool pants, jean shorts | [MakeHuman pants01](https://static.makehumancommunity.org/assets/assetpacks/pants01.html) |
| Shoes and boots | [MakeHuman shoes01](https://static.makehumancommunity.org/assets/assetpacks/shoes01.html): "mostly" CC0, check each item |
| Gloves | [MakeHuman gloves01](https://static.makehumancommunity.org/assets/assetpacks/gloves01.html) |
| Casual suits and shoes | [MakeHuman system assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) |

MakeHuman suits03 has a jacket and hoodie. It is CC BY, so it is allowed with a credit.

**Longer-term option:** build new survivors in MakeHuman/MPFB (a free Blender add-on). Its clothes are made to fit its own bodies, and its [licence page](https://static.makehumancommunity.org/about/license.html) covers use of exports. This would give real outfit swapping, but it replaces the current survivor models.

## Zombies and enemies

| Asset | Details | Where |
|---|---|---|
| Polyy.AI Zombies: **best fit** | 16 GLB, PBR, 52 bones with Mixamo names. Clips: idle, shamble, drag, reach, attack. No run or death clip listed. AI-assisted. | [itch.io](https://polyyai.itch.io/3d-zombies-pack) |
| Mint zombies | 125 zombie and skeleton models, static, need rigging | [Mint](https://mint.gg/free-3d-models/collection/zombies-skeletons-and-undead) |
| Mint characters for Mixamo | 24 characters posed for auto-rigging, zombies included | [Mint](https://mint.gg/free-mixamo-3d-models) |
| Scary Zombie | 12 animations, including crawls. The free version is FBX. | [itch.io](https://rrrpromex.itch.io/stylized-girl-scary-zombie-3d-pack/devlog/1870290/official-launch-stylized-girl-scary-zombie-3d-pack-free-cc0-zombie-83-animations) |
| Male City Zombie | Rigged; walk, run, attack, idle, hit, death | [OpenGameArt](https://opengameart.org/content/male-city-zombie-ready-for-use-in-game-engines) |
| Stylized Zombie (Grab3D) | Rigged; walk and run | [Grab3D](https://grab3d.com/models/creatures/stylized-zombie/) |

**Technical note:** our current zombies use bones named `Hips`, `LeftUpperLeg` and so on. The Polyy.AI bones use Mixamo names, so `scripts/mixamo_character.gd` may rename them automatically, as it does for the survivors. Test one zombie first. New types go in the `TYPES` table in `scripts/zombie.gd`, where each type already accepts a list of models.

## Large animals

| Animal | Details | Where |
|---|---|---|
| Realistic bears | 18 models (grizzly, brown, black), static, need rigging | [Mint](https://mint.gg/free-realistic-3d-bear-models) |
| Grizzly (Grab3D) | A rigged version is listed; one version is 800,000 triangles. Check the skeleton suits four legs. | [Grab3D](https://grab3d.com/free-rigged-3d-models/) |
| Trap Bear | 2,264 triangles; idle, move and attack. Low-poly. | [Gobkit](https://gobkit.com/s/nfc4njn6w5zq) |
| Tiger | Rigged, low-poly | [OpenGameArt](https://opengameart.org/content/tiger) |
| Gorilla | No texture, no rig listed | [OpenGameArt](https://opengameart.org/content/gorilla-male) |
| Deer, wolf and others | 12 animals, 12+ animations each, stylized | [Quaternius](https://quaternius.com/packs/ultimateanimatedanimals.html) |

## Weapons, loot and animation

| Asset | Details | Where |
|---|---|---|
| Polyy.AI Guns | 25 GLB, PBR, AI-assisted | [itch.io](https://polyyai.itch.io/3d-low-poly-guns-pack) |
| Guns and Explosives | 19 models | [itch.io](https://3dmodelscc0.itch.io/free-cc0-guns-explosives-pack) |
| Bladed melee | 10 models | [itch.io](https://pichuliru.itch.io/cc0-flat-bladed-melee) |
| Camping and survival props | Realistic props | [Mint](https://mint.gg/free-3d-models/collection/outdoor-camping-and-survival-props) |
| Lantern | Realistic | [Poly Haven](https://polyhaven.com/a/Lantern_01) |
| Cassette player with radio dial | Realistic | [Poly Haven](https://polyhaven.com/a/portable_cassette_player) |
| Money, coins, phone, compass | Mixed collection, check each | [OpenGameArt](https://opengameart.org/content/cc0-items) |
| First aid kit, backpack, bottle | Low-poly | [Poly Pizza](https://poly.pizza/bundle/Survival-Pack-XzvQPP0yWB) |
| Medkit, syringe, pills | PS1 style | [itch.io](https://sharkyvalley.itch.io/psx-health-items-pack) |
| Retro tech | 25 models | [itch.io](https://polyyai.itch.io/3d-retro-tech-pack) |
| Animation Library 1 | 120+ humanoid clips, about 70% free | [Quaternius](https://quaternius.itch.io/universal-animation-library) |
| Animation Library 2 | 130+ humanoid clips, partly free | [Quaternius](https://quaternius.itch.io/universal-animation-library-2) |

## Nature: jungle, forest, park

| Asset | Details | Where |
|---|---|---|
| Poly Haven plants and trees | Matches the current forest. Reduce first: one tree is 5M triangles. | [Plants](https://polyhaven.com/models/nature/plants), [Trees](https://polyhaven.com/models/nature/trees) |
| 3TD Tropical Pack | Trees, plants, rocks, jungle hut. DAE files. | [OpenGameArt](https://opengameart.org/content/3td-tropical-environment-pack-v20) |
| Palm trees | 5 palms sharing one texture | [OpenGameArt](https://opengameart.org/content/free-palm-treez-v3) |
| Palm tree v2 | About 3 MB | [OpenGameArt](https://opengameart.org/content/palm-tree-v2) |
| Ground and wall materials | CC0 PBR textures | [ambientCG](https://ambientcg.com/) |

## Sound

| Asset | Details | Where |
|---|---|---|
| Zombies Sound Pack | 24 WAV sounds | [OpenGameArt](https://opengameart.org/content/zombies-sound-pack) |
| Ambient Effects | About 2 GB | [itch.io](https://kmontesdev.itch.io/fantasy-ambient-sound-effects-pack-cc0) |

## Wrecked vehicles that need credit (CC BY)

Photo scans and models listed as CC Attribution. Allowed, as long as the author is in `credits.json`. Raw scans need heavy reduction.

- [Old Green Jeep, wrecked and rusty](https://sketchfab.com/3d-models/old-green-jeep-wrecked-and-rusty-f2be92a29de04fdfa7b8205c06692e42) (59,900 triangles)
- [Helicopter Wreck](https://sketchfab.com/3d-models/helicopter-wreck-293277dd22814a5e95837d1299341e5e)
- [Crashed Abandoned Truck](https://sketchfab.com/3d-models/crashed-abandoned-truck-game-ready-1e9afcb999814bcfa2ea27b22df14059)
- [Burnt Car](https://sketchfab.com/3d-models/burnt-car-a588154a74a64bdd92024cbeee0aef43)
- [Wrecked Minivan](https://sketchfab.com/3d-models/wrecked-minivan-free-scan-5e9d8cf1b6de424a894f9e8a5637d3ee)
- [Abandoned Car, raw scan](https://sketchfab.com/3d-models/abandoned-car-free-raw-scan-ec6f31deffd3416a82783195222816ff)

## Fallback: low-poly and stylized (does not match the art direction)

Use only for far-away objects or blocking out a level.

- **Large libraries:** [3D Valley](https://3dvalley.com/3d-models/buildings) (3,478 buildings from many sources, mixed styles), [Grab3D packs](https://grab3d.com/packs/) (1,619), [Gobkit](https://gobkit.com/freebies) (453)
- **Abandoned (PS1 style):** [house](https://elbolilloduro.itch.io/abandoned-house), [gas station](https://elbolilloduro.itch.io/gas-station), [motel](https://elbolilloduro.itch.io/paquete-de-modelos-psx-3), [warehouse](https://elbolilloduro.itch.io/paquete-de-modelos-low-poly-estilo-psx-2), [jungle temple](https://lowmeshfoundry.itch.io/psx-jungle-temple-ruins/devlog/1817419/psx-jungle-temple-ruins-is-out-36-low-poly-ps1-temple-ruins), [horror props](https://hoakit.itch.io/psx-horror-props-pack/devlog/1918199/133-ps1-style-horror-props-from-wheelchairs-to-things-under-the-floor)
- **Ruined city:** [Apocalyptic City](https://opengameart.org/content/3d-apocalyptic-building-city-cc0)
- **Countryside and park:** [Nature & Countryside](https://kkyqr.itch.io/nature-countryside-low-poly-3d-models), [Farm Buildings](https://poly.pizza/bundle/Farm-Buildings-Bundle-ppbnhEfNEt), [Tree House](https://quin-gs.itch.io/treehouse), [CC0 3D Buildings](https://opengameart.org/content/cc0-3d-buildings)
- **Towns:** [City Kit](https://kkyqr.itch.io/low-poly-city-kit), [Retro Town](https://kkyqr.itch.io/retro-town-buildings-low-poly-3d), [Medieval Village](https://quaternius.itch.io/medieval-village-megakit), [Kenney Modular Buildings](https://kenney.nl/assets/modular-buildings)
- **Military:** [Military Base](https://finimstudio.itch.io/military-base-asset-pack-voxel-low-poly) (about 275 props, CC0 but costs at least $3.49)

## Steps for adding an asset

1. Open the page, confirm it says CC0 or CC BY, and save proof.
2. Download GLB where offered.
3. Check it in Blender: real-world scale in metres, origin at the base, no logos, sensible triangle count. The game also runs in a web browser, so keep textures at 1K-2K.
4. Put it under `assets/`. Vehicles and buildings go in `assets/env/pbr/<name>/` as `model.glb` with `diff.jpg`, `nor.jpg` and `arm.jpg` beside it. The loader in `scripts/env/env_pbr.gd` ignores textures inside the GLB, so extract them first, and it applies one material to the whole model. Guns go in `assets/items/guns/`, and characters in `assets/chars/`.
5. Open the project in Godot 4.7 and let it import. Commit the `.import` files too.
6. Add the entry to `credits.json`. It shows up on the Credits page in the game's settings automatically. If the asset was made with AI, say so in the `asset` text, for example "Abandoned House (AI-generated)", so we know what to declare on store forms such as Steam's.
7. Open a pull request.
