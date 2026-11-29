# drr-10 implementation report

## Acceptance

1. **Per-entry portrait windows.** The shared builder crops a square at each
   entry's focus, with transparent padding beyond the rest canvas. It defaults
   to a 128 px source window and uses nearest to resize a different window to
   128 px. Zekarion uses `(78,157)` and 66 px. All 32 encoded output PNGs
   matched the committed files. The drr-07 launcher remains a thin caller so
   the existing adoption command uses the same recipe.
2. **Certified Zekarion front.** The registry and candidate use the canonical
   `kit.json`, a byte-for-byte copy of the source kit identified on the review
   sheet. The front binds the approved sheet bytes, processed RGBA pixels and
   native rest. The owner verdicts are `dragon-paintings-3` (2026-11-24,
   Zekarion and Vyraketh painted the new way) and `dragon-fangs`
   (2026-11-27 14:02, snaggletooth painted out). The 2026-11-28 native
   judgement grants the tattered wings and tail exception. The record links
   `thin_rel` 0.12284482758620685 to `dragon-paintings-3`, within the 0.20
   exception limit. The pre-existing height and edge-light exceptions carry
   the full measured precision required for replay. Strict validation
   accepts the catalog's shared rest directly and verifies the portrait
   against that rest's digest and the recorded crop.
3. **Merge handoff.** The same front record works for a shared catalog rest
   or a separate catalog still. The five other worktrees were read to collect
   the values below. All six portrait recipes reproduced their respective
   installed RGBA pixels in a read-only crop comparison.

## Add a front at merge

1. In `spec/art_identity/adoptions/<id>/front/`, use the existing adoption
   `kit.json`. If the source kit is staged as `kit.pending.json`, copy its
   bytes to `kit.json` to retain the kit version and file digest bound on the
   sheet. Keep the receipt, raw recipe or raw input, and processed paint
   together with that kit.
2. Use the existing front candidate (the active registry front for Iskaldra)
   as the starting record. Set `entry_kind: kit`, `facing: front`, and the
   canonical `kit_path`. Carry over the job ID, kit version and SHA-256,
   source receipt path and SHA-256, processed path and decoded pixel SHA-256,
   processed sidecar SHA-256, raw binding and recorded post-steps, review
   sheet path and file SHA-256, and the assembly's registered source, parts,
   and native rest pixel SHA-256 values. The row's own `pixel_sha256` is the
   native rest pixel digest. Retain the anatomy, kind, size class, scale, boss
   flag, landmarks and measurements. Keep exception reasons and exact
   measured values, plus the bound owner verdict ID in `approval` for any
   `thin_rel` exception.
3. Set the dated `judge` PASS, `owner_approval` note, and the dated
   `owner_verdicts` array of `{id, approved_at, note}`. Add the inline
   `portrait` object with `path: assets/art/portraits/<id>.png`,
   `source_pixel_sha256` equal to the rest digest, the installed portrait's
   `pixel_sha256`, `focus: [x, y]`, integer `window`, and
   `resize: {"size": 128, "filter": "nearest"}`.
4. Use that same front row in `candidate_entries.json` and
   `spec/art_identity/registry.json`. The catalog's `art_path` determines
   whether the gate uses the certified parent directly or verifies that the
   separate catalog still has identical RGBA pixels. Update the existing
   `PORTRAITS` row with the approved focus and window. Strict-check the actor
   and verify the builder on the merged worktree.

### Source values from the worktrees

All recipes use a 128 px nearest output. Each parent is
`assets/units/<id>_cutout/front/rest.png`. Each distinct catalog still is
`assets/art/enemies/<id>.png`.

| Front | Worktree | Focus | Window | Catalog | Current front evidence |
| --- | --- | --- | ---: | --- | --- |
| Iskaldra | `drr-09` | `(76,92)` | 128 | Distinct still | Existing adoption `kit.json`, judge PASS 2026-11-27. The front receipt names `iskaldra-front` and `iskaldra-front-noblock` (2026-11-23) and `dragon-fangs` (2026-11-27). |
| Tharokh | `drr-09` | `(58,180)` | 72 | Distinct still | `kit.json`, candidate judge PENDING. The receipt identifies the approved `drg07-tharokh-a` paint and 2026-11-27 fang edit. The initial inbox verdict ID is absent from the branch receipt. |
| Noctyrax | `drr-09` | `(80,137)` | 66 | Distinct still | `kit.json`, candidate judge PENDING. The receipt identifies the `drg07-Noctyrax` paint and 2026-11-27 fang edit. The initial inbox verdict ID is absent from the branch receipt. |
| Vyraketh | `drr-06` | `(72,141)` | 82 | Distinct still | `kit.pending.json`, candidate judge PENDING. The brief identifies `dragon-paintings-3` (2026-11-24), and the source receipt cites the approved `dragon-fangs` after cell (2026-11-27). |
| Vaeloryx | `drr-08` | `(73,191)` | 87 | Distinct still | `kit.pending.json`, candidate judge PENDING. The receipt identifies the approved `img-drg08-vae-front-b` raw and six-front showcase. The inbox verdict ID is absent from the branch receipt. |
| Zekarion | `drr-10` | `(78,157)` | 66 | Shared front rest | `kit.json`, judge PASS 2026-11-28, with both dated inbox verdicts. |

The Tharokh and Noctyrax receipts refer to the shared `dragon-fangs` approval
sheet. Vaeloryx's source recipe uses the single approved painting. In the
pending records, the exact front exception measurements are Tharokh
`height_drawn=304.38`, `edge_light_share=0.07230046948356808`, Noctyrax
`height_drawn=299.46000000000004`, `edge_light_share=0.0931899641577061`,
Vyraketh `height_drawn=343.2`, and Vaeloryx
`edge_light_share=0.25922818791946306`. Preserve the measured precision when
promoting those records.

| Front | `sheet_sha256` (PNG bytes) | `source_pixel_sha256` (processed RGBA) |
| --- | --- | --- |
| Iskaldra | `e3f9b42e8e85228b8648921830757ecbbb6de900438205b8713856c92c09f567` | `991a3d22a9670899d592f6e36a5c1a2c50ca286c07c3cea92be87dcf7428b461` |
| Tharokh | `512b58a6c6cb158c5fa26fcf032c6616879774500aa43063b6e91518e35810f3` | `f3c988e903542a29c982df1eb04f5dc45472e38663a356833b965a6774009b17` |
| Noctyrax | `43b77bbfec59701a1e4a6f1a99b0a77d07f3ea045916120860c2f8a832f1197a` | `bf222524b263e42236fa3aca6ab1ba6bf73c93c675594783913ae8600330f9aa` |
| Vyraketh | `c3e78fe04c8ce958aee42327576bd19f6567fd9de106c1d7f2e4730ed88b2842` | `ab9ad13a74b01e061e78060af3ce6f62a9e363f8f68635ccb56a900db7ee8d37` |
| Vaeloryx | `e4b642b0f3c0328431fca951d37c4c7765092d0c780a2908dc02d7d03aa9dd1d` | `66e3ecd1ae21750d3be951de7987cf14363b56e70f4b371104de2915da1d3a89` |
| Zekarion | `148d1e2d0dfafb578146b52e42304d5a09b342e8bcda27806c1fa9ba78da0435` | `6d9ac4b1828dda6cedbd0d7225043cb2c7167a7a237d18c90d9b4732b4e889a1` |

| Front | Parent rest RGBA | Installed portrait RGBA |
| --- | --- | --- |
| Iskaldra | `84ea637e52e2a87813fc7ee68d69f3753a33d1b22a00da15a99175d577f2c934` | `45e4ecce14e88f4e81440b263ee5678b7bc6f63e726714fa9b68fb6321c8e038` |
| Tharokh | `e7168afeb908769f6748eada24bead34b8e334d61134198c01c31ba62402fe0c` | `527f35bc10de91ba3ba9dbb3e8d2e32c5b7a812e51fabd77412133e9db4ec64e` |
| Noctyrax | `d5b672b4adc069f30594adf29c05f3b878b720dfb6fd14724062d97462916a9c` | `331c32c02d032b689e2ca8a26d698b64d699ac86a077b39b553b944adbcd851b` |
| Vyraketh | `48ce929ac6b4c5d3ddfb8becc313d45b7697c890860403b942861377873f6a5f` | `9ed1e3c3a5253385a05600c4e8e28305f5c9c2e535a6b35edcbb1d1ffa02fc5e` |
| Vaeloryx | `31e54e1c0ebaa6014d081867cb0e161b3b1cfb461972a14f23787c75744a9061` | `62b39e6d3bbd169a6193213ce6bb6cb5b6ead77e99b2c3143c0bf33d548f7455` |
| Zekarion | `2216706bd1c2d3f45e892730798c3bc50a67e5be8d2cc1c89a09d40df33e930c` | `f9894a056b97c07397e31ca072f9de0e59a3321a042bddc84673f9c217227632` |

| Front | `kit_version` | `kit_sha256` |
| --- | --- | --- |
| Iskaldra | `4a64a7807cb0315d913bdb48653fe2571d79a886bd1b6844312f9784a3db92a2` | `65d838857df5d41a4b186301cb3135171fa04f136fa3e1d8d2ac36775d12254e` |
| Tharokh | `64ec31c8fbe2e2948f2507b0ef5b4c085a9af747de7fc8f7786441b713110767` | `ae349fa1cf2216012c2f8ee864d18eeffe1510c13ec8479c8b0de246eef699db` |
| Noctyrax | `b18e84964d09117003e966151a04f2c8708d5186dc52fbd03727513a4cb65085` | `7c1c6db89e6cb4318b400c61ddc2eb4b9709fe7ea5f7f073eaa42eaa6f36488c` |
| Vyraketh | `58c14ba55fbe0534cce5e23727c23164e62560d00bf2c9c70afc90c062a424c2` | `54102c0c4f2ec4c83e5f5e2579dcbc4899707d8eb04476663233e4b26f7454e9` |
| Vaeloryx | `4016a7b63d7f843c79739990a51ab1a087211d39a63dabcece1466316477e324` | `fdff0fb0e5c6936687d35124bd03ed28fdc42889f3dbe32522245aa3051ffeba` |
| Zekarion | `8b391770b1282242c42016833f08c56b39737f5e5ea53ea291d10054972b13e1` | `4b4d3a9127620531ca2eb6c9dcc23b7958c5b82cf7253749f732e0a673e551bb` |

## Headless proof

```text
DRR10 PORTRAITS verify=32 pass=32 fail=0
DRR10 ZEKARION_PORTRAIT focus=(78,157) window=66 PASS
TURN ORDER ASSETS: PASS (verify; all)
DRR07 PORTRAIT VERIFY PASS focus=(78, 157)
PASS assets/units/zekarion_cutout/front/rest.png (kit; kit_version adopted_source; certified front and portrait)
ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)
DRR10 TAMPER changed_sheet_bytes FAIL_AS_EXPECTED
DRR10 TAMPER removed_candidate_record FAIL_AS_EXPECTED
DRR10 TAMPER missing_candidate_file FAIL_AS_EXPECTED
DRR10 TAMPER stale_portrait FAIL_AS_EXPECTED
DRR10 TAMPER wrong_crop FAIL_AS_EXPECTED
DRR10 TAMPER missing_verdict_id FAIL_AS_EXPECTED
```

Portrait logs are in `output/drr10/portrait-proof.log`, `portraits.log`,
and `portrait-wrapper.log`. The baseline build reported
`TURN ORDER ASSETS: FAIL (verify; all)`, with Zekarion as the sole mismatch
in `portraits-baseline.log`. Strict Zekarion and the whole registry both
reported zero failures, warnings and skips. The only whole-registry
report change was Zekarion's front status, as shown in
`gate-zekarion.log`, `gate-registry.log`, and `gate-baseline.log`.
The isolated tamper run reported `Ran 1 test in 32.604s` and `OK` in
`tamper-focused.log`. The art-identity module reported
`Ran 112 tests in 768.717s` and `OK` in
`output/drr10/art-identity-tests-final.log`.

Both semantics runs reported the same assertions at base `8fb3870b4`
and after implementation.

```text
TURN ORDER STILL PORTRAITS: PASS (6 identities + Unknown Presence; rail + landing strip; 30 processed frames)
TURN ORDER PORTRAITS SEMANTICS: FAIL
ERROR: Rail displays the rebuilt portrait pixels: acolyte
ERROR: Rail displays the rebuilt portrait pixels: veilbound_acolyte
ERROR: Rail displays the rebuilt portrait pixels: harrier
ERROR: Rail displays the rebuilt portrait pixels: grave_surgeon
ERROR: Rail displays the rebuilt portrait pixels: warden
ERROR: Five distinct rebuilt portraits are visible
```

See `output/drr10/semantics-baseline.log` and `semantics.log`. The latter
also logged `ERROR: 1 resources still in use at exit (run with --verbose for details).`

The standalone approved-content test hit
`error: command timed out after 30 seconds.` in the pack-build helper. The
first run reported `Ran 1 test in 53.552s` and `FAILED (failures=1)`.
The retry reported `Ran 1 test in 60.668s` and `FAILED (failures=1)`.
See `output/drr10/approved-content.log` and `approved-content-retry.log`.
The test's pin and sheet assertions passed independently with
`DRR10 APPROVED PINS PASS (inventory, file digests, image bounds, layouts and animated sheets)`
in `approved-content-pins.log`. The same helper printed
`APPROVED CONTENT SMOKE: PASS` both when building the pack and when loading
the pack in an isolated project under the runner's usual 300-second limit.
Logs and pack are under `output/drr10/package-smoke/`.

The Python default group selected 23 of 59 modules. The HEAD-filtered run
printed `Ran 196 tests in 207.016s` and `FAILED (failures=9, errors=1)`.
The direct selection of the same group printed `Ran 196 tests in 206.973s`
and `FAILED (failures=8, errors=1)`. The recorded failures are in
approved-content and the program, Godot and Python runner tests. The shared
Git metadata rejected the optional timing-cache write with
`[Errno 1] Operation not permitted`. See `output/drr10/python-default.log`
and `output/drr10/python-default-direct.log`, plus their shard reports.

The read-only merge evidence audit printed
`DRR10 REPORT DIGESTS: PASS (6 fronts, 36 digests)` and reproduced all six
decoded portraits from their recorded recipes. See `output/drr10/merge-records.log`.
The scope comparison printed `DRR10 REGISTRY SCOPE PASS (one front, candidate matches)`.
Shell syntax validation printed `DRR10 PROOF COMMANDS SYNTAX PASS`.

### Commands

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-10
sh tools/drr10/verify_portraits.sh
python3 tools/godot_task_runner.py --task-id drr-10 --stream -- godot --headless --path . --script tools/drr07/build_portrait.gd -- --verify-only
python3 tools/art_identity_gate.py check --id zekarion --strict
python3 tools/art_identity_gate.py check
OPENBLAS_NUM_THREADS=1 python3 tests/test_art_identity_gate.py -v
OPENBLAS_NUM_THREADS=1 python3 tests/test_art_identity_gate.py GateTests.test_certified_zekarion_rejects_tampered_evidence
LABYRINTH_TASK_ID=drr-10 LABYRINTH_CEL_LOOK=off python3 -m unittest tests.test_approved_content_manifest
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-10 --stream -- godot --headless --path . --script tests/turn_order_portraits_probe.gd -- --semantics-only
LABYRINTH_TASK_ID=drr-10 LABYRINTH_CEL_LOOK=off GIT_OPTIONAL_LOCKS=0 python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$PWD/output/drr10/python-default"
LABYRINTH_TASK_ID=drr-10 LABYRINTH_CEL_LOOK=off GIT_OPTIONAL_LOCKS=0 python3 tools/run_python_suite.py --shards 4 --all-groups --output-dir "$PWD/output/drr10/python-default-direct"
pack_root="$PWD/output/drr10/package-smoke"
mkdir -p "$pack_root"
printf '%s\n' config_version=5 > "$pack_root/project.godot"
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --task-id drr-10 --stream -- godot --headless --path . --script tests/helpers/approved_content_smoke.gd -- --pack "$pack_root/approved.pck"
LABYRINTH_CEL_LOOK=off python3 tools/godot_task_runner.py --project "$pack_root" --task-id drr-10 --stream -- godot --headless --path "$pack_root" --main-pack "$pack_root/approved.pck" --script res://tests/helpers/approved_content_smoke.gd
```

## Proof for the design owner

The worktree has no window-server access. The existing Zekarion surface
probe and proof contract cover the rail, pre-battle dossier, Grimoire, and
defeat recap at 1920×1080 and 100% UI scale. The visual runner's manifest
records the absolute paths to `fight.png`, `pre_battle.png`,
`grimoire.png`, and `recap.png` in its isolated
`user://probes/drr07_surfaces/` directory.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-10 && mkdir -p output/drr10/native
(
    set -eu
    for scene in encounter pre_battle; do
        python3 tools/inspection_fixture.py --task-id drr-10 --run-id "drr10-proof-$scene" \
            --manifest "$PWD/output/drr10/native/$scene-fixture.json" --scenario dragon \
            --dragon-id zekarion --dragon-depth 20 --dragon-case "$scene" \
            > "output/drr10/native/$scene-fixture.log" 2>&1
    done
    encounter=$(python3 tools/drr01/finalize_fight.py output/drr10/native/encounter-fixture.log --fixture-log)
    pre_battle=$(python3 tools/drr01/finalize_fight.py output/drr10/native/pre_battle-fixture.log --fixture-log)
    LABYRINTH_CEL_LOOK=all python3 tools/cel_look.py build --if-stale
    LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py tools/drr07/surfaces.gd \
        --task-id drr-10 --no-headless --display-driver macos --audio-driver Dummy --timeout 120 \
        --expect-size 1920x1080 --proof-contract tools/drr07/surfaces_contract.json \
        --result-manifest "$PWD/output/drr10/native/manifest.json" -- "$encounter" "$pre_battle"
)
```

For an interactive encounter fixture, use the launch command below.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-10 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-10 --run-id drr10-owner-inspection --manifest "$PWD/output/drr10/owner-inspection.json" --launch --scenario dragon --dragon-id zekarion --dragon-depth 20 --dragon-case encounter
```

## Files changed

- `tools/build_turn_order_assets.gd` and `tools/drr07/build_portrait.gd` contain
  the shared crop and the existing Zekarion command.
- `tools/art_identity_gate.py`, `spec/visual_identity_gate.md`, and
  `tests/test_art_identity_gate.py` implement, document and test certification.
- `spec/art_identity/registry.json` and
  `spec/art_identity/adoptions/zekarion/front/candidate_entries.json` contain
  the certified Zekarion front record. The adoption directory also has the
  byte-identical canonical `kit.json`.
- `tools/drr10/verify_portraits.sh` emits the reproducible proof lines.
  `tools/drr10/result.md` records the handoff.

## Chosen defaults

- The portrait proof writes to `output/drr10/portraits.log`. Tamper cases
  use separate copies under a unittest temporary directory, and the wrong
  crop case shifts its copied focus by one test pixel.
- The supplemental package proof uses `output/drr10/package-smoke` and the
  task runner's default timeout.
- The proof commands below reuse the established depth-20 fixture and four
  1920×1080 capture surfaces from drr-07.

## Design placeholders and open issues

- No new `TODO_DESIGN` placeholders. The Zekarion candidate resolves
  `TODO_DESIGN_art_identity_thin_rel`. The archived drr-07 metric sheet
  still reports its original pre-certification state.
- The older drr-07 `stage_assets.py art-records` regenerates staging
  evidence. Existing certifications must be checked again after regenerating
  evidence.
- The remaining dragon certifications belong to the merge. Their recorded
  inbox evidence and open verdict fields are listed above.
