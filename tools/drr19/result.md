# drr-19 · Vyraketh rear adoption

The director’s `vyraketh-back-3` candidate is staged in `codex/drr-19`.
The comparison base is `codex/release` at `d4397ee6ad88615d674c6ea2a6fed1854ec11bcd`.
The depth-4 fixture opens **The Cinder Crown**, room `4,0`, with Vyraketh
and a Cinder Droplet. The comparison takes isolate the boss in the same room
and use the same proof state on both sides. Risk tier is high. Owner inspection and certification are pending.

## Round 1 · Director repaint v1210

The editable case and staged production rear now use `13_back_tail_b.png`
from `img-drg22-vyr-tail`, take b, with the director’s `tone_t4.json`.
The staged source and processed preview match the supplied bytes and pixels.
The gate retains the 193×188 drawing at `[32,58]`, measures value
`0.174678` and chroma `0.188503`, and passes both rear consistency checks.
The superseded t3 files were removed from the active reference and adoption
folders. The earlier take remains in the history below.

| Joint | Round 0 | Round 1 |
| --- | --- | --- |
| `tail` | `[100,168]` | `[101,166]` |
| `tail_tip` | `[108,233]` | `[103,231]` |

The new ownership cuts and support crops follow the painted taper and spade.
Only the two tail joints and the `tail` and `socket_tail` meshes changed.
Outline differences required a few ownership updates and shifted the
torso crop’s left edge two pixels. The other 19 joints, floor registration,
stride, idle multiplier and clip timing retain their round-0 values. The
existing rear roar neck cap stays at ±0.20 rad. All four soles remain inside
the footprint inset with the current painted pixels and the inherited
floor anchor. The approved tone selected three extra rear FX texels on the
far haunch. The FX settings retain their prior values.

The authorized bob-test change reads the measured ratio from the layout for
either facing. The assertion and its message are preserved.

[Current art gate sheet](../../spec/art_identity/adoptions/vyraketh/rear/review.png) ·
[Current metric record](../../spec/art_identity/adoptions/vyraketh/rear/review.json) ·
[CPU contact sheet](sheets/rear_cpu_contact.png) ·
[Rest tail root](sheets/rest_tail_root_4x.png) ·
[Roar tail root](sheets/roar_tail_root_4x.png) ·
[Death tail root](sheets/death_tail_root_4x.png) ·
[FX source texels](sheets/fx_keys_2x.png)

```text
DRR19 TONE pixel_sha256=cb31d38f249d7ddead67d228d38f7e8b4205de7bfb26f53d97b7ab6f2a827108 MATCH
DRR19 PROCESS pixel_sha256=7163c9ace5041b6c8e500bd381073c601d1aadd0dfa1e8b1c5ff3d2d3b957e26 MATCH
ART IDENTITY REPLAY: PASS /Users/borgerding/workspace/Labyrinth.worktrees/drr-19/spec/art_identity/adoptions/vyraketh/rear/kit.json
DRR19 BUILD joints=21 parts=31 meshes=13 stride_px=19.226847 body_ratio=0.941333 rear_height_ratio=0.784444
DRR19 REGISTRATION anchor=(135.674106, 202.979142) height=144.979142 half_width=31.896353
DRR19 PINS UPDATED rear
DRR19 STAGE rear_parts=31 orphan_share=0.090017 mode=clean grid=0.68 partition=exact_source
DRR19 SHADOW SCOPE PASS unchanged_entries=67
DRR19 SHADOW STAGED REST PASS entries=1
CUTOUT_WORKFLOW_EDITABLE_CHECK: PASS (868 loaded pose samples; pixel parity requires native rendering)
DRR19 FIGHT DRY RUN rest_back PASS frames=1
DRR19 CASE parity_error=0.000000 walk_max_plant_drift=0.000055 fixed_plant_error=0.000046 minimum_supports=2 front_samples=611
DRR19 FRONT LIVE unchanged=true samples=2/2 PASS
DRR19 REAR HUD reflection=l coverage_w=178.679 art_w=178.679 gap_rear=-146.000 gap_front=-146.000 PASS
DRR19 REAR SHADOW reflection=l source=res://assets/units/vyraketh_cutout/rear/rest.png PASS
DRR19 REAR HUD reflection=r coverage_w=178.679 art_w=178.679 gap_rear=-146.000 gap_front=-146.000 PASS
DRR19 REAR SHADOW reflection=r source=res://assets/units/vyraketh_cutout/rear/rest.png PASS
DRR19 REAR SHADOW REFLECTION distinct_meshes=2 PASS
DRR19 OTHERS unchanged=true enemies=43/43 samples=172/172 PASS
DRR19 SIZE drawn_height_ratio=0.964103 soles_inside=4/4 PASS
DRR19 cinderfall rear frames=67 budget=PASS tears=0
DRR19 crownfire rear frames=67 budget=PASS tears=0
DRR19 death rear frames=41 budget=PASS tears=0
DRR19 hit rear frames=24 budget=PASS tears=0
DRR19 idle rear frames=121 budget=PASS tears=0
DRR19 kindle rear frames=67 budget=PASS tears=0
DRR19 maw rear frames=52 budget=PASS tears=0
DRR19 rest rear frames=1 budget=PASS tears=0
DRR19 roar rear frames=116 budget=PASS tears=0
DRR19 walk rear frames=55 budget=PASS tears=0
DRR19 FOOTPRINT rear cinderfall frames=134 outside_px=0 worst=-@0 PASS
DRR19 FOOTPRINT rear crownfire frames=134 outside_px=0 worst=-@0 PASS
DRR19 FOOTPRINT rear death frames=82 outside_px=0 worst=-@0 EXEMPT
DRR19 FOOTPRINT rear hit frames=48 outside_px=0 worst=-@0 PASS
DRR19 FOOTPRINT rear idle frames=242 outside_px=0 worst=-@0 PASS
DRR19 FOOTPRINT rear kindle frames=134 outside_px=0 worst=-@0 PASS
DRR19 FOOTPRINT rear maw frames=104 outside_px=0 worst=-@0 PASS
DRR19 FOOTPRINT rear rest frames=2 outside_px=0 worst=-@0 PASS
DRR19 FOOTPRINT rear roar frames=232 outside_px=0 worst=-@0 PASS
DRR19 FOOTPRINT rear walk frames=110 outside_px=214 worst=claw_hind_far@14 EXEMPT
DRR19 HUD rear mirrored_radius=109.042982 top=-146.273057 bottom=42.520858 PASS
DRR19 RIGID max_basis_error=0.000001 PASS
DRR19 FX rear emitters=19 parts=hind_far,neck,socket_hind_far,socket_neck,socket_wing_far,torso front emitters=24
DRR19 FX BIRTHS cinderfall=44/0 crownfire=44/0 death=0/0 hit=35/0 idle=55/0 kindle=44/0 maw=43/0 rest=0/0 roar=55/0 walk=44/0 PASS
DRR19 FRONT CERTIFICATE rows=26 PASS
DRR19 FRONT unchanged=true differing_frames=0 samples=611/611
DRR19 OTHERS unchanged=true protected_art_and_rig_files
DRR19 PASS clips=9
```

[Replay and frame audit log](../../output/drr19/round1/adopt.log) ·
[Per-frame measurements and joint budgets](../../output/drr19/audit.json)

| Rear check | Round-1 result |
| --- | --- |
| Focused Godot | `DRR19 FOCUSED GODOT PASS checks=3388 failures=0`. [Log](../../output/drr19/round1/focused.log) |
| Owner Feet | `PT15 OWNER FEET RESULT: PASS (55 assertions; 0 failures)`. [Log](../../output/drr19/round1/owner-feet.log) |
| Native rebake dry run | `DRR19 REST DRY RUN PASS views=1`. [Log](../../output/drr19/round1/rebake-dry.log) |
| Art inventory | `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)`. [Log](../../output/drr19/round1/art-inventory.log) |
| Board density | `DRR19 REAR DENSITY PAINT CHECK-OK parts=31` and `DRR19 REAR DENSITY RECORD REHEARSAL PASS front_record_unchanged=true`. The shared checker still requires the native rear rest and reports the existing whole-rig digest conflict. [Log](../../output/drr19/round1/density.log) · [Scoped rehearsal](../../output/drr19/round1/density-rehearsal.log) |
| Threats at rest | `THREATS AT REST TEST RESULT: PASS (15386 assertions; includes compass suite)`. [Log](../../output/drr19/round1/threats.log) |
| Dragon body FX | `DFX-03 MAP CAPTURE: PASS`. [Log](../../output/drr19/round1/fx.log) |
| Art identity lint | `Ran 113 tests in 88.279s` · `OK`. [Log](../../output/drr19/round1/art-lint.log) |
| UI identity lint | `Ran 25 tests in 5.262s` · `OK`. [Log](../../output/drr19/round1/ui-lint.log) |
| Approved content manifest | `Ran 1 test in 10.034s` · `OK` in one isolated run. [Log](../../output/drr19/round1/approved-content.log) |

The existing owner and judge verdict placeholders remain on the candidate.
Round 1 reuses the established proof defaults. The renderer rebake and board
captures remain owner-side. Use the native commands at the end of this report.

## Round 0 history

The sections below record the superseded round-0 take and its observed check
results. Paths to the gate sheet and CPU sheets now open the round-1 artifacts.

## Requirements

| Requirement | Implementation and acceptance |
| --- | --- |
| 1. Author and promote the rear | `v05` forks `v04` and promotes the new rear layout, parts and software bind. The shared catalog scale remains 1.76. Four paw contacts fix the centroid at the same half-tile center as the front. The 21-joint hierarchy, skinned neck, hips, legs and tail, rigid appendages, rear rest surfaces, planted travel, capsule and body FX are wired through production. The native readback step is pending. |
| 2. Art-gate adoption | The kit has one protected `tone_region` step. Both director digests match. The registry binds the staged rear and points to its candidate. The CLI review sheet and metric record retain the out-of-band 330.88 draw height. The candidate records the four-tile boss and director-specified shared scale as the reason. Chroma and value consistency pass. Owner and judge verdict placeholders remain on the candidate. |
| 3. One-command replay | `adopt.py` copies the protected files, reruns the gate, registers and stages the production rear, rebuilds the rear shadow and prints headless proofs. `adopt_native.sh` supplies the renderer and downstream recording. The shared density check uses a whole-rig digest, which conflicts with preserving the front certificate. The launcher preserves the front record and checks the rear independently. |
| 4. Compatibility and identity gates | New typed-array uses initialize through typed locals and append or assign operations. The identity lints and focused checks are recorded below. The existing Vyraketh bob test still expects the previous rear multiplier. |

## Decision details

1. The gate’s processed front is 219×239 and the new rear is 193×188, a height ratio of 0.786611. The shipped front is already registered at 179×195 and the rear stays at 193×188, yielding the measured fight-size ratio of 0.964103. Both use 0.925800 screen px per native source px in the depth-4 comparison. All four paw soles fit the 3 px inset in both reflections. Each measured overshoot is 0 px.
2. The 1254×1254 RGB raw and the supplied tone file were copied byte-for-byte. The processed placement is `[32,58]` at K 4. The density source partitions preserve all registered texels through the software bind.
3. The tail and haunches face the lower left, the neck and crowned head recede upper right, and the far wing sits behind the neck. The mirrored anatomical roles drive the rear gait, and the claw sprites keep their bind bases.
4. The rear keeps the original graph with 21 joints. The 31 parts and 13 meshes include shoulder, hip, neck and tail sockets, lower limb caps, a mouth lining and a separate rigid spade. Hidden material comes from opaque local donor pixels in the approved painting. Seeded fringe transfers keep stray visible paint attached to its owning anatomy. The larger skull-collar overlap keeps the raised-head joins covered in the Kindle and Crownfire witnesses. The rear roar alone has a rotation clamp, `neck = ±0.20 rad` (11.46°), after the original 0.32-rad channel folded the collar mesh. The shared timing and clip routing retain their current values.
5. The rear texture table scopes the alternate rest to Vyraketh. The texture projection, reflection-specific shadow geometry and board source use the rear layout. See the surface inventory.
6. The v04 clip IDs, durations, phase curves and result boundaries are inherited. The rear measured height multiplier is 0.784444, derived by applying the painted body-height ratio to the front’s registered motion scale. The rear stride is 19.226847 source px. Its live travel fit keeps the same tile clock. Idle and stationary actions lock the claws. Hit and death share the existing reaction transition. The death starts from the last submitted joint transforms. The matched roar rehearsal supplies an explicit rear approach to the live roar phase, including selecting the legacy rear rig on release for comparison.
7. The capsule follows the farthest two measured contacts, with its width equal to the farthest perpendicular contact distance plus 8 source px. The rest anchor is `(135.674106, 202.979142)`, the capsule half-width is 31.896353 source px and alpha is 0.62. The staged rear texture shadow matches a fresh extraction and the other 67 cache entries compare equal.
8. The existing key selects 16 rear flame sources along the approved back’s lava seams and 24 on the existing front. Actual particle birth positions remain covered by transformed paint in the headless clip sweep. The fight turn shows live particle cells from both views. Reduced-motion rest and death follow the existing effect policy.

## Surface inventory

| Surface | Rear path and witness |
| --- | --- |
| Board, rear and reflected rear | The existing facing selector uses the rear production rig and its registered draw rectangle. Live geometry samples cover both reflections. |
| Reduced-motion rest | The persistent renderer selects the rear bind while the HUD uses the rear rest texture. The focused wrapper exercises both reflections. |
| HUD clearance and intent coverage | Clearance and coverage project the rear rest at the reflected registered rectangle. Both measured coverage widths match the 178.679 px painted width. |
| Ground contact capsule | The rear profile and contact geometry submit from the live actor center and reflect with the same source scale. |
| Texture shadow | The rest cache extracts the candidate silhouette. Mirroring happens before the original light projection, and both shadow draws use the root origin. |
| Death dissolve | The existing reaction retains the submitted facing and starts from the submitted pose. The depth-4 rear death take exercises the real action and dissolve state. |
| Intent-chip soles | The retained placement code reads the rear claw contours and the production draw rect. `pt15_01_owner_feet_check.gd` passes. |
| Destination preview and movement echo | Both inherit the existing actor-keyed cutout and rear draw rect. Selection, animation state and texture continue through the same renderer. |
| Glow, embers and flame licks | The current data binds the rear through the existing source sampler. See the source-key witness and particle-birth counts. |

### Combat board changed lines

`55–57` declares the table. `12218–12224` and `12227–12230` select
rear HUD clearance. `16171–16176` loads and queues the rear rest.
`16784–16785` selects the rear draw texture. The shadow changes are at
`17410–17411`, `17422–17423`, `17425`, `17435`, `17446`,
`17454–17468`, `17513–17514`, `17620`, `17624–17625`,
`17627–17628` and `17637–17638`.

## Proof artifacts

[Art gate review sheet](../../spec/art_identity/adoptions/vyraketh/rear/review.png) ·
[All art metrics and exceptions](../../spec/art_identity/adoptions/vyraketh/rear/review.json) ·
[Protected-source receipt](../../spec/art_identity/adoptions/vyraketh/rear/source.md) ·
[Candidate entry](../../spec/art_identity/adoptions/vyraketh/rear/candidate_entries.json)

[Fight-size CPU contact sheet](sheets/rear_cpu_contact.png) ·
[Deepest-bend neck](sheets/roar_neck_4x.png) ·
[Wing roots](sheets/roar_wing_root_4x.png) ·
[Hips](sheets/walk_hip_4x.png) ·
[Tail root](sheets/death_tail_root_4x.png) ·
[Keyed FX texels](sheets/fx_keys_2x.png)

The contact sheet contains the rest and every authored clip. The `sheets/`
directory contains one 4× crop for each of the four joins in each row.
The sampler runs the authored and production rigs headless. The software
rasterizer measures posed paint at the live fight scale and records the
deepest sample. Native renderer readback, the timed case reel, and movie
audio remain owner-side.

## Observed headless proof

```text
DRR19 TONE pixel_sha256=627d203631e59b8bfb1250b6c5f24f223de1c8a54b0e584e23bdb0e9461b44cd MATCH
DRR19 PROCESS pixel_sha256=58da836ba5d6b73f33f269dfc05b8f68939e2b33dc1d52aa384cfe89799562c5 MATCH
ART IDENTITY REPLAY: PASS /Users/borgerding/workspace/Labyrinth.worktrees/drr-19/spec/art_identity/adoptions/vyraketh/rear/kit.json
DRR19 BUILD joints=21 parts=31 meshes=13 stride_px=19.226847 body_ratio=0.941333 rear_height_ratio=0.784444
DRR19 REGISTRATION anchor=(135.674106, 202.979142) height=144.979142 half_width=31.896353
DRR19 PINS UPDATED rear
DRR19 STAGE rear_parts=31 orphan_share=0.089025 mode=clean grid=0.68 partition=exact_source
DRR19 SHADOW SCOPE PASS unchanged_entries=67
DRR19 SHADOW STAGED REST PASS entries=1
CUTOUT_WORKFLOW_EDITABLE_CHECK: PASS (868 loaded pose samples; pixel parity requires native rendering)
DRR19 FIGHT DRY RUN rest_back PASS frames=1
DRR19 CASE parity_error=0.000000 walk_max_plant_drift=0.000055 fixed_plant_error=0.000046 minimum_supports=2 front_samples=611
DRR19 FRONT LIVE unchanged=true samples=2/2 PASS
DRR19 REAR HUD reflection=l coverage_w=178.679 art_w=178.679 gap_rear=-146.000 gap_front=-146.000 PASS
DRR19 REAR SHADOW reflection=l source=res://assets/units/vyraketh_cutout/rear/rest.png PASS
DRR19 REAR HUD reflection=r coverage_w=178.679 art_w=178.679 gap_rear=-146.000 gap_front=-146.000 PASS
DRR19 REAR SHADOW reflection=r source=res://assets/units/vyraketh_cutout/rear/rest.png PASS
DRR19 REAR SHADOW REFLECTION distinct_meshes=2 PASS
DRR19 OTHERS unchanged=true enemies=43/43 samples=172/172 PASS
DRR19 SIZE drawn_height_ratio=0.964103 soles_inside=4/4 PASS
DRR19 cinderfall rear frames=67 budget=PASS tears=0
DRR19 crownfire rear frames=67 budget=PASS tears=0
DRR19 death rear frames=41 budget=PASS tears=0
DRR19 hit rear frames=24 budget=PASS tears=0
DRR19 idle rear frames=121 budget=PASS tears=0
DRR19 kindle rear frames=67 budget=PASS tears=0
DRR19 maw rear frames=52 budget=PASS tears=0
DRR19 rest rear frames=1 budget=PASS tears=0
DRR19 roar rear frames=116 budget=PASS tears=0
DRR19 walk rear frames=55 budget=PASS tears=0
DRR19 FOOTPRINT rear cinderfall frames=134 outside_px=0 worst=-@0 PASS
DRR19 FOOTPRINT rear crownfire frames=134 outside_px=0 worst=-@0 PASS
DRR19 FOOTPRINT rear death frames=82 outside_px=0 worst=-@0 EXEMPT
DRR19 FOOTPRINT rear hit frames=48 outside_px=0 worst=-@0 PASS
DRR19 FOOTPRINT rear idle frames=242 outside_px=0 worst=-@0 PASS
DRR19 FOOTPRINT rear kindle frames=134 outside_px=0 worst=-@0 PASS
DRR19 FOOTPRINT rear maw frames=104 outside_px=0 worst=-@0 PASS
DRR19 FOOTPRINT rear rest frames=2 outside_px=0 worst=-@0 PASS
DRR19 FOOTPRINT rear roar frames=232 outside_px=0 worst=-@0 PASS
DRR19 FOOTPRINT rear walk frames=110 outside_px=208 worst=claw_hind_far@14 EXEMPT
DRR19 HUD rear mirrored_radius=109.042982 top=-146.273057 bottom=42.520858 PASS
DRR19 RIGID max_basis_error=0.000001 PASS
DRR19 FX rear emitters=16 parts=neck,socket_neck,socket_wing_far,torso front emitters=24
DRR19 FX BIRTHS cinderfall=44/0 crownfire=44/0 death=0/0 hit=35/0 idle=55/0 kindle=44/0 maw=43/0 rest=0/0 roar=55/0 walk=44/0 PASS
DRR19 FRONT CERTIFICATE rows=26 PASS
DRR19 FRONT unchanged=true differing_frames=0 samples=611/611
DRR19 OTHERS unchanged=true protected_art_and_rig_files
DRR19 PASS clips=9
```

### Art gate measurements

```text
DRR19 ART front height=195 INFO
DRR19 ART front width=179 INFO
DRR19 ART front height_drawn=343.2 EXCEPT
DRR19 ART front symmetry=0.5649928908179301 PASS
DRR19 ART front thin_abs=0.012392573951854113 PASS
DRR19 ART front thin_rel=0.046009211338492895 PASS
DRR19 ART front feature_px=5.4084553144949705 PASS
DRR19 ART front regions=720 INFO
DRR19 ART front chroma=0.1875279184367351 PASS
DRR19 ART front value=0.17317634155129216 PASS
DRR19 ART front edge_light_share=0.029227557411273485 PASS
DRR19 ART front orphan_share=0.024737666777455963 INFO
DRR19 ART front run_length=3.3627654478684335 INFO
DRR19 ART front lateral_axis=15.787007234372311 PASS
DRR19 ART front art_scale=1.76 INFO
DRR19 ART front fit_scale=None INFO
DRR19 ART rear height=188 INFO
DRR19 ART rear width=193 INFO
DRR19 ART rear height_drawn=330.88 EXCEPT
DRR19 ART rear symmetry=0.5078680405783209 PASS
DRR19 ART rear thin_abs=0.011602763567322372 PASS
DRR19 ART rear thin_rel=0.07325562997732182 PASS
DRR19 ART rear feature_px=5.065337645887694 PASS
DRR19 ART rear regions=739 INFO
DRR19 ART rear chroma=0.18820427068564888 PASS
DRR19 ART rear value=0.1694848006899611 PASS
DRR19 ART rear edge_light_share=0.018354860639021073 PASS
DRR19 ART rear orphan_share=0.08902484046200095 INFO
DRR19 ART rear run_length=2.851278195488722 INFO
DRR19 ART rear lateral_axis=152.17829646953135 INFO
DRR19 ART rear art_scale=1.76 INFO
DRR19 ART rear fit_scale=None INFO
DRR19 ART preview height=188 INFO
DRR19 ART preview width=193 INFO
DRR19 ART preview height_drawn=330.88 EXCEPT
DRR19 ART preview symmetry=0.5078680405783209 PASS
DRR19 ART preview thin_abs=0.011602763567322372 PASS
DRR19 ART preview thin_rel=0.07325562997732182 PASS
DRR19 ART preview feature_px=5.065337645887694 PASS
DRR19 ART preview regions=739 INFO
DRR19 ART preview chroma=0.18820427068564888 PASS
DRR19 ART preview value=0.1694848006899611 PASS
DRR19 ART preview edge_light_share=0.018354860639021073 PASS
DRR19 ART preview orphan_share=0.08902484046200095 INFO
DRR19 ART preview run_length=2.851278195488722 INFO
DRR19 ART preview lateral_axis=None INFO
DRR19 ART preview art_scale=1.76 INFO
DRR19 ART preview fit_scale=1.0 INFO
DRR19 ART rear_consistency chroma_delta=0.0008557099277861635 PASS
DRR19 ART rear_consistency value_delta=0.0036516877652255086 PASS
```

[Replay log](../../output/drr19/adopt-delivery.log) · [Motion audit](../../output/drr19/audit.json) ·
[Release geometry](../../output/drr19/live-release.json) · [Branch geometry](../../output/drr19/live-branch.json)

### Peak absolute local joint angles (degrees)

| Joint | Limit | cinderfall | crownfire | death | hit | idle | kindle | maw | rest | roar | walk |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `root` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `body` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `neck` | 18.33 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 11.46 | 0.00 |
| `head` | 6.88 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 6.88 | 0.00 |
| `jaw` | 24.64 | 24.64 | 12.56 | 0.00 | 0.00 | 0.00 | 17.12 | 20.63 | 0.00 | 16.04 | 0.00 |
| `wing_near` | 13.75 | 3.15 | 8.59 | 5.73 | 2.54 | 0.00 | 6.88 | 2.58 | 0.00 | 13.75 | 0.00 |
| `wing_far` | 13.18 | 3.15 | 8.59 | 5.73 | 2.54 | 0.00 | 6.88 | 2.58 | 0.00 | 13.18 | 0.00 |
| `tail` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `tail_tip` | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `fore_far` | 90.00 | 3.76 | 0.56 | 3.33 | 8.23 | 0.00 | 0.56 | 3.77 | 0.00 | 3.58 | 34.99 |
| `bend_fore_far` | 90.00 | 3.27 | 2.89 | 37.39 | 1.93 | 0.00 | 3.27 | 1.54 | 0.00 | 4.07 | 9.16 |
| `claw_fore_far` | 90.00 | 3.68 | 3.26 | 27.87 | 10.03 | 0.00 | 3.65 | 3.66 | 0.00 | 7.14 | 27.24 |
| `fore_near` | 90.00 | 2.23 | 0.47 | 3.69 | 4.30 | 0.00 | 0.53 | 2.37 | 0.00 | 1.58 | 13.63 |
| `bend_fore_near` | 90.00 | 2.94 | 2.61 | 26.63 | 4.71 | 0.00 | 2.94 | 1.41 | 0.00 | 4.41 | 5.52 |
| `claw_fore_near` | 90.00 | 3.45 | 2.11 | 20.76 | 8.90 | 0.00 | 2.38 | 3.11 | 0.00 | 4.86 | 18.04 |
| `hind_near` | 90.00 | 1.48 | 0.73 | 5.11 | 2.52 | 0.00 | 0.76 | 1.61 | 0.00 | 0.78 | 12.09 |
| `bend_hind_near` | 90.00 | 2.26 | 2.01 | 18.18 | 4.30 | 0.00 | 2.26 | 1.10 | 0.00 | 3.75 | 8.85 |
| `claw_hind_near` | 90.00 | 2.73 | 1.31 | 12.46 | 6.80 | 0.00 | 1.48 | 2.41 | 0.00 | 3.36 | 18.90 |
| `hind_far` | 90.00 | 1.51 | 1.42 | 9.93 | 0.34 | 0.00 | 1.51 | 0.75 | 0.00 | 2.26 | 3.76 |
| `bend_hind_far` | 90.00 | 0.16 | 0.11 | 0.02 | 0.26 | 0.00 | 0.10 | 0.02 | 0.00 | 0.10 | 3.91 |
| `claw_hind_far` | 90.00 | 1.54 | 1.50 | 10.84 | 0.09 | 0.00 | 1.54 | 0.76 | 0.00 | 2.28 | 5.23 |

### Matched encounter dry run

| Take | Release frames | Branch frames |
| --- | ---: | ---: |
| rest_front | 1 | 1 |
| rest_back | 1 | 1 |
| idle_front | 240 | 240 |
| idle_rear | 240 | 240 |
| walk_rear | 12 | 12 |
| turn | 246 | 246 |
| maw | 70 | 70 |
| kindle | 88 | 88 |
| crownfire | 82 | 82 |
| cinderfall | 88 | 88 |
| roar | 126 | 126 |
| hit | 23 | 23 |
| death | 87 | 87 |

```text
DRR19 WALK release stances=6 max_stance_drift_px=0.000136 PASS
DRR19 WALK branch stances=15 max_stance_drift_px=0.000136 PASS
DRR19 TURN front,rear,front PASS fx={ "front": 120, "rear": 60 }
DRR19 CONTRACT takes=13 mismatches=0 PASS
DRR19 CONTRACT takes=1 mismatches=0 PASS
DRR19 NATIVE CLAIM winners=1 nonempty_exit=1 PASS
```

The one-take repeat rehearsed the revised matched rear roar. The other twelve takes
use the complete launcher rehearsal. [Fight log](../../output/drr19/fight-final.log) ·
[Matched rear roar](../../output/drr19/roar-final.log)

### Focused results

| Check | Observed result |
| --- | --- |
| Vyraketh cutout, dragon bosses and pressure, actor presentation, cutout render gate and enemy surface roster | `DRR19 FOCUSED GODOT FAIL checks=3388 failures=1`. The repo suite still asserts the previous rear idle multiplier. Release passes. [Branch](../../output/drr19/focused-delivery.log) · [Release](../../output/drr19/focused-base.log) |
| Threats at rest | `INTENT CHIP SWEEP: 150 fixtures; maximum distance 23.767 px` · `THREATS AT REST TEST RESULT: PASS (15386 assertions; includes compass suite)`. [Log](../../output/drr19/threats.log) |
| Owner feet | `PT15 OWNER FEET RESULT: PASS (55 assertions; 0 failures)`. [Log](../../output/drr19/owner-feet-delivery.log) |
| Body FX | `DFX-03 MAP CAPTURE: PASS` for all six dragons and four directions. [Log](../../output/drr19/fx-delivery.log) |
| Art inventory | `ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)`. [Log](../../output/drr19/art-inventory.log) |
| Art identity lint | `Ran 113 tests in 90.729s` · `OK`. [Log](../../output/drr19/art-lint-final.log) |
| UI identity lint | `Ran 25 tests in 4.503s` · `OK`. [Log](../../output/drr19/ui-lint.log) |
| Rules text lint | `Ran 3 tests in 0.080s` · `OK` · `PASS: Rules text lint (16 existing hits)`. [Log](../../output/drr19/rules.log) |
| Native adoption dry run | `DRR19 REST DRY RUN PASS views=1` · `DRR19 SHADOW DRY RUN PASS entries=1`. The final Python wrapper hit its 30-second pack-builder limit. The isolated retry printed `Ran 1 test in 49.723s` · `FAILED (failures=1)`. [Isolated retry](../../output/drr19/adopt-native-isolated.log) |
| Approved pins and direct production-only pack | `DRR19 APPROVED PINS PASS (inventory, digests, image bounds and sheets)`. Direct build and mounted smoke each printed `APPROVED CONTENT SMOKE: PASS`. [Build](../../output/drr19/standalone-pack-build.log) · [Mounted smoke](../../output/drr19/standalone-pack-run.log) |
| Scoped density rehearsal | `DRR19 REAR DENSITY PAINT CHECK-OK parts=31` · `RECORDED-RESTS 1 file(s)` · `DRR19 REAR DENSITY CHECK-OK` · `DRR19 REAR DENSITY RECORD REHEARSAL PASS front_record_unchanged=true`. The rehearsal records the software bind in a scratch manifest. |
| Board density check | Release prints `CHECK-OK`. Branch prints `rest rebake needed: assets/units/vyraketh_cutout/front/rest.png: rig part pixels changed since recorded rebake` and `rest rebake needed: assets/units/vyraketh_cutout/rear/rest.png: rest pixels changed since recorded rebake`. [Branch](../../output/drr19/adopt-native-delivery.log) · [Release](../../output/drr19/density-release.log) |
| Python default group | `SELECTED MODULES: 23 of 59` · `Ran 196 tests in 74.983s` · `OK`. The sandbox denied the shared timing-cache write after tests completed. [Log](../../output/drr19/python-default.log) |
| Python isolation audit | `ISOLATION AUDIT: 59 modules`. [Report](../../output/drr19/python-audit/isolation-audit.md) |

The full Python and Godot suites were reserved for the integration branch.

## Chosen defaults

- The proof samples each authored clip at 60 Hz or its denser authored frame count. Numeric transform and screen receipt tolerance is 0.001 px. Particle births allow 0.01 source px for texel center comparison. The live stance tolerance is 0.2 screen px. The 3 px footprint inset and three bottom contact rows come from the previous adoption.
- The CPU camera uses a 292×250 proof cell and a fixed floor point of `(145,174)`. Join crops take 22 px around each named pivot before 4× nearest presentation. The still comparison uses the inherited 3× nearest crop.
- The capture uses the depth-4 encounter, boss origin `(4,3)`, rear melee positions `(4,2)`, walk approach `(4,1)`, front approach `(4,7)` and turn path `(6,2) → (5,2) → (6,2)`. Quick Stab drives hit and death, with 1 HP in the death setup.
- The fight holds each turn view for 60 frames at 60 Hz, samples idle for four seconds, and allows up to ten simulated seconds to observe an action. The matched FX seed is 19 and the authored birth sampler uses 16. Scratch output is under `output/drr19/`.

## Design placeholders and open items

- `TODO_DESIGN_vyraketh_rear_owner_verdict` and `TODO_DESIGN_vyraketh_rear_judge` remain in the candidate until the sheet and board proof are reviewed.
- The approved-content Python wrapper’s 30-second pack-builder limit expired on the final assets. The direct two-step smoke uses the normal task-runner deadline so the packaging result can be observed.
- The maintainer’s `process_board_density.py --check --only vyraketh` compares the same whole-rig digest against both rest rows. Re-recording both rows would change the protected front certificate. The native launcher records only the rear through the existing recorder, then reports the shared check’s result and continues to re-pin and verify the approved asset pack.
- `tests/suites/vyraketh_cutout_suite.gd:154` hardcodes a rear bob ratio of 1.0. It passes on release and fails against the brief’s required measured rear multiplier. The assertion is outside the owned files.
- The visual gate reports rear `height_drawn=330.88` against the 226–255 band. `review.png` shows the failure. The candidate and metric receipt preserve the reason for the proposed exception.
- The native case render, rear rebake, matched video and audio, native front pixels and visual probe captures require the owner’s window-server session. The historical Vyraketh asset probe reads the older case path.

## Files changed

- `experiments/cutouts/vyraketh/v05/` contains the fork, rear registration, skin recipe, paint, case layout and sampler.
- `assets/units/vyraketh_cutout/rear.json` and `rear/` contain the promoted rear bind and parts. `assets/generated/unit_shadow_cache.res` contains the rebuilt rear shadow.
- `scripts/vyraketh_cutout/{motion,renderer}.gd` implement rear-only motion and traversal data. `scripts/actor_presentation.gd` registers the rear profile and ground capsule. `scripts/combat_board_view.gd` wires rear rest selection and projection.
- `spec/assets/board_pixel_density/{registry,outputs}.json` and `sources/assets/units/vyraketh_cutout/rear/` record rear pixel processing. `tests/approved_asset_pins.json` records the rear inventory, digests and registration.
- `spec/art_identity/registry.json` and `adoptions/vyraketh/rear/` hold the gate candidate and receipts. `spec/vyraketh_cutout_runtime.md` retains the dated staging section. `tools/drr19/` contains replay, comparisons, probes, captures and this report.

## Proof for the design owner

The native commands run at 1920×1080 and 100% UI scale. The fight comparison
sets `LABYRINTH_CEL_LOOK=all` and records MovieWriter audio. The launcher
claims an empty proof directory, runs both sides even when a base take
fails, and assembles the 1× and 3× rest comparisons and per-take movie and
pose sheets with release left and branch right.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-19 && tools/drr19/adopt_native.sh "$PWD/output/drr19/owner-adoption"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-19 && tools/drr19/native.sh ../release "$PWD/output/drr19/owner-native"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-19 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-19 --run-id drr19-owner-encounter --manifest "$PWD/output/drr19/owner-encounter.json" --scenario dragon --dragon-id vyraketh --dragon-depth 4 --dragon-case encounter --launch
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-19 && LABYRINTH_CEL_LOOK=all python3 tools/cutout_workflow.py render experiments/cutouts/vyraketh/v05 --task-id drr-19 --output "$PWD/output/drr19/owner-case-render"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-19 && python3 tools/cutout_workflow.py verify-render experiments/cutouts/vyraketh/v05 --output "$PWD/output/drr19/owner-case-render"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-19 && python3 tools/visual_probe_runner.py tests/vyraketh_cutout_asset_probe.gd --task-id drr-19 --no-headless --display-driver macos --expect-size 512x512 --expect-size 255x255 --expect-size 1920x1080 --timeout 300 --result-manifest "$PWD/output/drr19/owner-vyraketh-assets.json"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-19 && python3 tools/visual_probe_runner.py tests/vyraketh_cutout_gameplay_probe.gd --task-id drr-19 --no-headless --display-driver macos --expect-size 1920x1080 --timeout 420 --result-manifest "$PWD/output/drr19/owner-vyraketh-gameplay.json"
```

`native.sh` runs the editable render workflow internally. Use the standalone
render commands for a separate reel. Expected outputs include
`{release,branch}/rest_back/rest_back_{1x,3x}.png`,
`rests_{1x,3x}_release_left_branch_right.png`,
`branch/rests_{1x,3x}_front_left_rear_right.png`,
`*_release_left_branch_right.mp4`, the per-take pose sheets and manifests,
four expanded-intent views under each side’s `live/` manifest,
`front-parity/pixels.json` on each side, and
`editable-reel/videos/cutout_review.mp4`.

Replay the approved rear or a supplied touch-up from this worktree.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-19 && python3 tools/drr19/adopt.py tools/drr19/ref/13_back_tail_b.png --tone tools/drr19/ref/tone_t4.json
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-19 && python3 tools/drr19/adopt.py /path/to/touch-up.png --tone /path/to/tone.json --registration /path/to/registration.json
```
