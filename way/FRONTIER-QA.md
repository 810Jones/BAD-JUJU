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

## The marsh, after the school

Inspecting the flood valve on B3 sets run.school_passed and opens the marsh. It joins the park along world z 47.5, south of the school. way/marsh.gd builds the place once per session, way/marsh_story.gd runs its seven steps and keeps progress in run.marsh.

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX) godot --headless --path . --fixed-fps 60 --script res://tests/marsh.gd
```

The test holds the movement key and follows the trail from the school to the Drowned End and back. It checks that the marsh is closed before the school is passed, all seven steps, that infected reach the player on the boards, saving and loading, waking at the shore after a death, and the outer edges. The ten forest chapters and the damage the player deals are simulated, so fight difficulty still needs a person. Links from the water to the boards sit on navigation layer 2, which only the infected use.

## Remaining work

- Play the marsh with touch controls and measure it on a phone.

- Walk the approach to the bunker and upper catwalk without test positioning. Verify overhead clearance and touch controls.
- The three levels use the supplied reactor hall. The lookout and refuge are currently linked through a deck selection interaction. The lower two decks have a continuous walking route. The Army file is an optional clue rather than a required mission.
- The plate uses a sourced cliff mesh. Verify the entire perimeter, the intended single escape route, and sightlines. The ravine is isolated, so the view down into the starting area is still missing. The western path from the lift to the shop and pass is outside the eastern radiation zone.
- The control room and cave mouth are candidate assets. The blast door, reactor room, cage and wreck models are in use. The opening uses a fire ring, light and sound. The flames and drifting ash use Kenney sprites.
- Check phone performance, web export and browser play before promoting this branch.
