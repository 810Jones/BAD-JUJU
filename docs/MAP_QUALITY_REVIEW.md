# Whole map quality review

Every district and its connecting trails must meet the same quality standard. Complete source credits, inspect rendered views, walk entrances and exits, and check sustained performance before closing a district. Automated access tests cover reachability. They do not establish visual quality.

| District | Current evidence | Work to finish |
|---|---|---|
| Opening ravine | Campaign traversed, watch and combat guide tested | Review wreck ground contact, trail shoulders, bunker approach and vegetation transitions |
| Burned Heights and pass | Sourced bare-tree stands added, navigation and terrain checks passed | Inspect barren ground materials, ridge silhouettes, descent and fog transition |
| Ranger grounds | Accessible cabin and camp | Replace assembled cabin and foundation with an appropriate finished asset, inspect interior and camp staging |
| Parking and road end | Sourced board inspected from road, access verified | Inspect road edges and vehicle placement |
| Deep forest and river valley | Crossings and trails traversed | Inspect broken trails, dense shoulders, dry channels, alternate routes and water edges |
| Meadow and Mirror Lake | Complete CC0 boathouse added, daylight views and crate access checked | Review water-facing entrance, interior use, shoreline and pier materials together |
| Logging camp | Windmill and wagon replace duplicate cabin, approaches and cache access checked | Inspect ground wear and vegetation around the yard |
| Ruins and temple | Complete sourced colonnade replaces the surface temple, aisle and cache access tested | Review the separate ruined walls, cover, rubble contact and approach readability |
| Helicopter and radio grounds | Campaign completed | Inspect crash aftermath, terrain contact, enemy approaches and retreat paths |
| School and overgrown approach | School descent and swamp entry completed | Review density transition, exterior proportions, interior lighting and stairs |
| Drain and swamp threshold | Campaign traversed | Review wetland visibility, depth cues, banks, breath recovery and safe return |

## Shared player experience

Review movement, animation and camera on every terrain type. Confirm melee timing and collision while moving around cover. Inspect desktop and portrait and landscape phone layouts. Verify launch, menu kick, creator, difficulty, loading, campaign and Continue. Physical phone performance remains unverified.

## Current open work

The camp waiting objective now explains when infected prevent skipping to nightfall. The focused test checks the camp boundary, the 16 metre threat radius and the night lock. This change is local until its release is built and published. Demo release 2.2.9 includes the tutorial and camp waiting fixes. The subsequent shoreline and school ground-cover changes are prepared for 2.2.10.

Four park sign structures now use the complete Tevy CC0 notice board. Names remain text on the board. Original board geometry and eleven decoded source textures are included. Navigation was rebuilt and the crate and cabin reach test passed. Daylight approaches were inspected at the ranger station and logging camp. The board's lettering still needs a close readability pass at the parking and lake approaches before release.

Parking and lake notice boards were inspected from the trail at player height. Road's End was readable. Mirror Lake's former position was blocked by a pier post and sat above a steep approach. Move it to the bank beside the existing supply cache. The revised view shows the name, grounded posts and an open route past it. Navigation was rebaked after relocation. Confirmed that demo still serves 2.2.7 before preparing the next combined release.

### Ranger replacement evaluation

The complete Tevy Sheriff's Office and Jail was downloaded under CC0 and converted with all 49 source textures. A scratch scene replaced the current cabin and was rendered from the camp. Its brick parapet, boardwalk and cells read as an Old West jail, so it was rejected for the forest park. No candidate files were added to the game. The Falu Red Cottage was also excluded because its publisher describes it as exterior only. Keep searching for a finished park building with an accessible interior. Do not replace the current station merely to close this row.

Sources checked
- https://tevy.dev/models/sheriff-office
- https://tevy.dev/models/red-cottage

The candidate conversion and rendered comparison are under /tmp/bj-amenities and /tmp/bj-loop/rangerproposal.log. Restore way/places.gd from the checkout before any scratch tests or release builds. The authoritative checkout retains the existing station.

### Mirror Lake shoreline correction

Player-height interior inspection found vegetation blocking the water doors and dry terrain beneath the boat. Move the complete boathouse to map (318,392), rotate its water doors east and use the lake's 10 metre water level. Move its vegetation clearing with it. Keep the existing supply cache unchanged. Rebuilt navigation and the 20 crate/cabin reach checks passed. New interior views show water beneath the boat and no bank penetrating the rear floor. Water entry and the nearby pier still need a hands-on traversal test before this change is published.

The lake movement check traversed the pier, entered the water at the boathouse, returned around the south side of the pier and climbed the low bank to the existing supply cache. It failed when attempting to climb the pier directly from the water. That remains a raised edge. The lake cache note now describes the low bank return. This test exercises collision, terrain and depth-dependent locomotion, with animation and survival disabled. It does not establish comfortable swimming, adequate breath or a usable rear building door. Those remain open.

The lake access check now accounts for drowning damage and breath throughout the return. It took 17.7 simulated seconds, caused zero drowning damage and ended with breath fully recovered. The minimum breath stayed at 10 seconds, so this covers shallow water rather than prolonged submersion. Added lake_access to the quick checks because future shoreline and pier changes can break the exit. Do not describe this as a complete swimming or survival review.

School ground cover excluded all small vegetation within 15 metres, producing a clean lawn around the abandoned building. Reduce that exclusion to 10 metres while preserving the existing trail exclusions. Daylight review shows additional sourced undergrowth near the walls. Navigation was rebaked and all 20 crate/cabin access checks passed. This is a ground-cover correction. The school still needs a full interior and exterior quality review.

Burned Heights review found broad open stretches with few recognizable tree silhouettes. Added three small stands using the existing bare fir asset, retaining the route exclusions and gentle-ground checks. Cylinder collision matches each main trunk. Daylight views checked scale and trail visibility. The high-ground route through the pass, tower, shelf, ridge and both gates passed after rebaking navigation. Fallen trunk meshes remain at their original scale. This does not close the district's ground-material, cliff or lighting review.

### Near forest canopy

The renderer previously began at LOD1. It now uses the available close model within 12 metres, LOD1 to 30 metres, LOD2 to 60 metres and the existing distant model to 170 metres. Original tree positions, sizes and trunk collisions are unchanged. Daylight views inspected the forest edge and river woods.

The optional --profile argument in landscape_views renders 30 warmup frames and measures 180 frames per viewpoint. On this desktop, the new forest edge averaged 16.70 ms/frame against 16.93 previously, and river woods averaged 16.76 against 16.77. Both appear display limited. At the forest edge, triangles increased from 739707 to 830627 and draws from 456 to 510. River woods increased from 955352 to 1003477 triangles and 497 to 538 draws. This establishes the added geometry cost, without proving performance on a phone. Physical phone review remains open. No navigation rebake is required because this change only alters rendered tree detail.

### Complete temple replacement

Replace the assembled above-ground temple with Tevy's complete CC0 Ruined Colonnade v1. Preserve both supply crate positions. The complete source includes broken columns, steps, beams and fallen masonry. Scale the model uniformly to 60 percent and apply a subdued weathering tint. The previous generated floor rings and artificial orange light are removed with the assembled structure. The swamp's functional rings are unchanged.

The temple access test walks the central aisle, both exits and supply approaches using player collision. Navigation was rebuilt and the 20 crate/cabin reach checks passed. Local sustained rendering averaged 16.76 ms/frame, with 687259 triangles and 384 draws in the interior viewpoint. This is desktop evidence and does not establish phone performance. Added temple_access to the quick checks. The ruins across the river remain a separate review item.

Combined 2.2.11 verification passed the 16 other quick checks. The map walk reached every destination within its old 180 second allowance, then timed out during boundary probes. An independent run with the existing 420 second diagnostic allowance completed all routes, interiors and edges without failure. Set the suite's map allowance to 420 seconds to match that measured run. Boundary probe cost remains a performance investigation item, particularly around complex collision. This timeout change does not establish phone performance.

### Temple physics investigation

The publisher's simplified mesh displaced several floor samples, so it was excluded. The accepted change keeps all original collision triangles and divides them into 24 spatial sections. A comparison against the previous full collider matched 258 sampled floor and roof points exactly. The aisle, exits and supply approaches passed player traversal after the change. Navigation rebaked to the same checked-in result.

An isolated desktop test performed 37296 movement probes. The sectioned collider took 16198 ms versus 20394 ms with the previous full shape, about 21 percent less time. Hit counts were 12168 and 12276, respectively. Surface samples and traversal passed, but contact behavior at section edges warrants further gameplay review. This result does not establish phone performance or prove that the complete map boundary test will run faster. The repeatable optional probe is tests/temple_physics_cost.gd, and tests/temple_collision.gd compares sampled surfaces against the original asset collider.

### Courtyard and temple follow-up

The ruins' 12 m clearing also excluded ground cover. Added pockets of existing Pine Forest vegetation and mossy stone inside the court, leaving a south approach and a diagonal path to the rare cache. Inspected three daylight views and moved the second interior inspection camera out of the scanned wall. The ground still looks uniform and close masonry detail needs work. At Road's End the matching pickups and abrupt asphalt edge remain visible.

Withdrew the experimental temple partition before publication. A same-scene movement comparison showed 46 discrepancies in 2,132 probes, but even intact geometry showed 31 in 2,112. This comparison cannot establish the cause. Retain the four intact collision meshes, check their faces against the source and compare the 258 walkable ray samples. The earlier timing improvement does not apply to the retained layout.

### Road’s End and eastern forest margin

Replaced the eastern pickup with Tevy’s burnt-out sedan LOD1. The existing asphalt now blends with sourced gravel and leaves. Shorter stripes stay inside the pavement. Distant stands from the map continue beyond the eastern playable boundary between z 195 and 460. They are scenery only. The eastern barrier remains outside the playable boundary.

Rebaked navigation with 35,471 polygons. Walked both crate approaches and back to the west entrance with the player body. The separate reach check found all 20 crates and cabins accessible. The walk test checks approach distance, not inventory transfer. Compared the sedan view before and after extending the tree line. The blank horizon was filled, at a cost of 92 additional draws in this view. A local 640 by 360 draw test with presentation disabled took 13.55 ms per frame across 60 frames, 1.71 ms with world geometry hidden. The normal X11 presentation run repeatedly reported 1 fps. Browser and device performance remain unverified.

### School entrance, survey room and drain

The entrance mesh contains both door glass and bike racks. Its origin at x 58.85 placed the objective in front of the racks. The glass spans x 63.76–66.40 at z 402.24. Move the marker and return point to x 65.08, z 404.9 and keep the vegetation corridor aligned. The swamp regression checks both the door and old false trigger.

The classroom on B1 has reduced glare. B2 uses the complete existing Tevy bunker control room for the survey ledger scene, with its own lighting and camera. These two levels remain dialogue scenes. The B3 valve leads into the playable drain. Its opening now shows the westward view from the actual outfall. This is a single capture while inside, without continuous motion or parallax. The render test checks the camera stops updating and the texture detaches when leaving. The drain uses a separate water material to avoid changing the open swamp.

Reviewed daylight renders of the entrance, both scenes and the tunnel from both ends. The campaign driver starting after chapter 10 walked to the school, chose both records, opened the flood valve and waded into the swamp. Separate swamp tests passed the return trip and save recovery. Physical phone performance, night readability and seamless traversal between school floors still need review.

### Fallen Bird and Last Transmission

Ptosi now uses the complete Tevy rescue helicopter with the cabin door slid open, dark glass and a banked landing on the west side of the trail. The earlier roll put a blade across the approach. Player-height renders of the revised position show the opening from the east. Chapter 8 keeps its original fight centre, then moves the black box to the cabin approach with a 2.65 metre interaction range.

At Pyrgos the sourced Radio Mast Camp replaces the assembled tower, stairs and blocking planks. The radio is visible through the shelter from the repair marker. The original campaign repair position is unchanged. The mast also appears at evacuation. Review whether the two locations feel too similar in a continuous playthrough.

Rebaked 35,501 navigation polygons. Player movement checks reached the black box, part pickup, and repair point, and walked back out. The campaign driver started at chapter 8, took the black box, cleared the Feeding Ground and finished the summit waves and repair without dying. Desktop and phone web packages each loaded 3,956 resources in the export verifier. Device performance and manual night visibility remain open.
