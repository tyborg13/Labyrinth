# Iskaldra editable cutout and combat presentation

The editable Iskaldra case is [v03](../experiments/cutouts/iskaldra/v03/README.md).
It forks `feedback_v02`, with the release-branch sampler used as the motion
baseline. See [dragon boss encounters](dragon_boss_encounters.md) for encounter
mechanics and [Actor presentation](actor_presentation.md) for board travel and
room fitting. The retained `v01` evidence below documents the original cutout.

Iskaldra uses one persistent 512×512 SubViewport per actor. The front and rear
Skeleton2D rigs keep the same 17 joints, action names and directional policy.
Rigid parts and the four hind-leg/hip-fill meshes use the production cutout loader.

## Art and anatomy

The approved staggered-feet front uses the fang patch at raw rectangle
`[290, 566, 476, 712]`. The approved rear is take A of the 180° paint-over.
[Both source bindings](art_identity/adoptions/iskaldra) retain the unedited
input files, the front `raw_steps` composite, the gate's processed pixels and
review sheets. The gate keys and reduces both paintings. The rear then receives
one whole-image nearest-neighbor fit to match the front's ground-to-antler
height within the full silhouette tolerance. No palette or outline step is applied.

The centered support plane uses the projected midpoint of the two hind soles
for each view. The foreclaw landmarks, rear foot directions, and lower tail
contour stay in the painted registration. Iskaldra retains his half-tile
footprint center and 1.78 art scale. The front and rear painted heights are
224 and 230 source pixels including the tail, or 192 and 190.229 pixels above
the registered support midpoint. The director compared the native fight frames
with the approved reference and confirmed the 1.78 draw scale.

Wings, antlers and head, foreclaws and tail are rigid. The rear paints the
front far side as its near side, and its far side corresponds to the front
near side. `source/anatomy.json` records the visible ownership and the socket
polygons. Every concealed pixel comes from the same registered painting.
`build_case.py` copies those pixels beneath the visible ownership and supplies
shared hip, knee and cuff weight fields for each pair of leg and hip-fill
meshes. The support solver preserves the signed bend of each painted chain
while planting both rigid hind paws. The body-height ratio scales the
coordinated idle bob. Whiteout Lance's existing release phase samples the
new head-space maw registration.

The dfx-03 body effect uses the approved hue 0.50–0.58, saturation at least
0.35 and value at least 0.70. It bakes the key and edge pools from each view's
paint. A rigid emitter follows its part transform and a mesh emitter follows
its posed triangle. Reduced motion selects the directional rest pose, with
steady glints and no frost drift.

The production layouts and parts are density-treated. The director rebaked both
shipped rests and updated the shadow cache in `eb28eb893`.
`tools/drr01/adopt_native.sh` stages both validated renderer bakes together,
records density bindings, updates the Iskaldra shadow entry and re-pins the
affected assets. The [implementation report](../tools/drr01/result.md) records
the preview and final capture commands.

## Runtime and timing

`IskaldraAction` maps existing resolved effects to dragon presentation. It never
resolves a move, damage, status, surface or initiative result. The four families
are a foreclaw rake for Rime Talon, a head/maw gather and thrust for Whiteout Lance,
a rigid-wing crystalline release for Shatterstorm, and a guarded wing fold for
Crystal Mantle.

| Clip | Authored time | Existing result boundary |
| --- | --- | --- |
| Idle | 2.0 s loop | No combat result |
| Walk | 0.8 s authored cycle fitted to each tile's inherited travel time and distance | Resolved path and footprint center |
| Talon | 0.32 s preparation + 0.24 s effect | Existing melee progress 0.42 |
| Lance | 0.24 s preparation + 0.672 s effect | Release 4/42, arrival 14/42 |
| Storm | 0.36 s preparation + 0.24 s effect | Existing area progress 0.38 |
| Mantle | Existing 0.48 s floating-status presentation | Existing status application |

Preparation occurs before the existing attack effect clock. `cutout.json` maps
editable playback time to the same sampler phases. The whiteout projectile uses
a fixed authored maw release socket, so its launch point does not follow head
recovery. Its trajectory destination, shards, arrival, surfaces and damage clock
remain controlled by the existing ice effect. Iskaldra's melee stance remains
planted while the arm performs the attack.

Combat-board routing uses `enemy_cutout_facing.gd`: active movement/actions retain
their resolved direction; idle watches the player after completed movement. A
2×2 actor uses doubled coordinates to preserve its half-tile center. The same
policy selects front/rear and their reflections. Reduced motion displays the
same directional rest art. Death freezes the current pose and dissolves that
same texture; destination echoes and retained drawing layers share the actor's
texture. The turn clock uses the dedicated portrait.

The enemy definition, 2×2 footprint, boss bar, HP, initiative, reward, freeze
immunity, frost armor, ranges, damage, terrain and other actors' resolution are
unchanged. Existing analytics descriptors and append-only local events require
no schema change because the resolver and event creation are unchanged.

## Historical v01 reproduction

For the original integration, use the maintained `tools/cutout_workflow.py` commands to validate, segment, skin,
inspect and verify the case. `author.py` records ownership and `build_rig.py`
records the rig/hidden-material/weight-field inputs. Choose new output revisions
when rerunning segmentation or skinning; those commands refuse overwrites.
`promote.py --native-rest-dir <native-output>` copies the selected case closure
and native bakes to the production namespace. Do not substitute registered
sources for these rendered rest images.

`capture.py --output <fresh-directory>` uses the maintained native visual runner,
validator, video packer and `verify_render`. Its explicit shared-GPU lease wait
accommodates concurrent workers without disabling serialization or extending the
actual capture watchdog. Freeze case/runtime/rendering inputs for the complete
wait and capture. Re-run proof after any bound input changes.

Focused checks are `tests/iskaldra_cutout_test.gd`; the full suite calls its
extracted suite. `tests/iskaldra_cutout_asset_probe.gd` compares every sampled
production pose with the editable case across all four directions and checks
native rest bakes. `tests/iskaldra_cutout_gameplay_probe.gd` exercises actual
RunScene input, resolver outcomes, effect boundaries, support-foot registration,
player repositioning, reduced motion, target previews, controller cancellation,
multiple bosses and death at 1920×1080 and 100% UI scale.

`tests/iskaldra_cutout_pack_test.gd` builds a production-only PCK. The matching
unmodified macOS 4.6.1 debug export template boots the isolated
`tests/fixtures/iskaldra_cutout_export_smoke.gd` entry scene with `editor=false`,
without the source project, tools, experiments or an imported asset cache. This
checks cutout packaging, not a complete platform release or Windows execution.

## Retained proof and inspection

`v01/proof_v2` contains the native editable scenes, complete front/rear cycles,
round-trip comparisons, support/bounds measurements and the cutout review movie.
The capture binds its rendering inputs and every retained output. Twelve
saved-scene reload samples are pixel-identical. The native pose comparison
checks 900 samples across front, rear and both reflections.

`runtime_v4` binds 1,637 inputs for the final gameplay capture. Its native asset
capture was freshly produced after the gait fix; `asset_proof_transfer.json`
verifies the 1,635 relevant original inputs remained unchanged after correcting
the separate gameplay probe's reduced-motion assertion. It
supersedes the earlier proof after peer review identified an entry/exit foot
jump. The old within-walk drift check excluded those transitions. The corrected
probe retains support history across idle/walk boundaries, requires both entry
and exit checks, and saves adjacent native PNGs around each transition. Focused
regressions compare every bone’s start/end transform to rest and test support
cancellation with different finite path lengths. `review_fix.json` records the
finding and correction.

The final gameplay proof contains 18 clips, 1,596 native samples and 88 retained
native PNGs, including forty adjacent walk-boundary frames. Maximum supporting
sole drift is 0.000252 screen pixels; entry/exit drift is at most 0.000069 pixels.
All 118 captured reduced-motion samples retain the directional rest pose at
phase zero while their actor translates. Reduced motion intentionally has no
supporting gait, so it is excluded from the planted-foot measurement.

Native gameplay compares exact player/enemy, terrain, trap, surface, event and
initiative outcomes against the unchanged resolver. All four Rime Talon paths
move two tiles and apply 12 damage; Whiteout Lance applies 8, Shatterstorm applies
7 and creates its existing Ice pattern, and Crystal Mantle grants one armor
layer or two with its revealed Ice fuel. Controller checks use simulated
modality and RunScene handlers, rather than a physical gamepad.

The gameplay movies preserve actual monotonic sample intervals at 60 fps through
frame repetition, without interpolating poses. Raw gameplay JPEG intermediates
are compacted only after movie encoding and a full decode pass; all their
timestamps and SHA-256 digests remain in the bundle. Native PNGs, complete
movies, boundary sequences and representative travel stills are retained.

The full Godot suite and focused cutout suite pass. Both suites were rerun
after the grounded finite-path gait correction. The production-only PCK build and unmodified export-template
runtime pass with `editor=false`. Logs and a byte-preservation audit are retained
in `runtime_v4`. The full suite emits the existing legacy-save migration and
ObjectDB shutdown warnings; Windows and a complete release export were not run.

Visual review at 1920×1080 and 100% UI scale checks the boss silhouette, stable
HUD/shadow registration, readable target feedback, turn-clock portrait, all four
directions and action extremes. Animation adds anticipation while the existing
FX/result clock still determines impact. Reduced motion keeps directional rest
art. No new controls, rules copy, icons, balance assumptions or analytics fields
are introduced.

The self-healing boss fixture opens before Rime Talon, with Iskaldra at `4:2`, the
player at `2:4` with 80 HP, and movement, defense and attack cards available. It
regenerates and independently verifies the pre-action save before launch. The
first two Pass actions advance player initiative; the third makes Iskaldra move
from `4:2` to `2:2` and strike the player at `2:4` for 12 damage:

```bash
cd /Users/borgerding/.codex/worktrees/317f/Labyrinth && python3 tools/inspection_fixture.py --project /Users/borgerding/.codex/worktrees/317f/Labyrinth --task-id animate-iskaldra-cutout --run-id animate-iskaldra-cutout-inspection --godot godot --godot-home-root /private/tmp/labyrinth-godot-home --manifest /private/tmp/iskaldra-inspection-precheck.json --launch --scenario boss --enemy-types iskaldra --enemy-positions 4:2 --enemy-intents rime_talon --player-position 2:4 --player-hp 80 --player-max-hp 80 --hand quick_stab,brace,sidestep_slash,bone_dart,patch_up --summary 'Iskaldra before Rime Talon. Continue, then press Pass three times to see two tiles of travel and its claw strike. Move around the boss afterward to inspect facing.'
```

The task remains local until user inspection and explicit publication approval.
