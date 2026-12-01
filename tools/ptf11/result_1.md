# ptf-11 round 1

The round updates the assertions behind the event feedback launcher and the
ptf-10 probe. The design owner's accepted captures at
`/private/tmp/labyrinth_codex/ptf-11/native/` apply to this round.

| Test / case | Old expectation | New expectation | Why |
| --- | --- | --- | --- |
| Event feedback / Fallen Lantern Bearer `satchel`, opening preparation | A hidden widget for Flash Powder and Bone-Ward Charm together | A hidden widget for `item:flash_powder`, “Gain Flash Powder.” | Opening prepares the first item's row for the choice default. |
| Event feedback / Fallen Lantern Bearer `satchel`, first hover reuses the cache | The same cached two-item widget | The same cached `item:flash_powder` widget | The choice default uses the first item, and hover still reuses its prepared widget. |
| Event feedback / Fallen Lantern Bearer `satchel`, shown row | The combined Flash Powder and Bone-Ward Charm preview | `item:flash_powder`, “Gain Flash Powder.” | Flash Powder has the first gain row. |
| Event feedback / Fallen Lantern Bearer `satchel`, rendered IDs | `flash_powder,bone_ward_charm` | `flash_powder` | The focus picture contains exactly the first item's card. |
| Event feedback / Starving Pilgrim `item`, first hover reuses the cache | The cached `lose_item:thunderstone` widget | The cached `gain:health` widget for “+3 max Health.” | The choice default selects the Health gain, and hover still reuses its prepared widget. |
| Event feedback / Starving Pilgrim `item`, shown row | `lose_item:thunderstone`, “Lose Thunderstone.” | `gain:health`, “+3 max Health.” | The +3 max Health row is the first gain with a picture. |
| Event feedback / Starving Pilgrim `item`, rendered IDs | The Thunderstone card, `thunderstone` | The Health icon, `health`, and the exact “+3 max Health.” label | The existing Health plate depicts the gain. |
| ptf-10 audit / Ash Confessional `all` | All three pairs, Dawnstep → Shattered Reflection, Threaded Path → Vacuum Line, Guiding Flare → Stonefist | `transform:dawnstep,shattered_reflection`, “Dawnstep becomes Shattered Reflection.” | Dawnstep's replacement is the first gain row. |
| ptf-10 audit / Mirror of Skins `trade` | All three pairs, Guiding Flare → Sunlance, Threaded Path → Spark Focus, Dawnstep → Crosswind | `transform:guiding_flare,sunlance`, “Guiding Flare becomes Sunlance.” | Guiding Flare's replacement is the first gain row. |
| ptf-10 audit / Windcut Bridge `run` | Bitter Tonic, Whetstone, and Pilgrim Vestments in one preview | `item:bitter_tonic`, “Gain Bitter Tonic.” | Bitter Tonic is the first gain after the Health loss. |
| ptf-10 audit / Your Own Body `search` | Glacier Salts, Mirror Charm, and Flash Powder in one preview | `item:glacier_salts`, “Gain Glacier Salts.” | Glacier Salts is the first gain row. |

The feedback suite still compares the prepared widget, cache size, full preview
row, and rendered asset. The ptf-10 audit compares the visible focus picture's
exact kind and ordered IDs with the first eligible row from its independently
resolved expectations. Its row-by-row pointer assertions continue to check the
later gains.

## Verification

| Check | Observed result |
| --- | --- |
| `tests/event_feedback_test.gd` | `Event feedback suite: 0 failures` |
| `tools/ptf10/probe.gd` | `PTF10 EVENTS audited=75 defects=[]` and `PTF10 PASS cases=111` |
| `tests/event_view_test.gd` | `Event view fit: 332 pages, 45 events × fresh/rich states` and `Event view suite: 0 failures` |
| `tests/suites/event_preview_matrix_program.gd` | `Event preview equals result: 37500 choices; 50 seeds × 3 depths × fresh/exhausted; 4650 substitutions` and `Event preview matrix suite: 0 failures` |
| Parser checks | Exit 0 for `tests/suites/event_feedback_suite.gd`, `tools/ptf10/event_checks.gd` and both launchers. |

All four programs exited 0 through the task runner. Logs are in
`.godot/ptf11/round1/`. Godot emitted the known macOS certificate startup
diagnostic. No new fixture defaults or `TODO_DESIGN` placeholders were needed.
