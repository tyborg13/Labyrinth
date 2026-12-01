# ptf-11 round 3

## Implementation

1. Keyboard focus, controller focus, and pointer hover on the title, gaps, or
   any row use the same cached choice preview. It follows
   `EventPreview.display_rows()` order. A multi-picture choice uses the
   existing horizontal Rewards container and tooltip fit.
2. Lost items retain the socketed card and “You lose this.” Banes retain
   their existing plate and rules description.
3. Health and Ember costs use the existing icons and gain-plate layout. The
   title comes from the displayed row with the icon token replaced by its
   label. The caption gets its colour from the same tone function as the
   choice row. Max Health uses the authored minus-sign format, for example
   “−4 max Health.”
4. A zero amount produces no plate. At full Health the Patient Surgeon's
   stitches show only “Pay 35 Embers.” A full-Health visit to the Moth
   Library's `burn` choice leaves the painting visible.
5. Defiance uses “Gain 1 Defiance for this run.” and its existing glossary
   definition. Tooltip lookup now finds descriptions on all group plates.
6. A transform or reforge keeps the original before and after presentation
   and gold arrow inside its row part. A card offer keeps all alternatives
   within its row part.
7. The audit verified both Reduced Motion toggles and the partial-transform
   case. The hover timings remain 120 ms in and 80 ms out. The ptf-10 hearth
   checks and the result-beat tests passed. The transaction digest matched
   release.
8. Map reveal and Scout remain text-only. The authored catalogue has three
   map-reveal rows and no Scout rows.

## Audit

Release is `b2f40ca6d`, the owner's patch 13 merge base. Both runs used seed
421 and the same stocked 55/99 Health fixture. Logs and all 128 per-choice
records are in `.godot/ptf11/round3/delivery-audit-{release,branch}.log`.
The release run records the expected gaps and differences.

```text
Release
PTF11 TOTAL choices=128 row_mismatches=75 input_mismatches=34 name_only=1 zero_plates=3 failures=0
PTF11 SMALLEST windcut_bridge/run scale=0.563397 content=0.886792 tooltip=0.635320

Branch
PTF11 TOTAL choices=128 row_mismatches=0 input_mismatches=0 name_only=0 zero_plates=0 failures=0
PTF11 SMALLEST ash_confessional/all scale=0.364344 content=0.424379 tooltip=0.858534
```

The smallest scale multiplies the Rewards container's width-fit scale by
the preview stage's scale after the keyword-tooltip fit. For Ash Confessional
`all`, the group contains three spell pairs followed by the max Health cost.

| Renderer audit | Existing rules shown |
| --- | --- |
| Card, item, lost item, card offer, spell transform | Native card rules in their rendered sentence, summary, or text form. Lost items also state the loss. |
| Equipment and reforge | Embedded granted cards show their native rules. The pair includes both pieces of gear. |
| Relic, blessing, bane | Authored description. Omens also show their duration. |
| Health and Ember gain or cost | Caption from the choice row, including the amount. |
| Defiance | Release's directly built plate showed only “Defiance.” Round 3 adds the choice row and glossary body. This was the only name-only renderer found. |

### Text-only rows

| Choice | Displayed row in the stocked fixture |
| --- | --- |
| `lost_cartographer/survey` | Reveal what the unknown rooms up to 4 rooms ahead hold. |
| `the_sleeper/around` | Reveal what the unknown rooms up to 3 rooms ahead hold. |
| `howling_gallery/stop` | Reveal what the unknown rooms up to 3 rooms ahead hold. |

The separate full-Health checks omit “Heal 0 Health.” from the Surgeon and
Moth Library previews. A zero Ember substitution also yields no picture.

## Changed assertions

| Test | Updated expectation and reason |
| --- | --- |
| Event feedback fixture order and exact preview | The Well shows Ember cost then Plasma Arc. The satchel shows Flash Powder then Bone-Ward Charm. The Basin shows Health cost then Coalheart Crucible. The Ossuary shows Ember cost then Duelist Rapier. The Forge shows the Training Sword → Windlass Repeater pair then Health cost. The Pilgrim shows Thunderstone loss then +3 max Health. Each expectation now covers the whole tradeoff. |
| Event feedback warm cache, first hover, shown preview, and focus reuse | The prepared, revealed, and reused widget must describe the same entire choice. It must stay in the same cache entry. Cold and warm typography comparisons use settled fit on both paths so embedded gear cards are measured at the same width. |
| Event feedback kind and rendered IDs | The named reward must be present among the choice's parts. The rendered IDs include the existing Health and Ember icons in exact order. The Pilgrim still asserts the exact “+3 max Health.” label inside the group. |
| Event feedback positive heal | Moth Library uses a fixture one Health below maximum so its existing Health-gain assertion exercises a nonzero heal. The full-Health zero case is in the audit. |
| EVT02 preview fixtures | Compare the exact ordered tradeoff for each case. Result-beat fixtures continue to check committed outcomes. |
| UI-36 rolled reward, plate count, centering, and material checks | Expect both parts of the affected Well, Basin, and Sarcophagus choices. Measure centering on the whole preview and check the original rules, art, and plate material on the matching reward. The layout sweep bounds every plate. |
| UI-36 input paths | Pointer, controller, keyboard, and Reduced Motion compare the entire choice preview. Basin choice 2 includes its Health cost and Rubblewalker Greaves. |
| UI-36 tallest tooltip set | Column count uses the height at the fitted scale. The widest grouped preview already fits this stack in one column. |
| ptf-10 event probe | Every row's pointer preview and focus compare the exact cost and reward IDs, in order, from independently resolved outcomes. Native Hungry Door captures expect the entire trade for both gain-row hovers, and the Health cost followed by Embers for blood. |
| ptf-11 audit and capture | Check full choice parity and actual row order. Audit exact captions, cost colour, pair layout, zero suppression, and Defiance's existing glossary body. |

## Verification

```text
Release and branch
REVIEW TRANSACTIONS cases=256 blocked=14 drift=0 sha256=09c0ba97489e71645b79e05d1a3632694a03852e11f59706bbf099b54c89e94b
```

| Check | Observed result |
| --- | --- |
| Event rules | `Event rules suite: 0 failures` |
| Event view | `Event view fit: 332 pages, 45 events × fresh/rich states` and `Event view suite: 0 failures` |
| Event feedback | `Event feedback suite: 0 failures` |
| Event preview matrix | `Event preview equals result: 37500 choices; 50 seeds × 3 depths × fresh/exhausted; 4650 substitutions` and `Event preview matrix suite: 0 failures` |
| ptf-10 probe and event probe | `PTF10 PASS cases=111` and `PTF10 EVENTS audited=75 defects=[]` |
| ptf-10 plate checks | `PTF10 PLATE CHECKS: PASS (3915 checks, 0 failures)` |
| EVT02 and UI-36 | `EVT02 proof fixtures: 0 failures` and `UI-36 semantics 1920x1080 at 1.00: 4 event choices, 0 failures` |
| Rules lint | `PASS: Rules text lint (15 existing hits)`, `Ran 5 tests in 9.211s`, `OK` |
| UI identity lint | `Ran 25 tests in 6.236s`, `OK` |
| Parser | All 15 touched Godot scripts exited 0 with `--check-only`. Shell syntax, JSON contract, and `git diff --check` passed. |
| Capture semantics | `PTF11 CAPTURE release cases=7 failures=0 check_only=true` and `PTF11 CAPTURE branch cases=7 failures=0 check_only=true` |
| Capture contract | `PTF11 CAPTURE CONTRACT: 14 unique files per revision at 1920x1080` |

Logs are under `.godot/ptf11/round3/`. Godot emitted the known macOS
certificate startup diagnostic.

## Files changed

| Files | Change |
| --- | --- |
| `scripts/event_preview.gd`, `event_reward_preview.gd`, `event_reward_plate.gd`, `event_reward_tooltips.gd` | Build ordered choice previews, native pairs, cost captions, and Defiance's description. |
| `scripts/event_hover_preview.gd`, `event_view_choice.gd` | Remove row-specific hover routing. Preserve preview input transparency through card summary refits. |
| `tests/suites/event_feedback_suite.gd`, `tests/evt02_event_feedback_probe.gd`, `tests/ui_32_event_reward_tooltip_probe.gd`, `tests/helpers/event_reward_layout_checks.gd` | Update the existing group expectations and measure the relevant parts. |
| `tools/ptf10/event_checks.gd`, `tools/ptf10/probe.gd` | Update the existing pointer and focus expectations. |
| `tools/ptf11/focus_audit.gd`, `focus_fixture.gd`, `focus_capture.gd`, `capture.sh`, `proof_contract.json`, `result_3.md` | Audit, paired input captures, and handoff. |

## Chosen defaults

The proof reuses the previous stocked fixture and three-frame settle. The
Surgeon uses the same fixture at full Health. The Moth Library positive heal
fixture is one Health below its cap. Pointer captures use an effect row
center. Ash Confessional covers the smallest scale and spell transforms with
a cost. Abandoned Forge `weapon` covers a reforge pair with a Health cost.
The paired capture allows 90 seconds per revision for seven case preparations
and fourteen readbacks. There are no `TODO_DESIGN` placeholders.

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/ptf-11 && bash tools/ptf11/capture.sh ../release /private/tmp/labyrinth_codex/ptf-11/native-round3
```

The wrapper writes at 1920×1080, 100% UI scale, with cel look enabled, into
`native-round3/release/` and `native-round3/branch/`. Each case has
`_focus.png` and `_hover.png` frames.

- `starving_pilgrim_item`
- `weeping_statue_gem`
- `shrine_last_door_kneel`
- `hungry_door_blood`
- `patient_surgeon_stitches`
- `ash_confessional_all`
- `abandoned_forge_weapon`

Native rendering and visual inspection remain pending. The worktree changes
are uncommitted.
