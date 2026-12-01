# Vaeloryx editable cutout and combat presentation

The 2026-09-27 playtest revision is authored in `experiments/cutouts/vaeloryx/feedback_v02`, copied from the current production baseline. Current idle/art changes and their verification status are recorded in [the feedback cutout notes](../playtest/dragon_cutout_feedback_notes.md). Older `v01` evidence below describes the original integration; do not replay those historical builders over the current rig. Current encounter mechanics are specified in [dragon boss encounters](dragon_boss_encounters.md).

Current travel cadence, floor registration and room fitting are specified in [Actor presentation](actor_presentation.md); the timings and offsets below describe the original integration.

Generated proof paths cited below are retained in the [external roster evidence archive](enemy_cutout_roster_integration.md#evidence-archive-and-compact-history). Editable source cases remain in this repository.

## 2026-11-30 · Rear far fore leg occlusion

The owner's vaeloryx-rear-leg verdict identifies the far fore leg as the
occluded limb. The four far fore paint layers are removed from the rear
view. Their joints still run the same gait and action poses. The original
far hind leg and contact register are retained. The hidden fore contact is
derived from the near fore sole plus the hind pair's far-minus-near
offset, about (112.798, 189.866). The ground capsule is rebuilt from the
four contacts. The authored rear floor anchor stays at
(136.23829431438128, 206.4096989966555) to keep Vaeloryx on the same board
point.

The director's masked erase supplies the gated rear painting. The rig
uses the retained drr-22 layers with the director's rest seam pixels
and hidden-at-rest repairs. In drr-27, the near wing and fore leg can
enclose a pocket of open floor mid-stride. The rear proof checks the rest
position of each covering retained layer before counting a pocket as a
tear. The [drr-27 proof](../tools/drr26/result.md#drr-27) records the exact
rest, repaired pixels, remaining tears and seam candidates.

## 2026-11-30 · Rear left hind paw

The director's second masked rear edit changes the far hind shin and
right-pointing paw. The four re-cut parts include the two overlap pieces.
The ankle registers at (64, 202) in source pixels and the other joints and
clip clocks retain their existing values. The painted sole updates the
rear centroid and ground capsule. The sampled action envelope retains
its board reservation. The original front pixels and certificate assets
remain the references for the rear gate. The size exceptions bind the
owner's vaeloryx-head-rig verdict.

The staged rest is the CPU composition of the re-cut paint. The native
launcher rebakes the 255×255 rear rest, records density and refreshes the
shadow binding before capturing the fight. See the
[drr-22 round 1 proof](../tools/drr22/result.md#round-1--rear-left-hind-paw).

## 2026-11-30 · Board scale

Vaeloryx uses front art scale 2.55 and rear scale `2.55 × (1.65 / 1.82)`.
Both painted-sole centroids still register to the 2×2 footprint centre.
The catalog's `art_offset_y` remains 8 and registered combat art uses its
source-space anchors. The sampled action envelope includes both views and
reflections and retains the previous screen-space headroom, including the
existing framing margin. Intent clearance follows the submitted facing and
reflection. The movement scheduler retains the 1.82 reference cadence while
fitting whole support cycles to the new source-pixel travel per tile.

The density registry records the new draw scale. Its processing settings
and native rest receipts still describe the approved pixels. Both texture
shadow entries reproduce from those same rests, with live dimensions
supplied by the board. See the [drr-22 proof](../tools/drr22/result.md).

## 2026-11-29 · Director's rear head edit

The rear adoption replays a single masked head edit in the original
processing frame. The production assembly combines the new gated head and
neck with the 25 untouched rear parts. The two concealed collar fills use
opaque neck texels so that articulation does not reproduce the foreground
wing arm. The head stays rigid at the skull base and the collar uses the
existing body, neck and head chain. The head edit retains the scale, floor
registration and clip timing. See the [round 1 proof](../tools/drr17/result_1.md).

## 2026-11-29 · Rear rig review fixes

Intent-chip coverage and the intent contour now use the registered rear
rectangle and reflected rear rest when Vaeloryx turns away. The cached texture
shadow uses that same rectangle and rear rest. The reflected shadow mirrors the
silhouette before applying the existing light projection. The approved front
keeps its drr-12 certificate. The native rear rest carries a separate digest for
its rear paint. See the [drr-17 proof](../tools/drr17/result.md).

## 2026-11-29 · Grounded rear candidate

The editable `experiments/cutouts/vaeloryx/v04` fork keeps the approved
v03 front and binds the director's single rear painting to its grounded
23-joint graph. The K=4 processed canvas supplies the rear paint. The final
round sets the rear draw scale to 1.65 and keeps the front at 1.82. The
254.10 px rear is 1.099334 times the front's drawn height. Dragon rear rests
must stay within the gate's drawn-height band and at most 1.10 times their
front rest's drawn height. Scale about the exact centroid of the painted
soles, which the board registers to the two-by-two footprint centre.

The rear capsule uses the two furthest contacts, the maximum perpendicular
distance plus eight source pixels, and alpha 0.62. It projects through the
same rear-scale body rectangle. The ground contact recipe and native
rest pixels stay in source coordinates.

The rear uses the front clip table and action clocks. The rear gait mirrors
the diagonal support pairs and derives its travel from the painted leg
reach. Resolved travel still fits whole cycles to each tile segment.
Razor Dive's strike trail uses the rear near foreclaw through Vaeloryx's
renderer. Hollow Gale and Skyhook retain their shared action routes.
Death dissolves the last submitted grounded pose in either facing.

The live board, reduced-motion rest, movement preview, intent-chip soles,
ground contact and death submission use the new rear. The existing cached
texture shadow still selects the front artwork. The cache also has an updated
rear entry. The director's native bind is retained. The updated encounter
campaign and the owner's verdict are pending. See the
[drr-16 report](../tools/drr16/result.md) for the gate sheet and proof commands.

## 2026-11-28 · Grounded front staging

The front in `experiments/cutouts/vaeloryx/v03` uses the approved single
olive painting. The production front has 23 joints, with a rigid head and
jaw, continuous rigid wings, four rigid claws, and skinned neck, legs and
tail. The former rear keeps its 15-joint graph and airborne sampler. Both
graphs load through their respective view layouts.

The registered front is 127 art px tall. The two-times reference is 255 px
at the showcase's silhouette threshold, and the two-times registration is
254 px. The average of the four painted soles, (119.953947, 225.011766),
registers to the same 2×2 half-tile centre used by the board and its shadow.
The catalog retains art scale 1.82 and vertical offset 8.

The 0.70-second editable gait uses a planted diagonal step with 64% stance.
Live travel fits whole cycles to each resolved segment, cancelling board
translation at every planted paw. The depth-4 rehearsal resolves 38.021286
source px of travel per cycle and a 24.333623 px stance stride. Razor Dive
registers its strike to the near foreclaw. Hollow Gale and Skyhook retain
their player-tile routes and result clock. The front guard remains available
on the block presentation. The current Eye of the Storm resolves retreat
and attacks, so the separate guard take exercises the authored pose on board.
The front dissolves from the last submitted pose.

The 255×255 composed still supplies catalog and static fallback art. The
128×128 turn-order portrait uses a crop centred at (73, 191). Native rest
rebake, decoded rear comparison and renderer inspection remain in the
director's proof handoff. See the [drr-08 report](../tools/drr08/result.md).

## Historical integration

## Design and scope

The combat board should make Vaeloryx's facing, dive contact and wind release
readable while the player chooses movement, cards and Pass through the existing
pointer, keyboard and controller paths. The pale ivory/teal dragon retains its
accepted front painting and its 2×2 boss footprint. A matching rear painting,
reflections and a creature-specific skeleton supply directional presentation.
Body/HUD/shadow anchors and the boss dossier remain stable. Native proof targets
1920×1080 at 100% UI scale, including reduced motion, completed player movement,
multiple actors, real action outcomes and death.

This is presentation work. `data/enemies.json`, combat rules, the boss library,
spawn pools, targeting, terrain/minion interactions, rewards and analytics
boundaries remain authoritative. The existing boss has 58 HP, initiative 12,
80 reward embers, a 2×2 footprint, the boss bar and Immobilize immunity. Hollow
Gale uses `gale_force`; Skyhook uses `pull`; Razor Dive resolves `move_toward`
then `melee`; Eye of the Storm resolves `move_away` then `block`.

## Art and motion contract

The fresh case is `experiments/cutouts/vaeloryx/v01`. Its source originals,
generation requests, dispositions, digests, whole-view registration, explicit
ownership polygons/contour transfers and concealed-joint recipes are retained.
The front source is unchanged. Generated underbody scales supply only hidden
joint material beneath fully opaque source pixels at rest. The rear source is
registered once to the 255px canvas; individual visible parts are never resized.

Fifteen bones represent the root, body, neck/head, two wings, two forelimbs with
separate rigid claws, the tucked hindlimb/claws and the long curled tail chain.
The front cranial surface remains partly occluded by its accepted wings. The revised rear drawing exposes a separate head and places both wing roots at the shoulder girdle beside the neck; its new generation request, registration, ownership and skin recipe live in `feedback_v02/source`. The rig uses the production Skeleton2D mesh
loader. Idle uses one coordinated two-second breathing phase: the body rises 2.4px, the head rises slightly farther, while wing tips, claws and tail move less through connected joint skins. Every local basis remains rigid; the painting no longer translates as one piece. A traveling wing cycle accompanies 96:48 source pixels in 0.70 seconds.
The creature is airborne; no planted-foot claim is made.

Razor Dive prepares above and behind the target direction, sweeps its claws
through contact and returns to the registered body. Hollow Gale gathers its
wings inward before an outward release. Skyhook opens then scoops inward. Eye
of the Storm settles into a brief defensive hover. Source-pixel action offsets
are confined to the padded art canvas; the resolver owns logical movement.

Production integration, native verification and regression checks are complete.
Exact-commit peer review and the final playable fixture are recorded in the task
handoff after the branch is committed.

## Runtime ownership

`assets/units/vaeloryx_cutout` contains production paint, two layouts and baked
neutral silhouettes. `scripts/vaeloryx_cutout/{rig,motion,renderer}.gd` owns the
15-bone topology, phase sampler and persistent per-actor viewport. The shared
board registration is additive to the protagonist and Stone Warden. Presentation
uses the shared enemy-facing policy with doubled tile coordinates for the boss's
half-tile center. Idle updates after displayed player movement completes.

The logical 255px body remains inside a padded 512px canvas at offset (128,128).
HUD, neutral shadow and obstruction geometry use the baked logical body. Travel
phase derives from the resolved board path and source-pixel scale; the hover
sampler never changes occupancy. Action phases map the authored 42% release to
the existing melee 42% and wind 50% feedback boundaries. Dives last 0.8 seconds,
wind gestures 1.0 second, and the defensive pose follows the existing 0.48-second
block presentation. The existing resolver applies results and emits analytics.

`wind_feedback.gd` gives these two wind actions the existing teal air ribbons,
directed outward for Hollow Gale and inward for Skyhook. It uses the original
player tile, since a pull's final adjacent tile previously selected the shared
melee-slash fallback. Travel reaches its endpoint at the unchanged 50% result
boundary. This specialization leaves effect kinds, action types, the resolver,
other enemies, previews and existing Umbra clipping intact.

Reduced motion uses the new directional still art. Destination previews share
the real actor texture; death freezes that same pose for the existing dissolve.
Independent Vaeloryx instances retain separate textures. The dedicated portrait
remains `assets/art/portraits/vaeloryx.png`. Export presets explicitly include the
new layout JSON; production scripts do not reference experiments or tools.

## Reproduction and evidence

The namespaced scripts in `tests/vaeloryx_cutout_*` cover focused runtime contracts,
actual RunScene presentation, production-versus-case native pixels and packaging.
`experiments/cutouts/vaeloryx/runtime_v01` retains logs, package digests, source
preservation checks and the preliminary inspection audit. The front source,
registered image and final ownership reconstruction have identical RGBA pixels;
the production source file is also byte-identical to its retained original.

The full Godot suite passes after replacing two obsolete Vaeloryx sprite-sheet
expectations with cutout expectations. Other dragons retain their existing sheet
checks. The focused suite passes, as do 16 cutout-workflow and 16 visual-runner
Python tests. The isolated production PCK loads both facing layouts, all paint,
15 bones and all six motion clips in the unmodified Godot 4.6.1 macOS debug
export template (`editor=false`). The logs retain the environment's certificate
warning and the full suite's established ambiguous-save and ObjectDB warnings.

The 27-case RunScene logic audit checks all four directions for idle, dive,
Gale, Skyhook, guard and completed player movement, plus reduced motion, death
and a Gale blocked by the arena corner. Gale follows the existing resolver's
passable-tile selection, including movement along a wall; it is not constrained
to a straight ray. Actual results and appended action events match independently
resolved expectations. The retained logic-mode manifest explicitly identifies
headless draw-signal advancement and is not a native visual claim.

The final native `runtime_v01/gameplay` capture passes the same 27 scenarios in
actual RunScene, retaining 118 PNGs at 1920×1080/100% and full action videos with
88.667 seconds of measured timing. The retained package has input/output hashes;
duplicate JPEG encoder inputs remain in the original isolated capture, with
their digests retained. `runtime_v01/visual_review.md` records the inspected
frames, full-cycle sheets and affected UI rubric results.

`runtime_v01/assets` compares all 772 front/rear/reflected native samples with
the production renderer pixel for pixel. All samples fit the fixed canvas, with
at least 127px of margin, and both shipped 255px neutral images exactly match
the final assembly. All 24 full-cycle contact sheets were inspected. The current
maintained `native_v01` render contains 480 authored frames, 12 pixel-identical
AnimationPlayer save/reload comparisons, editable front/rear scenes and a timed
study reel. `verify-render` passes all 1,030 input and 1,279 output digests.

The cutout render command accepts an optional `--gui-lease-timeout`, matching the
small forwarding change coordinated for this enemy batch. It changes only the
shared renderer lease wait. Startup and capture watchdogs remain unchanged.

The draft inspection uses seed 105, room (4,0), the real Hollow Gale boss room.
Vaeloryx starts at (4,2), the player at (4,5), with 100 HP and a useful five-card
hand. A separate placement audit confirms the entire initial 2×2 body is clear.
The first Pass advances the normal initiative clock; the second triggers Razor
Dive, moves the boss to (4,3), and applies 14 damage. Further turns exercise its
normal intent choices. The final fixture must be regenerated and independently
verified after exact-HEAD reviewer signoff.

Remaining limits: the shadow is a static neutral silhouette; the wing-occluded
head remains faithful to the source's ambiguous anatomy. Alternate resolutions,
UI scales, Windows execution and physical controller hardware are not claimed.
The standard fixture is regenerated after structured exact-commit peer signoff.

## Commands

Run these from the task worktree. Native captures need a fresh output directory
and the shared renderer lease; submit only one at a time. The maintained render
includes the complete front/rear cycles, editable scenes, reload comparisons,
input/output digests and authored-speed preview encoding.

```sh
python3 tools/cutout_workflow.py validate experiments/cutouts/vaeloryx/v01/cutout.json
python3 tools/cutout_workflow.py render experiments/cutouts/vaeloryx/v01/cutout.json --output experiments/cutouts/vaeloryx/native_v01 --task-id vaeloryx-the-hollow-gale-editable-cutout-and-gameplay-animation --backend metal --gui-lease-timeout 1800
python3 tools/cutout_workflow.py verify-render experiments/cutouts/vaeloryx/v01/cutout.json --output experiments/cutouts/vaeloryx/native_v01
python3 tools/godot_task_runner.py --task-id vaeloryx-the-hollow-gale-editable-cutout-and-gameplay-animation --stream -- godot --headless --path . --script tests/vaeloryx_cutout_test.gd
python3 tools/godot_task_runner.py --task-id vaeloryx-the-hollow-gale-editable-cutout-and-gameplay-animation --stream -- godot --headless --path . --script tests/run_tests.gd
```

The separate `tests/vaeloryx_cutout_asset_probe.gd` covers all four direct/reflected
views, all action phases, 512px bounds, case/production equality and shipped-rest
equality. `tests/vaeloryx_cutout_gameplay_probe.gd` records actual RunScene input,
resolved outcomes and append-only analytics in all four directions. Run both
through `tools/visual_probe_runner.py` with `--no-headless`, native Metal/mobile,
the task ID and `--gui-lease-timeout 1800`. Its `--logic-only` mode is explicitly
headless evidence and does not replace the native captures.
