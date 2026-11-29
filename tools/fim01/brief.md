# fim-01: the Emaciated Man's first meeting, and his voice on every tutorial lesson

## Header
- **Why:** the owner approved the first-impression plan's pieces A and B on 2026-11-28 (chat). A brand-new player lands in
  the Waypoint and he says "You're back... so soon", which makes no sense on a first run. Then a dry tutorial follows,
  with no premise and no voice. Two real demo players quit inside the tutorial. A gives him a first meeting that
  says who you are to him, where you are, what the goal is and what happens when you die. B puts his voice on every
  lesson card. Rules text stays word for word.
- **Worktree:** `/Users/borgerding/workspace/Labyrinth.worktrees/fim-01`, branch `codex/fim-01`, based on
  `codex/release` `0f0f74df9`.
- **Owned:**
  - `scripts/dialogue_engine.gd` (`_emaciated_man_dialogue` only);
  - `scripts/progression_store.gd` (the new first-meeting key: default, load migration and the mark function);
  - `scripts/run_scene.gd`, only a `_maybe_mark_emaciated_first_meeting_seen()` beside
    `_maybe_mark_emaciated_awakening_seen()` and the one call site that runs it;
  - `scripts/contextual_combat_tutorial.gd` (a new `voice` key in `AUTHORED_PHASES` only);
  - `scripts/contextual_combat_prompt.gd` (the heading row);
  - new `tools/fim01/`.
  - fim-02 runs at the same time and owns the section map intro (`section_map_panel.gd`, `start_room_map_flow.gd`,
    new map-intro script). Don't touch those files.
- **Hands off:**
  - every other line he says (the "You're back" lines, the awakening and the Umbra warning stay byte-identical);
  - every `title`, `kicker`, `pointer_text`, `controller_text`, `map_*_text`, `continue_text` and `action_label` value in
    both phase tables;
  - lesson order, gating, spotlights, card placement rules and the Skip button;
  - the legacy `PHASES` table and `PHASE_UMBRA`;
  - the dialogue box renderer and its timing;
  - the section map;
  - analytics events (if any event logs a lesson `title`, it keeps logging the title);
  - sounds, art and rules.
- **Read first:** `AGENTS.md`; `spec/visual_design_system.md`; `spec/ui_identity_gate.md`; `spec/card_text_style.md`
  (no rules text changes here; it explains why the instruction lines stay); the files above;
  `tests/contextual_combat_tutorial_test.gd`, `tests/guided_combat_tutorial_integration_test.gd`,
  `tests/contextual_combat_tutorial_probe.gd`.
- **Risk tier:** medium (the first two minutes every new player sees; saved profile data).

## Decisions

### A. First meeting (dialogue)
1. **When it plays.** On a profile that hasn't met him yet, the Waypoint's automatic room dialogue is the first meeting
   instead of the "You're back" lines. Check it after the two existing due checks (awakening, Umbra warning) and
   before the default lines.
   - "Met him" is a new progression key, `emaciated_first_meeting_seen` (bool, default `false`).
   - It is set only when the player has read the final line, the same rule `_maybe_mark_emaciated_awakening_seen()`
     uses. Closing or interrupting early means he says it again next time.
   - Save it the same way the awakening mark is saved (`save_data`, copy into the run's progression,
     `_persist_committed_boundary("emaciated_first_meeting_seen")`).
2. **Existing profiles.** A profile saved before this change has no key. When it loads, treat the key as `true` if
   `run_counter > 0`, otherwise `false`. A player who has already started a run never hears "Another one".
3. **The lines**, in this order, as one dialogue with id `emaciated_first_meeting` and `marks_emaciated_first_meeting_seen: true`. Each line has
   `text` and, where it says "his", a `bbcode` copy with `[i]his[/i]`, exactly like the Umbra warning:

   | # | text |
   |---|---|
   | 1 | `Hehehe. Another one, fallen into his Labyrinth.` |
   | 2 | `Everything down here is his making. All of it is hungry.` |
   | 3 | `Every road ends at one of his dragons. Get past them, and you might escape his shadow.` |
   | 4 | `When you fall, you'll wake right here. I'll be waiting.` |
   | 5 | `Go on. Choose your road.` |

   - Speaker, accent, portrait, typewriter speed, hints and input are as for his other dialogues.
   - Closing the dialogue after line 5 opens the section map through the existing flow (no change there).
4. **Later runs** hear the existing "You're back" lines, unchanged.

### B. His voice on the lesson cards
5. **Data.** Add a `voice` string to these `AUTHORED_PHASES` entries. No other key changes:

   | phase | voice |
   |---|---|
   | `PHASE_SELECT_PLAYER`, `PHASE_CHOOSE_MOVE` | `Stand still down here and something eats you.` |
   | `PHASE_FLOOR_LOOT` | `Grab it quick. Nothing down here lasts.` |
   | `PHASE_INSPECT_ENEMY`, `PHASE_CONFIRM_INTENT` | `His creatures are dull. They show you what they'll do.` |
   | `PHASE_CARD_PLAYS` | `Count your plays. The careless don't last.` |
   | `PHASE_SELECT_CARD_FOR_CANCEL`, `PHASE_CANCEL_CARD` | `Nothing's spent until you commit. Think first.` |
   | `PHASE_SELECT_FIRST_CARD`, `PHASE_SELECT_FIRST_TARGET`, `PHASE_FINISH_FIRST_CARD` | `Now hurt it.` |
   | `PHASE_FIRST_PLAY` | `It felt that. Don't stop now.` |
   | `PHASE_SELECT_KILL_CARD`, `PHASE_SELECT_KILL_TARGET`, `PHASE_FINISH_KILL_CARD` | `It's wounded. Finish it.` |
   | `PHASE_KILL_REFUND` | `Death gives something back. Remember that.` |
   | `PHASE_SELECT_REFUND_CARD`, `PHASE_FINISH_REFUND_CARD` | `Cover yourself. The other one is hungry.` |
   | `PHASE_TURN_CLOCK` | `Time is the only coin down here. Spend less, act sooner.` |
   | `PHASE_PASS_TURN` | `Waiting costs Time too. Everything does.` |
   | `PHASE_CORE_COMPLETE` | `Not a scratch. Now end it.` |
   | `PHASE_CHOOSE_REWARD` | `Take what the dead leave behind.` |
   | `PHASE_CHOOSE_PATH` | `Every road ends at a dragon. Pick one.` |
   | `PHASE_COMPLETE` | `Hehehe. Not bad. Let's see how long it lasts.` |

   - `phase_definition()` carries `voice` through, including the `legacy_starter` and `map_open` variants.
   - Any phase without `voice` (`PHASE_UMBRA`, anything legacy) renders exactly as today.
6. **The heading row on a voiced card** (`GuidedActionCallout`):
   - **Portrait.** His painted bust replaces the lesson icon. The lesson icon is not shown on voiced cards.
     - Frame: 60×60, the existing `_icon_style()` panel.
     - Picture: `PortraitPaint.portrait(Data.npc_def("emaciated_man"), …)["bust"]`, the same bust the dialogue box
       paints, scaled to cover the frame with its aspect kept. Centre it on the bust's `portrait_bust.center_x` and
       anchor it to the top, so his hooded head and the top of his shoulders fill the frame.
     - Linear filtering, as in the dialogue box. No halo, no rim and no new frame art.
   - **Kicker.** Unchanged (caption role, `efbd66`), above his line.
   - **His line** takes the title's place, with the title's role, colours and outline (`ROLE_SECTION`, `fff0d2`, outline
     `21150f` size 2).
     - It wraps (`AUTOWRAP_WORD_SMART`) and never widens the card. The card keeps today's width rule: the 430 minimum
       unless the footer or progress row needs more.
     - At most 2 lines at 1920×1080, 100% UI scale. If any line needs 3, stop and report it
       (`TODO_DESIGN_voice_<phase>`); don't shrink the font.
     - No quotation marks, no speaker name, no typewriter: the line is there when the card appears.
   - Everything else on the card stays exactly as today: the progress row, instruction, feedback line, footer,
     buttons, spotlights, pulse and placement. The heading row may grow to fit the portrait or two lines, and the card
     grows by that amount only.
7. **Accessibility and input.** The line is plain text in a `Label`, so screen-size and UI-scale settings treat it like
   the old title. Controller and keyboard paths are unchanged.

## Requirements
1. Implement A and B as above.
2. **Save test (allowed: saves).** Cover the progression key:
   - a fresh profile starts `false`;
   - an old profile with no key loads `true` when `run_counter > 0` and `false` when it is 0;
   - the mark persists across a save/load;
   - reading the last line marks it, and closing early doesn't.
   Extend an existing progression or dialogue test file; no new permanent test file unless none fits.
3. `python3 tests/test_ui_identity_lint.py` passes and no count rises (the portrait uses the existing icon frame style;
   no colour literals beyond the title's existing ones). No Windows typed-array hazards.

## Proof
- **Headless (task runner `--task-id fim-01`):**
  - `FIM01 DIALOGUE first_run=emaciated_first_meeting later_run=<default id> old_profile_run_counter3=<default id> PASS`.
  - `FIM01 VOICE phases=<n voiced> wrapped_max_lines=<n> widest_card_px=<n> PASS`.
  - `FIM01 RULES_TEXT unchanged=true` (every pointer/controller/map/continue/action/title value byte-identical to
    `codex/release`).
  - `FIM01 PASS`.
- **Native for the director** (`tools/fim01/native.sh <worktree> <out dir>`; the director runs it): a fresh profile in
  its own user dir (never the owner's profile), real renderer, 1920×1080, 100% UI scale, `LABYRINTH_CEL_LOOK=all`,
  audio recorded. Inject input through the viewport only; never move the OS pointer.
  - **One continuous recording with audio:** main menu → New Run → all five first-meeting lines (read at a human pace:
    about 1.5 s after each line completes) → the map opens → the first room → the whole guided fight with every
    lesson card → reward → path → Tutorial Complete.
    - The script must run unchanged on a worktree that also has fim-02's map intro: wait for the map to accept input
      instead of clicking at a fixed time.
  - **Stills:**
    - every voiced card at 1×;
    - a 3× crop of the heading row for `PHASE_SELECT_PLAYER`, `PHASE_TURN_CLOCK` and `PHASE_COMPLETE`;
    - the same three cards on `codex/release` for comparison;
    - each of the five dialogue lines once fully revealed.
  - **Second run on the same profile:** start a new run and capture his first line ("You're back").
  - Write a contact sheet of all voiced cards to the output folder.
- **Focused tests:** the tutorial test, the guided tutorial integration test, the tutorial probe, the dialogue input test,
  the progression tests you touch, the UI identity lint and the Python default group. No full suite.
- **Report:** `tools/fim01/result.md` with every proof line, the per-phase wrapped line count and card size, the exact
  native command, the files changed and any `TODO_DESIGN_*`. Don't commit.

## Out of scope
- C (staged final kill), D (cold open), E (smaller seams), and the map intro (fim-02).
- Any change to rules text, lesson order or tutorial length.
- New art, new sounds, a speaker name on the card, typewriter on the card.
