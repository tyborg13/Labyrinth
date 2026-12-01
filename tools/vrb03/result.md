# vrb-03 review fixes

The changes are uncommitted in `codex/vrb-03`. The comparison uses release `6bc680615`, the revision pinned in the vrb-02 review.

## Acceptance criteria

1. **Raw receipts.** `data/enemies.json` now stores the five revised summaries and Eye of the Storm's help in presentation metadata keyed by enemy and intent. The original summaries stay in the intent payload for byte parity. The release and branch receipts have the same SHA-256 fingerprint, 9 steps, RNG state and hero Health.

   ```text
   release EDGE EYE receipt=94c1f706af6c307a4846f7a80832bfa94448d215d2a6b0903f791d3c15d410aa rule_help=false known_summary=true steps=9 rng=-7795449004829395018 hero_hp=992
   branch  EDGE EYE receipt=94c1f706af6c307a4846f7a80832bfa94448d215d2a6b0903f791d3c15d410aa rule_help=false known_summary=true steps=9 rng=-7795449004829395018 hero_hp=992
   ```

2. **Restored intents.** `scripts/known_move_text.gd`, `scripts/pre_battle_inspection_view.gd` and `scripts/combat_board_view.gd` now use the current enemy and intent copy with saved-copy fallback. The branch displays `Move 3 · Melee 8 · Range 5 · @pattern(ring_2:5), then Melee 4` with the approved help in the inspection row and on the combat board. The release comparison displays the old summary beginning with `Retreat 3`. Each load yields the same stored intent hash, `fdca71992f904061c8ac506c9235bfb2615e964c11a4e376d2f300f58f4c6a56`. The probe reports `saved=true presentation_preserved_intent=true` on each revision and `decided_help=true board_help=true` on the branch.
3. **Item numbers.** `scripts/item_rules_text.gd` binds `next_attack_damage` and `quicken_amount` from live face values. Release shows the same numeric results with its former item prefix. `tests/card_display_overrides_test.gd` passed with its original assertions.

   ```text
   LIVE Whetstone Retort amount=6 text=Your next attack this turn deals 6 more damage and gains Pierce.
   LIVE Hourglass Sand amount=9 text=Your next card this turn costs 9 less Time. Draw 1.
   CARD DISPLAY OVERRIDES TEST RESULT: PASS (16744 checks, 0 failures)
   ```

4. **Empty Husk.** `data/card_panel_text.json`, `tests/fixtures/card_panel_examples.json` and `tests/test_card_panel_text.py` pin the exact release body with the shared Swap title and icon. The probe reports `Swap / Trade places with one of your visible Illusions.`
5. **Combat playback.** `scripts/maneuver_rules.gd` generates the three approved Smelling Salts outcomes. `scripts/action_icon_library.gd` uses Block for the plural banner. The search found no `Heal Allies` label. The action tracker in `scripts/run_scene.gd` now uses Remove for Cleanse, Move for Surface Relocate and the existing rules sentences for Quicken and Next Attack. The sweep found approved proper names, internal IDs and the already approved Skate combat log sentence among the other hits.

   ```text
   LIVE Smelling Salts statuses=["shock"] float=Removed Shock
   LIVE Smelling Salts statuses=["immobilize","shock"] float=Removed Immobilize and Shock
   LIVE Smelling Salts statuses=[] float=Nothing to remove
   GUARD bulwark receipt=Guard Allies banner=Block amount=5
   TRACKER cleanse text=Remove
   TRACKER surface_relocate text=Move
   TRACKER quicken text=Your next card this turn costs 9 less Time.
   TRACKER next_attack text=Your next attack this turn deals 6 more damage and gains Pierce.
   ```

6. **Stale links.** `scripts/grimoire_library.gd` drops the old surface discovery writer. `data/tooltip_loops.json` uses `combat:swap` for the Swap loop. The targeted save and discovery tests pass.
7. **Lint.** `tests/test_rules_text_lint.py` matches proper names with exact casing and checks raw inline icon IDs before rendering placeholders. The branch rejects `Each unit can skate.`, `Gain @icon(surface_consume).` and the injected `surface` glossary ID. The enemy-art probe rejects injected `surface_consume` on Field Brace and Refract Guard. The release scanner accepts the three prose injections and glossary ID. The clean branch rules-text ratchet reports `PASS: Rules text lint (15 existing hits)`.
8. **Capture tools.** `tools/crd35/capture.gd` expects `health` for Bloody Lunge. Release and branch both report `CRD35 CAPTURE PASS states=11 mode=headless`. `tools/vrb02/capture.gd` uses typed helpers for the deck and mark tiles and reports `VRB02 CAPTURE PLAN: 10 states at 1920x1080, UI scale 1.0`. The existing Eye plan reports `VRB02 VAELORYX PLAN: 2 states at 1920x1080, UI scale 1.0`.
9. **Exact checks.** `scripts/action_icon_library.gd` supplies the Pierce and Chain panels from the live next-attack rule. `tests/fixtures/card_panel_examples.json` pins their release definitions at the correct amount. `scripts/grimoire_library.gd` restores Craghide's Outcrops discovery. `tests/short_card_tooltips_test.gd` checks all 12 merge triggers. `tests/suites/dragon_feedback1_suite.gd` pins the exact rendered Hollow Gale targeting sentence and Push 1. `tests/suites/relic_u1_suite.gd` checks the approved Iron Lung and Quartermaster's Ledger strings from the vrb-02 fixture.

The new proof files are `tools/vrb03/.gdignore`, `compare.py`, `receipt.gd`, `saved_intent.gd`, `live_items.gd`, `outcomes.gd` and `focused_tests.gd`.

The outcome probe reports `AB digest cases=256 outcomes=a1cb391a35758b2ce9a09dce57d1db1d2abe0392429d008233457cb0b706e855` for each revision. The presentation-log fingerprints also reproduce the review. Release reports `cac2c96c4d2776b7658acbb64a2e7f56f59943b4271bb401d03536f1683ccfc4` and the branch reports `19deb6743202b799e8d271f51d9ebe54f8cda6d2a27aa9fbeea12794edc6ab0b`, the same fingerprint as vrb-02.

## Focused results

```text
PASS: Rules text lint (15 existing hits)
VRB02 ENEMY ART PASS intents=137
VRB02 SAVE PASS: old discoveries redirect or disappear
CARD DISPLAY OVERRIDES TEST RESULT: PASS (16744 checks, 0 failures)
TT01 GRIMOIRE DISCOVERY: PASS (active entries; 9 default, 12 discovered; 32 independent encounters)
SHORT CARD TOOLTIPS TEST RESULT: PASS (665 checks, 0 failures)
VRB03 FOCUSED dragon_feedback1 checks=89 failures=0
VRB03 FOCUSED relic_u1 checks=4510 failures=0
CARD PANEL TEXT TEST RESULT: PASS (2211 definitions, 7630 panels, 15500 checks, 0 failures)
Event rules suite: 0 failures
Event view suite: 0 failures
Event feedback suite: 0 failures
PTF10 PASS cases=111
VRB03 REVIEW COMPARISON PASS
```

The Python icon identity, UI identity and card-panel modules reported `OK` after 11, 25 and 4 tests, respectively. Rules lint ran 5 tests and reported `OK`. All 18 touched or added GDScripts passed `--check-only`. No full suites ran.

## Proof for the design owner

The existing 1920×1080 capture plans still cover the same frames and wording. The fixes change restored-save presentation, playback and card hover states outside those frames. The two plans completed headlessly. This round has no native capture commands or new image paths.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/vrb-03 && python3 tools/vrb03/compare.py
cd /Users/borgerding/workspace/Labyrinth.worktrees/vrb-03
python3 tests/test_rules_text_lint.py
python3 tests/test_icon_identity_policy.py
python3 tests/test_ui_identity_lint.py
python3 tests/test_card_panel_text.py
for script in tools/vrb02/save_test.gd tests/card_display_overrides_test.gd tests/short_card_tooltips_test.gd \
    tools/vrb03/focused_tests.gd tests/card_panel_text_test.gd tests/event_rules_test.gd \
    tests/event_view_test.gd tests/event_feedback_test.gd tools/ptf10/probe.gd; do
  python3 tools/godot_task_runner.py --task-id vrb-03 --stream -- godot --headless --path . --script "$script"
done
for script in tools/vrb02/capture.gd tools/vrb02/vaeloryx_capture.gd; do
  python3 tools/godot_task_runner.py --task-id vrb-03 --stream -- godot --headless --path . --script "$script" -- --plan-only
done
for script in scripts/action_icon_library.gd scripts/combat_board_view.gd scripts/grimoire_library.gd \
    scripts/item_rules_text.gd scripts/known_move_text.gd scripts/maneuver_rules.gd \
    scripts/pre_battle_inspection_view.gd scripts/run_scene.gd tests/short_card_tooltips_test.gd \
    tests/suites/dragon_feedback1_suite.gd tests/suites/relic_u1_suite.gd tools/crd35/capture.gd \
    tools/vrb02/capture.gd tools/vrb03/*.gd; do
  python3 tools/godot_task_runner.py --task-id vrb-03 --stream -- godot --headless --path . --check-only --script "$script"
done
```

The A/B logs and injected-case logs are in `.godot/vrb03-proof-kkufcc4n/`. The event and capture-plan logs are in `.godot/vrb03-proof/`.

## Chosen defaults

- The A/B runner uses four concurrent headless processes, a unique proof directory under `.godot/` and the task runner's 300-second command limit.
- The probes reuse the review's fixture inputs. The receipt hero is at (5, 3), the legacy run seed is 9040 and the Bulwark ally is at (3, 3). The 256 cases use RNG seeds starting at 10000 with Ledger every third case and Makeshift Tool every fifth case. The extra Smelling Salts fixtures use 1 stack per status, and Hourglass Sand uses the requested live value of 9.

## Known gaps and open issues

- `Gain Hollow Gale.` still passes the exact-case proper-name mask. Five release receipt summaries intentionally retain their historical wording in the stored payload. The presentation copies are linted.
- The review recorded a pre-existing historical encounter golden mismatch on both revisions. This unit repeated the requested 256-case comparison. The focused runs also emitted the macOS certificate enumeration diagnostic and the existing resource cleanup messages on some suites.
- No new `TODO_DESIGN` placeholders or art assets.
