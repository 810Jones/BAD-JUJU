# Bad Juju | Forest master plan

The starting assessments were roughly 4/10 for the environment and 6/10 for the rest of the game. Treat 8.5/10 as an ambition. Release decisions depend on observed play. Prioritize exploration and loot, then survival, then story. Keep the continuous park and ten forest chapters through the school. Protect old saves and the previous demo during rollout.

## What players do

**Core.** Scavenge by reading a landmark and following its clues → recover supplies and local knowledge → outfit the watch or pack for a specific need → venture farther through a riskier part of the park.

The pleasure to test is making a prediction from the terrain, finding the hidden approach and recognizing where a trail comes out. If players lose interest without payouts, change the sightlines, trail forks and clues before increasing rewards.

**Session.** In the first minute, check Bag → Supplies → Routes. Resume the last target or pick a near cache or expedition. Over the next 3–15 minutes follow the cyan watch ring, use cover, look for the crate and take fresh stock. The first successful pickup closes the trip. Take what fits, stash the excess or trade. In a longer session use the remaining time to fill an order or follow a lead. A short session can stop at the receipt. A player who quits early keeps the target.

**Meta.** Discovering 1, 3, 6, 10 and 15 distinct sites expands carrying room. The first secured trip makes a supply index available. After the radio, an indexed watch can locate a stocked rare crate. The new options allow planning a medical run, a trade delivery or a rare salvage expedition. Return for a saved destination, stored gear, a new daily order or a three-day refill. Free routes remain available while stock lasts. No login streak or forced waiting.

## Resource ledger

| Resource and relative scarcity | Source | Use or decision |
|---|---|---|
| Cash, soft | First searches, finds, sales, orders and campaign rewards | Buy supplies, weapons and attachments or pay for watch kits |
| Food, water, bandages, medicine, common to scarce | Local stock, drops, crafting, shop and level rewards | Sustain the trip, heal or deliver water and bandages |
| Wood, scrap, nails and fuel, common but heavy | Salvage, local stock, crafting and level rewards | Craft fuel or pistol rounds, repair deliveries, install index, sell individually |
| Circuit boards and generator coils, scarce | Salvage and specialist caches | Board for scanner, medicine or relay order. Sell spare coils individually even after power objectives |
| Old phone, wristwatch, ring, necklace and gold bar | Salvage | Carry for resale or stash. The story watch is separate |
| Pistol, shotgun, SMG and rifle ammunition | Crates, shop, crafts and resupply | Spend on fighting or save for a difficult crossing |
| Melee gear, firearms, armor, clothing, light, scope and protective gear | Finds, wardrobe and purchases | Equip for range, visibility, protection or appearance. Permanent unlocks are not currencies |
| Throwables, smoke and cover | Inventory and purchases where enabled | Clear a path, break contact or defend a position |
| Health, hunger, breath, stamina, time and pack space | Rest, air, supplies, travel windows and discovery | Exposure, sprinting, swimming, radiation, fighting and carrying |
| XP, clues, trip record and discoveries | Search, encounters, chapter progress and fresh pickup | Permanent thresholds and navigation options. No spendable XP or points for repeat withdrawals |

Level bands grant medicine, fuel and ammo once each. Watch kits are horizontal upgrades. After trip one choose two scrap or $90 for the index. After radio choose a board or $180 for the scanner. A board also pays $165 on a relay order. Bulk sale protects materials. Audit surplus cash after kit completion, repeat clothing and unused coils. If the same nearby refill dominates, improve remote stock variety and local clues. Avoid increasing prices to prolong play.

## Difficulty and feedback

Early play teaches one action at a time after the watch handoff. Follow the ravine, compare two trips, secure a find, learn capacity and storage. Agent Jones leaves after chapter three. Midgame introduces Lusth, the gun truck, generator and radio contact with Old Man Jones. Daily orders compete with immediate survival. Late play uses jungle sightlines, radiation windows, flooded crossings and the school descent to B3. The swamp remains gated. More health on enemies cannot substitute for these decisions.

Keep the goal in the watch, preserve the story objective and use short peripheral feedback. Present local stock, weight, overflow and an explicit price before spending. Use pickup motion, existing rare-find sound and a single receipt. Confirm a hit with sound and optional recoil. Respect reduced effects and disabled shake. A missed swing should never feel like a hit.

## Delivery sequence and ownership

1. **Trips and persistence, implemented in 2.2.2.** LootFlow owns the bag, journal, pin and transaction UI. Outing provides eligibility, choices, purchases and settlement. The existing cache remains the only inventory. Profile owns coins and XP. Campaign run.outings holds active {key, site, day}, claimed {positionKey → searchDay}, completed, last, index and scanner. Missing fields default on access. A watch pin can change independently. Opening alone, stored stacks and second pickups from the same roll earn no trip. Region and story gates apply. Co-op clients cannot spend host resources. Test cancel, save, reload, empty stock and partial pickups.
2. **Environment, current changes.** Rework terrain, navigation and collision where needed to finish each district. Migrate affected saved positions and inventory locations when layouts change. Use the existing tropical leaves beneath tropical crowns, preserve clearings and trail corridors, open ridge views, shorten wetland views and use the existing spray texture in fast shallows. Preserve the school entrance. No new generated art. Require original source, commercial terms and attribution record before replacing any model.
3. **Presentation and combat, current changes.** Put destinations first on a phone. Separate purchases from route selection, show confirmation and retain free choices. Vary contact recoil by weapon and accessibility settings. Keep the existing HUD, dialogue and control owners.
4. **Remaining location review.** Walk each row below in both directions. Record clipping, repeated silhouettes, texture seams, missing collision, blind objectives and frame stalls. Replace weak assets only after license and performance review. Inspect interiors from player eye height. A passing map test establishes access, not visual quality.
5. **Remaining experience review.** Verify title → zombie loader → menu kick with a clear lane and distant Jones → creator → barren difficulty backdrop → playable spawn. Check first-run tutorial, dialogue framing, watch pose, walk/run transitions, melee timing, enemy clustering, safe respawn, sound, radiation and save recovery on real phones and desktop. Recheck resume after each unlock. Keep a single tutorial cue visible and avoid center-screen interruption.

| Location group | Acceptance check |
|---|---|
| Ravine, wreck, convoy, hospital, bunker and lift | Distinct silhouettes guide the first search. No prop traps or overlapping actors |
| Harim, Burned Heights, mine, overlook and pass | Barren skyline, readable footing, visible way down, fog clears on exit |
| Pine forest, ranger station, parking, logging and camps | Broken trails reconnect. Entrances, outhouses and interiors read from a distance. Verify park amenities individually |
| Bridge, fallen log, falls, lake, meadow and boathouse | Banks follow water, crossings have honest collision, dry channels and alternate routes are legible |
| Temple, ruins, wrecked helicopter, gun truck and tower | Distinct salvage purpose and aftermath, cover, approach and exit |
| Jungle, school and underground floors | Progressively denser shoulders, clear entrance, unblocked stairs and valve path |
| Drain, swamp, stilt village and far shore | Wetland transition, breath recovery and safe return route |

## Validation

Run tools/check.sh after importing with Godot 4.7. Run tests/story_playthrough.gd with -- --scavenge for campaign coverage. Use tests/outings.gd with -- views on a graphical display to inspect the phone layout. Run tests/scavenge_trial.gd with a fresh isolated user directory for a five-minute keyboard search.

    XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX) godot --path . --script res://tests/scavenge_trial.gd

The trial starts at Flower Meadow, hides the HUD, suppresses normal loot and advances movement and camera. Use the clues at Flower Meadow, Mirror Lake, Road’s End, Ranger Station, The Broken Walls and Old Logging Camp. Return to the meadow another way. Add `-- walk` to the command for an automated traversal with the same movement and camera code. The automated walker knows the locations, so this only tests feasibility. The smoke option only checks startup and unchanged resources. Observe whether players can explain the route and voluntarily explore a second path without payouts. If they cannot, revise the route and repeat before adding content. A human playtest remains required.

Verify desktop and phone payloads against the raw export. Publish only to demo after preserving rollback and verifying checksums. GitHub and demo releases are independent.

## 2.2.3 field economy and park review

The first automated run through the swamp earned $612 from pickups, $3,875 from kills and $5,700 from chapters. The story driver only searches caches it passes. It spends nothing and cannot measure whether an upgrade feels worth buying. Use the separate two-trip test to validate reinvestment.

- The first crate searched at a new named site rolls a cash stack of $125 in the ravine or $480 above it. Rare crates pay $180 or $600 respectively. Another unopened crate at the same site has the original $40 or $100. A refill never issues the first-search award. Collect the stack to receive it. It remains subject to the normal three-day restock. Routes previews the first-site amount.
- Forest combat retains XP and pays one quarter of the former kill award, rounded to at least $1 for a paid kill. The ten forest chapter rewards total $5,000. Account for old saves with earlier payouts when comparing balances.
- After the radio unlock, choose an active destination at least ten metres away in the same region. Under Routes, choose Send supplies ahead. The $65 courier moves one whole stack of loose food, medicine, materials or valuables. Confirm the item and cost. The destination journal entry persists through a change of target, reload and restock. Collect stored items individually. Nearby storage remains free. No equipment, gear or currency can be shipped.
- Test a first trip, cash purchase, item-specific selection, radio gating, cancellation, dispatch, save and reload, retrieval and a second fresh pickup. Also test the scrap path and rare scan. Retain the full story driver separately to avoid hard-coding the economy around a single shopping pattern.

The 16 daylight views cover the pass, wreck, clan, temple, school, village, forest edge, pine woods, ranger station, parking lot, logging camp, campsite, bridge, falls, meadow and jetty. Seven matching follow-up views check the new surface treatment. The shared trail shader uses leaf litter and gravel to break up trail edges. Wet banks darken near water. Broadleaf materials have less glare. The existing helicopter now uses the project’s rusty metal scan. Its simple silhouette still needs a higher-detail licensed model. Review the flat-looking ranger-station doorway, the empty village approach, repeated buildings and the pass at walking speed. Daylight snapshots cannot establish low-end phone performance or night navigation.

## 2.2.4 pack decisions and order trips

1. Look for the red outhouse at either campsite. Each has a cache with three bandages. An existing camp note points to the nearest kit. Both kits share a location name, so a second search does not award another discovery.
2. At a named cache, Store → Store extras previews the exact deposit and pack space recovered. The proposed reserve is two cans, two medicine, three water and three bandages. The button never touches ammunition, materials, valuables, clothing or equipment. Players can still choose individual quantities. A changed bag requires a fresh preview.
3. After rescuing Lusth and buying the index, check Routes for today's order trips. The watch suggests the nearest eligible cache that can cover the missing quantity. Unopened sites use only their guaranteed supply. Partial sites use remaining fresh stock. Stored items stay private. Picking another route changes the priority.
4. At the destination, Take what fits reserves room for exactly the missing quantity, then sorts remaining finds by rarity. If short of space, store items and try again. Pin Lusth in Supplies to collect the payment at his truck. Payment still occurs once per order per day. A new day retires the priority. No items are consumed by planning a trip.
5. Ordinary infected drops stay on the ground during close combat or if nothing fits. Inspect them from Bag while within reach. Boss loot and player-dropped equipment retain their previous interactions.

Outing stores a campaign-local order with id, day and the cache position key. ShopStock owns the active offers and payment ledger. LootFlow shares the pickup preview with settlement and preserves excess stack quantities. Storage uses the existing cache save and refills. The order and pickup screens never award money themselves.

Use the story driver's `-- --stash` option to exercise voluntary reserve storage. Report partial collections separately from deposits. A lower count of panels alone does not prove a better inventory balance, since unusable ground drops no longer open automatically. Check the no-reward trial with new players before judging discovery quality. Test optional orders outside the campaign driver because following only the chapter objective misses most supply branches.

## 2.2.5 first purchase and route recovery

Away from a searched cache, Bag → Routes opens the planner directly. Within storage reach, keep Store and use Supplies → Routes. Resume shows the remaining order amount and carries its priority through re-pinning and saving. Expired or completed orders lose priority.

Run tests/story_playthrough.gd with isolated storage and `-- --invest` to check the first reinvestment separately from the unassisted campaign. The driver walks to two pins, buys the index through the confirmation UI, then verifies a positive inventory change for the chosen supply, capacity and wallet reconciliation. Seed 1 reached the convoy, spent $90, and picked up canned food at an evacuation kit. This confirms the option works. The baseline campaign can still finish without spending. Check whether new players notice the shortcut and value targeted trips before changing prices or introducing mandatory costs.

## 2.2.6 Old Logging Camp

The eastern trail now faces a readable sign and the broad side of a stationary windmill. A broken wagon marks the west side of the yard. These replace the duplicate cabin and its foundation. The two original crate positions remain unchanged for saved inventories. The first aid note leads west to the mill for nails, useful for repairs. The school bank has a partially screened view across the river.

Use the mill_east, mill_school and mill_yard viewpoints in tests/landscape_views.gd. The reach check walks from Xylo to the workbench cache and back and checks the tower's materials. The count falls from 22 to 21 crate and cabin targets because the duplicate cabin interior is gone. The ranger and lake cabins still share a plan. Review their interiors and sightlines separately.

## 2.2.7 Mirror Lake boathouse

Mirror Lake now uses Tevy's complete CC0 boathouse in place of the ranger station cabin plan. The water-side silhouette is visible across the lake. The source and conversion are recorded in credits.json and way/SOURCES.md. The pier, boats and cache stay at their existing positions so saved inventories retain their location. Navigation was rebaked. Verify the bank and door at player height, then check cache access and both sides of the pier. The ranger station still uses the existing cabin plan.

The 2.2.7 browser package reuses byte identical compressed blocks from 2.2.6. tools/web/reuse.py compares the complete raw pack against decompressed prior blocks, writes only uncovered spans and verifies the result against the raw export. This reduced the changed demo upload from 103 MB to 19 MB. Keep the previous blocks available while this page is live. The gameplay asset itself remains the same on desktop and phone.

## 2.2.8 Field guide

Require a damaging melee strike or existing combat progress before advancing the swing lesson. A named cache supplies the pickup lesson only after a fresh item is taken. A journal pin or a preview alone never completes the trip lesson. Track the active destination until collecting there unlocks the supply index. Players can still advance manually or skip. Radiation danger temporarily takes precedence over the guide.

The watch handoff test exercises a missed swing, a damaging hit, a warning interrupt, preview and return, a saved journal pin, route selection and collection. Portrait review at 390 × 844 logical pixels showed the tutorial, shop prompt and combat controls without the clipping seen when the window manager constrained the taller capture. Physical phone review is still open.


## Whole map quality priority

Finish every named location and the connecting landscape. A representative route establishes the standard, while completion requires that standard across the full map. Audit the ravine, burned heights, park grounds, river valley, deep woods, meadow and lake, logging camp, ruins and temple, overgrown school approach and swamp transition. Include terrain between destinations.

Each district needs a distinct skyline and vegetation pattern, readable routes and alternate approaches, grounded sourced assets, usable entrances and interiors, honest collision, convincing water edges, cohesive materials and lighting, environmental sound, and acceptable sustained performance. Review from player height while moving and fighting. Record defects by location with evidence and fixes. Passing navigation alone does not close a district.

Use finished sourced assets under the established license requirements. Remove weak assembled structures when replacements are available. Keep exploration and fruitful scavenging central to where entrances, cover, caches and shortcuts sit. Preserve the original menu zombie and campaign progression while improving movement, camera and animation in the rebuilt spaces.
