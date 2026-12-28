# Farangi to Burned Heights

This checkpoint changes new solo campaigns. The ravine uses a separate navigation island. Surface positions in the design map equal world positions minus PineForestBase.MAP_OFFSET. Indoor saves resume outside the bunker so a load cannot put a player inside lab collision.

## Repeatable checks

With Godot 4.7 and the project already imported, run from the project directory on Linux.

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX) godot --headless --path . --script res://tests/farangi.gd
```

The script starts a new campaign in isolated storage. It uses simulated damage and moves the player to interaction sites. It checks the watch handoff, two combat objectives, bunker access, crafting cost and health restoration, truck searches, lift lock, upper landing height, navigation path to the park, return ride and saved unlock. Check for the final PASS message. A navigation query alone does not prove that a player can walk the full path.

## Remaining work

- Walk the approach to the bunker, stairs, both catwalks and the route from the lift through the pass without test positioning. Verify overhead clearance and touch controls.
- The three levels use the supplied reactor hall. The lookout and refuge are currently linked through a deck selection interaction. Add sourced living quarters, lab specimens and narrative props. The locked Army investigation remains open.
- The plate uses a sourced cliff mesh. Verify the entire perimeter, the intended single escape route, and sightlines. The ravine is isolated, so the view down into the starting area is still missing. Test an ash effect and localized radiation with an explicit safe route.
- The control room and cave mouth are candidate assets. The blast door, reactor room, cage and wreck models are in use. The opening uses a fire ring, light and sound. Animated flames still need a source.
- Check phone performance, web export and browser play before promoting this branch.
