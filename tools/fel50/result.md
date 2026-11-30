# fel-50 implementation and proof

## Changed files

- `scripts/combat_board_view.gd` checks the intent ID before building floating HUD rows or reserving their rectangles.
- `tools/fel50/snare.gd` probes a generated Snare in the live run scene and captures the rest and aim states with the native renderer.
- `tools/fel50/catalogue.gd` compares show-all title and row text and line rectangles across generated encounters.
- `tools/fel50/focused.gd` invokes the existing enemy intent HUD tests in `tests/run_tests.gd`.
- The three `.gd.uid` sidecars, `tools/fel50/native_contract.json`, and this result.

## Acceptance criteria

1. `snare_seal` submits empty floating intent rows and no title or reservation at rest, on hover, during lethal card aim, and in show-all mode. The production chip reads `Seals · 2` throughout the fixture.
2. The live probe checks the Sealbinder's inspection text, registered chip tooltip, health rectangle, lethal aim forecast, and turn order entry. The Snare UI suite exercises pre-battle objective and Grimoire copy. The rule and UI paths for the chip, tooltip, health, kill marker, turn order, Known Moves, and Grimoire were left intact.
3. The comparison covered all 21 standard encounter entries across the six biomes and each compatible room element or neutral case. It also covered all enabled special encounters across biomes and tiers. All 3,626 other opening intent presentations matched in text and placement under show-all. The existing offset solver can use the cleared space in other Snare layouts.

## Headless results

The release observations were recorded before the production edit at `4936e0cae` (`codex/release`). The only tracked difference from the recording's `8cdd8bc50` is the Zekarion adoption record.

```text
FEL50 RELEASE snapshot=/private/tmp/labyrinth_codex/fel50-release-snare.bin states=4
FEL50 RELEASE catalogue=/private/tmp/labyrinth_codex/fel50-release-catalogue.bin encounters=780
FEL50 SEAL state=rest release_text=none branch_text=none PASS
FEL50 SEAL state=hover release_text=Seal · 2 branch_text=none PASS
FEL50 SEAL state=aim release_text=Seal · 2 branch_text=none PASS
FEL50 SEAL state=show_all release_text=Seal · 2 branch_text=none PASS
FEL50 CATALOGUE other_intents_compared=3626
FEL50 OTHERS encounters=780 intents_changed=0 changed_only_near_sealbinders=true PASS
FEL50 FOCUSED enemy_intent_hud assertions=58
TEST RESULT: PASS
Snare suite: 0 failures
Snare reward copy: map, pre-battle objective, reward notice and Grimoire checked
Snare UI/fixture suite: 0 failures
PASS: Rules text lint (16 existing hits)
```

UI identity lint

```text
Ran 25 tests in 5.144s
OK
```

Python default group

```text
INPUT GROUP default: always run
SELECTED MODULES: 23 of 59
Ran 196 tests in 27.564s
OK
PYTHON SUITE WALL: 27.564s; results: /private/tmp/labyrinth_codex/fel50-python-default
```

## Exact verification commands

Release observations were recorded in the fel-50 worktree before the edit with these commands.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-50
python3 tools/godot_task_runner.py --task-id fel-50 --stream -- godot --headless --path . --script tools/fel50/snare.gd -- --reference --snapshot /private/tmp/labyrinth_codex/fel50-release-snare.bin
python3 tools/godot_task_runner.py --task-id fel-50 --stream -- godot --headless --path . --script tools/fel50/catalogue.gd -- /private/tmp/labyrinth_codex/fel50-release-catalogue.bin --reference
```

Branch checks

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-50
python3 tools/godot_task_runner.py --task-id fel-50 --stream -- godot --headless --path . --script tools/fel50/snare.gd -- --snapshot /private/tmp/labyrinth_codex/fel50-release-snare.bin
python3 tools/godot_task_runner.py --task-id fel-50 --stream -- godot --headless --path . --script tools/fel50/catalogue.gd -- /private/tmp/labyrinth_codex/fel50-release-catalogue.bin
python3 tools/godot_task_runner.py --task-id fel-50 --stream -- godot --headless --path . --script tools/fel50/focused.gd
python3 tools/godot_task_runner.py --task-id fel-50 --stream -- godot --headless --path . --script tests/snare_test.gd
python3 tools/godot_task_runner.py --task-id fel-50 --stream -- godot --headless --path . --script tests/snare_ui_test.gd
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir /private/tmp/labyrinth_codex/fel50-python-default > /private/tmp/labyrinth_codex/fel50-python-default.log 2>&1
git diff --check
```

The focused HUD and both Snare suites also passed against the release before the edit. The final headless Snare probe log is in `/private/tmp/labyrinth-godot-home/fel-50-1796023646184085000-97524/godot.log` and the catalogue log is in `/private/tmp/labyrinth-godot-home/fel-50-1796023560236990000-95383/godot.log`.

## Proof for the design owner

Run this block with macOS WindowServer access. The release worktree is `4936e0cae`. The PNGs are captured at 1920×1080 and 100% UI scale with `LABYRINTH_CEL_LOOK=all`. The branch also writes the two unscaled pairs, with release on the left and branch on the right.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-50
branch="$PWD"
release=/Users/borgerding/workspace/Labyrinth.worktrees/release
out="$(mktemp -d /private/tmp/labyrinth_codex/fel50-native.XXXXXX)"
probe="$branch/tools/fel50/snare.gd"
contract="$branch/tools/fel50/native_contract.json"

LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py --project "$release" --task-id fel-50 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 --proof-contract "$contract" --result-manifest "$out/release.json" "$probe" -- --reference --snapshot "$out/release-snare.bin" --output "$out/release" &&
LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py --project "$branch" --task-id fel-50 --no-headless --display-driver macos --audio-driver Dummy --expect-size 1920x1080 --proof-contract "$contract" --result-manifest "$out/branch.json" "$probe" -- --snapshot "$out/release-snare.bin" --output "$out/branch" --release-images "$out/release"
```

Expected raw captures are `$out/release/rest.png`, `$out/release/aim.png`, `$out/branch/rest.png`, and `$out/branch/aim.png`. Open `$out/branch/comparison_rest.png` and `$out/branch/comparison_aim.png` for the paired inspection.

## TODO_DESIGN placeholders

None.

## Chosen defaults

- The live fixture uses the existing Snare inspection defaults (seed 83, Fire tier 2). It gives the hero Quick Stab and places the hero on the first passable, unoccupied tile adjacent to a Sealbinder. Production targeting supplies the lethal forecast. The pointer starts at `(1, 1)`, state settling allows 0.35 seconds, and native renderer preparation allows 20 seconds.
- The catalogue uses seed 83, the production Snare fixture room spec for exits, rightward room entry, a one-card Quick Stab deck and 20 hero HP, with unlimited vision for its headless layout census.
- The native image contract checks board pixels in `[320, 180, 1280, 580]` for a luminance range of at least 35 and a standard deviation of at least 5.

## Open issues

- Native capture and visual inspection are pending. This sandbox lacks WindowServer access.
- Both revisions emitted the macOS certificate diagnostic, and both Snare UI runs emitted the existing ObjectDB exit warning. They exited successfully.
- The Python runner could not update its learned timing cache under the read-only Git directory. The test result and report were written successfully.

## Round 1 · Sealbinder health bar clearance

Round 0 is committed at `1b8ee4edf`. The design owner verified its native captures. The round 1 release geometry uses the `4936e0cae` board source. Rest geometry also has a separate comparison against the committed round 0 source.

### Changed lines

- `scripts/combat_board_view.gd:5344` refreshes chip placement after the deferred hover HUD layout is published.
- `scripts/combat_board_view.gd:18827` uses the owning Sealbinder's cached health frame and the same positive-opacity and Umbra eligibility used by bar paint. The chip's vertical anchor is the higher of the medallion and visible bar. Its horizontal anchor and scaled gap still come from the medallion placement. Placement-only updates avoid rebuilding or toggling the chips.
- `scripts/combat_board_view.gd:18891` updates placement in the same visibility callback that requests bar paint. The existing dynamic render sync covers movement, board resize, and zoom. The chip contributes no input to the HUD offset search.
- `tools/fel50/snare.gd` measures the screen-space intersection height and vertical gap, checks the exact round 0 rest rectangle, and samples bar appearance, movement, and disappearance synchronously.

### Observed proof

Overlap is the height of the intersecting screen rectangles, rounded to the nearest pixel. A zero rest gap denotes the absence of a painted bar. The four state comparisons verified that release and branch use the same painted bar rectangles.

```text
FEL50 RELEASE snapshot=/private/tmp/labyrinth_codex/fel50-r1-round-zero.bin states=4
FEL50 RELEASE snapshot=/private/tmp/labyrinth_codex/fel50-r1-release.bin states=4
FEL50 SEAL state=rest release_text=none branch_text=none PASS
FEL50 CHIP state=rest release_overlap_px=0 branch_overlap_px=0 gap_px=0 PASS
FEL50 CHIP_REST pixel_identical=true PASS
FEL50 SEAL state=hover release_text=Seal · 2 branch_text=none PASS
FEL50 CHIP state=hover release_overlap_px=21 branch_overlap_px=0 gap_px=6 PASS
FEL50 SEAL state=aim release_text=Seal · 2 branch_text=none PASS
FEL50 CHIP state=aim release_overlap_px=21 branch_overlap_px=0 gap_px=6 PASS
FEL50 SEAL state=show_all release_text=Seal · 2 branch_text=none PASS
FEL50 CHIP state=show_all release_overlap_px=21 branch_overlap_px=0 gap_px=6 PASS
FEL50 CHIP_TOOLTIP follows_chip=true old_center_still_on_chip=false PASS
FEL50 CHIP_SYNC appeared=true moved=true disappeared=true PASS
FEL50 CATALOGUE other_intents_compared=3626
FEL50 OTHERS encounters=780 intents_changed=0 changed_only_near_sealbinders=true PASS
FEL50 FOCUSED enemy_intent_hud assertions=58
TEST RESULT: PASS
Snare suite: 0 failures
Snare reward copy: map, pre-battle objective, reward notice and Grimoire checked
Snare UI/fixture suite: 0 failures
PASS: Rules text lint (16 existing hits)
```

UI identity lint

```text
Ran 25 tests in 5.632s
OK
```

Python default group

```text
INPUT GROUP default: always run
SELECTED MODULES: 23 of 59
Ran 196 tests in 32.054s
OK
PYTHON SUITE WALL: 32.054s; results: /private/tmp/labyrinth_codex/fel50-r1-python-default
```

### Exact commands

The first two commands recorded the reference geometry before editing the production source. The release run briefly loaded the release board source into the task worktree and restored the round 0 file on exit. The rest of the tracked runtime was identical.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-50
python3 tools/godot_task_runner.py --task-id fel-50 --stream -- godot --headless --path . --script tools/fel50/snare.gd -- --reference --round-zero --snapshot /private/tmp/labyrinth_codex/fel50-r1-round-zero.bin
bash -euc '
board=scripts/combat_board_view.gd
baseline="$(mktemp /private/tmp/labyrinth_codex/fel50-board-release.XXXXXX)"
backup="$(mktemp /private/tmp/labyrinth_codex/fel50-board-round-zero.XXXXXX)"
git diff --quiet -- "$board"
git show "4936e0cae:$board" > "$baseline"
cp "$board" "$backup"
trap '\''cp "$backup" "$board" && rm -f "$baseline" "$backup"'\'' EXIT
cp "$baseline" "$board"
python3 tools/godot_task_runner.py --task-id fel-50 --stream -- godot --headless --path . --script tools/fel50/snare.gd -- --reference --snapshot /private/tmp/labyrinth_codex/fel50-r1-release.bin
'
```

Branch checks

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-50
python3 tools/godot_task_runner.py --task-id fel-50 --stream -- godot --headless --path . --script tools/fel50/snare.gd -- --snapshot /private/tmp/labyrinth_codex/fel50-r1-release.bin --round-zero-snapshot /private/tmp/labyrinth_codex/fel50-r1-round-zero.bin
python3 tools/godot_task_runner.py --task-id fel-50 --stream -- godot --headless --path . --script tools/fel50/catalogue.gd -- /private/tmp/labyrinth_codex/fel50-release-catalogue.bin
python3 tools/godot_task_runner.py --task-id fel-50 --stream -- godot --headless --path . --script tools/fel50/focused.gd
python3 tools/godot_task_runner.py --task-id fel-50 --stream -- godot --headless --path . --script tests/snare_test.gd
python3 tools/godot_task_runner.py --task-id fel-50 --stream -- godot --headless --path . --script tests/snare_ui_test.gd
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir /private/tmp/labyrinth_codex/fel50-r1-python-default > /private/tmp/labyrinth_codex/fel50-r1-python-default.log 2>&1
git diff --check
```

The state probe log is `/private/tmp/labyrinth-godot-home/fel-50-1796024593668781000-5617/godot.log`. The catalogue log is `/private/tmp/labyrinth-godot-home/fel-50-1796024508212973000-3266/godot.log`.

### Native proof and open items

The [Proof for the design owner](#proof-for-the-design-owner) commands and output paths above apply as written. Round 1 native capture is pending WindowServer access. The original aim captures inspected for this round are under `/private/tmp/labyrinth_codex/fel50-native-1`.

Hovering the resting chip can reveal the health bar and lift the chip off the old pointer position. In the fixture, the original center fell outside the raised chip. The existing tooltip resolved at the chip's new center.

Godot again emitted the macOS certificate diagnostic and the Snare UI suite's ObjectDB exit warning. The runner could not write the read-only Git timing cache. The checks exited successfully and the Python result was written.

The probe uses 1.25× board zoom to move the bar and the existing visibility fade durations to sample the transition boundaries. There are no `TODO_DESIGN` placeholders or new player-facing defaults.

## Round 2 · Stable chip placement

Round 2 starts from `5f88fc323`. The headless commands in earlier sections document their respective revisions. The [native capture commands](#proof-for-the-design-owner) still apply as written.

### Changed lines

- `scripts/combat_board_view.gd:18860` anchors the chip to the owning Sealbinder's cached health slot even at zero bar opacity. Without a slot, it uses the medallion top. The medallion still owns the horizontal center and the gap still scales with zoom.
- `scripts/combat_board_view.gd:18889` removes chip placement from the plate-visibility callback. Round 1's layout refresh still publishes chip placement after a slot moves. The chip supplies no reservations to the layout search.
- `tools/fel50/snare.gd:201` measures the slot in every state, checks exact rectangle equality across the four states, and uses a real viewport pointer event to open the existing tooltip. Zoom is checked synchronously, before the next frame.

### Observed proof

Overlap is the vertical intersection of the screen-space chip and slot rectangles, whether the bar is painted or hidden. The production Snare rule keeps living Sealbinders visible even outside the Umbra sight radius, so natural slot loss is `n/a` for this fixture.

```text
FEL50 RELEASE snapshot=/private/tmp/labyrinth_codex/fel50-r2-release.bin states=4
FEL50 SEAL state=rest release_text=none branch_text=none PASS
FEL50 CHIP state=rest release_overlap_px=21 branch_overlap_px=0 gap_px=6 PASS
FEL50 SEAL state=hover release_text=Seal · 2 branch_text=none PASS
FEL50 CHIP state=hover release_overlap_px=21 branch_overlap_px=0 gap_px=6 PASS
FEL50 SEAL state=aim release_text=Seal · 2 branch_text=none PASS
FEL50 CHIP state=aim release_overlap_px=21 branch_overlap_px=0 gap_px=6 PASS
FEL50 SEAL state=show_all release_text=Seal · 2 branch_text=none PASS
FEL50 CHIP state=show_all release_overlap_px=21 branch_overlap_px=0 gap_px=6 PASS
FEL50 CHIP_STILL states=4 max_move_px=0 PASS
FEL50 CHIP_HOVER pointer_on_chip_after_settle=true tooltip=Seal · 2 PASS
FEL50 CHIP_SYNC zoom=true umbra=n/a PASS
FEL50 CATALOGUE other_intents_compared=3626
FEL50 OTHERS encounters=780 intents_changed=0 changed_only_near_sealbinders=true PASS
FEL50 FOCUSED enemy_intent_hud assertions=58
TEST RESULT: PASS
Snare suite: 0 failures
Snare reward copy: map, pre-battle objective, reward notice and Grimoire checked
Snare UI/fixture suite: 0 failures
PASS: Rules text lint (16 existing hits)
```

UI identity lint

```text
Ran 25 tests in 4.775s
OK
```

Python default group

```text
INPUT GROUP default: always run
SELECTED MODULES: 23 of 59
Ran 196 tests in 29.753s
OK
PYTHON SUITE WALL: 29.753s; results: /private/tmp/labyrinth_codex/fel50-r2-python-default
```

### Exact commands

The reference run briefly loaded the release board source into the task worktree and restored the committed round 1 file on exit. The rest of the tracked runtime was identical.

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-50
bash -euc '
board=scripts/combat_board_view.gd
baseline="$(mktemp /private/tmp/labyrinth_codex/fel50-r2-board-release.XXXXXX)"
backup="$(mktemp /private/tmp/labyrinth_codex/fel50-r2-board-backup.XXXXXX)"
git diff --quiet -- "$board"
git show "4936e0cae:$board" > "$baseline"
cp "$board" "$backup"
trap '\''cp "$backup" "$board" && rm -f "$baseline" "$backup"'\'' EXIT
cp "$baseline" "$board"
python3 tools/godot_task_runner.py --task-id fel-50 --stream -- godot --headless --path . --script tools/fel50/snare.gd -- --reference --snapshot /private/tmp/labyrinth_codex/fel50-r2-release.bin
'
```

Branch checks

```bash
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-50
python3 tools/godot_task_runner.py --task-id fel-50 --stream -- godot --headless --path . --script tools/fel50/snare.gd -- --snapshot /private/tmp/labyrinth_codex/fel50-r2-release.bin
python3 tools/godot_task_runner.py --task-id fel-50 --stream -- godot --headless --path . --script tools/fel50/catalogue.gd -- /private/tmp/labyrinth_codex/fel50-release-catalogue.bin
python3 tools/godot_task_runner.py --task-id fel-50 --stream -- godot --headless --path . --script tools/fel50/focused.gd
python3 tools/godot_task_runner.py --task-id fel-50 --stream -- godot --headless --path . --script tests/snare_test.gd
python3 tools/godot_task_runner.py --task-id fel-50 --stream -- godot --headless --path . --script tests/snare_ui_test.gd
python3 tests/test_ui_identity_lint.py
python3 tests/test_rules_text_lint.py
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir /private/tmp/labyrinth_codex/fel50-r2-python-default > /private/tmp/labyrinth_codex/fel50-r2-python-default.log 2>&1
git diff --check
```

The state probe log is `/private/tmp/labyrinth-godot-home/fel-50-1796024859293547000-9085/godot.log`. The catalogue log is `/private/tmp/labyrinth-godot-home/fel-50-1796024869120234000-9102/godot.log`.

Round 2 native captures remain pending WindowServer access. The probe reuses the existing 1.25× zoom and tooltip wait. There are no `TODO_DESIGN` placeholders or new player-facing defaults.

Godot repeated the certificate diagnostic and the Snare UI suite's ObjectDB exit warning. The Python runner wrote the passing report and reported a permission error for the learned timing cache under the read-only Git directory.
