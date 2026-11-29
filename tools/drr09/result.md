# drr-09 front ground registration

Tharokh and Noctyrax have fitted front anchors and use the existing
root-following contact capsule at the approved art scales. The final branch
has zero sampled outside paw pixels on both rests, both idles and every
required action, including the authored Tharokh brace. The changes are
uncommitted.

## Decisions

| Decision | Result |
| --- | --- |
| 0. Repair the merge | Restored the Noctyrax front shadow through drr-04 and matched it against the source resource, including its source hash. Exactly one cached entry differs from the starting merge. The Tharokh entry matches drr-02. Re-pinning repaired 26 Noctyrax pin keys, counting a file and its associated image metadata as one key. Before fitting, both front held takes matched their respective source projects in submitted transforms and decoded paint. |
| 1. Fit contact and preserve HUD placement | The root bind positions and front profiles carry the measured anchors below. The HUD uses the same front canvas landmarks at y=75 for Tharokh and y=85 for Noctyrax. `height` is anchor y minus that landmark. Action bounds use the union of sampled paint across both views and reflections before the existing 8 px margin. |
| 2. Gate rests, idle and actions | Checked production rig samples and live 60 Hz transitions. The proof counts each planted claw's whole opaque mask against the 3 px inset. Walk and death report `EXEMPT` on authored and live rows. `TAIL` reports the floor-contact count and a separate count across all tail paint. |
| 3. Keep the current scale | Both anchors fit inside the 10 screen px centroid limit. The current production art scales are 1.78 and 1.86. |
| 4. Submit front ground contact | Both capsules use the farthest-apart four-paw contacts, the maximum perpendicular distance plus 8 source px, and alpha 0.62. They use the live footprint centre and the shared root submission transform. The neutral texture shadow still submits. |
| 5. Preserve the rest of the look | Production changes to the two layouts are limited to the root bind coordinates. Paint, portraits, clip keys, timing, body effects, team outlines, and rear layouts match the starting merge. The other four dragons match the drr-05 held paint and transforms. The Iskaldra fit and options reports reproduce byte for byte. |

| Dragon | Source anchor | Branch anchor | Branch HUD height | Branch action bounds |
| --- | --- | --- | ---: | --- |
| Tharokh | `(104.5, 229.75)` | `(111.850047, 219.731668)` | 144.731668 | `Rect2(-127, -183, 254, 248)` |
| Noctyrax | `(110.25, 230.5)` | `(109.073945, 224.749977)` | 139.749977 | `Rect2(-156, -192, 312, 263)` |

Both Noctyrax tail parts, `tail` and `tail_blade`, meet the resting floor
tolerance. Tharokh's `tail` and `tail_tip` are above that tolerance in the rest.
The take receipts retain the full tail counts for comparison against Iskaldra.

Tharokh's fixture verified at depth 4. The fixture generator returned
`INSPECTION FIXTURE ERROR: Noctyrax belongs at depth 24; elemental dragons belong at depths 4–20.`
The Noctyrax comparisons use the verified real encounter at depth 24 on
both sides. Live Stonewake plays `claw` on both sides. The authored `brace`
coverage comes from the production pose sweep.

## Focused checks

| Check | Observed result |
| --- | --- |
| `tools/drr01/focused.gd` | `DRR01 FOCUSED GODOT PASS failures=0`. This runs the same actor presentation, dragon boss, cutout roster and render gate suites as the drr-02 and drr-04 focused drivers. |
| `tests.test_cutout_workflow.CutoutWorkflowTests` | `Ran 16 tests in 24.288s` and `OK`. |
| `tests.test_approved_content_manifest` | `Ran 1 test in 16.578s` and `OK`, including the packaged content smoke. |
| `tests/test_rules_text_lint.py` | `Ran 3 tests in 1.402s`, `OK`, and `PASS: Rules text lint (16 existing hits)`. |
| `tests/test_art_identity_gate.py` | `Ran 111 tests in 392.477s`, `FAILED (failures=1)`. The strict registry test reported four existing derivative-entry failures. |
| Python default group | `SELECTED MODULES: 23 of 59`, `Ran 196 tests in 112.358s`, `FAILED (failures=1)`. The repository sidecar check found two stale tracked Noctyrax experiment entries. The runner also reported a timing-cache write denied in the shared Git directory. |
| Adoption rehearsal | Both `REST DRY RUN PASS views=1` and `SHADOW DRY RUN PASS entries=1` receipts, and both density checks printed `CHECK-OK`. |

The strict identity failures are the missing adopted derivative entries for
the two portraits and the required copy-kit entries for the two catalog
stills. The registry and the four images match the starting merge. The
sidecar failures are `hidden_fore_near.png.import` and
`hidden_wing_near_base.png.import` under
`experiments/cutouts/noctyrax/v03/assets/front/`. Git already tracked both
sidecars without their matching painted source in the starting merge.

Both rear walks show `idle_bind=FAIL` for one and two tiles on their source
branches and on drr-09. Both front walks pass, and every measured planted
sole slide is below 0.001 screen px. The front rig audits report
`budget=PASS tears=0` in every clip. Native contact luminance, exact rendered
held pixel equality, audio, and the native rest rebake remain for the design
owner because the sandbox lacks macOS window-server access.

## Reproduction

From the task worktree, start the headless captures using the verified
encounters.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-09
r="$PWD/output/drr09"
python3 tools/output_gdignore.py
mkdir -p "$r/tharokh" "$r/noctyrax"

python3 tools/inspection_fixture.py --task-id drr-09 --run-id drr-09-tharokh \
  --manifest "$r/tharokh/fixture.json" --scenario dragon --dragon-id tharokh --dragon-case encounter --dragon-depth 4 \
  > "$r/tharokh/fixture.log" 2>&1
python3 tools/inspection_fixture.py --task-id drr-09 --run-id drr-09-noctyrax \
  --manifest "$r/noctyrax/fixture.json" --scenario dragon --dragon-id noctyrax --dragon-case encounter --dragon-depth 24 \
  > "$r/noctyrax/fixture.log" 2>&1

for dragon in tharokh noctyrax; do
  export DRR09_FIXTURE_LOG="$r/$dragon/fixture.log"
  tools/drr09/headless.sh "$dragon" "$r/$dragon/source" source
  tools/drr09/headless.sh "$dragon" "$r/$dragon/source" source stride_front stride_rear
  tools/drr09/headless.sh "$dragon" "$r/$dragon/final" branch
  tools/drr09/headless.sh "$dragon" "$r/$dragon/final" branch stride_front stride_rear
done
unset DRR09_FIXTURE_LOG

for dragon in tharokh noctyrax; do
  source="$PWD/../drr-02"
  if [ "$dragon" = noctyrax ]; then source="$PWD/../drr-04"; fi
  for side in source final; do
    dir="$r/$dragon/$side"
    project=$PWD
    label=branch
    if [ "$side" = source ]; then project=$source; label=source; fi
    set --
    for take in "$dir"/*/take.json; do
      case "$take" in */geometry/*|*/held/*|*/stride_rear/*) ;; *) set -- "$@" "$take" ;; esac
    done
    python3 tools/drr09/fit.py --dragon "$dragon" --project "$project" --side "$label" \
      --geometry "$dir/geometry/take.json" --report "$dir/complete-fit.json" --live "$@"
    python3 tools/drr09/rig_audit.py "$dragon" "$dir/geometry/take.json" \
      --project "$project" --side "$label" --out "$dir"
  done
done

python3 tools/drr09/verify.py "$r"
tools/drr09/held.sh --dry-run "$r/held"
tools/drr09/regression.sh "$r/iskaldra-regression"
tools/drr09/adopt.sh --dry-run
python3 tools/godot_task_runner.py --task-id drr-09 --stream -- godot --headless --path . --script tools/drr01/focused.gd
python3 tests/test_art_identity_gate.py
python3 tests/test_rules_text_lint.py
LABYRINTH_TASK_ID=drr-09 python3 -m unittest -v tests.test_cutout_workflow.CutoutWorkflowTests
LABYRINTH_TASK_ID=drr-09 python3 -m unittest -v tests.test_approved_content_manifest
LABYRINTH_TASK_ID=drr-09 python3 tools/run_python_suite.py --shards 1 --output-dir "$r/tests/python-default"
```

The raw fixture logs used by these commands contain
`INSPECTION_FIXTURE_VERIFIED`. The retained final branch captures are under
`output/drr09/tharokh/final/` and `output/drr09/noctyrax/final/`.

The merge-only receipts are under `output/drr09/merge/`. The shadow and pin
repair used the original files and the source branches, before the anchor
edit. The saved merge report records every pin value used to reconstruct
`pins.repaired.json` for replay after staging.

```sh
python3 tools/drr04/stage_assets.py repin
python3 tools/godot_task_runner.py --task-id drr-09 --stream -- godot --headless --path . --script tools/drr04/shadow.gd -- --staged
for row in '. branch' '../drr-02 drr-02' '../drr-04 drr-04'; do
  set -- $row
  python3 tools/godot_task_runner.py --task-id drr-09 --stream -- godot --headless \
    --path "$1" --script "$PWD/tools/drr09/shadow_verify.gd" -- "$r/merge/$2.json"
done
python3 tools/drr09/merge_report.py "$r/merge" --pins "$r/merge/pins.repaired.json"
for row in 'tharokh drr-02' 'noctyrax drr-04'; do
  set -- $row
  python3 tools/drr09/held.py "$1" "$r/$1/source/held" "$r/$1/merge/held" "$PWD/../$2"
done
```

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-09 && tools/drr09/adopt.sh "$PWD/output/drr09/native-adoption"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-09 && tools/drr09/native.sh "$PWD/output/drr09/native"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-09 && tools/drr09/held.sh --native "$PWD/output/drr09/native-held"
```

The adoption command verifies the existing 255×255 rest paint against the
real-renderer rebakes before recording the density checks and refreshing the
two cache entries. The native launcher uses MovieWriter at 1920×1080,
100% UI scale, 60 Hz and `LABYRINTH_CEL_LOOK=all`, with audio. Each
`output/drr09/native/<dragon>/*_release_left_branch_right.mp4` puts the
dragon's source worktree on the left. Rest stills are under
`{release,branch}/rest_front/` as `rest_front_1x.png`,
`rest_front_3x.png`, and `rest_front_3x_footprint.png`. The yellow
diamond is one pixel wide in the annotated 3× file. The native metric
script prints the captured `FLOAT`, paw `CONTACT`, and `NATIVE`
lines and checks branch luminance against the smaller hero-foot sample.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-09 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-09 --run-id drr-09-tharokh-inspect --manifest "$PWD/output/drr09/tharokh-inspect.json" --scenario dragon --dragon-id tharokh --dragon-case encounter --dragon-depth 4 --launch
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-09 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-09 --run-id drr-09-noctyrax-inspect --manifest "$PWD/output/drr09/noctyrax-inspect.json" --scenario dragon --dragon-id noctyrax --dragon-case encounter --dragon-depth 24 --launch
```

## Files changed

- `scripts/actor_presentation.gd` and the two production `front.json` layouts
  contain the new registration.
- `assets/generated/unit_shadow_cache.res` repairs the dropped Noctyrax
  entry. `tests/approved_asset_pins.json` carries the repaired Noctyrax
  pins and both final layout and registration pins.
- `tools/drr04/stage_assets.py` accepts the measured Noctyrax front anchor
  when re-pinning. `tools/drr05/contact.gd` and `fit_options.py` accept
  the paw and tail configuration while retaining the Iskaldra defaults.
- `tools/drr09/` contains the encounter capture, footprint and rig
  proof, merge and held comparisons, adoption launcher, native capture,
  contracts, Godot UID sidecars, and this report.

## Chosen defaults

The proof reuses the existing 60 Hz MovieWriter clock, 0.75 s held
sample, 10 s readiness limits, 120 s native runner timeout, 12 px crop
margin and nearest-neighbor 3× crop. Fixture-only positions reuse the
drr-01, drr-02 and drr-04 fight setup. The 0.001 tolerance is also used
for the sampled idle handoff transforms. The Python default group used
one shard to keep package and runner load bounded.

No `TODO_DESIGN` placeholders were needed.
## Observed proof lines

### Front summary

The minimum margin measures the whole painted texel against the inset.
The footprint count samples screen-pixel centres. All required source
samples also had zero outside pixel centres. The refit increases the
minimum inset margin on both fronts.

| Dragon | Minimum inset margin, source → branch | Rest tail floor pixels outside, source → branch | Rest whole tail pixels outside, source → branch |
| --- | --- | --- | --- |
| Tharokh | -0.025082 → 8.115056 px | 0 → 0 | 1504 → 1182 |
| Noctyrax | 10.578407 → 14.403978 px | 649 → 480 | 649 → 480 |

```text
DRR09 POSE_PARITY tharokh rear=identical front_nonregistration_max=0.000091553
DRR09 FRONT_CHECK tharokh source required_samples=1259 outside_px=0 max_centroid_distance_px=2.440047 scale=1.78 PASS
DRR09 FRONT_CHECK tharokh branch required_samples=1259 outside_px=0 max_centroid_distance_px=9.999894 scale=1.78 PASS
DRR09 POSE_PARITY noctyrax rear=identical front_nonregistration_max=0.000061035
DRR09 FRONT_CHECK noctyrax source required_samples=1327 outside_px=0 max_centroid_distance_px=0.894498 scale=1.86 PASS
DRR09 FRONT_CHECK noctyrax branch required_samples=1327 outside_px=0 max_centroid_distance_px=6.496215 scale=1.86 PASS
DRR09 PASS types=2
```

### Merge repair and pin changes

```text
DRR09 PIN files assets/art/enemies/noctyrax.png 'cc7422dd45d50a052031d9843236e3dc9ef4defa' -> '304938addbd95abb1b7b457046efe80fe9798599'
DRR09 PIN files assets/art/portraits/noctyrax.png '8e6660479609a6419aa9ac16bf0d4854ded95e57' -> 'ea840ab3b656a430c6f6d3997c505df6f762d2ca'
DRR09 PIN files assets/units/noctyrax_cutout/front.json '6b8f47fec2db44e44b8b55b3eded3f5a99b1d4f2' -> 'f6beb47ac2aee7332126d1ddd43ec1c40af3a8a1'
DRR09 PIN files assets/units/noctyrax_cutout/front/claw_fore_far.png '87e9c4a7f1afd15599b80ba241d314d1650acb8a' -> 'a5b4d37831581125fe83968d094096377ac2bb6a'
DRR09 PIN files assets/units/noctyrax_cutout/front/claw_fore_near.png '2ffff93e74cdb1c97543cde5ceb1569baf9e71c4' -> '696b51c2e0c08ad919b3b00b30bcf466c8a1d7d1'
DRR09 PIN files assets/units/noctyrax_cutout/front/claw_hind_far.png '23d1dbacb7419cf1a16e8ae056aa8df5d76e43c7' -> '0fd109794b25556018d8c594fbf7512181dd1762'
DRR09 PIN files assets/units/noctyrax_cutout/front/claw_hind_near.png 'fb1c1f3b6e1f7ba8564a33f7d23f8019568319dc' -> 'b207a364b94b72a61cf3e9a3dcc1275bb8a9b108'
DRR09 PIN files assets/units/noctyrax_cutout/front/fore_far.png '7d00317f78b95990c635591713503cbf0db106f4' -> 'b169e67b16a674da7190b6ae6d7e9cf6fc9389cd'
DRR09 PIN files assets/units/noctyrax_cutout/front/fore_near.png '7648a744a30596bbabc8d5c14df0dda76589076b' -> '13bcfcaa546ede7e5449aa7a3e94d9beab1639fd'
DRR09 PIN files assets/units/noctyrax_cutout/front/head.png '6349aa4af559cd304116bed98967d7008d3b46c8' -> '0ea90a6066d51d12d88fdd5480f3cfc73e3cb399'
DRR09 PIN files assets/units/noctyrax_cutout/front/hidden_fore_near.png '63ba9e38bdcd6d12cd82241fafafa99129118349' -> None
DRR09 PIN files assets/units/noctyrax_cutout/front/hidden_neck.png None -> 'f728ef6d77242fa5b0ed71f67c0a6ba94e1ad312'
DRR09 PIN files assets/units/noctyrax_cutout/front/hidden_torso.png None -> '3adf50dfe1a2f5e6279d088892bc1963e7142cd0'
DRR09 PIN files assets/units/noctyrax_cutout/front/hidden_wing_far.png None -> 'f9df7c189bf9a6e25c108ec5ee63e892e12736d0'
DRR09 PIN files assets/units/noctyrax_cutout/front/hidden_wing_near.png '310d770db25ea895ba3364402df82d5431a0e109' -> '8e47458c5832aae9db93bd13d558e2f61ce9988a'
DRR09 PIN files assets/units/noctyrax_cutout/front/hidden_wing_near_base.png '8f73d1bcae41e2f1f6af9daeeb3f982ea71e8d84' -> None
DRR09 PIN files assets/units/noctyrax_cutout/front/hind_far.png '795c5893c8c1d56a375032650e24ad2689aa3418' -> '1ad89e25da29c83bca1aaa9e16718ef3cf06f6f8'
DRR09 PIN files assets/units/noctyrax_cutout/front/hind_near.png 'd535ffedd268bf29e3141b5a027d00fbdbb1dd96' -> 'e41bda794661b32107d963b6dcb9010fa6d679ea'
DRR09 PIN files assets/units/noctyrax_cutout/front/neck.png '858e23bbf8a069fcd4782dbca2e2d0e10782b516' -> 'cae1cbe8b13d140ea470b335735922983389fb2b'
DRR09 PIN files assets/units/noctyrax_cutout/front/rest.png '3c9ffd6697129e198cbe0f553fdf7a8ea8efcb64' -> '304938addbd95abb1b7b457046efe80fe9798599'
DRR09 PIN files assets/units/noctyrax_cutout/front/tail.png 'f880227f48ac76aec9e4d778bcf7b01ccbdd02a4' -> '82da3092fd88a5082f53cb035750070ebdea44fa'
DRR09 PIN files assets/units/noctyrax_cutout/front/tail_blade.png None -> '094c553e3b11264c49c1e16170b14e6e28001a21'
DRR09 PIN files assets/units/noctyrax_cutout/front/torso.png '9d76c346072fedc2d52e288e6d9b9e9951609051' -> 'd73394a0b139a32b4328709db496046a703ac1ba'
DRR09 PIN files assets/units/noctyrax_cutout/front/wing_far.png '383218d180c6718054eb7d5ebe40e24332f29ecf' -> '8ed9242a0721c6ac10bed0827308767574f68bbc'
DRR09 PIN files assets/units/noctyrax_cutout/front/wing_near.png 'ff558c387c4be13431721db47a0a4ab2f132143b' -> 'abdbb710fd693cb2fb04d22cbd7eaf25b4fee92d'
DRR09 PIN images assets/art/enemies/noctyrax.png {'alpha_bounds': [7, 6, 250, 250], 'size': [255, 255]} -> {'size': [255, 255], 'alpha_bounds': [47, 85, 209, 246]}
DRR09 PIN images assets/art/portraits/noctyrax.png {'alpha_bounds': [0, 0, 128, 128], 'size': [128, 128]} -> {'size': [128, 128], 'alpha_bounds': [10, 0, 128, 128]}
DRR09 PIN images assets/units/noctyrax_cutout/front/claw_fore_far.png {'alpha_bounds': [0, 0, 48, 31], 'size': [48, 31]} -> {'size': [32, 17], 'alpha_bounds': [0, 0, 32, 17]}
DRR09 PIN images assets/units/noctyrax_cutout/front/claw_fore_near.png {'alpha_bounds': [0, 0, 59, 35], 'size': [59, 35]} -> {'size': [38, 23], 'alpha_bounds': [0, 0, 38, 23]}
DRR09 PIN images assets/units/noctyrax_cutout/front/claw_hind_far.png {'alpha_bounds': [0, 0, 44, 24], 'size': [44, 24]} -> {'size': [20, 9], 'alpha_bounds': [0, 0, 20, 9]}
DRR09 PIN images assets/units/noctyrax_cutout/front/claw_hind_near.png {'alpha_bounds': [0, 0, 38, 26], 'size': [38, 26]} -> {'size': [27, 13], 'alpha_bounds': [0, 0, 27, 13]}
DRR09 PIN images assets/units/noctyrax_cutout/front/fore_far.png {'alpha_bounds': [0, 0, 43, 44], 'size': [43, 44]} -> {'size': [24, 24], 'alpha_bounds': [0, 0, 24, 24]}
DRR09 PIN images assets/units/noctyrax_cutout/front/fore_near.png {'alpha_bounds': [0, 0, 47, 57], 'size': [47, 57]} -> {'size': [38, 62], 'alpha_bounds': [0, 0, 38, 62]}
DRR09 PIN images assets/units/noctyrax_cutout/front/head.png {'alpha_bounds': [0, 0, 79, 100], 'size': [79, 100]} -> {'size': [56, 41], 'alpha_bounds': [0, 0, 56, 41]}
DRR09 PIN images assets/units/noctyrax_cutout/front/hidden_fore_near.png {'alpha_bounds': [0, 0, 28, 23], 'size': [28, 23]} -> None
DRR09 PIN images assets/units/noctyrax_cutout/front/hidden_neck.png None -> {'size': [29, 13], 'alpha_bounds': [0, 0, 29, 13]}
DRR09 PIN images assets/units/noctyrax_cutout/front/hidden_torso.png None -> {'size': [68, 40], 'alpha_bounds': [0, 0, 68, 40]}
DRR09 PIN images assets/units/noctyrax_cutout/front/hidden_wing_far.png None -> {'size': [24, 20], 'alpha_bounds': [0, 0, 24, 20]}
DRR09 PIN images assets/units/noctyrax_cutout/front/hidden_wing_near.png {'alpha_bounds': [0, 0, 25, 19], 'size': [25, 23]} -> {'size': [23, 24], 'alpha_bounds': [0, 7, 23, 24]}
DRR09 PIN images assets/units/noctyrax_cutout/front/hidden_wing_near_base.png {'alpha_bounds': [0, 0, 31, 20], 'size': [31, 24]} -> None
DRR09 PIN images assets/units/noctyrax_cutout/front/hind_far.png {'alpha_bounds': [0, 0, 48, 27], 'size': [48, 27]} -> {'size': [20, 19], 'alpha_bounds': [0, 0, 20, 19]}
DRR09 PIN images assets/units/noctyrax_cutout/front/hind_near.png {'alpha_bounds': [0, 0, 36, 54], 'size': [36, 54]} -> {'size': [36, 45], 'alpha_bounds': [0, 0, 36, 45]}
DRR09 PIN images assets/units/noctyrax_cutout/front/neck.png {'alpha_bounds': [0, 0, 88, 96], 'size': [88, 96]} -> {'size': [42, 48], 'alpha_bounds': [0, 0, 42, 48]}
DRR09 PIN images assets/units/noctyrax_cutout/front/rest.png {'alpha_bounds': [7, 6, 250, 250], 'size': [255, 255]} -> {'size': [255, 255], 'alpha_bounds': [47, 85, 209, 246]}
DRR09 PIN images assets/units/noctyrax_cutout/front/tail.png {'alpha_bounds': [0, 0, 183, 113], 'size': [183, 113]} -> {'size': [52, 66], 'alpha_bounds': [0, 0, 52, 66]}
DRR09 PIN images assets/units/noctyrax_cutout/front/tail_blade.png None -> {'size': [51, 18], 'alpha_bounds': [0, 0, 51, 18]}
DRR09 PIN images assets/units/noctyrax_cutout/front/torso.png {'alpha_bounds': [0, 0, 107, 79], 'size': [107, 79]} -> {'size': [117, 100], 'alpha_bounds': [0, 0, 117, 100]}
DRR09 PIN images assets/units/noctyrax_cutout/front/wing_far.png {'alpha_bounds': [0, 0, 91, 173], 'size': [91, 173]} -> {'size': [71, 58], 'alpha_bounds': [0, 0, 71, 58]}
DRR09 PIN images assets/units/noctyrax_cutout/front/wing_near.png {'alpha_bounds': [0, 0, 124, 188], 'size': [124, 188]} -> {'size': [93, 60], 'alpha_bounds': [0, 0, 93, 60]}
DRR09 PIN registration noctyrax {'front': [111.25, 188.5], 'height': [182.5, 187.0], 'rear': [160.0, 190.0]} -> {'front': [110.25, 230.5], 'height': [145.5, 187.0], 'rear': [160.0, 190.0]}
DRR09 MERGE_REPAIR noctyrax_shadow=match pins=26 changed
DRR09 SHADOW_CACHE_SOURCE_MATCH tharokh match
DRR09 SHADOW_CACHE_CHANGED entries=1 res://assets/units/noctyrax_cutout/front/rest.png
DRR09 HELD tharokh mean_abs=0.000000 max_abs=0 mode=paint_and_pose
DRR09 HELD noctyrax mean_abs=0.000000 max_abs=0 mode=paint_and_pose
DRR09 STAGE tharokh anchor=111.850047, 219.731668 height=144.731668 action_bounds=-127, -183, 254, 248
DRR02 PINS UPDATED
DRR09 PIN files assets/units/tharokh_cutout/front.json '3681e4041d08b90b0dee0c0bead12393d75b3db0' -> '29d91cbd27ba9e379fe3b0b204185e2dccb398f6'
DRR09 PIN registration tharokh {'front': [111.867701, 219.69636], 'height': [144.69636, 178.75], 'rear': [138.75, 188.75]} -> {'front': [111.850047, 219.731668], 'height': [144.731668, 178.75], 'rear': [138.75, 188.75]}
DRR09 STAGE noctyrax anchor=109.073945, 224.749977 height=139.749977 action_bounds=-156, -192, 312, 263
DRR04 PINS UPDATED
DRR09 PIN files assets/units/noctyrax_cutout/front.json '8ddc323694f9f2d77e1c3a176d1f404576650ade' -> '848842358b697e9ff10c1dca72c43b60a4a9dbe4'
DRR09 PIN registration noctyrax {'front': [109.000015, 224.750019], 'height': [139.750019, 187.0], 'rear': [160.0, 190.0]} -> {'front': [109.073945, 224.749977], 'height': [139.749977, 187.0], 'rear': [160.0, 190.0]}
```

### Footprint, floor contact geometry and tails

#### Tharokh source

```text
DRR09 CENTRE tharokh front support_centroid_offset_px=(2.401035,-0.434582) side=source
DRR09 CAPSULE tharokh front from=(49.958333,230.041667) to=(166.590909,221.204545) half_width=27.016462 alpha=0.62
DRR09 FLOAT tharokh source front texture_shadow_rect=(890,483,304,33) paws_rect=(961,463,137,37) shadow_unoccluded_px=5707 geometry_only=true
DRR09 FOOTPRINT tharokh source front brace frames=49 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh brace outside_px=0 all_outside_px=73696 side=source
DRR09 FOOTPRINT tharokh source front breath frames=67 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh breath outside_px=0 all_outside_px=100768 side=source
DRR09 FOOTPRINT tharokh source front claw frames=64 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh claw outside_px=0 all_outside_px=96256 side=source
DRR09 FOOTPRINT tharokh source front death frames=41 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL tharokh death outside_px=0 all_outside_px=61664 side=source
DRR09 FOOTPRINT tharokh source front faultline frames=67 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh faultline outside_px=0 all_outside_px=100768 side=source
DRR09 FOOTPRINT tharokh source front hit frames=24 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh hit outside_px=0 all_outside_px=36096 side=source
DRR09 FOOTPRINT tharokh source front idle frames=145 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh idle outside_px=0 all_outside_px=218080 side=source
DRR09 FOOTPRINT tharokh source front rest frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh rest outside_px=0 all_outside_px=1504 side=source
DRR09 FOOTPRINT tharokh source front roar frames=116 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh roar outside_px=0 all_outside_px=174464 side=source
DRR09 FOOTPRINT tharokh source front walk frames=69 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL tharokh walk outside_px=0 all_outside_px=104485 side=source
DRR09 FOOTPRINT tharokh source front live-breath frames=89 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh live-breath outside_px=0 all_outside_px=133856 side=source
DRR09 FOOTPRINT tharokh source front live-claw frames=86 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh live-claw outside_px=0 all_outside_px=129344 side=source
DRR09 FOOTPRINT tharokh source front live-death frames=87 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL tharokh live-death outside_px=0 all_outside_px=72304 side=source
DRR09 FOOTPRINT tharokh source front live-faultline frames=86 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh live-faultline outside_px=0 all_outside_px=129515 side=source
DRR09 FOOTPRINT tharokh source front live-hit frames=26 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh live-hit outside_px=0 all_outside_px=21720 side=source
DRR09 FOOTPRINT tharokh source front live-idle frames=240 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh live-idle outside_px=0 all_outside_px=360960 side=source
DRR09 FOOTPRINT tharokh source front live-rest_front frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh live-rest_front outside_px=0 all_outside_px=1504 side=source
DRR09 FOOTPRINT tharokh source front live-roar frames=114 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh live-roar outside_px=0 all_outside_px=171456 side=source
DRR09 FOOTPRINT tharokh source front live-stonewake frames=84 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh live-stonewake outside_px=0 all_outside_px=126336 side=source
DRR09 FOOTPRINT tharokh source front live-stride_front-1-tiles frames=12 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL tharokh live-stride_front-1-tiles outside_px=0 all_outside_px=18184 side=source
DRR09 FOOTPRINT tharokh source front live-stride_front-2-tiles frames=23 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL tharokh live-stride_front-2-tiles outside_px=0 all_outside_px=34811 side=source
DRR09 FOOTPRINT tharokh source front live-walk_front frames=23 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL tharokh live-walk_front outside_px=0 all_outside_px=34805 side=source
DRR09 INSET_MARGIN tharokh source front min_texel_margin_px=-0.025082
```

#### Tharokh branch

```text
DRR09 CENTRE tharokh front support_centroid_offset_px=(-4.472088,8.944177) side=branch
DRR09 CAPSULE tharokh front from=(49.958333,230.041667) to=(166.590909,221.204545) half_width=27.016462 alpha=0.62
DRR09 FLOAT tharokh branch front texture_shadow_rect=(890,482,304,33) paws_rect=(954,471,138,38) shadow_unoccluded_px=4871 geometry_only=true
DRR09 FOOTPRINT tharokh branch front brace frames=49 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh brace outside_px=0 all_outside_px=57918 side=branch
DRR09 FOOTPRINT tharokh branch front breath frames=67 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh breath outside_px=0 all_outside_px=79194 side=branch
DRR09 FOOTPRINT tharokh branch front claw frames=64 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh claw outside_px=0 all_outside_px=75648 side=branch
DRR09 FOOTPRINT tharokh branch front death frames=41 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL tharokh death outside_px=0 all_outside_px=48462 side=branch
DRR09 FOOTPRINT tharokh branch front faultline frames=67 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh faultline outside_px=0 all_outside_px=79194 side=branch
DRR09 FOOTPRINT tharokh branch front hit frames=24 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh hit outside_px=0 all_outside_px=28368 side=branch
DRR09 FOOTPRINT tharokh branch front idle frames=145 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh idle outside_px=0 all_outside_px=171390 side=branch
DRR09 FOOTPRINT tharokh branch front rest frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh rest outside_px=0 all_outside_px=1182 side=branch
DRR09 FOOTPRINT tharokh branch front roar frames=116 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh roar outside_px=0 all_outside_px=137112 side=branch
DRR09 FOOTPRINT tharokh branch front walk frames=69 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL tharokh walk outside_px=0 all_outside_px=82130 side=branch
DRR09 FOOTPRINT tharokh branch front live-breath frames=89 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh live-breath outside_px=0 all_outside_px=105198 side=branch
DRR09 FOOTPRINT tharokh branch front live-claw frames=86 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh live-claw outside_px=0 all_outside_px=101652 side=branch
DRR09 FOOTPRINT tharokh branch front live-death frames=87 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL tharokh live-death outside_px=0 all_outside_px=54287 side=branch
DRR09 FOOTPRINT tharokh branch front live-faultline frames=86 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh live-faultline outside_px=0 all_outside_px=101810 side=branch
DRR09 FOOTPRINT tharokh branch front live-hit frames=26 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh live-hit outside_px=0 all_outside_px=16516 side=branch
DRR09 FOOTPRINT tharokh branch front live-idle frames=240 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh live-idle outside_px=0 all_outside_px=283680 side=branch
DRR09 FOOTPRINT tharokh branch front live-rest_front frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh live-rest_front outside_px=0 all_outside_px=1182 side=branch
DRR09 FOOTPRINT tharokh branch front live-roar frames=114 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh live-roar outside_px=0 all_outside_px=134748 side=branch
DRR09 FOOTPRINT tharokh branch front live-stonewake frames=84 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL tharokh live-stonewake outside_px=0 all_outside_px=99288 side=branch
DRR09 FOOTPRINT tharokh branch front live-stride_front-1-tiles frames=12 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL tharokh live-stride_front-1-tiles outside_px=0 all_outside_px=14325 side=branch
DRR09 FOOTPRINT tharokh branch front live-stride_front-2-tiles frames=23 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL tharokh live-stride_front-2-tiles outside_px=0 all_outside_px=27404 side=branch
DRR09 FOOTPRINT tharokh branch front live-walk_front frames=23 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL tharokh live-walk_front outside_px=0 all_outside_px=27398 side=branch
DRR09 INSET_MARGIN tharokh branch front min_texel_margin_px=8.115056
```

#### Noctyrax source

```text
DRR09 CENTRE noctyrax front support_centroid_offset_px=(-0.232818,0.863668) side=source
DRR09 CAPSULE noctyrax front from=(59.944444,230.222222) to=(154.975000,228.000000) half_width=21.758019 alpha=0.62
DRR09 FLOAT noctyrax source front texture_shadow_rect=(906,485,276,32) paws_rect=(963,472,118,29) shadow_unoccluded_px=4065 geometry_only=true
DRR09 FOOTPRINT noctyrax source front breath frames=73 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax breath outside_px=48639 all_outside_px=48639 side=source
DRR09 FOOTPRINT noctyrax source front claw frames=67 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax claw outside_px=43358 all_outside_px=43358 side=source
DRR09 FOOTPRINT noctyrax source front coil frames=73 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax coil outside_px=41883 all_outside_px=41883 side=source
DRR09 FOOTPRINT noctyrax source front death frames=41 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL noctyrax death outside_px=9041 all_outside_px=17814 side=source
DRR09 FOOTPRINT noctyrax source front eclipse frames=97 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax eclipse outside_px=65000 all_outside_px=65000 side=source
DRR09 FOOTPRINT noctyrax source front hit frames=24 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax hit outside_px=15700 all_outside_px=15700 side=source
DRR09 FOOTPRINT noctyrax source front idle frames=145 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax idle outside_px=96693 all_outside_px=96693 side=source
DRR09 FOOTPRINT noctyrax source front rest frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax rest outside_px=649 all_outside_px=649 side=source
DRR09 FOOTPRINT noctyrax source front roar frames=116 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax roar outside_px=81713 all_outside_px=81713 side=source
DRR09 FOOTPRINT noctyrax source front walk frames=52 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL noctyrax walk outside_px=35305 all_outside_px=35305 side=source
DRR09 FOOTPRINT noctyrax source front live-breath frames=89 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax live-breath outside_px=57900 all_outside_px=57900 side=source
DRR09 FOOTPRINT noctyrax source front live-claw frames=90 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax live-claw outside_px=57068 all_outside_px=57068 side=source
DRR09 FOOTPRINT noctyrax source front live-coil frames=89 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax live-coil outside_px=50197 all_outside_px=50197 side=source
DRR09 FOOTPRINT noctyrax source front live-death frames=83 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL noctyrax live-death outside_px=12741 all_outside_px=20699 side=source
DRR09 FOOTPRINT noctyrax source front live-eclipse frames=82 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax live-eclipse outside_px=55137 all_outside_px=55137 side=source
DRR09 FOOTPRINT noctyrax source front live-hit frames=26 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax live-hit outside_px=9040 all_outside_px=9040 side=source
DRR09 FOOTPRINT noctyrax source front live-idle frames=240 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax live-idle outside_px=160795 all_outside_px=160795 side=source
DRR09 FOOTPRINT noctyrax source front live-rest_front frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax live-rest_front outside_px=649 all_outside_px=649 side=source
DRR09 FOOTPRINT noctyrax source front live-roar frames=114 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax live-roar outside_px=80373 all_outside_px=80373 side=source
DRR09 FOOTPRINT noctyrax source front live-stride_front-1-tiles frames=11 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL noctyrax live-stride_front-1-tiles outside_px=7400 all_outside_px=7400 side=source
DRR09 FOOTPRINT noctyrax source front live-stride_front-2-tiles frames=22 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL noctyrax live-stride_front-2-tiles outside_px=14821 all_outside_px=14821 side=source
DRR09 FOOTPRINT noctyrax source front live-walk_front frames=22 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL noctyrax live-walk_front outside_px=14835 all_outside_px=14835 side=source
DRR09 INSET_MARGIN noctyrax source front min_texel_margin_px=10.578407
```

#### Noctyrax branch

```text
DRR09 CENTRE noctyrax front support_centroid_offset_px=(0.906217,6.432696) side=branch
DRR09 CAPSULE noctyrax front from=(59.944444,230.222222) to=(154.975000,228.000000) half_width=21.758019 alpha=0.62
DRR09 FLOAT noctyrax branch front texture_shadow_rect=(906,485,276,32) paws_rect=(964,477,118,29) shadow_unoccluded_px=3571 geometry_only=true
DRR09 FOOTPRINT noctyrax branch front breath frames=73 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax breath outside_px=35867 all_outside_px=35867 side=branch
DRR09 FOOTPRINT noctyrax branch front claw frames=67 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax claw outside_px=31472 all_outside_px=31472 side=branch
DRR09 FOOTPRINT noctyrax branch front coil frames=73 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax coil outside_px=28950 all_outside_px=28950 side=branch
DRR09 FOOTPRINT noctyrax branch front death frames=41 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL noctyrax death outside_px=6345 all_outside_px=9961 side=branch
DRR09 FOOTPRINT noctyrax branch front eclipse frames=97 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax eclipse outside_px=47880 all_outside_px=47880 side=branch
DRR09 FOOTPRINT noctyrax branch front hit frames=24 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax hit outside_px=11473 all_outside_px=11473 side=branch
DRR09 FOOTPRINT noctyrax branch front idle frames=145 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax idle outside_px=71394 all_outside_px=71394 side=branch
DRR09 FOOTPRINT noctyrax branch front rest frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax rest outside_px=480 all_outside_px=480 side=branch
DRR09 FOOTPRINT noctyrax branch front roar frames=116 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax roar outside_px=60662 all_outside_px=60662 side=branch
DRR09 FOOTPRINT noctyrax branch front walk frames=52 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL noctyrax walk outside_px=26049 all_outside_px=26049 side=branch
DRR09 FOOTPRINT noctyrax branch front live-breath frames=89 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax live-breath outside_px=42419 all_outside_px=42419 side=branch
DRR09 FOOTPRINT noctyrax branch front live-claw frames=90 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax live-claw outside_px=41079 all_outside_px=41079 side=branch
DRR09 FOOTPRINT noctyrax branch front live-coil frames=89 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax live-coil outside_px=34718 all_outside_px=34718 side=branch
DRR09 FOOTPRINT noctyrax branch front live-death frames=83 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL noctyrax live-death outside_px=9714 all_outside_px=13245 side=branch
DRR09 FOOTPRINT noctyrax branch front live-eclipse frames=82 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax live-eclipse outside_px=40648 all_outside_px=40648 side=branch
DRR09 FOOTPRINT noctyrax branch front live-hit frames=26 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax live-hit outside_px=6704 all_outside_px=6704 side=branch
DRR09 FOOTPRINT noctyrax branch front live-idle frames=240 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax live-idle outside_px=118744 all_outside_px=118744 side=branch
DRR09 FOOTPRINT noctyrax branch front live-rest_front frames=1 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax live-rest_front outside_px=480 all_outside_px=480 side=branch
DRR09 FOOTPRINT noctyrax branch front live-roar frames=114 outside_px=0 max_outside_px=0 worst=-@0 PASS
DRR09 TAIL noctyrax live-roar outside_px=59658 all_outside_px=59658 side=branch
DRR09 FOOTPRINT noctyrax branch front live-stride_front-1-tiles frames=11 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL noctyrax live-stride_front-1-tiles outside_px=5505 all_outside_px=5505 side=branch
DRR09 FOOTPRINT noctyrax branch front live-stride_front-2-tiles frames=22 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL noctyrax live-stride_front-2-tiles outside_px=11016 all_outside_px=11016 side=branch
DRR09 FOOTPRINT noctyrax branch front live-walk_front frames=22 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT
DRR09 TAIL noctyrax live-walk_front outside_px=11027 all_outside_px=11027 side=branch
DRR09 INSET_MARGIN noctyrax branch front min_texel_margin_px=14.403978
```

### Live encounter, rigs and strides

#### Tharokh source

```text
DRR09 FIGHT tharokh DRY RUN breath PASS frames=89
DRR09 FIGHT tharokh DRY RUN claw PASS frames=86
DRR09 FIGHT tharokh DRY RUN death PASS frames=87
DRR09 FIGHT tharokh DRY RUN faultline PASS frames=86
DRR09 FIGHT tharokh DRY RUN geometry PASS frames=1
DRR09 FIGHT tharokh DRY RUN held PASS frames=1
DRR09 FIGHT tharokh DRY RUN hit PASS frames=26
DRR09 FIGHT tharokh DRY RUN idle PASS frames=240
DRR09 FIGHT tharokh DRY RUN rest_front PASS frames=1
DRR09 FIGHT tharokh DRY RUN roar PASS frames=114
DRR09 FIGHT tharokh DRY RUN stonewake PASS frames=84
DRR09 STRIDE tharokh front tiles=1 max_plant_slide_px=0.000086 idle_bind=PASS PASS
DRR09 STRIDE tharokh front tiles=2 max_plant_slide_px=0.000136 idle_bind=PASS PASS
DRR09 FIGHT tharokh DRY RUN walk_front PASS frames=35
DRR09 STRIDE tharokh rear tiles=1 max_plant_slide_px=0.000153 idle_bind=FAIL FAIL
DRR09 STRIDE tharokh rear tiles=2 max_plant_slide_px=0.000153 idle_bind=FAIL FAIL
DRR09 FIGHT tharokh DRY RUN walk_rear PASS frames=35
DRR09 FIGHT tharokh DRY RUN walk_front PASS frames=23
DRR09 RIG tharokh source front brace budget=PASS tears=0
DRR09 RIG tharokh source front breath budget=PASS tears=0
DRR09 RIG tharokh source front claw budget=PASS tears=0
DRR09 RIG tharokh source front death budget=PASS tears=0
DRR09 RIG tharokh source front faultline budget=PASS tears=0
DRR09 RIG tharokh source front hit budget=PASS tears=0
DRR09 RIG tharokh source front idle budget=PASS tears=0
DRR09 RIG tharokh source front rest budget=PASS tears=0
DRR09 RIG tharokh source front roar budget=PASS tears=0
DRR09 RIG tharokh source front walk budget=PASS tears=0
DRR09 BOUNDS tharokh source Rect2(-127, -183, 254, 248)
```

#### Tharokh branch

```text
DRR09 FIGHT tharokh DRY RUN breath PASS frames=89
DRR09 FIGHT tharokh DRY RUN claw PASS frames=86
DRR09 FIGHT tharokh DRY RUN death PASS frames=87
DRR09 FIGHT tharokh DRY RUN faultline PASS frames=86
DRR09 FIGHT tharokh DRY RUN geometry PASS frames=1
DRR09 FIGHT tharokh DRY RUN hit PASS frames=26
DRR09 FIGHT tharokh DRY RUN idle PASS frames=240
DRR09 FIGHT tharokh DRY RUN rest_front PASS frames=1
DRR09 FIGHT tharokh DRY RUN roar PASS frames=114
DRR09 FIGHT tharokh DRY RUN stonewake PASS frames=84
DRR09 STRIDE tharokh front tiles=1 max_plant_slide_px=0.000126 idle_bind=PASS PASS
DRR09 STRIDE tharokh front tiles=2 max_plant_slide_px=0.000126 idle_bind=PASS PASS
DRR09 FIGHT tharokh DRY RUN walk_front PASS frames=35
DRR09 STRIDE tharokh rear tiles=1 max_plant_slide_px=0.000126 idle_bind=FAIL FAIL
DRR09 STRIDE tharokh rear tiles=2 max_plant_slide_px=0.000136 idle_bind=FAIL FAIL
DRR09 FIGHT tharokh DRY RUN walk_rear PASS frames=35
DRR09 FIGHT tharokh DRY RUN walk_front PASS frames=23
DRR09 RIG tharokh branch front brace budget=PASS tears=0
DRR09 RIG tharokh branch front breath budget=PASS tears=0
DRR09 RIG tharokh branch front claw budget=PASS tears=0
DRR09 RIG tharokh branch front death budget=PASS tears=0
DRR09 RIG tharokh branch front faultline budget=PASS tears=0
DRR09 RIG tharokh branch front hit budget=PASS tears=0
DRR09 RIG tharokh branch front idle budget=PASS tears=0
DRR09 RIG tharokh branch front rest budget=PASS tears=0
DRR09 RIG tharokh branch front roar budget=PASS tears=0
DRR09 RIG tharokh branch front walk budget=PASS tears=0
DRR09 BOUNDS tharokh branch Rect2(-127, -183, 254, 248)
```

#### Noctyrax source

```text
DRR09 FIGHT noctyrax DRY RUN breath PASS frames=89
DRR09 FIGHT noctyrax DRY RUN claw PASS frames=90
DRR09 FIGHT noctyrax DRY RUN coil PASS frames=89
DRR09 FIGHT noctyrax DRY RUN death PASS frames=83
DRR09 FIGHT noctyrax DRY RUN eclipse PASS frames=82
DRR09 FIGHT noctyrax DRY RUN geometry PASS frames=1
DRR09 FIGHT noctyrax DRY RUN held PASS frames=1
DRR09 FIGHT noctyrax DRY RUN hit PASS frames=26
DRR09 FIGHT noctyrax DRY RUN idle PASS frames=240
DRR09 FIGHT noctyrax DRY RUN rest_front PASS frames=1
DRR09 FIGHT noctyrax DRY RUN roar PASS frames=114
DRR09 STRIDE noctyrax front tiles=1 max_plant_slide_px=0.000110 idle_bind=PASS PASS
DRR09 STRIDE noctyrax front tiles=2 max_plant_slide_px=0.000122 idle_bind=PASS PASS
DRR09 FIGHT noctyrax DRY RUN walk_front PASS frames=33
DRR09 STRIDE noctyrax rear tiles=1 max_plant_slide_px=0.000136 idle_bind=FAIL FAIL
DRR09 STRIDE noctyrax rear tiles=2 max_plant_slide_px=0.000136 idle_bind=FAIL FAIL
DRR09 FIGHT noctyrax DRY RUN walk_rear PASS frames=33
DRR09 FIGHT noctyrax DRY RUN walk_front PASS frames=22
DRR09 RIG noctyrax source front breath budget=PASS tears=0
DRR09 RIG noctyrax source front claw budget=PASS tears=0
DRR09 RIG noctyrax source front coil budget=PASS tears=0
DRR09 RIG noctyrax source front death budget=PASS tears=0
DRR09 RIG noctyrax source front eclipse budget=PASS tears=0
DRR09 RIG noctyrax source front hit budget=PASS tears=0
DRR09 RIG noctyrax source front idle budget=PASS tears=0
DRR09 RIG noctyrax source front rest budget=PASS tears=0
DRR09 RIG noctyrax source front roar budget=PASS tears=0
DRR09 RIG noctyrax source front walk budget=PASS tears=0
DRR09 BOUNDS noctyrax source Rect2(-156, -192, 312, 263)
```

#### Noctyrax branch

```text
DRR09 FIGHT noctyrax DRY RUN breath PASS frames=89
DRR09 FIGHT noctyrax DRY RUN claw PASS frames=90
DRR09 FIGHT noctyrax DRY RUN coil PASS frames=89
DRR09 FIGHT noctyrax DRY RUN death PASS frames=83
DRR09 FIGHT noctyrax DRY RUN eclipse PASS frames=82
DRR09 FIGHT noctyrax DRY RUN geometry PASS frames=1
DRR09 FIGHT noctyrax DRY RUN hit PASS frames=26
DRR09 FIGHT noctyrax DRY RUN idle PASS frames=240
DRR09 FIGHT noctyrax DRY RUN rest_front PASS frames=1
DRR09 FIGHT noctyrax DRY RUN roar PASS frames=114
DRR09 STRIDE noctyrax front tiles=1 max_plant_slide_px=0.000136 idle_bind=PASS PASS
DRR09 STRIDE noctyrax front tiles=2 max_plant_slide_px=0.000136 idle_bind=PASS PASS
DRR09 FIGHT noctyrax DRY RUN walk_front PASS frames=33
DRR09 STRIDE noctyrax rear tiles=1 max_plant_slide_px=0.000136 idle_bind=FAIL FAIL
DRR09 STRIDE noctyrax rear tiles=2 max_plant_slide_px=0.000136 idle_bind=FAIL FAIL
DRR09 FIGHT noctyrax DRY RUN walk_rear PASS frames=33
DRR09 FIGHT noctyrax DRY RUN walk_front PASS frames=22
DRR09 RIG noctyrax branch front breath budget=PASS tears=0
DRR09 RIG noctyrax branch front claw budget=PASS tears=0
DRR09 RIG noctyrax branch front coil budget=PASS tears=0
DRR09 RIG noctyrax branch front death budget=PASS tears=0
DRR09 RIG noctyrax branch front eclipse budget=PASS tears=0
DRR09 RIG noctyrax branch front hit budget=PASS tears=0
DRR09 RIG noctyrax branch front idle budget=PASS tears=0
DRR09 RIG noctyrax branch front rest budget=PASS tears=0
DRR09 RIG noctyrax branch front roar budget=PASS tears=0
DRR09 RIG noctyrax branch front walk budget=PASS tears=0
DRR09 BOUNDS noctyrax branch Rect2(-156, -192, 312, 263)
```

### Held, rest, shadow and density

```text
DRR09 HELD iskaldra mean_abs=0.000000 max_abs=0 mode=paint_and_pose
DRR09 HELD vyraketh mean_abs=0.000000 max_abs=0 mode=paint_and_pose
DRR09 HELD zekarion mean_abs=0.000000 max_abs=0 mode=paint_and_pose
DRR09 HELD vaeloryx mean_abs=0.000000 max_abs=0 mode=paint_and_pose
DRR09 DRR05_REGRESSION iskaldra options=byte_identical PASS
DRR02 REST DRY RUN PASS views=1
DRR02 SHADOW DRY RUN PASS entries=1
CHECK-OK
DRR04 REST DRY RUN PASS views=1
DRR04 SHADOW DRY RUN PASS entries=1
CHECK-OK
DRR04 REST DRY RUN PASS views=1 (final anchor)
```

## Round 1

The default drr-02 and drr-04 repins read front anchor and HUD height
from the active `ActorPresentation.PROFILES` row. The drr-09 wrapper
calls those same defaults. The repin proof runs in a throwaway copy
with its own manifest and packaged content smoke.

Expanded rear intents now reserve the rear rest silhouette at the
rear anchor, including reflection. The preferred title and rules
lines use the pre-fit shoulder position from `44cef897c`, including
the cached alpha bounds then used for Noctyrax's title. This keeps the
same-scale title position while using the rear painting for clearance. Front layout is
compared with `86b5286cd`. The fitted profiles, assets, and scale are
identical to that commit. The 10 px limit applies at default zoom.

The headless HUD fixture uses the production boss intent layout and
reservation functions, a 1920×1080 viewport, and a fixed 128 px tile
width. Each test expands the selected intent and verifies the active
facing. The proof compares every title and rules line rectangle and
checks the rear clearance against the rear rest's measured alpha bounds.
The same check runs for ordinary and reflected rear facings.

### Round 1 commands

The baseline HUD receipts were captured in an output-local copy of
the checkout. For `44cef897c`, the copy used that commit's actor
presentation, front layouts and shadow resource. The board script
is identical between the two baseline commits. The copy was restored
to the round 0 assets and profile before running the repin proof with
the branch's code.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-09
proof="$PWD/output/drr09/round1"
copy="$proof/checkout"

mkdir -p "$copy"
for item in addons assets data experiments fonts scenes scripts shaders spec steam tests themes tools .godot project.godot export_presets.cfg; do
  cp -cR "$item" "$copy/"
done

# Capture the two baselines without changing worktrees.
for ref in 86b5286cd 44cef897c; do
  for item in assets/generated/unit_shadow_cache.res assets/units/noctyrax_cutout/front.json assets/units/tharokh_cutout/front.json scripts/actor_presentation.gd scripts/combat_board_view.gd; do
    git show "$ref:$item" > "$copy/$item"
  done
  python3 tools/godot_task_runner.py --task-id drr-09 --stream --project "$copy" -- godot \
    --headless --path "$copy" --script "$PWD/tools/drr09/intent_hud.gd" -- "$proof/hud-$ref.json"
done
python3 tools/godot_task_runner.py --task-id drr-09 --stream -- godot \
  --headless --path . --script tools/drr09/intent_hud.gd -- "$proof/hud-branch.json"
python3 tools/drr09/round1_proof.py hud "$proof"

# Restore production assets and install the current code in the copy.
for item in assets/generated/unit_shadow_cache.res assets/units/noctyrax_cutout/front.json assets/units/tharokh_cutout/front.json scripts/actor_presentation.gd scripts/combat_board_view.gd; do
  cp "$item" "$copy/$item"
done
(
  cd "$copy"
  python3 tools/drr04/stage_assets.py repin
  python3 tools/drr02/stage_assets.py repin
  python3 tools/drr09/round1_proof.py repin "$PWD"
  LABYRINTH_TASK_ID=drr-09 python3 -m unittest tests.test_approved_content_manifest
)
python3 tools/art_identity_gate.py check --id tharokh --strict
python3 tools/art_identity_gate.py check --id noctyrax --strict
python3 tools/godot_task_runner.py --task-id drr-09 --stream -- godot \
  --headless --path . --script tests/turn_order_portraits_probe.gd -- --semantics-only
LABYRINTH_TASK_ID=drr-09 python3 tools/run_python_suite.py --shards 1 --output-dir "$proof/python-default"
```

### Round 1 HUD proof

```text
DRR09 REAR_HUD noctyrax title_pos before=<1085.391479,334.108124> after=<1085.391479,334.108124> delta_px=0
DRR09 REAR_HUD noctyrax title_pos before=<1085.391479,334.108124> after=<1085.391479,334.108124> delta_px=0 mirrored=true
DRR09 FRONT_HUD noctyrax unchanged=true
DRR09 REAR_HUD tharokh title_pos before=<1064.656494,407.584351> after=<1064.656494,407.584351> delta_px=0
DRR09 REAR_HUD tharokh title_pos before=<1064.656494,407.584351> after=<1064.656494,407.584351> delta_px=0 mirrored=true
DRR09 FRONT_HUD tharokh unchanged=true
```

### Round 1 repin proof

```text
DRR09 REPIN noctyrax anchor=<109.073945,224.749977> height=139.749977 matches_profile=true
DRR09 REPIN tharokh anchor=<111.850047,219.731668> height=144.731668 matches_profile=true
```

The copy's manifest matched the working tree byte for byte after both
default commands. All three invocations of the approved-content
unittest reached its 30-second Godot pack-helper timeout, including
the retry after the other proofs finished. The final retry printed
`Ran 1 test in 77.048s` and `FAILED (failures=1)`. The same helper built
and replayed the copy's production-only PCK through the
task runner's standard timeout. Both steps printed
`APPROVED CONTENT SMOKE: PASS`. The packaged replay checked the pinned
anchor and height against the live GDScript profile for both views.

```sh
replay="$proof/pck-replay"
mkdir -p "$replay"
printf 'config_version=5\n' > "$replay/project.godot"
python3 tools/godot_task_runner.py --task-id drr-09 --stream --project "$copy" -- godot \
  --headless --path "$copy" --script tests/helpers/approved_content_smoke.gd -- --pack "$replay/approved.pck"
python3 tools/godot_task_runner.py --task-id drr-09 --stream --project "$replay" -- godot \
  --headless --path "$replay" --main-pack "$replay/approved.pck" --script res://tests/helpers/approved_content_smoke.gd
```

### Round 1 other checks

- Strict art identity for each dragon printed
  `ART IDENTITY CHECK: FAIL (2 failures, 0 pending_reart warnings, 0 skipped replays)`.
  Each check found the existing missing portrait derivative and catalog
  copy-kit entry. Both front adoption candidate records have a pending
  judge verdict. The registry and paint match `86b5286cd`.
- The turn-order probe printed
  `TURN ORDER STILL PORTRAITS: PASS (6 identities + Unknown Presence; rail + landing strip; 30 processed frames)`
  and `TURN ORDER PORTRAITS SEMANTICS: FAIL` on both `86b5286cd` and the
  branch. Both runs have the same six assertion messages for the five
  unrelated older rail portraits and their combined visibility check.
- The Python default group printed `SELECTED MODULES: 23 of 59`,
  `Ran 196 tests in 517.205s`, and `FAILED (failures=7, errors=1)`.
  It reported the two stale Noctyrax experiment sidecars, an approved
  content pack timeout, and six runner assertions or errors involving
  child startup or timeouts. The shared timing-cache write was denied.
- `git diff --check` passed. This round used headless proof at the
  requested fixed board scale.

Round 1 logs are in `output/drr09/round1/`, including the three
`hud-*.json` receipts, `hud-compare.log`, the repin and package logs,
both strict art checks, both portrait logs, and the default-group report.
