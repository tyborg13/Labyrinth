# skl-03 implementation and proof

## skl-05 fix round 1

The plate reads the recorded card only while Godot still reports the button
pressed. An activation on an idle button clears any stale record and uses
the shown card. The Reset skills test seeds Kindling with Conductor shown
and verifies that accessibility and the first fresh Space tap each open the
confirmation. Accessibility also clears the stale entry.

The Learn test changes the shown card from Kindling to learnable Conductor
during a native pointer hold. Learn stays focused and emits one native
`pressed` on release. The rank and activation cue count stay unchanged.

With the tests added and the product code still at `456c8d9af`, the focused
check reported `SKL03 CHECK FAIL checks=338 failures=2` for the blocked
accessibility activation and retained stale card. After the fix, temporarily
removing only the card comparison caused the two changed-card assertions to
fail with `SKL03 CHECK FAIL checks=338 failures=2`. The release bought the
shown skill and played a cue. The guard was restored before final verification.

| Check | Observed result |
| --- | --- |
| skl-03 focused check | `SKL03 CHECK PASS checks=338 failures=0` |
| skl-01 check | `SKL01 CHECK PASS checks=1194 failures=0` |
| Python default group | `SELECTED MODULES: 23 of 59`, `Ran 199 tests in 27.293s`, `OK` |

Logs are in `.godot/skl05-r1/`, including `baseline.log` and
`guard-removed.log`. The first passing focused run logged an ObjectDB leak
warning and five resources still in use at shutdown. The verbose rerun
passed all 338 checks and reported two unclaimed string names at exit.
The Python runner reported a read-only optional timing cache after passing.
All changes are uncommitted.

## skl-05 native plate activation

1. The four plate actions handle Godot's `pressed` signal synchronously.
   Plate input has no release observer, focus-loss veto or deferred activation.
2. `button_down` records the displayed skill and `button_up` clears it.
   Activation checks the recorded skill, current motion, button enablement and
   visibility, and whether the action belongs to the current confirmation
   state. A standalone accessibility click uses the displayed skill.
3. Hover and hover-exit use the four buttons' live `is_pressed()` state.
4. The focused check covers hidden Skills completion leaving Gear active, a
   single reduced-motion publication, each confirmation decision's own cue,
   standalone accessibility on all four actions, Shift added during a mouse
   hold, and a press held across Learn completion in both motion modes.

The old no-activation assertion for a cancelled Learn release now expects
one rank and one cue. The cancelled Reset no-activation assertion was removed
from the controller cue check. The window focus-loss veto was replaced with
plain Button parity. The application focus-loss veto assertion was removed.
The Reset regression holds Reset-confirm through Escape, reopening and release
and verifies that the profile and reset analytics stay unchanged. A fresh
confirmation spends one Moltshard and plays one cue. During a Learn hold,
accessibility spends one point immediately. Its later native cancelled release
spends one more point after motion completes.

| Sequence | Cumulative activations on Learn and the plain Button |
| --- | --- |
| Unrelated Enter up during a mouse hold, then mouse-up | `[1, 1]` |
| Window focus loss during a Space hold, then fresh Space down and up | `[0, 0, 1]` |
| Window focus loss during a mouse hold, then mouse-up | `[1, 1]` |
| Mouse-down, then off-face mouse-up without motion | `[0, 1]` |

| Headless check | Observed result |
| --- | --- |
| skl-03 focused check | `SKL03 CHECK PASS checks=330 failures=0` |
| skl-01 check | `SKL01 CHECK PASS checks=1194 failures=0` |
| Permanent scene suite | `MAIN DOMAIN ASSERTIONS full_scene_choices_program: 772`, `TEST RESULT: PASS` |
| Capture smoke | `SKL03 CAPTURE SMOKE PASS stills=7 strip_frames=20` |
| UI identity lint | `Ran 25 tests in 5.203s`, `OK` |
| Rules-text lint | `PASS: Rules text lint (15 existing hits)` |
| Python default group | `SELECTED MODULES: 23 of 59`, `Ran 199 tests in 29.159s`, `OK` |

Logs are in `.godot/skl05/`. The Godot runs exited 0 after the macOS
system CA lookup diagnostic in `get_system_ca_certificates`. The Python
runner exited 0 and reported that the optional shared Git timing cache was
read-only. There are no new `TODO_DESIGN` placeholders or gameplay defaults.
The test-only plain Button takes Learn's rectangle. All changes are
uncommitted.

### Proof for the design owner

The source diff changes plate input and hover gating only. The smoke exercised
the capture states at 1920×1080 and 100% UI scale. The windowed capture and
plate and sigil pixel comparison are pending because the implementation
sandbox has no window-server access.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/skl-05 && \
  SKL03_CAPTURE_DIR=/private/tmp/labyrinth_codex/skl05-native LABYRINTH_CEL_LOOK=all \
  python3 tools/visual_probe_runner.py tools/skl03/capture.gd \
    --task-id skl-05 --no-headless --display-driver macos --audio-driver Dummy \
    --attempts 1 --timeout 120 --expect-size 1920x1080 \
    --proof-contract tools/skl03/proof_contract.json \
    --result-manifest /private/tmp/labyrinth_codex/skl05-native/manifest.json
```

The output directory is `/private/tmp/labyrinth_codex/skl05-native/`. The
existing visual reference is `/private/tmp/labyrinth_codex/skl03-r1/`.

## Fix round 3

1. Skills actions use Godot's native `pressed` signal. A native `button_down`
   records the shown skill. A cancelled release or window or application focus
   loss vetoes that hold's activation and leaves hover responsive. Shift+Enter
   leaves the save, cue count and hover intact.
2. A standalone accessibility activation uses the shown card. The check
   exercises Learn, Reset skills, Keep and Reset, including their cues and
   persisted results.
3. Adding Shift during a mouse hold still purchases one rank on release.
4. Space held across Learn completion purchases the next rank on release in
   both motion modes. Motion and visibility are checked at activation.
5. The existing cancellation, hidden Skills completion, single reduced-motion
   publication and confirm cue checks pass. The checks also exercise Enter,
   Space, controller A, pointer input and Godot's touch-to-mouse event path.

The viewport's internal mouse release can emit `pressed` before the Skills
view receives focus loss. An activation that ends a hold without an observed
GUI release waits for that notification to propagate. Native routed releases
and standalone activation remain synchronous. [Godot viewport release](https://github.com/godotengine/godot/blob/4.6.1-stable/scene/main/viewport.cpp#L2525-L2546)

The first baseline run on `904825a53` reproduced all four findings and
reported `SKL03 CHECK FAIL checks=302 failures=10`. Round 3 also checks an
application-focus loss during a keyboard hold and a fresh activation after
the veto clears. Logs are under `.godot/skl03-r3/`.

| Check | Observed result |
| --- | --- |
| skl-03 | `SKL03 CHECK PASS checks=305 failures=0` |
| skl-01 | `SKL01 CHECK PASS checks=1194 failures=0` |
| Permanent scene suite including Ember Hearth | `MAIN DOMAIN ASSERTIONS full_scene_choices_program: 772`, `TEST RESULT: PASS` |
| Capture smoke | `SKL03 CAPTURE SMOKE PASS stills=7 strip_frames=20` |
| UI identity | `Ran 25 tests in 5.295s`, `OK` |
| Rules text | `PASS: Rules text lint (15 existing hits)` |
| Python default group | `Ran 199 tests in 28.689s`, `OK` |
| GDScript parser | Both touched scripts exited 0 under `--check-only`. |

The plate and sigil rendering, layout and animation code are unchanged. The
headless capture smoke generated no PNGs. Python completed successfully and
reported that its optional shared timing cache was read-only. No new design
placeholders or defaults. Changes remain uncommitted.

## Fix round 2

The round 1 native capture at `/private/tmp/labyrinth_codex/skl03-r1`
remains the visual reference. This round changes input validation, publication
and cue ownership. It preserves plate geometry, sigil paint and the approved
Learn timeline.

1. Learn and the reset controls require a matching down and a completed release
   on the same button. Cancelled and off-face releases consume no resources
   and emit no activation cue. The next ordinary click still works.
2. Learn finishing under the retained hidden Skills host skips card and header
   publication. Gear keeps the same controls and focus owner, with the
   committed Skill Points count displayed. Reopening Skills shows the new rank.
3. Reduced motion publishes the new card and count at fade start. Completion
   finishes the socket and releases the action lock. The rank-cap check also
   exercises focus returning from the disabled Learn button to its socket.
4. Keep and committed Reset own their activation cues. The opening Reset
   skills click cannot suppress either one, and native pointer feedback does
   not play a second cue for those decisions.

The initial regression run on `155fbd619` reproduced all four review findings
and reported `SKL03 CHECK FAIL checks=278 failures=8`. The final logs are
under `.godot/skl03-r2/`.

| Check | Observed result |
| --- | --- |
| skl-03 | `SKL03 CHECK PASS checks=281 failures=0` |
| skl-01 | `SKL01 CHECK PASS checks=1194 failures=0` |
| Campfire integration | `SKL01 FOCUSED --review-hearth PASS assertions=61 failures=0` |
| Capture smoke | `SKL03 CAPTURE SMOKE PASS stills=7 strip_frames=20` |
| UI identity | `Ran 25 tests in 5.714s`, `OK` |
| Rules text | `PASS: Rules text lint (15 existing hits)` |
| Python default group | `Ran 199 tests in 30.279s`, `OK` |

The smoke checks the round 1 body crop and timing without reading renderer
pixels. The touched probes and campfire suite now activate these buttons
through paired native input events. Changes remain uncommitted.

## Fix round 1

The director's round 0 native capture is in `/private/tmp/labyrinth_codex/skl03-r0`.
This round adds the proposal's static dashed keyboard and controller focus
ring. Unlearned unavailable medallions use 15% saturation and 55% brightness.
The reset dim multiplies that brightness.

Headless geometry at 1920×1080 put the divider, first rules line centre, state
line centre and card edge at y471, y497, y563 and y593. Learn spans y613–667.
The second edge came from the shared button's expanded focus overlay and
ornament. The Learn face clips the overhang while retaining the selected skin.

A valid Learn activation commits and plays the existing confirmation cue.
Normal motion holds the displayed card, action and chip until the socket
lights at 0.35 seconds. Reduced motion presents the committed values as the
0.15-second fade starts. Each strip tile is the full (244, 266, 1428, 702)
body, with sigil and plate together.

The new regression cases in `tools/skl03/check.gd` reproduced the five review
findings on `4ed9d1554`. The baseline reports
`SKL03 CHECK FAIL checks=247 failures=29`. The fixed checks cover held
activation identity and its cue, outside and hidden focus owners at
animation completion, Tab and D-pad exit to Skills, reset containment in the
map and campfire hosts, and the unchanged skl-01 specification status line.
The remaining changes in `spec/meta_leveling.md` are outside the sections
edited by skl-02.

Headless logs are under `.godot/skl03-r1/`.

| Check | Observed result |
| --- | --- |
| skl-03 | `SKL03 CHECK PASS checks=263 failures=0` |
| skl-01 | `SKL01 CHECK PASS checks=1194 failures=0` |
| Capture smoke | `SKL03 CAPTURE SMOKE PASS stills=7 strip_frames=20` |
| UI identity | `Ran 25 tests in 3.836s`, `OK` |
| GDScript parser | All eight touched scripts passed. |
| Rules text | `PASS: Rules text lint (15 existing hits)` |
| Python default group | `Ran 199 tests in 26.520s`, `OK` |

The smoke exercises the capture state and timeline without reading pixels.
The windowed command below matches the director's round 0 renderer and writes
the stills, strips and manifest to a fresh directory.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/skl-03 && \
  SKL03_CAPTURE_DIR=/private/tmp/labyrinth_codex/skl03-r1 LABYRINTH_CEL_LOOK=all \
  python3 tools/visual_probe_runner.py tools/skl03/capture.gd \
    --task-id skl-03 --no-headless --display-driver macos --audio-driver Dummy \
    --rendering-method mobile --rendering-driver metal --attempts 1 --timeout 120 \
    --expect-size 1920x1080 --proof-contract tools/skl03/proof_contract.json \
    --result-manifest /private/tmp/labyrinth_codex/skl03-r1/manifest.json
```

The sandbox produced no round 1 PNGs. The worktree changes are uncommitted.

## Round 0


The Character Skills tab and the screen opened by Draw Strength share a retained two-column view. The approved layout is in the sibling design worktree at `spec/peer_benchmark/skill_tree_v2/`. The implementation uses the brief's values where the mockup has example values. For example, a level-13 profile holding 689 Embers reads `689 / 2340 Embers to Level 14` from the live level curve.

## Files

- `scripts/skill_tree_view.gd` replaces the row list. The new `skill_tree_sigil.gd`, `skill_tree_socket.gd`, `skill_tree_plate.gd` and `skill_tree_chip_glow.gd` own presentation and reuse existing assets.
- `scripts/run_scene.gd` and `scripts/character_dialog_retention.gd` host the view, route input and preserve the progression transactions.
- `spec/meta_leveling.md` and `spec/visual_design_system.md` record the screen.
- `tools/skl03/` contains the shared fixture, headless check, capture probe, launcher, proof contract and this report. The dependency checks in `tools/skl01/check.gd` and `tools/skl01/probe.gd`, plus `tests/main_menu_resume_test.gd`, `tests/controller_screen_sweep.gd`, `tests/all_surface_performance_workload.gd` and `tests/suites/turn_clock_hud_review_suite.gd`, now target the sigil and in-plate confirm.

## Requirements

| Requirement | Implementation |
| --- | --- |
| 1. Sigil | `skill_tree_sigil.gd` maps the six data paths to the SVG's viewBox, plate, grooves, labels and socket centres. `skill_tree_socket.gd` layers ranks, demo lock and icon states on the shared painted medallion. `PLATE_TEXTURE` is the future art swap point. |
| 2. Rest plate | `skill_tree_plate.gd` presents live Ember progress, full token-rendered next-rank rules, the API state and action enablement. The foot shows the exact reset reasons. Both hosts measured [244, 266, 782, 702] for the sigil and [1046, 266, 626, 702] for the plate. The campfire's existing result presentation and the live chips carry the purchased point. |
| 3. Input | Native socket buttons support hover, pin and confirmation. Explicit focus links implement the 45-degree search, the plate handoff and the return to the last socket. The existing GUI navigation uses those same links for the D-pad and stick. |
| 4. Learn feedback | A saved rank starts the 0.35-second outward light. The Edge brightens at the core. The new rank fills at the end, and the card and header use the committed state. Reduced motion fades the socket and rank arc over 0.15 seconds. Confirmation uses the existing shared cue, which already avoids a duplicate pointer click. |
| 5. Reset panel | Keep and Reset share the same plate as the skill card. Keep receives focus. The panel lists learned sockets in data order and shows the total points and Moltshard cost. Back returns to rest. Only learned sockets stay lit at full brightness while the Moltshard chip glows. |
| 6. Reset feedback | The 0.8-second feedback drains tiers from the outside in with the existing relic acquisition mote, core flare and timed chip changes. Input finishes the effect and is consumed. Reduced motion fades the surfaces over 0.2 seconds and changes both counts immediately. |
| 7. Refund notice | The authored strip appears above Next Level in the first Skills host. Successful Learn acknowledges the disk ticket, as does closing after the strip has painted. The existing profile-field retry owns a failed acknowledgement. |
| 8. Quality | Shared skin, typography, icons, choice-well finish and gilded rule. Skill data, progression curve and asset bytes match the starting worktree. The UI identity ratchet and rules-text lint pass. |

## Reset transaction

[RunScene._confirm_skill_reset](../../scripts/run_scene.gd#L30818) is the sole confirm handler. It checks the open panel and current editability, loads the authoritative profile, revalidates reset, calls `ProgressionStore.reset_skills` and saves. After the write it seals the panel against repeat confirmation, applies the profile to the run, persists the `skill_reset` boundary and emits the existing analytics event. Keep changes neither the profile nor the event count.

## Focus traversal

The mid build has two free points. Right from Thunderhead and Stormwall enters Reset because their Learn button is disabled. Left returns to the socket. A self-target means no socket qualifies in that direction.

| Socket | Left | Up | Right | Down |
| --- | --- | --- | --- | --- |
| reavers_edge | lamplight | kindling | conductor | granite |
| kindling | bitter_cold | slow_burn | conductor | reavers_edge |
| slow_burn | creeping_frost | firestorm | live_ground | kindling |
| firestorm | deep_winter | firestorm | thunderhead | slow_burn |
| conductor | reavers_edge | slow_burn | live_ground | battering_wind |
| live_ground | conductor | firestorm | thunderhead | battering_wind |
| thunderhead | live_ground | thunderhead | ResetSkills | battering_wind |
| battering_wind | reavers_edge | conductor | off_balance | rockfall |
| off_balance | battering_wind | conductor | stormwall | living_rock |
| stormwall | off_balance | conductor | ResetSkills | stormwall |
| granite | lamplight | reavers_edge | battering_wind | rockfall |
| rockfall | afterimage | granite | off_balance | living_rock |
| living_rock | dawn | rockfall | stormwall | living_rock |
| lamplight | afterimage | bitter_cold | reavers_edge | rockfall |
| afterimage | dawn | bitter_cold | lamplight | living_rock |
| dawn | dawn | bitter_cold | afterimage | dawn |
| bitter_cold | creeping_frost | slow_burn | reavers_edge | lamplight |
| creeping_frost | deep_winter | firestorm | bitter_cold | lamplight |
| deep_winter | deep_winter | deep_winter | creeping_frost | lamplight |

## Rest cost

The iron plate, engraved rings, grooves, glow, labels and medallions retain their canvas draw commands. At rest with normal motion, one process callback advances the 2.4-second phase and queues one rim-layer redraw per frame. The layer records one arc per currently learnable socket. Reduced motion, a build with no available sockets and a hidden view schedule zero recurring skill-tree redraws. Socket hover, focus and state changes repaint the affected surface on demand. Renderer timings are pending the windowed run.

## Headless verification

Exact output and task runner commands are in `.godot/skl03/`. The full Python and Godot suites were outside this unit's proof scope.

| Check | Observed result |
| --- | --- |
| `tools/skl03/check.gd` | `SKL03 CHECK PASS checks=211 failures=0` |
| skl-01 checks | `SKL01 CHECK PASS checks=1194 failures=0` |
| Progression | `SKL01 FOCUSED --progression PASS assertions=65 failures=0` |
| Campfire | `SKL01 FOCUSED --review-hearth PASS assertions=61 failures=0` |
| Main-menu resume | `TEST RESULT: PASS — main menu resume safety` |
| Skill progression analytics | `TEST RESULT: PASS` |
| Save and resume boundary matrix | `TEST RESULT: PASS — committed save/resume boundary matrix` |
| Save failure recovery | `QA145 PASS cases=3` |
| Heirloom notifications | `HEIRLOOM NOTIFICATION TEST RESULT: PASS` |
| Demo boundary | `DEMO BOUNDARY TEST RESULT: PASS (397 assertions)` |
| UI identity | `Ran 25 tests in 4.969s`, `OK` |
| Rules text | `PASS: Rules text lint (15 existing hits)` |
| Python default input group | `Ran 199 tests in 29.903s`, `OK` |
| GDScript `--check-only` | 16 files passed. |
| Shell syntax, proof JSON and `git diff --check` | Exit 0. |

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/skl-03 && \
  python3 tools/godot_task_runner.py --task-id skl-03 --stream -- godot --headless --path . --script tools/skl03/check.gd
```

## Proof for the design owner

The native renderer is pending because the implementation sandbox cannot open a macOS window. Run from this worktree with a fresh output directory.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/skl-03 && \
  tools/skl03/capture.sh /tmp/skl03-proof
```

The script executes this probe command.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/skl-03 && \
  SKL03_CAPTURE_DIR=/tmp/skl03-proof LABYRINTH_CEL_LOOK=all \
  python3 tools/visual_probe_runner.py tools/skl03/capture.gd \
    --task-id skl-03 --no-headless --display-driver macos --audio-driver Dummy \
    --attempts 1 --timeout 120 --expect-size 1920x1080 \
    --proof-contract tools/skl03/proof_contract.json \
    --result-manifest /tmp/skl03-proof/manifest.json
```

Expected files in `/tmp/skl03-proof` are `A_rest.png`, `B_confirm.png`, `C_no_moltshard.png`, `D_refund_notice.png`, `campfire_A_rest.png`, `controller_socket.png`, `controller_keep.png`, `learn_10fps.png`, `reset_10fps.png`, `learn_reduced_10fps.png`, `reset_reduced_10fps.png` and `manifest.json`. The strips crop the exact Skills body from the same 1920×1080 SubViewport. No capture files were produced in the sandbox.

## Chosen defaults

- Proof seed `84303`, campfire coordinate `(0, 2)`, legacy skill ID `quick_wits` and numbered task-local saves. The reset strips add a learned Firestorm to exercise all four drain tiers.
- Probe settle time `0.35 s`. Probe timeout `120 s` covers the production scene setup and PNG encoding for the seven stills and four strips.

## TODO_DESIGN and open issues

No `TODO_DESIGN` items. Windowed images, the owner's visual judgement and the owner's inspection fixture are pending. The resume test passed with the pre-existing deferred title Grimoire warmup diagnostic recorded in the skl-01 handoff. The Python runner could not write its optional timing cache under the shared Git directory. Every change is uncommitted.
