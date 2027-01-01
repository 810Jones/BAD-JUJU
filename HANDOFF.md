# Bad Juju 2.2: where things are

## Shorelines and movement after 2.2.16

Water depth now follows the near water mesh triangles. Wade on the bed, preserve shallow jumps and raise the swim pose with depth. The remote player uses local water depth when swimming. No solid terrain or navigation changes.

Run Godot headless at 60 fixed FPS with tests/shore_motion.gd, tests/lake_access.gd and tests/player_moves.gd in a fresh XDG_DATA_HOME under /tmp/bj-ravine-XXXXXX. Passed 157,634 triangle samples, the lake route and 261 movement checks. The dummy renderer logged null materials and the lake test logged resource leaks on exit. Rendered appearance and remote swimming still need visual checks. Neither site changed.

## 2.2.16 ranger depot and production candidate

The ranger station uses Tevy’s complete Wooden Garage v2. The raised door, original supply location, workshop and seating are accessible from camp. The bench faces the fire. Navigation was rebaked with 35,529 polygons. The traversal test walked to the crate and back. The reach test checked 20 destinations. No physical phone test or GPU capture was run for the final seating adjustment.

Build with tools/web/prepare_live.sh using an imported matching checkout and a new output directory. The local 2.2.16-live/shared package reuses compressed blocks from 2.2.15 and passed the download and retry checks. Both phone and desktop packages passed the 3,964-resource check. The old live root requires administrator access. Production remains unchanged. Demo storage has 17 GiB free after duplicate cleanup. Inactive builds share identical files via hard links. Replace files atomically when restoring a build to avoid modifying another release. Demo remains 2.2.15. See the [forest master plan](docs/MASTER_PLAN.md) for outstanding work.

The latest 2.2.16 source is on the branch `claude/project-thread-ve3fp0`. Everything that was being built on other
branches is in it, so start new work from this branch. The other
`claude/` branches are finished or replaced; do not build on them or merge them.

A new game starts by the burnt truck in the ravine, runs through ten chapters, the school, the drained
way into the swamp and seven swamp steps, and ends there. It is one continuous map.

## Read this before changing something
| For | Look at |
| --- | --- |
| The map: how the ground is made, what stands where, what must not move | `tools/map/README.md` |
| The play screen. `scripts/play_hud.gd` is the only owner of it | `assets/ui/hud/SOURCES.md` for its icons |
| How moves are chosen and how fast each one goes | `scripts/anim/anim_roles.gd`, `scripts/anim/locomotion.gd` |
| Walking, running and turning speed | the numbers at the top of `scripts/player.gd` |
| Clothes, and adding more | `tools/wardrobe/README.md` |
| Building the browser version and putting it on the demo site | `tools/web/PUBLISH.md` |
| Testing on a real Android phone | `tools/web/PHONE-TEST.md` |
| Finding more free models | `docs/CC0_ASSET_GUIDE.md` |
| Where every model and picture came from | `credits.json`, `way/SOURCES.md` |

## Rules that are easy to break
- After changing the ground, the trees or anything solid, run `tools/map/bake.gd`. Without it the
  infected and the trail markers go through the new thing.
- Importing the project rewrites hundreds of `.import` and picture files. Do not commit those.
- Raw Mixamo files may be used in the game but not passed on. Keep them out of the repository.
- Agent Jones's model stays. Clothes can only be got at the two stores or as loot.

## Supply journal

Open Bag with I or the touch control, then choose Supplies. The journal lists only
searched park crates. A selected crate stays marked on the watch across saves.
An empty crate shows its refill day. The cyan line follows the navigation mesh
when a path is available. Otherwise the marker gives a bearing.

- `scripts/loot_flow.gd` handles collection, journal rows and selection.
- `scripts/loot_marker.gd` saves leftover stacks in `run.park_caches`.
  `run.supply_pin` uses the same `LootTable.key` coordinates as `run.loot_searched`.
- `scripts/minimap.gd` caches the path. The pin is hidden on the other side of the lift.
- `tests/park_loot.gd` runs in the quick checks and uses isolated save storage.

## Daytime park patrols

Outdoor roamers investigate the position of a sound. They do not follow a hidden
player until they see them. Hollow yellow marks on the watch indicate a search.
Crouch with C or the crouch button to shorten visual detection range. A suppressed
attack during recovery leaves the scripted mission actor alive.

- `scripts/roamers.gd` sets hearing distances, sight checks and three-stop patrols.
- `scripts/main.gd` selects navigable spawn positions and sends sound events after
  successful shots, melee impacts, explosions and sprint steps.
- `tests/roamer_hearing.gd` exercises patrols, sound, cover, escape and watch state.
- `tests/recovery.gd` covers the recovery timer, mission credit and lost gear.

## Checks
Import once with `godot --headless --import --path .`, then:

- `tools/check.sh` is the quick set. GitHub also runs it at every upload.
- `tools/check.sh full` plays the whole story and tries every rock. Run it before a version goes live,
  or put the `before live` label on the pull request and GitHub does it.
- `tests/story_playthrough.gd` takes `-- --seed=2` to vary the fights and `-- --from=8` to start later.
- `tests/hud_views.gd` and `tests/landscape_views.gd` take pictures. `tests/draw_load.gd` counts what
  is drawn on phone settings.

Each test says at its top how to run it. They need `XDG_DATA_HOME=$(mktemp -d /tmp/bj-ravine-XXXXXX)`
so that they never touch a real save.

## Forest trading post

Rescue Lusth and approach the food truck with no living infected within 12 metres.
The outdoor counter opens directly on Orders. Two offers rotate each in-game day.
Each can pay once per day per run. Orders are optional and do not advance chapters.
Sell all valuables leaves gear and supplies in the pack. The run saves after each
successful outdoor transaction. Workbenches and indoor shops do not offer orders.

Run tools/check.sh for the trading regression. It uses an isolated save and sets
the rescue encounter directly, then chooses the shop directions. For release testing, also play through the rescue,
trade, reload, and return the next day on a physical phone.

## Backpack progression

A new run starts with 30 carrying capacity. Discovering 1, 3, 6, 10 and 15
different named supply locations adds six each time. The Bag shows progress.
Reopening another crate at the same location or waiting for a refill cannot
earn a second upgrade. Loading a previous save credits its searched locations.

Chapter three adds six capacity at the supply truck and four at the medical
truck. This covers the required supplies even with a full pack. Both trucks and all exploration milestones bring capacity to 70. Automatic
level rewards add one for medicine, three for fuel and one for ammunition
once per reward band. The swamp truck and Mara’s note add six and two more.
The maximum with all rewards is 83. These bonuses follow saved progress.

Use tests/park_loot.gd for milestones and tests/farangi.gd for full-pack
truck searches. Append `-- --scavenge` to the isolated story playthrough
command to exercise Take what fits along the route and log cash and weight.

## Supply crate storage

At a named crate, choose Store to move one spare consumable, material or valuable
per tap from the bag to that crate. To reuse an emptied crate, stand beside it
and open Bag, then Store. Weapons, clothes, ammunition and cash stay out of storage.
Stored items stay at that location through refills and reloads. Take all and Take
what fits collect only new loot. Select a stored stack to withdraw as much as fits.
The supply journal shows the amount stored. Storage is host-only in co-op.

The campaign test checks the final wallet against starting funds plus net earnings.
The swamp test also verifies the final $400 payout and guards against duplicate claims.


## Browser updates and exploration checks

The current branch includes nine supply leads. A crate note can reveal another
location in Bag → Supplies. Pinning a lead does not count as visiting that site.
The pickup screen forecasts the resulting pack weight and cash. It warns when
taking everything would slow movement. See tests/park_loot.gd and tests/watch_handoff.gd.

The first radio conversation offers an extra question if the Army archive was
opened. During Lusth’s rescue, asking for directions allows an optional watch pin.
The ordinary rescue choice keeps the player’s existing pin. See tests/trading.gd.

Follow tools/web/PUBLISH.md for incremental builds. Run
`python3 -IB tools/web/cache_test.py` to check block reuse and damaged cache
recovery. Verify both browser packs before publishing. A Git push alone does
not update the demo. Keep the existing demo and rollback files until deployment
space and the replacement build have been verified.
