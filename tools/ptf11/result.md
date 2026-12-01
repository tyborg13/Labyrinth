# ptf-11 implementation result

The working tree is uncommitted on `codex/ptf-11`. The release baseline ran in
this checkout before the production edits, when both refs pointed to
`6bc6806159ccd8d00501ce44ee5c0b2f991fc4ed`.

## Requirements

1. Keyboard focus, controller focus and the choice default use the first
   displayed gain row with an existing renderer. The selector uses the same
   row expansion as the choice view. A choice with no renderable gain uses
   its previous default. The audit reproduced 15 losses and four empty mixed
   choices on release and found zero of either after the change.
2. All four Defiance choices focus the existing Defiance reward plate. Pointer
   hover on the Shrine's Defiance row selects that same renderer.
3. Health and max Health use the existing Health gain plate. Embers, including
   empty-pool substitutions, use the existing Ember gain plate. Map reveals
   have no picture. The available choices whose gains have no picture in the
   audit fixture are listed below. Scout also has no picture and has no
   current authored event choice.
4. Both Reduced Motion toggle directions retained the Ember row as the pointer
   stayed on it. Pointer, gap, art and off-choice behavior passed in both modes.
   The existing hover delay and 120 ms in and 80 ms out fade timings still apply.
5. In the one-card pool, Dawnstep becomes Guiding Flare. The choice shows exactly
   that row. When the only eligible spell is already Guiding Flare, the choice
   shows `Nothing changes.`
6. Release and the worktree returned the same transaction digest for 256 cases.
   The rules, event data, run engine and result beat files match the base commit.

### Gains without pictures

| Choice | Gain |
| --- | --- |
| `lost_cartographer/survey` | Reveal the map |
| `the_sleeper/around` | Reveal the map |
| `howling_gallery/stop` | Reveal the map |

Release also listed the four Defiance choices. The focus audit examines all
available choices for this list and prints per-choice focus for the 77 mixed
choices from the review's fixture.

## Files changed

| File | Change |
| --- | --- |
| `scripts/event_preview.gd` | Classify gains, format Defiance and keep only spell replacements in transform rows. |
| `scripts/event_reward_preview.gd` | Select the first renderable gain in displayed order and provide the Defiance presentation ID for outcomes. |
| `scripts/event_hover_preview.gd` | Settle opacity in place while retaining the active row and any pending preview. |
| `scripts/event_view.gd` | Route the Reduced Motion refresh to the in-place settlement. |
| `tools/ptf11/focus_audit.gd` | Compare live focus, pointer behavior, Defiance and partial transforms. |
| `tools/ptf11/transaction_digest.gd` | Reproduce the ptf-10 review's 256-case digest. |
| `tools/ptf11/focus_fixture.gd` | Share the review's stocked fixture and keyboard/controller navigation. |
| `tools/ptf11/focus_capture.gd`, `capture.sh`, `proof_contract.json` | Capture and validate the five controller-focus images on each revision. |
| `tools/ptf11/*.gd.uid`, `result.md` | Godot resource IDs and this handoff. |

## Headless results

Logs are in `.godot/ptf11/` under the task worktree. `release-focus.log`
and `final-focus-v2.log` contain the per-choice audit. `release-digest.log`
and `final-transaction_digest.log` contain the digest runs.

```text
Release
PTF11 TOTAL mixed=77 loss=15 empty=4 loss_over_gain=15 wrong_first_gain=19 defiance=0
PTF11 AUDIT failures=0

Working tree
PTF11 TOTAL mixed=77 loss=0 empty=0 loss_over_gain=0 wrong_first_gain=0 defiance=4
PTF11 AUDIT failures=0
PTF11 DEFIANCE POINTER defiance:defiance

Both revisions
REVIEW TRANSACTIONS cases=256 blocked=14 drift=0 sha256=09c0ba97489e71645b79e05d1a3632694a03852e11f59706bbf099b54c89e94b
```

| Check | Exact result |
| --- | --- |
| `tests/event_rules_test.gd` | `Event rules suite: 0 failures` |
| `tests/event_view_test.gd` | `Event view fit: 332 pages, 45 events × fresh/rich states`, `Event view suite: 0 failures` |
| `tests/event_feedback_test.gd` | `Event feedback suite: 7 failures`. The affected assertions are listed below. |
| `tests/suites/event_preview_matrix_program.gd` | `Event preview equals result: 37500 choices; 50 seeds × 3 depths × fresh/exhausted; 4650 substitutions`, `Event preview matrix suite: 0 failures` |
| `tests/evt02_event_feedback_probe.gd -- --check-only` | `EVT02 proof fixtures: 0 failures` |
| `tests/ui_32_event_reward_tooltip_probe.gd -- --semantics-only` | `UI-36 semantics 1920x1080 at 1.00: 4 event choices, 0 failures` |
| `tools/ptf10/probe.gd` | `PTF10 FAIL cases=111 failures=1` |
| `tools/ptf10/events_probe.gd` | `PTF10 EVENTS audited=75` with the same 12 focus omissions reported by `probe.gd`. |
| `tools/ptf10/plate_checks.gd` | `PTF10 PLATE CHECKS: PASS (3915 checks, 0 failures)` |
| `tests/test_rules_text_lint.py` | `PASS: Rules text lint (16 existing hits)`, `Ran 3 tests in 0.060s`, `OK` |
| `tests/test_ui_identity_lint.py` | `Ran 25 tests in 3.913s`, `OK` |
| Godot `--check-only` | Exit 0 for each of the four changed production scripts and four new probe scripts. |
| Native capture semantics with cel look enabled | `PTF11 CAPTURE branch cases=5 failures=0 check_only=true` |
| Native capture contract | `PTF11 CAPTURE CONTRACT: 5 unique files per revision at 1920x1080`. Shell syntax check exited 0. |

The feedback suite still expects the grouped item preview on
`fallen_lantern_bearer/satchel` and the loss on `starving_pilgrim/item` when it
moves the pointer over the choice without dispatching row input. The existing
assertions reported these lines.

```text
Opening prepares the exact reward widget without revealing it: item
First hover builds no reward widgets: item
Hover shows first concrete line: item
Actual widgets and icons match concrete ids: item
First hover builds no reward widgets: lose_item
Hover shows first concrete line: lose_item
Actual widgets and icons match concrete ids: lose_item
```

The ptf-10 probes expect all gains or transform pairs to appear in one focus
picture. Both reported the following later rows.

```text
PTF10 EVENTS audited=75 defects=["ash_confessional/all: focus omits threaded_path","ash_confessional/all: focus omits vacuum_line","ash_confessional/all: focus omits guiding_flare","ash_confessional/all: focus omits stonefist","mirror_of_skins/trade: focus omits threaded_path","mirror_of_skins/trade: focus omits spark_focus","mirror_of_skins/trade: focus omits dawnstep","mirror_of_skins/trade: focus omits crosswind","windcut_bridge/run: focus omits whetstone","windcut_bridge/run: focus omits pilgrim_vestments","your_own_body/search: focus omits mirror_charm","your_own_body/search: focus omits flash_powder"]
```

The Hungry Door still shows Reinforced Shield on focus in the original ptf-10
pack fixture. Godot emitted the known macOS certificate diagnostic and some
existing probes reported ObjectDB exit warnings.

## Chosen defaults

- The focus audit reuses the review's seed 421 and stocked state at 55/99
  Health, with 999 held and unbanked Embers, all item cards, one equipped item
  per slot and three attuned spells from the reward pool.
- The headless audit settles three frames and moves off the choice to `(3, 3)`.
  The partial-transform case uses the review's in-memory Guiding Flare pool.
- The capture uses Frozen Champion `thaw` as the second Defiance example.
  The Hungry Door uses the ptf-10 Crimson Draught pack fixture. The capture
  allows up to 10 seconds per case for entry and warm-up and 60 seconds per
  revision for the five cases and image readbacks. It uses the existing fade
  duration before readback.

## TODO_DESIGN placeholders

None.

## Proof for the design owner

Run the paired windowed probe at 1920×1080, 100% UI scale, with cel look on.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/ptf-11 && bash tools/ptf11/capture.sh ../release "$PWD/.godot/ptf11/native"
```

The wrapper invokes the visual probe runner once for release and once for the
working tree. Each of `.godot/ptf11/native/release/` and
`.godot/ptf11/native/branch/` receives the following files. The wrapper writes
`release.json` and `branch.json` alongside them.

- `starving_pilgrim_item.png`
- `weeping_statue_gem.png`
- `shrine_last_door_kneel.png`
- `frozen_champion_thaw.png`
- `hungry_door_item.png`

## Open issues

Native renders and visual inspection await the design owner because the worker
has no window-server access. The seven legacy feedback assertions and the
ptf-10 all-rewards focus assertions are outside this unit's owned files.
