# drr-17 round 1 · Vaeloryx rear head edit

Implemented over `185ea5dc7` in the existing `codex/drr-17` worktree. High risk. Changes are uncommitted. The director's input PNGs and expected processed PNG match their committed files.

## Decisions

1. **Raw step.** The [rear kit](../../spec/art_identity/adoptions/vaeloryx/rear/kit.json#L17) replays one masked `composite_region`, with the original processing frame and LANCZOS. The raw composite matched the specified digest with zero changes outside the mask. The gate preview matched the director's processed image with zero differing RGBA pixels. The [source receipt](../../spec/art_identity/adoptions/vaeloryx/rear/source.md), kit version, gate review sheet and pending adoption candidate were regenerated. The production inventory binds the staged rest. The candidate awaits native readback and the owner's art judgment.
2. **Re-cut.** The [assembly](round1/repaint.py#L44) changes exactly `head`, `neck`, `socket_head`, and `socket_neck`. The [29-part digest table](round1/part_digests.md) checks production, editable, and density-source copies. All 25 protected parts retain their pixels and registration, including the wing arm. The gate's palette match shifts protected RGB outside the cut and changes 3 wing-edge alpha samples. The registered playable rest keeps those protected parts, so it differs from the gate preview at 12,444 RGBA pixels. The staged rest and the density partition bind that exact assembly.
3. **Joints.** [Registration](round1/registration.json) places the skull base at `(165, 122)` and retains the between-wing neck root at `(144, 137)`. The head is rigid. The neck and its two concealed sockets use one body–neck–head skin field. The protected layout comparison covers every other joint, every other mesh and part row, the floor registration and the clip table. Runtime motion and action clocks are byte-identical. Rear height remains 154 source px, 254.10 drawn px and **1.099334×** the front.
4. **Joins.** The [production pose probe](round1/poses.gd#L9) samples every authored frame and captures the live rear frames from the actual depth-4 turn and death takes. The [CPU raster proof](round1/cpu_proof.py#L114) checks join connectivity at the fight scale and painted mesh winding in **731 frames**. Zero frames failed. The most demanding combined head angle is 0.318936 rad in rear roar. The local head stays within the 0.12 rad budget and the neck stays within 0.32 rad. No clip required a clamp. The 4× crop checks led to replacing the exposed wing-coloured overlap with opaque neck donor texels. The final render preserves one foreground wing arm.
5. **Round-0 regressions.** The new staged rest rebuilt the Vaeloryx rear shadow entry. The live depth-4 task receipt matches the retained exact `b92fa3f94` release receipt for the front and all 43 other enemy types. HUD and shadow checks passed in both rear reflections. The density check flags a pending native rear rebake and the same front combined-digest diagnostic as round 0. The drr-12 front candidate, inventory row and all 26 density output records match the certificate.

## Proof

```text
DRR17 R1 RAW digest=54210920f9321cde03ef676ff9f22dc95099b0022569e2ba649fed6eef567bdd outside_mask=0 PASS
DRR17 R1 PROCESS digest=c8a7ac50e54277a96e9ea3e68e1ddd8b5d1217e9c07f4d98367c98adbd7874df differing_pixels=0 PASS
DRR17 R1 FRONT CERTIFICATE rows=26 PASS
DRR17 R1 PARTS total=29 changed=4 protected=25 PASS
DRR17 R1 STAGE height=154 rear_front_ratio=1.099334 PASS
DRR17 REAR HUD reflection=l coverage_w=167.012 art_w=167.012 gap_rear=-145.596 gap_front=-144.440 PASS
DRR17 REAR SHADOW reflection=l source=res://assets/units/vaeloryx_cutout/rear/rest.png PASS
DRR17 REAR HUD reflection=r coverage_w=167.012 art_w=167.012 gap_rear=-145.596 gap_front=-144.440 PASS
DRR17 REAR SHADOW reflection=r source=res://assets/units/vaeloryx_cutout/rear/rest.png PASS
DRR17 FRONT SHADOW unchanged=true samples=2/2 PASS
DRR17 OTHERS unchanged=true enemies=43/43 samples=172/172 PASS
DRR17 PROFILES unchanged=true entries=36/36 PASS
DRR17 CONTACTS unchanged=true entries=6/6 PASS
DRR17 CACHE unchanged=true entries=67/67 PASS
```

[Raw and part verification](/private/tmp/labyrinth_codex/drr17-r1/parts.log) · [Release parity and mutations](/private/tmp/labyrinth_codex/drr17-r1/parity.log) · [731-frame CPU audit](/private/tmp/labyrinth_codex/drr17-r1/cpu.log) · [Fight-size contact sheet](round1/witnesses/rear_cpu_contact.png) · [4× peak rotation crop](round1/witnesses/neck_roar_4x.png) · [All 4× join crops](round1/witnesses/) · [Art gate review sheet](../../spec/art_identity/adoptions/vaeloryx/rear/review.png)

| Check | Observed result |
| --- | --- |
| Art identity replay | `ART IDENTITY REPLAY: PASS spec/art_identity/adoptions/vaeloryx/rear/kit.json` |
| Art identity tests | `Ran 113 tests in 191.377s`, `OK`. [Log](/private/tmp/labyrinth_codex/drr17-r1/art.log) |
| Production cutout checks | `DRR16 FOCUSED GODOT PASS checks=3533 failures=0`. [Log](/private/tmp/labyrinth_codex/drr17-r1/focused.log) |
| Owner feet | `PT15 OWNER FEET RESULT: PASS (55 assertions; 0 failures)`. [Log](/private/tmp/labyrinth_codex/drr17-r1/owner-feet.log) |
| Editable case | `"ok": true`, `"errors": []`. [Log](/private/tmp/labyrinth_codex/drr17-r1/case.log) |
| Live turn and death | `DRR16 FIGHT DRY RUN turn PASS frames=246`, including 93 rear frames. `DRR17 R1 LIVE DEATH frames=87`. The death probe exited 0 and reported an ObjectDB/resource cleanup warning. [Turn](/private/tmp/labyrinth_codex/drr17-r1/poses.log) · [Death](/private/tmp/labyrinth_codex/drr17-r1/death.log) |
| Rear shadow and rebake | `DRR16 SHADOW SCOPE PASS unchanged_entries=67`, `DRR16 SHADOW DRY RUN PASS entries=1`, `DRR16 REST DRY RUN PASS views=1`. [Shadow](/private/tmp/labyrinth_codex/drr17-r1/shadow-dry.log) · [Rebake precheck](/private/tmp/labyrinth_codex/drr17-r1/rebake-dry.log) |
| Density | `front/rest.png: rig part pixels changed since recorded rebake`; `rear/rest.png: rest pixels changed since recorded rebake`. [Log](/private/tmp/labyrinth_codex/drr17-r1/density.log) |
| Python default group | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 125.156s`, `FAILED (failures=1)`. Asset pins and the production-pack test passed. The tracked-inventory test flagged the director PNG's missing `.import` at HEAD. The new `.gdignore` exempts the reference once included in the tracked inventory. The repository validator passed with the intended inventory assembled in memory. [Log](/private/tmp/labyrinth_codex/drr17-r1/python-default.log) |

## Files changed

- Production and editable Vaeloryx rear layouts, the four re-cut part PNGs, both staged rests, and the editable registration recipe.
- Rear adoption receipt, kit, gate preview, review sheet, pending candidate, registry row and source partition.
- Vaeloryx rear density calibration and part records, approved asset pins, and the single rear entry in the shared shadow cache.
- Rear runtime note, drr-16 review and native launcher helpers, and the new round-1 proofs and report.

## Proof for the design owner

Run these commands independently. The first captures the 255×255 native rear rest, installs and records it, refreshes its shadow entry, and repins the rear before the final density check. The inherited front diagnostic can still make that last check exit 1. The second records the matched depth-4 action campaign and the two rest states at 1920×1080 and 100% UI scale. Its per-take manifests and paired movies are under the specified campaign directory.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-17 && sh tools/drr17/round1/native_rebake.sh "$PWD/output/drr17/round1/rebake"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-17 && LABYRINTH_TASK_ID=drr-17 sh tools/drr16/native.sh ../drrbase-4f1 "$PWD/output/drr17/round1/native"
```

## Chosen defaults

- The CPU proof uses the encounter's measured source-to-screen scale, a 360×300 crop per witness and a fixed floor point at `(180, 208)`. Crops use 4× nearest-neighbour magnification. Ties in peak rotation use the largest head displacement.
- The default Python group uses one shard, the round-0 setting that passed without subprocess contention.

## Open items

- Native rear rebake, the recorded clip comparison and the owner's art judgment are pending. The candidate carries `TODO_DESIGN_vaeloryx_rear_owner_verdict` and `TODO_DESIGN_vaeloryx_rear_judge`.
- The shared density checker still expects one combined digest across both rig facings. The front certificate verification is independent of that diagnostic.
