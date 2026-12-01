# drr-17 Vaeloryx rear rig review fixes

High risk. The changes are uncommitted in `codex/drr-17`. Live placement was compared to `codex/release` at `b92fa3f94`. The headless fight used the verified depth-4 encounter in room `4,0` at 1920×1080 and 100% UI scale.

## Decisions

1. **Rear intent overlays.** [Intent-chip coverage](../../scripts/intent_chip_placement.gd#L227) uses the rear renderer's registered rectangle. [HUD clearance](../../scripts/combat_board_view.gd#L12215) projects the rear rest through that rectangle, including reflection. The [existing contour solver](../../scripts/combat_board_view.gd#L11947) uses the resulting silhouette as its shoulder and retains its obstacle checks. The signed gap measures the silhouette top relative to the bottom of the expanded intent. Both reflections are within 1.15625 px of the front.
2. **Parity checks.** [The live probe](live.gd#L141) submits every release enemy type through RunScene and samples draw rectangles and anchors in all four views. [The comparison](parity.py#L159) requires both full front samples and all 172 samples from the 43 other enemy types. It also compares the shared profile, ground contact and shadow cache maps. A one-pixel live draw rectangle mutation and one-entry map mutations exercise the same comparisons, and the original data passes again. The drr-16 [authored sweep](../drr16/proof.py#L179) and [isolated native parity](../drr16/contact_sheets.py#L56) also require complete samples.
3. **Rear texture shadows.** [Texture and rectangle selection](../../scripts/combat_board_view.gd#L17405) uses the rear rest and the registered rear body for both reflections. The [projection](../../scripts/combat_board_view.gd#L17632) mirrors the cached silhouette before applying the original light direction. The rebuilt rear entry already matched a fresh extraction from the protected rest. Both front samples matched release shadow source, rectangle, origin and mesh.
4. **Density bindings.** The [front candidate](../../spec/art_identity/adoptions/vaeloryx/front/candidate_entries.json#L43), [art registry](../../spec/art_identity/registry.json#L2574) and [26 front output records](../../spec/assets/board_pixel_density/outputs.json#L22342) match the certificate at `6be3551b2`. The [rear candidate](../../spec/art_identity/adoptions/vaeloryx/rear/candidate_entries.json#L58) and [rear output](../../spec/assets/board_pixel_density/outputs.json#L22658) bind the 29 rear parts independently. The [rear recorder](../drr16/stage.py#L74) leaves the front rows alone. The shared density checker still hashes the entire rig. Its production check remains blocked at the ownership boundary for `tools/process_board_density.py`.
5. **Native output claim.** [The launcher](../drr16/native.sh#L10) checks listing status and then claims the empty directory by creating the fixed `contracts` child without `-p`. An unreadable directory failed before the claim. Both contenders in the synchronized race saw an empty directory, and only one reached the next command.

## Observed proof

```text
DRR17 FRONT unchanged=true samples=2/2 PASS
DRR17 REAR HUD reflection=l coverage_w=167.012 art_w=167.012 gap_rear=-145.596 gap_front=-144.440 PASS
DRR17 REAR SHADOW reflection=l source=res://assets/units/vaeloryx_cutout/rear/rest.png PASS
DRR17 REAR HUD reflection=r coverage_w=167.012 art_w=167.012 gap_rear=-145.596 gap_front=-144.440 PASS
DRR17 REAR SHADOW reflection=r source=res://assets/units/vaeloryx_cutout/rear/rest.png PASS
DRR17 FRONT SHADOW unchanged=true samples=2/2 PASS
DRR17 OTHERS unchanged=true enemies=43/43 samples=172/172 PASS
DRR17 PROFILES unchanged=true entries=36/36 PASS
DRR17 CONTACTS unchanged=true entries=6/6 PASS
DRR17 CACHE unchanged=true entries=67/67 PASS
DRR17 MUTATION front-1px rejected=true restored=true PASS
DRR17 MUTATION others-1px rejected=true restored=true PASS
DRR17 MUTATION front-zero rejected=true restored=true PASS
DRR17 MUTATION others-zero rejected=true restored=true PASS
DRR17 MUTATION front-shadow-1px rejected=true restored=true PASS
DRR17 MUTATION profiles-one-entry rejected=true restored=true PASS
DRR17 MUTATION contacts-one-entry rejected=true restored=true PASS
DRR17 MUTATION cache-one-entry rejected=true restored=true PASS
DRR17 FRONT CERTIFICATE rows=26/26 digest=73711b35ddde054f6bae291913b0681115b5c2c31177e6d9bd265d48673b7824 PASS
DRR17 REAR BINDING parts=29 digest=942230cb65d0f1754941e74626b6e3883bce26805363f2a2980d7914fce87672 PASS
DRR17 NATIVE REUSE unreadable_exit=1 claim=absent PASS
DRR17 NATIVE REUSE simultaneous_listing=2 atomic_claims=1 statuses=7,1 PASS
```

[Headless parity and mutation log](/private/tmp/labyrinth_codex/drr17.FRHBaH/parity.log) · [Task geometry](/private/tmp/labyrinth_codex/drr17.FRHBaH/task.json) · [Release geometry](/private/tmp/labyrinth_codex/drr17.FRHBaH/release.json) · [Verified fixture](/private/tmp/labyrinth_codex/drr17.FRHBaH/fixture.log) · [Unreadable case](/private/tmp/labyrinth_codex/drr17.FRHBaH/reuse.log) · [Claim race](/private/tmp/labyrinth_codex/drr17.FRHBaH/race.log)

| Check | Observed result |
| --- | --- |
| drr-16 focused Godot | `DRR16 FOCUSED GODOT PASS checks=3533 failures=0`. [Log](/private/tmp/labyrinth_codex/drr17.FRHBaH/focused.log) |
| Owner feet | `PT15 OWNER FEET RESULT: PASS (55 assertions; 0 failures)`. [Log](/private/tmp/labyrinth_codex/drr17.FRHBaH/owner-feet.log) |
| Threats at rest and intent chips | `INTENT CHIP SWEEP: 150 fixtures; maximum distance 23.767 px` and `THREATS AT REST TEST RESULT: PASS (15386 assertions; includes compass suite)`. [Log](/private/tmp/labyrinth_codex/drr17.FRHBaH/threats-at-rest.log) |
| Staged shadow cache | `DRR16 SHADOW SCOPE PASS unchanged_entries=67` and `DRR16 SHADOW DRY RUN PASS entries=1`. [Log](/private/tmp/labyrinth_codex/drr17.FRHBaH/shadow.log) |
| Certified and rear-only density records | Both passed. The production checker emitted `rest rebake needed: assets/units/vaeloryx_cutout/front/rest.png: rig part pixels changed since recorded rebake` and the same diagnostic for `rear/rest.png`. [Independent verification](/private/tmp/labyrinth_codex/drr17.FRHBaH/bindings.log) · [Production checker](/private/tmp/labyrinth_codex/drr17.FRHBaH/density.log) |
| Full native digest receipt contract | `DRR17 NATIVE DIGEST CONTRACT synthetic_complete=1088 mutation=rejected zero=rejected restored=true PASS`. This exercises the checker with synthetic digests. [Log](/private/tmp/labyrinth_codex/drr17.FRHBaH/native-count-contract.log) |
| Art identity gate | `Ran 113 tests in 234.001s`, `OK`. [Log](/private/tmp/labyrinth_codex/drr17.FRHBaH/art.log) |
| UI identity lint | `Ran 25 tests in 9.572s`, `OK`. [Log](/private/tmp/labyrinth_codex/drr17.FRHBaH/ui.log) |
| Asset pins and production pack | `test_approved_content_manifest` passed in the first default-group run and in the final single-shard run. The four-shard retry hit the test's 30-second production-pack build timeout. [First shard result](/private/tmp/labyrinth_codex/drr17.FRHBaH/python-default/shard-2-result.json) · [Final run](/private/tmp/labyrinth_codex/drr17.FRHBaH/python-default-serial.log) |
| Python default group | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 118.553s`, `OK` with one shard. The first four-shard run reported `Ran 196 tests in 55.106s` and `FAILED (failures=1)` after the runner test's Godot child missed startup. The next four-shard run reported `Ran 196 tests in 131.254s` and `FAILED (failures=5)` involving runner startup, program runner and approved pack timeouts. [Final run](/private/tmp/labyrinth_codex/drr17.FRHBaH/python-default-serial.log) · [First run](/private/tmp/labyrinth_codex/drr17.FRHBaH/python-default.log) · [Four-shard retry](/private/tmp/labyrinth_codex/drr17.FRHBaH/python-default-retry.log) |

The Python isolation audit covered 59 modules and the default group reported `PASS: Rules text lint (16 existing hits)`. Shell and Python syntax, proof JSON, protected paths and Git whitespace checks passed. [Audit](/private/tmp/labyrinth_codex/drr17.FRHBaH/python-audit/isolation-audit.md)

## Files changed

- `scripts/combat_board_view.gd` and `scripts/intent_chip_placement.gd`
- Vaeloryx front and rear `candidate_entries.json`, `spec/art_identity/registry.json`, `spec/assets/board_pixel_density/outputs.json`, and `spec/vaeloryx_cutout_runtime.md`
- `tools/drr16/` adoption, native launcher, parity and shadow proof scripts
- `tools/drr17/` live probe, receipt comparators, capture contract, launcher and report

## Proof for the design owner

Run the matched native probes from the task worktree. The launcher verifies the release revision, regenerates a proof-only fixture, captures both rear reflections and both fronts in each project, and verifies the four named 1920×1080 witnesses per project. The release and task manifests list the absolute paths to `rear_l.png`, `rear_r.png`, `front_l.png` and `front_r.png`. Native capture is pending.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-17 && sh tools/drr17/compare.sh ../release "$PWD/output/drr17/native" --native
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-17 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-17 --run-id drr17-owner-encounter --manifest "$PWD/output/drr17/owner-encounter.json" --scenario dragon --dragon-id vaeloryx --dragon-case encounter --dragon-depth 4 --launch
```

The current native rest pixels and rebuilt shadow entry have matching receipts. A renderer rebake would leave the combined-digest checker conflict in place.

## Chosen defaults

- Proof-only `VIEW_OFFSETS` put one hero on each of the four approach axes around the same actor tile. `PROOF_ENEMY_ID` is 20 for one-at-a-time catalog replacements. The probe inherits the drr-16 fight origin and uses the ordinary hover input to show the expanded intent.
- `PROJECTION_TOLERANCE_PX` is 0.001 for receipt values. `MUTATION_PX` is the specified 1 px, and `HUD_TOLERANCE_PX` is the specified 2 px.
- The native runner's 120-second timeout covers RunScene setup and four screenshots. The contract's luma witness covers the actor and adjacent intent area in the matched frame.
- The final default Python run used one shard to reduce subprocess contention.

## Open items

- The density checker needs a per-facing binding path that preserves the drr-12 combined certificate. The separate rear recipe already checks with its 29 parts.
- `TODO_DESIGN_vaeloryx_rear_owner_verdict` and `TODO_DESIGN_vaeloryx_rear_judge` remain on the prior rear candidate. This unit introduces no design placeholders.
