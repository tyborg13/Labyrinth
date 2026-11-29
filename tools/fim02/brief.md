# fim-02: the section map introduces itself (name, pan to the dragon, pan back)

## Header
- **Why:** the owner, 2026-11-28 (chat): the first time you open the map it "doesn't give you an idea of what you're
  doing". It should "say the section name and then pan over to the dragon and then come back to where you're starting.
  So you kind of get an idea of, okay, I need to be traversing this map to make it to this dragon." Today the map opens
  at its left edge and the dragon sits off-screen to the right. The between-sections card that does show a section's
  name never plays in the demo, which has only Section I.
- **Worktree:** `/Users/borgerding/workspace/Labyrinth.worktrees/fim-02`, branch `codex/fim-02`, based on
  `codex/release` `0f0f74df9`.
- **Owned:**
  - new `scripts/section_map_intro.gd` (the sequence);
  - `scripts/section_map_panel.gd` (the hooks the intro needs: a programmatic pan through the panel's own scroll path,
    an input lock, and a banner layer);
  - `scripts/start_room_map_flow.gd` (when the intro starts);
  - the run-state key below, its default and its load normalization, wherever run state is normalized today;
  - `scripts/run_scene.gd`, only the minimum hook lines in `_open_large_map` / `_maybe_present_section_map` if the
    flow file can't reach them;
  - one additive analytics event and its `spec/analytics.md` entry;
  - new `tools/fim02/`.
  - fim-01 runs at the same time and owns the Emaciated Man's dialogue and the tutorial card
    (`dialogue_engine.gd`, `progression_store.gd`, `contextual_combat_*.gd`). Don't touch those files.
- **Hands off:**
  - the map's layout, nodes, art, fog, legend, header and tabs;
  - its normal scrolling, drag, wheel, stick and focus behaviour once the intro is over;
  - `scripts/section_transition.gd`: its frames stay pixel-identical. You may read its constants and shader, or move
    its label/band styling into a small shared static helper, if its frames stay pixel-identical;
  - tutorial content;
  - sounds;
  - rules.
- **Read first:** `AGENTS.md`; `spec/visual_design_system.md`; `spec/ui_identity_gate.md`; `spec/analytics.md`;
  `scripts/section_map_panel.gd` (scroll: `_set_scroll`, `_apply_scroll`, `_focus_scroll`, `section_positions`,
  `scroll_world_width`); `scripts/start_room_map_flow.gd`; `scripts/section_transition.gd` (its eyebrow/heading style,
  text band and skip rule); `tests/section_map_flow_probe.gd`.
- **Risk tier:** medium (the first map every player sees; input gating).

## Decisions
1. **When it plays.** The first time the section map opens in each section of a run, whatever opened it (the automatic
   open after the Waypoint dialogue, the open after a between-sections card, or the toolbar). Once per section per run:
   - Keep a run-state key `map_intro_sections` (the section indices already introduced), saved with the run, so
     Save & Quit and resume never replays it.
   - A run saved before this change has no key. Treat every section up to and including its active section as already
     introduced.
   - The intro covers the active section only. Viewing an older section through the tabs never plays it.
2. **Sequence, normal motion.** Times are from the moment the map's open fade starts:

   | t (s) | what happens |
   |---|---|
   | 0.00 | The map opens as today, at today's opening view (the start room in view). Map input is locked. |
   | 0.15 → 0.60 | The banner fades in and rises 8 px (the between-sections text timing: 0.45 s, 8 px). |
   | 0.60 → 1.30 | The banner holds. The view doesn't move. |
   | 1.30 → 1.60 | The banner fades out (0.30 s). |
   | 1.30 → 2.60 | The view pans to the dragon view (1.30 s, sine ease in-out). |
   | 2.60 → 3.30 | It holds on the dragon (0.70 s). |
   | 3.30 → 4.20 | It pans back to today's opening view (0.90 s, sine ease in-out). |
   | 4.20 | The intro ends. Input unlocks; focus, hints and tutorial callouts appear as they do today on open. |

   - **Dragon view.** The scroll that puts the section's boss node centre at the horizontal centre of the map field,
     clamped to the scroll range.
   - **The pan** drives the panel's own scroll path (`_apply_scroll`), so the parallax backdrop, fog and edge cues move
     exactly as when the player scrolls. Nothing else on the map animates or changes.
3. **Banner.** It matches the between-sections card's text exactly:
   - an eyebrow `SECTION <numeral>` (that card's eyebrow style: 24 px, `Palette.GOLD_BRIGHT`);
   - over the section's `title` (display font, 64 px, `Palette.TEXT`);
   - the same shadow, and that card's dark text band behind the text, spanning the screen width at the banner's height.
   - Centred horizontally on the screen, and vertically on the map field (the area below the header).
   - It ignores the mouse. The map header keeps showing as today.
4. **After a between-sections card** (Section II on; never in the demo), the card has just shown the name. Skip the
   banner and pan at once: pan out 0.40 → 1.70, hold 1.70 → 2.40, pan back 2.40 → 3.30, then unlock.
5. **Skip.** From t 0.40, any mouse button press (wheel included), key press or controller button press ends the intro:
   - the banner fades out over 0.12 s (the between-sections skip crossfade);
   - the view snaps to today's opening view;
   - input unlocks at once.

   The skipping press does nothing else: no room is chosen, the map doesn't close, it doesn't scroll. Before t 0.40,
   presses are swallowed, so the click that closes his last line can't skip it. Mouse motion and stick motion never
   skip. While locked, rooms show no hover or focus state and no tooltip.
6. **Reduced motion.** No pan and no rise:
   - the banner fades in over 0.12 s, holds until 1.30 and fades out over 0.12 s;
   - the view cuts to the dragon view at 1.40, holds 1.00 s, and cuts back at 2.40, where the intro ends.

   After a between-sections card: cut at 0.40, hold 1.00 s, cut back. Skip works the same way.
7. **Analytics (additive).** One event `section_map_intro` when the intro ends, with:
   - `section_index`;
   - `skipped` (bool);
   - `elapsed_seconds` (rounded to 0.01);
   - `reduced_motion` (bool);
   - `after_transition` (bool).

   Local-first, append-only JSONL, documented in `spec/analytics.md`.
8. **No new sound**, no new art and no change to the map's open fade or its open sound.

## Requirements
1. Implement decisions 1-8.
2. **Save test (allowed: saves).** Cover `map_intro_sections`: a fresh run's default, round-trip through Save & Quit and
   resume, and an old save without the key (no replay). Extend an existing save/run-state test; no new permanent test
   file unless none fits.
3. `python3 tests/test_ui_identity_lint.py` passes and no count rises. No Windows typed-array hazards: the key is
   assigned through a typed helper.

## Proof
- **Headless (task runner `--task-id fim-02`):**
  - `FIM02 TIMELINE normal end=4.20 pan_out=1.30-2.60 hold=2.60-3.30 pan_back=3.30-4.20 PASS`;
  - `FIM02 TIMELINE after_transition end=3.30 PASS`;
  - `FIM02 TIMELINE reduced end=2.40 cuts=2 PASS`;
  - `FIM02 SKIP at=1.00 consumed=true view=opening unlocked=true PASS`;
  - `FIM02 SKIP early_press_swallowed=true PASS`;
  - `FIM02 ONCE section=0 second_open_plays=false resume_plays=false old_save_plays=false PASS`;
  - `FIM02 DRAGON_VIEW boss_screen_x=<n> field_centre_x=<n> clamped=<bool> PASS`;
  - `FIM02 TRANSITION unchanged=true`;
  - `FIM02 PASS`.
- **Native for the director** (`tools/fim02/native.sh <worktree> <out dir>`; the director runs it): a fresh profile in
  its own user dir (never the owner's), real renderer, 1920×1080, 100% UI scale, `LABYRINTH_CEL_LOOK=all`, audio
  recorded. Inject input through the viewport only; never move the OS pointer. Each recording comes with a 10 fps
  frame strip sheet:
  - New Run → the Waypoint dialogue read through → the map opens → the whole intro, no input, held 1 s past the end;
  - the same, skipped by a click at about 1.0 s;
  - the same with reduced motion on;
  - a Section II open after its between-sections card (any fixture that reaches it), so the no-banner pan shows;
  - stills: the banner at full opacity, the dragon hold, and the final view, beside `codex/release`'s first map frame.
- **Focused tests:** the section map flow probe, the section map probe, the run-state save tests you touch, the UI
  identity lint and the Python default group. No full suite.
- **Report:** `tools/fim02/result.md` with every proof line, the exact native command, the files changed and any
  `TODO_DESIGN_*`. Don't commit.

## Out of scope
- A label for the dragon on the map, room tooltips, the legend, the header.
- The between-sections card itself.
- The Emaciated Man's lines and the tutorial cards (fim-01).
