# ptf-13 result

The ordered pair stack is implemented. The headless audit confirms the Ash
Confessional `all` choice has three pairs on the left and the vertically
centred max Health cost on the right. The requested scale targets remain unmet.

## Acceptance criteria

| Requirement | Result |
| --- | --- |
| 1. Stack consecutive transforms and reforges | Each run occupies one centred `VBoxContainer` in `Rewards`. The original pair builder creates the before plate, arrow and after plate for every complete pair. A six-part fixture covers mixed pair kinds, several pairs in one part, and a new column after a cost. |
| 2. Preserve the position of other plates | Delayed plate jobs use the row-slot index. The fixture checks a cost before the first column, a cost between columns, and a card offer after the second column. |
| 3. Centre each slot vertically | The audit checks the row alignment, each slot's shrink-centre flag, and its vertical centre within one layout pixel. |
| 4. Preserve the standalone transform and Forge layouts | The standalone path still builds one `Rewards` VBox with the original pair. The Forge weapon choice builds one reforge pair followed by its Health cost, using the original plate sizes and spacing. Native visual comparison is pending. |
| 5. Ash Confessional at native width and every group at scale ≥ 0.75 | Ash has the required stack and exact `−4 max Health.` caption. The row measures 941 px at a 940 px cap, giving a width fit of 0.998937. The tooltip fit is 0.607213, for a combined scale of 0.606568. Twenty groups are below 0.75. The audit exits 1 on the scale targets. |
| 6. Preserve the rest of round 3 | The audit checks plate identities and order, captions and cost colours, zero suppression, Defiance, input parity, and Reduced Motion toggles. The UI-36 sweep checks tooltip bounds. The focused suites pass and the transaction digest matches. |

## Files changed

| File | Change |
| --- | --- |
| `scripts/event_reward_preview.gd` | Stack runs of pairs and place sibling plates by row slot. |
| `tools/ptf11/focus_audit.gd` | Update the one-slot-per-picture-row assertion to count each consecutive pair run as a slot. Check pair count, exact IDs and arrows inside the column, and vertical centering. Add the interleaved fixture and print the scale targets separately from the structural counters. |
| `tools/ptf11/capture.sh` | Allow the capture command to set the runner task ID with `LABYRINTH_TASK_ID`. |
| `tools/ptf13/result.md` | Record acceptance, verification, and capture instructions. |

The focus audit contains the only changed layout expectation. The event
feedback, event view, ptf-10 and UI-36 assertions needed no changes.

## Focus audit

Combined scale is the width fit of `Rewards` multiplied by the stage scale
after tooltip placement. The audit used the same stocked event fixture before
and after the change.

```text
Before
PTF11 TOTAL choices=128 row_mismatches=0 input_mismatches=0 name_only=0 zero_plates=0 failures=0
PTF11 SMALLEST ash_confessional/all scale=0.364344 content=0.424379 tooltip=0.858534

After
PTF13 INTERLEAVED parts=6 failures=0
PTF11 TOTAL choices=128 row_mismatches=0 input_mismatches=0 name_only=0 zero_plates=0 failures=0
PTF11 SMALLEST tempest_choir/join scale=0.485067 content=0.706767 tooltip=0.686318
PTF13 ASH ash_confessional/all scale=0.606568 content=0.998937 tooltip=0.607213 width=941.0 max_width=940.0 native_width_fit=false
PTF13 GROUP SCALE minimum=0.75 below=20
```

The minimum ties across `tempest_choir/join`, `twin_doors/cold`,
`blind_scribe/better`, and `howling_gallery/listen`. The audit prints the
first tie it encounters. The parts below are in displayed order.

| Choice | Scale | Parts |
| --- | ---: | --- |
| `ossuary_gamblers/wager_embers` | 0.600000 | Ember cost, `duelist_rapier` equipment |
| `whispering_well/ember` | 0.748808 | Ember cost, `plasma_arc` card |
| `abandoned_forge/weapon` | 0.532850 | `training_sword → windlass_repeater` reforge, Health cost |
| `abandoned_forge/armor` | 0.633846 | `patched_cloak → stormweave_robe` reforge, Health cost |
| `cinder_supplicant/hand` | 0.530381 | Health cost, card offer `immolation`, `pyroclasm`, `wildfire_halo` |
| `ember_font/quench` | 0.487325 | `training_sword → galewhip` reforge, `kindled` omen |
| `ember_font/pull` | 0.600000 | Health cost, `hookspine_halberd` equipment |
| `windcut_bridge/run` | 0.520202 | Health cost, `bitter_tonic` item, `whetstone` item, `pilgrim_vestments` equipment |
| `frozen_champion/shatter` | 0.600000 | Health cost, `grave_greatsword` equipment |
| `tempest_choir/join` | 0.485067 | Health cost, card offer `storm_beacon`, `ball_lightning`, `storm_relay` |
| `your_own_body/search` | 0.559783 | `glacier_salts` item, `mirror_charm` item, `flash_powder` item, `dread` omen |
| `twin_doors/cold` | 0.485067 | Card offer `thunderline`, `volt_surge`, `plasma_arc`, `dread` omen |
| `tinkers_cart/trade` | 0.690616 | `mirror_charm` loss, `chain_guard` equipment |
| `ash_confessional/some` | 0.606568 | `threaded_path → capacitor` transform, Health gain |
| `ash_confessional/all` | 0.606568 | `dawnstep → shattered_reflection`, `threaded_path → vacuum_line`, `guiding_flare → stonefist` transforms, max Health cost |
| `last_expedition/take` | 0.690616 | `trapdoor_spurs` equipment, `dread` omen |
| `hungry_door/item` | 0.614883 | `thunderstone` loss, `rubblewalker_greaves` relic, Ember gain |
| `blind_scribe/better` | 0.485067 | Card offer `frost_circuit`, `refraction`, `tectonic_maul`, Health cost |
| `kiln_of_names/smash` | 0.530381 | Health cost, card offer `flashsteam`, `wildfire_halo`, `salamander_heart` |
| `howling_gallery/listen` | 0.485067 | Card offer `vacuum_line`, `kestrel_dive`, `skybreak_current`, `dread` omen |

## Focused verification

All checks in this table exited 0. The Godot runner emitted the macOS
certificate startup diagnostic seen in round 3. Logs are in
`/private/tmp/labyrinth_codex/ptf-13-checks/`, with the before and after audits
in `/private/tmp/labyrinth_codex/ptf-13-focus-before.log` and
`/private/tmp/labyrinth_codex/ptf-13-focus-after.log`.

| Check | Observed result |
| --- | --- |
| `tests/event_feedback_test.gd` | `Event feedback suite: 0 failures` |
| `tests/event_view_test.gd` | `Event view fit: 332 pages, 45 events × fresh/rich states` and `Event view suite: 0 failures` |
| `tools/ptf10/probe.gd` | `PTF10 PASS cases=111` |
| `tools/ptf10/events_probe.gd` | `PTF10 EVENTS audited=75 defects=[]` |
| `tools/ptf10/plate_checks.gd` | `PTF10 PLATE CHECKS: PASS (3915 checks, 0 failures)` |
| UI-36 with `--semantics-only` | `UI-36 catalog 1920x1080 at 1.00: 45 events, 256 choices, 162 previews` and `UI-36 semantics 1920x1080 at 1.00: 4 event choices, 0 failures` |
| Transaction digest | `REVIEW TRANSACTIONS cases=256 blocked=14 drift=0 sha256=09c0ba97489e71645b79e05d1a3632694a03852e11f59706bbf099b54c89e94b` |
| Capture script with `--check-only` | `PTF11 CAPTURE branch cases=7 failures=0 check_only=true` |
| UI identity lint | `Ran 25 tests in 6.132s` and `OK` |
| Rules text lint | `Ran 5 tests in 9.508s`, `OK`, and `PASS: Rules text lint (15 existing hits)` |
| Static checks | Shell syntax, capture-contract JSON, and `git diff --check` passed. |

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/ptf-13 && LABYRINTH_TASK_ID=ptf-13 bash tools/ptf11/capture.sh ../release /private/tmp/labyrinth_codex/ptf-13/native
```

The existing contract requires 14 images per revision at 1920×1080 and the
probe configures 100% UI scale. The requested files will appear under both
`/private/tmp/labyrinth_codex/ptf-13/native/release/` and
`/private/tmp/labyrinth_codex/ptf-13/native/branch/`.

- `ash_confessional_all_focus.png` and `ash_confessional_all_hover.png`
- `abandoned_forge_weapon_focus.png` and `abandoned_forge_weapon_hover.png`

Native captures and visual inspection are pending on a macOS session with
window-server access. The worktree changes are uncommitted. The task helper
reported `contract_ready=false` and empty saved acceptance and proof fields.
The numbered brief supplied the acceptance criteria for this implementation.

## TODO_DESIGN placeholders

None. The measured scale shortfall is recorded above.

## Chosen defaults

- The synthetic test combines Ash and Forge preview rows with a two-card offer
  built from the existing partial-transform fixture. It reuses the audit's
  three-frame settle.
- The layout audit accepts one pixel of rounding when comparing vertical slot
  centres.
