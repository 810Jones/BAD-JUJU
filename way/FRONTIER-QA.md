# Farangi to Burned Heights

This checkpoint changes new solo campaigns. The ravine uses a separate navigation island. Surface positions in the design map equal world positions minus PineForestBase.MAP_OFFSET. Indoor saves resume outside the bunker so a load cannot put a player inside lab collision.

## Repeatable checks

With Godot 4.7 and the project already imported, run from the project directory on Linux.

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX) godot --headless --path . --script res://tests/farangi.gd
XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX) godot --headless --path . --script res://tests/lab_walk.gd
XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX) godot --headless --path . --script res://tests/heights_walk.gd
```

The script starts a new campaign in isolated storage. It uses simulated damage and moves the player to interaction sites. It checks the watch handoff, two combat objectives, bunker access, crafting cost and health restoration, truck searches, lift lock, upper landing height, navigation path to the park, return ride and saved unlock. Check for the final PASS message. A navigation query alone does not prove that a player can walk the full path.

The campaign test also tries a wrong safe combination, opens the Army file and checks it survives a save and reload. The lab walking test uses the player capsule from the refuge to the workbench, up the east staircase and around the laboratory gallery to the archive.

The heights test walks a player capsule continuously from the lift via Foggy Pass and the summit to the park spawn. It steers sideways to get around obstacles. Directly following navigation points can snag near map coordinates (300, 295). This test does not exercise enemy steering or touch input.

Run `tests/cliff_rim.gd` with the same headless command as the walking test. It traces 360 outward routes from the plateau in 20 cm increments. Only the northwestern pass should permit a transition to mountain terrain. It checks the same mesh boundary used during play. It does not simulate jumping, every approach angle or every possible spawn.

## Full story playthrough

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX) godot --headless --fixed-fps 60 --path . --script res://tests/story_playthrough.gd
```

This plays all ten chapters and the school from a new game. It walks, swings the bat, presses interact and picks dialogue choices. It never moves the player or edits the story, so a PASS means the story can be finished. It takes several minutes. Add `-- --seed=2` to vary combat, or `-- --from=8` to start at a later chapter while working on it. The lift stairs inside Miklat are covered by the lab walking test: the playthrough uses the catwalk access from the ground floor.

`tests/rock_traps.gd` drops a player beside every rock in the park and fails if any spot cannot be walked out of. Run it after moving rocks or changing `scripts/player.gd`.

The helicopter wreck, radio tower, school, truck wrecks and camp fire are placed by `way/park_sites.gd`. Trees and rocks are kept out of the circles in its `CLEARED` list.

## Remaining work

- Walk the approach to the bunker and upper catwalk without test positioning. Verify overhead clearance and touch controls.
- The three levels use the supplied reactor hall. The lookout and refuge are currently linked through a deck selection interaction. The lower two decks have a continuous walking route. The Army file is an optional clue rather than a required mission.
- The plate uses a sourced cliff mesh. Test diagonal movement along the rim, close-up views of the pass and sightlines from the summit. The ravine is isolated, so the view down into the starting area is still missing. The western path from the lift to the shop and pass is outside the eastern radiation zone.
- The control room remains a candidate asset. The cave mouth, blast door, reactor room, cage and wreck models are in use. The opening uses a fire ring, light and sound. The flames and drifting ash use Kenney sprites.
- Check phone performance, web export and browser play before promoting this branch.

## Version 2.2 demo

The story ends at the school's flood valve while the swamp is on hold. `DEMO_ENDS_AT_SCHOOL` in `scripts/story/forest_story.gd` turns the ending screen off when the swamp goes back in.

`tools/web/build.sh OUT` makes the browser version with smaller textures, then `python3 tools/web/pack.py OUT SITE 2.2` cuts it into page files under 24 MB. Any plain web host can serve the result. `tests/draw_load.gd` prints how much is drawn along the story.

## Landscape comparisons

Run the following on Linux with a display. The script prints its isolated output directory and captures nineteen views with consistent lighting and fog. These views are for terrain inspection. They do not exercise campaign weather or mission triggers.

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX) godot --rendering-method gl_compatibility --resolution 960x540 --path . --script res://tests/landscape_views.gd
```

Use the heights walking test to check the lift route immediately when the map signals readiness. The western region can finish registering before the larger mountain region. Run the clothing stores test to cover the walk from the park to the clan, Gate House and back.

Run `tests/park_habitats.gd` in isolated storage with the same command as the heights test. It checks for textured plant and stone batches, samples continuous water across Mirror Lake at 25 cm intervals and walks the player capsule across the meadow and two dry creek sections. It also walks from the west bank onto the jetty and back. The lake width check measures the longest continuous span deeper than 4 cm along a single transect. It does not imply that the entire surface is deep water.

Run `tests/ravine_views.gd` in place of the landscape views script to capture seven canyon views. Check ground contact at the wreck and evacuation tent, clearance around the blast door and the reverse sightline down the corridor. Use `tests/story_playthrough.gd` to exercise the actual chapter 4 route from Burned Heights to the salvage boards. The heights test uses explicit waypoints and cannot detect a shortcut through the mountain.

## Great Falls

Use `tests/landscape_views.gd -- pool falls overlook` for the three Mapal views or omit arguments for all 22 surface views. Run `tests/heights_walk.gd -- --mapal` with the same isolated storage to walk from Thea to the pool and back. The standard heights run still covers the main mission descent. The park habitats test checks 29 river samples at one metre intervals and 58 bank samples on the mountain. These checks cover the centerline and two dry transects, not every point along the shoreline.

## Automatic checks

GitHub runs the quick tests on every upload (`.github/workflows/check.yml`). The same check runs locally with `tools/check.sh` after `godot --headless --import --path .`.

Before a version goes live, put the `before live` label on its pull request. That also plays the whole story and tries every rock (`tools/check.sh full`).
