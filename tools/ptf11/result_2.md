# ptf-11 round 2

Choice focus and the pointer gap preserve release's complete card-picture
previews. With no card-picture gain, the choice shows the first renderable
gain from the original effect lines, including every changed pair in a spell
transform. The previous fallback still applies when none of those gains has
a picture. Pointer hover continues to show the individual row.

## Focus pictures that differ from release

The same seed 421 stocked fixture at 55/99 Health covered all 128 available
authored choices on release `6bc680615` and the round 2 worktree. The audited
catalogue has 19 differences.

| Choice | Release | Round 2 | Why |
| --- | --- | --- | --- |
| `blind_scribe/longer` | Deepening Dark | +4 max Health | The max Health gain takes priority over the bane. |
| `drowned_chapel/wash` | Deepening Dark | Heal 30 Health | The heal takes priority over the bane. |
| `ember_usurer/borrow` | Tithe of Ash | Gain 100 Embers | The Ember gain takes priority over the bane. |
| `frozen_champion/thaw` | Empty | Defiance | The Defiance line maps to its reward plate. |
| `hoarfrost_spring/bathe` | Leaden Limbs | Heal 10 Health | The heal takes priority over the bane. |
| `kiln_of_names/fire` | Kindled | +4 max Health | The max Health gain takes priority over the bane. |
| `last_hearth/coal` | Empty | Defiance | The Defiance line maps to its reward plate. |
| `last_hearth/warm` | Deepening Dark | Heal 44 Health | The heal takes priority over the bane. |
| `mirror_of_skins/shatter` | Hunted | Gain 70 Embers | The Ember gain takes priority over the bane. |
| `name_collector/false` | Hunted | Gain 60 Embers | The Ember gain takes priority over the bane. |
| `shrine_last_door/kneel` | Empty | Defiance | The Defiance line maps to its reward plate. |
| `starving_pilgrim/item` | Lose Thunderstone | +3 max Health | The max Health gain takes priority over the surrendered item. |
| `starving_pilgrim/rob` | Deepening Dark | Gain 40 Embers | The Ember gain takes priority over the bane. |
| `tempest_choir/steal` | Hunted | Gain 50 Embers | The Ember gain takes priority over the bane. |
| `the_sleeper/rob` | Dread | Gain 80 Embers | The Ember gain takes priority over the bane. |
| `toll_collector/take` | Hunted | Gain 90 Embers | The Ember gain takes priority over the bane. |
| `weeping_statue/gem` | Deepening Dark | Gain 80 Embers | The Ember gain takes priority over the bane. |
| `whispering_well/drink` | Dread | Heal 8 Health | The heal takes priority over the bane. |
| `your_own_body/bury` | Empty | Defiance | The Defiance line maps to its reward plate. |

The separate one-card pool fixture retains the round 0 correction.

| Choice and fixture | Release | Round 2 | Why |
| --- | --- | --- | --- |
| `mirror_of_skins/trade`, Guiding Flare-only pool | Empty | Dawnstep → Guiding Flare | The preview uses the one changed pair. The unchanged Guiding Flare has no row. |

## Grouped focus restored

| Choice | Release and round 2 focus |
| --- | --- |
| `fallen_lantern_bearer/satchel` | Flash Powder and Bone-Ward Charm |
| `ash_confessional/all` | Dawnstep → Shattered Reflection, Threaded Path → Vacuum Line, Guiding Flare → Stonefist |
| `mirror_of_skins/trade` | Guiding Flare → Sunlance, Threaded Path → Spark Focus, Dawnstep → Crosswind |
| `windcut_bridge/run` | Bitter Tonic, Whetstone, and Pilgrim Vestments |
| `your_own_body/search` | Glacier Salts, Mirror Charm, and Flash Powder |

The Hungry Door's original pack fixture focuses Reinforced Shield on both
revisions. The three map-reveal choices still have no gain picture.
Reduced Motion retains the hovered Ember row in both toggle directions.

## Verification

```text
Release
PTF11 TOTAL available=128 mixed=77 mixed_loss=15 mixed_empty=4 loss_over_gain=15 wrong_gain=15 multi_reward=12 broken_groups=0 defiance=0
PTF11 AUDIT failures=0

Round 2
PTF11 TOTAL available=128 mixed=77 mixed_loss=0 mixed_empty=0 loss_over_gain=0 wrong_gain=0 multi_reward=12 broken_groups=0 defiance=4
PTF11 AUDIT failures=0

Both revisions
REVIEW TRANSACTIONS cases=256 blocked=14 drift=0 sha256=09c0ba97489e71645b79e05d1a3632694a03852e11f59706bbf099b54c89e94b
```

| Check | Observed result |
| --- | --- |
| `tests/event_feedback_test.gd` | `Event feedback suite: 0 failures` |
| `tools/ptf10/probe.gd` | `PTF10 EVENTS audited=75 defects=[]`, `PTF10 PASS cases=111` |
| `tests/event_view_test.gd` | `Event view fit: 332 pages, 45 events × fresh/rich states`, `Event view suite: 0 failures` |
| `tests/suites/event_preview_matrix_program.gd` | `Event preview equals result: 37500 choices; 50 seeds × 3 depths × fresh/exhausted; 4650 substitutions`, `Event preview matrix suite: 0 failures` |
| Parser checks | All five changed GDScript files exited 0. The capture JSON parsed and the capture wrapper passed `bash -n`. |
| Capture semantics | `PTF11 CAPTURE release cases=6 failures=0 check_only=true` and `PTF11 CAPTURE branch cases=6 failures=0 check_only=true` |
| Capture contract | `PTF11 CAPTURE CONTRACT: 6 unique files per revision at 1920x1080` |

Logs are in `.godot/ptf11/round2/`. Godot emitted the known macOS certificate
diagnostic.

## Files changed

- `scripts/event_reward_preview.gd` restores grouping before gain fallback.
- `tests/suites/event_feedback_suite.gd` expects the complete satchel and keeps the Starving Pilgrim's exact Health plate.
- `tools/ptf10/event_checks.gd` compares the complete focus group and keeps the per-row pointer assertions.
- `tools/ptf11/focus_audit.gd` audits all available choices, including the rendered size of each focus group in reward plates or transform pairs.
- `tools/ptf11/focus_capture.gd` and `tools/ptf11/proof_contract.json` add Ash Confessional `all` to both revisions.
- `tools/ptf11/result_2.md` records the comparison and proof.

There are no new fixture defaults or `TODO_DESIGN` placeholders.

## Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/ptf-11 && bash tools/ptf11/capture.sh ../release /private/tmp/labyrinth_codex/ptf-11/native-round2
```

The windowed rerun writes the six 1920×1080 captures at 100% UI scale with cel
look enabled to `native-round2/release/` and `native-round2/branch/`. The new
image is `ash_confessional_all.png` on each revision. Native capture and
inspection are pending the owner.
