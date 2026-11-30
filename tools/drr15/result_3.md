# drr-15 round 3

Back-6 remains at the accepted 2.3088 rear art scale about the four-sole
centroid. The accepted forepaw spill and absolute height exception carry
forward at the same values. The nine authored clips and approved paint
also carry forward.

## 1. Resolving path and flat paint

The original inline walk presentation is restored in `scripts/run_scene.gd`
and the round 2 helper is removed from `scripts/zekarion_cutout/action.gd`.
Both files match the release base byte-for-byte. The rear walk probe expects
a visible resolving ribbon and retains the two original witness points.
The flat sweep uses only opaque samples owned by rasterized dragon parts.
The floor ribbon and tile highlights never enter that mask.

## 2. Rear intent HUD

`scripts/combat_board_view.gd` clips the clearance to the rear rest alpha
bounds using the live scaled rear rect and its reflection flag. The
expanded contour starts from that rear silhouette. When the front contour
needs a vertical nudge around other actors or UI, the rear reuses that
relative nudge before checking collisions against its own contour.

The depth-20 probe hovers Skybreak through the viewport. For each reflection
it compares the signed screen-space gap from the HUD's lower edge to the
topmost opaque rest pixel. Negative gaps indicate a HUD whose lower edge
sits below the silhouette's top. The front HUD rect and clearance also
compare against the same Skybreak hover on the release base.

## 3. Live parity and mutation demonstration

`tools/drr15/live_geometry.gd` captures the live body rect, padded draw
rect, source anchor, projected anchor and center on each matched board.
The front check covers both Zekarion front views. The other-unit check
covers the hero, Lightning Wisp and the five peer dragons in both facings
and both reflections. The peer dragons supplement the depth-20 roster
for this proof. The comparator retains the existing file and sampled pose
checks.

Two temporary changes to the live board's placement cache shift Zekarion's
front and the Lightning Wisp's reflected rear right by one screen pixel.
The production getters capture the shifted geometry and each cache entry
is immediately restored. The same comparison that passes the untouched
capture must report `unchanged=false` for its mutation.
[Base capture](../../output/drr15/round3/base.json) ·
[Branch capture](../../output/drr15/round3/branch.json) ·
[Difference receipt](../../output/drr15/round3/live-parity.json).

## 4. Density receipts

The front candidate certificate, registry entry, and density output match
`drrbase-4f1`. The original combined digest stays in the historical
certificate. The new Zekarion density policy independently checks the
front's own part digest against the frozen front binding. It checks and
records new rear bakes against rear parts alone. Recording a rear rest
does not rewrite the front receipt or re-certify the front.

The remaining live density diagnostic is
`rest rebake needed: assets/units/zekarion_cutout/rear/rest.png: rest pixels changed since recorded rebake`.
The current rear is the staged round 2 assembly. The native capture
below supplies the new rest receipt. In a scratch manifest rehearsal,
recording the staged image changed exactly one receipt, the rear. A
mutated front binding was rejected. The checkout still carries the last
native rear receipt, and the approved pins are unchanged in this round.
[Density log](../../output/drr15/round3/density.log) ·
[Scratch rehearsal](../../output/drr15/round3/density-rehearsal.log).

## Files changed

- Runtime presentation in `scripts/combat_board_view.gd`,
  `scripts/run_scene.gd`, and `scripts/zekarion_cutout/action.gd`.
- Receipt verification in `tools/process_board_density.py`,
  `spec/assets/board_pixel_density/{registry,outputs}.json`,
  `spec/art_identity/registry.json`, and
  `spec/art_identity/adoptions/zekarion/front/candidate_entries.json`.
- Proof and adoption in `tools/drr15/{fight,live_geometry}.gd`,
  `live_geometry.gd.uid`, `{flat_audit,live_parity,proof,stage}.py`,
  `{adopt_native,native}.sh`, and `design_pending.json`.
- `spec/zekarion_cutout_runtime.md` records the evening decisions and this
  report records their verification.

## Chosen proof defaults

The checks use a 1920×1080 simulated viewport at 100% UI scale, depth 20,
60 Hz, and a 0.001 px tolerance for unchanged live geometry. The proof-only
comparison roster uses fixed tile origins and enemy IDs starting at 20.
The existing paint audit uses Rec. 709 luma, masked to dragon-owned
opaque cells. The HUD gap tolerance is the requested 2 px.

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-15
tools/drr15/adopt_native.sh --capture-only "$PWD/output/drr15/round3/owner-adoption"
tools/drr15/native.sh /Users/borgerding/workspace/Labyrinth.worktrees/drrbase-4f1 "$PWD/output/drr15/round3/native"
```

The first command writes `output/drr15/round3/owner-adoption/rests.json`
and the native rear readback it references. The resume can install it,
record the rear receipt, rebuild the cache, and re-pin. The second
command adds paired Skybreak hover captures in `native/branch/hud_rear/`
and `native/branch/hud_rear_mirrored/`, alongside the existing fight and
front parity captures. Both use viewport input.

The open items are native rear density readback,
`TODO_DESIGN_zekarion_rear_owner_verdict`, and
`TODO_DESIGN_zekarion_rear_judge`.


## Headless proof

```sh
LABYRINTH_CEL_LOOK=off OPENBLAS_NUM_THREADS=1 python3 tools/drr15/proof.py --round3 /Users/borgerding/workspace/Labyrinth.worktrees/drrbase-4f1
tools/drr15/native.sh --dry-run /Users/borgerding/workspace/Labyrinth.worktrees/drrbase-4f1 "$PWD/output/drr15/round3/hud-dry" hud_rear hud_rear_mirrored
```

[Headless replay](../../output/drr15/round3/proof.log) ·
[Matched HUD take receipts](../../output/drr15/round3/hud-dry.log).

```text
DRR15 CASE parity_error=0.000061 walk_max_plant_drift=0.000078 minimum_supports=2
DRR15 LIVE WALK rear planted_samples=20 max_plant_drift_px=0.000136
DRR15 WALK RIBBON original_witnesses=2/2 rear_ribbon_frames=12/12 PASS
DRR15 FIGHT DRY RUN walk_rear frames=12 facing=rear fx_frames=3
DRR15 FRONT unchanged=true differing_frames=0 live_samples=2 live_differences=0
DRR15 FRONT MUTATION zekarion/front draw_offset_px=1.000000 unchanged=false PASS
DRR15 OTHERS unchanged=true live_samples=28 live_differences=0
DRR15 OTHERS MUTATION lightning_wisp/rear_mirrored draw_offset_px=1.000000 unchanged=false PASS
DRR15 REAR HUD reflected=false front_gap_px=-215.109253 rear_gap_px=-215.109283 delta_px=0.000031 front_vs_base_px=0.000000 PASS
DRR15 REAR HUD reflected=true front_gap_px=-215.109253 rear_gap_px=-215.109283 delta_px=0.000031 front_vs_base_px=0.000000 PASS
DRR15 breath rear frames=79 budget=PASS tears=0
DRR15 call rear frames=67 budget=PASS tears=0
DRR15 charge rear frames=67 budget=PASS tears=0
DRR15 claw rear frames=55 budget=PASS tears=0
DRR15 death rear frames=41 budget=PASS tears=0
DRR15 hit rear frames=24 budget=PASS tears=0
DRR15 idle rear frames=109 budget=PASS tears=0
DRR15 rest rear frames=1 budget=PASS tears=0
DRR15 roar rear frames=115 budget=PASS tears=0
DRR15 walk rear frames=59 budget=PASS tears=0
DRR15 HUD rear mirrored_radius=128.319546 top=-162.585397 bottom=57.190918 PASS
DRR15 FLAT frames=617 regions=0 PASS
DRR15 ROUND3 PASS
DRR15 FIGHT SKYBREAK HUD rear reflected=false PASS
DRR15 FIGHT SKYBREAK HUD rear reflected=false PASS
DRR15 FIGHT SKYBREAK HUD rear reflected=true PASS
DRR15 FIGHT SKYBREAK HUD rear reflected=true PASS
DRR15 MATCHED hud_rear base_frames=36 branch_frames=36 PASS
DRR15 MATCHED hud_rear_mirrored base_frames=36 branch_frames=36 PASS
RECORDED-RESTS 1 file(s)
DRR15 DENSITY REHEARSAL front_certificate=byte-identical front_mutation=rejected changed_receipts=rear PASS
```

| Focused check | Exact result |
| --- | --- |
| Approved asset pins and headless pack | `test_approved_content ... ok`, `Ran 1 test in 31.379s`, `OK`. [Log](../../output/drr15/round3/pins.log) |
| Godot sidecars | `Ran 19 tests in 12.404s`, `OK`. The new proof script and UID also pass when included in the inventory of the uncommitted worktree. [Log](../../output/drr15/round3/sidecars.log) |
| UI identity | `Ran 25 tests in 11.014s`, `OK`. [Log](../../output/drr15/round3/ui-lint.log) |
| Art identity | `Ran 113 tests in 131.852s`, `OK`. [Log](../../output/drr15/round3/art-lint.log) |
| Zekarion density | `rest rebake needed: assets/units/zekarion_cutout/rear/rest.png: rest pixels changed since recorded rebake`. [Log](../../output/drr15/round3/density.log) |

```sh
LABYRINTH_TASK_ID=drr-15 LABYRINTH_CEL_LOOK=off OPENBLAS_NUM_THREADS=1 python3 -m unittest -v tests.test_approved_content_manifest
python3 -m unittest tests.test_godot_sidecars
python3 tests/test_ui_identity_lint.py
python3 tools/process_board_density.py --check --only zekarion
OPENBLAS_NUM_THREADS=1 python3 tests/test_art_identity_gate.py
```
