# fel-72 · Enemy impact ground

[Round 2 review follow-up](#round-2-review-follow-up) records the dissolve, strike cue, and fallback fixes. The [round 1 follow-up](#round-1-review-follow-up) records the earlier callback fixes and the director's capture instructions.

## 1. Ground at contact

Release, `8fb053701420993454a55e61a523ce19255d6e1b`, assigns the landed Lob Slag snapshot at contact and then substitutes the before-impact surface map at [Slag Mortar cutout playback](../../assets/units/slag_mortar_cutout/actions.gd#L38). It restores the landed map after the animation loop on line 54. The fallback had the same hold at `scripts/enemy_mechanics/lob_view.gd:299–308` on release. The eruption's reservation and contact submission already occur at the right time. The hold is separate from `CombatPacing.overlap_surface`.

Icefall has a different cause. The Seer cutout merges the landed snapshot into the same dictionary at [Seer cutout playback](../../assets/units/hoarfrost_seer_cutout/actions.gd#L46) and calls the board with its stable-reference flag on line 60. The board skips its comparison for this combination at [board submission](../../scripts/combat_board_view.gd#L3491) and consequently skips the surface field refresh at [pixel ground sync](../../scripts/combat_board_view.gd#L4148). The next untrusted submission finally updates the field. The Seer already uses its landed snapshot for contact damage.

[Enemy landing submission](../../scripts/board_surface_impact_presentation.gd#L26) publishes the resolved Lob ground and validates the first Icefall puff at their existing contact markers. [Fallback Lob playback](../../scripts/enemy_mechanics/lob_view.gd#L299) keeps the surface it applied at splash contact. Both use the existing resting material and idle renderer immediately. Outgoing surface events use the existing break fade. The pixel floor retains the old tile's approved material and connected edges beneath the new field until the break expires. Reduced Motion takes the same contact submission and shows the landed field immediately.

## 2. Paths

`check.gd` installs the real RunScene, feeds it production resolver steps and samples the submitted board surface field and its visible floor canvas. The table's result compares every newly surfaced tile from the contact marker or resolved state boundary through the end of playback. Guardian cases commit the catalog intent through the production intent planner. Death cases use lethal Quick Stab against a one-HP specimen.

| Enemy | Intent or trigger | How the fixture reaches it | Ground | Release → branch |
| --- | --- | --- | --- | --- |
| Slag Mortar | Lob Slag, `slag_lands` | Resolve Lob Slag aim, then the marked landing. One arm starts with Ice. Normal and Reduced Motion. | Fire | Gap → pass |
| Hoarfrost Seer | Icefall, `icefall_land` | Resolve the mark, then the landing. Normal and Reduced Motion. | Ice | Gap → pass |
| Cinder Ooze | Smolder Slide / Cinder Bloom | Resolve catalog melee and area intents at close range. | Fire | Already correct |
| Cinder Droplet | Spatter | Resolve catalog melee at close range. | Fire | Already correct |
| Bile Bloomer | Bile Burst / Spore Mark | Resolve catalog area and ranged intents. | Rubble | Already correct |
| Frostglass Lancer | Glass Lunge | Resolve the catalog area intent. | Ice | Already correct |
| Tharokh | Bedrock Breath | Commit the lane and resolve its area impact. | Rubble | Already correct |
| Vyraketh | Kindle Ground / Cinder Maw | Commit marks and resolve the utility / damaging mark casts. | Fire | Already correct |
| Iskaldra | Whiteout Lance | Commit and resolve the area intent. | Ice | Already correct |
| Zekarion | Skybreak / Storm Claw | Resolve the sky strike and ranged intent. | Electrified | Already correct |
| Lightning Wisp | Static Lash | Resolve the separate ground placement after the bolt. | Electrified | Already correct |
| Ashen Reaver | Raking Flame / Hooked Sweep / Executioner's Fall | Commit and resolve ground cast, area sweep and ranged line. | Fire | Already correct |
| Rimejaw | Rime Trail / Harrowing Pounce | Resolve the movement trail at the movement boundary and the melee rider at impact. | Ice | Already correct |
| Storm Cantor | Lay the Choir | Commit and resolve the connector ground cast. | Electrified | Already correct |
| Rime Spitter | Needle | Commit and resolve the ranged action's terminal tile. | Ice | Already correct |
| Bell Tender | Connector | Commit and resolve the connector ground cast. | Electrified | Already correct |
| Arc Thrall | Arc Bolt | Resolve the ranged intent. | Electrified | Already correct |
| Burrow Grub | Erupt | Resolve Burrow then Erupt with the hero on and off the mark to cover the throw and stationary landing. | Rubble | Already correct |
| Ember Tick / Ember Hoarder | Death Burst | Kill each with Quick Stab and sample the Burst at its own contact. | Fire | Already correct |
| Stoneback Mite | Death surface | Kill with Quick Stab and check the death tile. | Rubble | Already correct |
| Cinder Ooze | Split | Kill with Quick Stab and check the resolver's spawn and surface counts. | Two Cinder Droplets, zero new surfaces | Already correct |

The catalog sweep includes top-level `surface`, `terminal_surface`, `trail_surface`, `death_burst`, `death_surface` and `death_spawn` definitions. Attack `surface_bonus` and intent `surface_fuel` entries check or consume existing ground. Ember Tick's Scuttle hit and Ember Hoarder's Kindle and Scurry create no ground. Cinder Ooze's Slag Shell consumes its chosen fuel. Terrain destruction and traps retain their own existing surface resolution and feedback, separate from an authored enemy surface rider.

## 3–5. Preservation, pale tile, and compatibility

- Lob and Icefall reuse the existing eruption and strike clocks, art, scale and cue ownership. Number, hit-reaction, danger-ring and enemy settle scheduling remain on their original paths. The full-frame Kindle comparison and native timing inspection are part of the director command below.
- The 18 Kindle Fire-placement submissions matched at SHA-256 `77baeb67438466412f3554acb7dd8165f9ff1ff3ad365463d8fd2df5babfe18e`. The headless signature includes the ground field, event payload and authored progress. Native framebuffer equality is pending.
- The pale tile is the selected hero tile overlay. Enemy animation submissions select the hero's position. The board paints it with the gold-tinted `SELECT_HIGHLIGHT` polygon at [tile overlay draw](../../scripts/combat_board_view.gd#L8792). It shows through the exposed base floor during the old gap.
- The patch uses approved assets, typed arrays and existing combat snapshots. Combat rules, outcomes, analytics, saves and sounds are outside the changed path. No tests or owner-supplied data were edited.
- The regular ground field moves earlier. The landing-only check uses the existing effect sample. Replacements can add one bounded CanvasGroup compositing pass for the outgoing pixel floor, covering only affected old tiles. It lasts until the existing fade endpoint, 55% of the 0.36 s presentation beat, or about 0.198 s in the animation clock. Ordinary placement and Reduced Motion add zero passes. The mask is built once at contact. Subsequent samples update the group's alpha until release.

## Files changed

- `scripts/run_scene.gd` wires the marked landing handoff into enemy-step submission.
- `scripts/board_surface_impact_presentation.gd` submits the resolved ground and owns the outgoing break.
- `scripts/enemy_mechanics/lob_view.gd` removes the fallback hold.
- `scripts/board_surface_presentation.gd` retains and clips an outgoing pixel floor for the break.
- `tools/fel72/check.gd`, `focused_suites.gd`, `clip.gd`, `capture.sh`, `capture.py`, `proof_contract.json` and this report provide the checks and native proof kit.

## Proof for the design owner

From a display-enabled macOS session with Godot and FFmpeg on PATH, use the following command. The output directory must be empty. The script uses the visual probe runner for both fire recordings, a branch Icefall recording and the paired Kindle framebuffer comparison.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-72 && tools/fel72/capture.sh /Users/borgerding/workspace/Labyrinth.worktrees/release /private/tmp/labyrinth_codex/fel72-native
```

Expected output under `/private/tmp/labyrinth_codex/fel72-native`:

- `release-lob/{fight.mp4,contact_strip.png}`, `branch-lob/{fight.mp4,contact_strip.png}` and `branch-icefall/{fight.mp4,contact_strip.png}`. The strip uses that run's own contact frame, 20 fps, −0.15 to +1.0 s and six columns.
- `{release,branch}-hero/hero.png` and `godot.log` in each run directory. The runner checks 1920×1080. The script compares 18 full-frame Kindle SHA-256 samples between the two worktrees.
- `runner.json` and native logs retain verification status for each recording. The source fire recording's prior native runner result was rejected with a freed-instance error at `board_occlusion_sources.gd:586` in round three. The kit preserves contact clips and logs when the runner returns a rejection, and propagates the rejection in its final exit status.

No windowed command ran in the sandbox. The two recipes were traced from Continue and Pass headlessly. The logs record Lob Slag contact at process frame 1465 and Icefall at process frame 736 in those runs. The existing recording was used for an FFmpeg strip syntax check, which yielded 1800×856 at `/private/tmp/labyrinth_codex/fel72-evidence-strip-test.png`.

## Chosen defaults

- The headless board uses the existing 11×11 En02 test fixture. Probe coordinates use hero (5,5), near enemy (5,4), distant enemy (5,2), and replacement Ice at (4,5). The dodged Erupt offsets the hero two tiles. The death fixture starts with 1 HP. Kindle is the hero Fire witness.
- The check uses the repository's fixed 60 Hz presentation test clock and a 1920×1080 viewport. Native recording uses the director's 60 fps movie clock, 0.8 s lead/tail and 30-frame between-round idle threshold. It allows 25 s of frames per round and uses the director's 280 s visual-runner timeout.
- The Icefall recipe uses seed 83 in Iskaldra, Hoarfrost Seer at (3,2), and the hero at (3,5), with Icefall selected for the first enemy intent. Its crop is centred from the recorded contact tile. The fire recipe, crop and sampling interval come from the brief.

## TODO_DESIGN

None.

## Lob Slag centre-tile trace

Recorded with Godot's 60 fps fixed delta and the test presentation clock. This table reports the active eruption stamp's atlas cell and the drawn ground field's presence and opacity on the hero's centre tile. Frame zero is the landing contact submission. The first eruption stamp is visible on the following sampled process frame, with identical eruption samples in both runs. Release first submits Fire at frame +38, after 38 consecutive missing centre-tile samples. The branch retains Fire through the entire sampled post-contact period. These are headless render submissions rather than framebuffer readbacks.

| Frame | Time from contact (s) | Release eruption | Release Fire drawn / alpha | Branch eruption | Branch Fire drawn / alpha |
| ---: | ---: | --- | --- | --- | --- |
| -14 | -0.2333 | none | false / 0.0 | none | false / 0.0 |
| -13 | -0.2167 | none | false / 0.0 | none | false / 0.0 |
| -12 | -0.2000 | none | false / 0.0 | none | false / 0.0 |
| -11 | -0.1833 | none | false / 0.0 | none | false / 0.0 |
| -10 | -0.1667 | none | false / 0.0 | none | false / 0.0 |
| -9 | -0.1500 | none | false / 0.0 | none | false / 0.0 |
| -8 | -0.1333 | none | false / 0.0 | none | false / 0.0 |
| -7 | -0.1167 | none | false / 0.0 | none | false / 0.0 |
| -6 | -0.1000 | none | false / 0.0 | none | false / 0.0 |
| -5 | -0.0833 | none | false / 0.0 | none | false / 0.0 |
| -4 | -0.0667 | none | false / 0.0 | none | false / 0.0 |
| -3 | -0.0500 | none | false / 0.0 | none | false / 0.0 |
| -2 | -0.0333 | none | false / 0.0 | none | false / 0.0 |
| -1 | -0.0167 | none | false / 0.0 | none | false / 0.0 |
| +0 | +0.0000 | none | false / 0.0 | none | true / 1.0 |
| +1 | +0.0167 | atlas_cell_0 | false / 0.0 | atlas_cell_0 | true / 1.0 |
| +2 | +0.0333 | atlas_cell_0 | false / 0.0 | atlas_cell_0 | true / 1.0 |
| +3 | +0.0500 | atlas_cell_0 | false / 0.0 | atlas_cell_0 | true / 1.0 |
| +4 | +0.0667 | atlas_cell_0 | false / 0.0 | atlas_cell_0 | true / 1.0 |
| +5 | +0.0833 | atlas_cell_0 | false / 0.0 | atlas_cell_0 | true / 1.0 |
| +6 | +0.1000 | atlas_cell_0 | false / 0.0 | atlas_cell_0 | true / 1.0 |
| +7 | +0.1167 | atlas_cell_0 | false / 0.0 | atlas_cell_0 | true / 1.0 |
| +8 | +0.1333 | atlas_cell_0 | false / 0.0 | atlas_cell_0 | true / 1.0 |
| +9 | +0.1500 | atlas_cell_1 | false / 0.0 | atlas_cell_1 | true / 1.0 |
| +10 | +0.1667 | atlas_cell_1 | false / 0.0 | atlas_cell_1 | true / 1.0 |
| +11 | +0.1833 | atlas_cell_1 | false / 0.0 | atlas_cell_1 | true / 1.0 |
| +12 | +0.2000 | atlas_cell_2 | false / 0.0 | atlas_cell_2 | true / 1.0 |
| +13 | +0.2167 | atlas_cell_2 | false / 0.0 | atlas_cell_2 | true / 1.0 |
| +14 | +0.2333 | atlas_cell_3 | false / 0.0 | atlas_cell_3 | true / 1.0 |
| +15 | +0.2500 | atlas_cell_3 | false / 0.0 | atlas_cell_3 | true / 1.0 |
| +16 | +0.2667 | atlas_cell_3 | false / 0.0 | atlas_cell_3 | true / 1.0 |
| +17 | +0.2833 | atlas_cell_4 | false / 0.0 | atlas_cell_4 | true / 1.0 |
| +18 | +0.3000 | atlas_cell_4 | false / 0.0 | atlas_cell_4 | true / 1.0 |
| +19 | +0.3167 | atlas_cell_5 | false / 0.0 | atlas_cell_5 | true / 1.0 |
| +20 | +0.3333 | atlas_cell_5 | false / 0.0 | atlas_cell_5 | true / 1.0 |
| +21 | +0.3500 | atlas_cell_5 | false / 0.0 | atlas_cell_5 | true / 1.0 |
| +22 | +0.3667 | atlas_cell_6 | false / 0.0 | atlas_cell_6 | true / 1.0 |
| +23 | +0.3833 | atlas_cell_6 | false / 0.0 | atlas_cell_6 | true / 1.0 |
| +24 | +0.4000 | atlas_cell_7 | false / 0.0 | atlas_cell_7 | true / 1.0 |
| +25 | +0.4167 | atlas_cell_7 | false / 0.0 | atlas_cell_7 | true / 1.0 |
| +26 | +0.4333 | atlas_cell_7 | false / 0.0 | atlas_cell_7 | true / 1.0 |
| +27 | +0.4500 | atlas_cell_8 | false / 0.0 | atlas_cell_8 | true / 1.0 |
| +28 | +0.4667 | atlas_cell_8 | false / 0.0 | atlas_cell_8 | true / 1.0 |
| +29 | +0.4833 | atlas_cell_9 | false / 0.0 | atlas_cell_9 | true / 1.0 |
| +30 | +0.5000 | atlas_cell_9 | false / 0.0 | atlas_cell_9 | true / 1.0 |
| +31 | +0.5167 | atlas_cell_9 | false / 0.0 | atlas_cell_9 | true / 1.0 |
| +32 | +0.5333 | atlas_cell_10 | false / 0.0 | atlas_cell_10 | true / 1.0 |
| +33 | +0.5500 | atlas_cell_10 | false / 0.0 | atlas_cell_10 | true / 1.0 |
| +34 | +0.5667 | atlas_cell_11 | false / 0.0 | atlas_cell_11 | true / 1.0 |
| +35 | +0.5833 | atlas_cell_11 | false / 0.0 | atlas_cell_11 | true / 1.0 |
| +36 | +0.6000 | atlas_cell_11 | false / 0.0 | atlas_cell_11 | true / 1.0 |
| +37 | +0.6167 | atlas_cell_12 | false / 0.0 | atlas_cell_12 | true / 1.0 |
| +38 | +0.6333 | atlas_cell_12 | true / 1.0 | atlas_cell_12 | true / 1.0 |
| +39 | +0.6500 | none | true / 1.0 | none | true / 1.0 |
| +40 | +0.6667 | none | true / 1.0 | none | true / 1.0 |
| +41 | +0.6833 | none | true / 1.0 | none | true / 1.0 |
| +42 | +0.7000 | none | true / 1.0 | none | true / 1.0 |
| +43 | +0.7167 | none | true / 1.0 | none | true / 1.0 |

## Exact check output

The baseline command reads the separate release worktree through the task runner. It exits 1 because the new assertions expose the known gap and the absent outgoing fade. The branch exits 0. Raw logs live under `/private/tmp/labyrinth_codex`.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-72 && python3 tools/godot_task_runner.py --task-id fel-72 --stream -- godot --headless --path ../release --max-fps 60 --script "$PWD/tools/fel72/check.gd" -- --baseline
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-72 && python3 tools/godot_task_runner.py --task-id fel-72 --stream -- godot --headless --path . --fixed-fps 60 --max-fps 60 --script tools/fel72/check.gd
```

The fixed-delta trace repeats the marked landing cases with `--fixed-fps 60` among the engine arguments and `--lob-only` among the script arguments.

### Release

```text
FEL72 FAIL slag_mortar/slag_lands tiles=5 frames=44 missing=38 first_missing=0
FEL72 FAIL slag_mortar/slag_lands/replacement outgoing_ice_frames=0 final_alpha=0.0
FEL72 FAIL slag_mortar/slag_lands/reduced tiles=5 frames=20 missing=1 first_missing=0
FEL72 FAIL hoarfrost_seer/icefall_land tiles=3 frames=46 missing=40 first_missing=0
FEL72 FAIL hoarfrost_seer/icefall_land/reduced tiles=3 frames=20 missing=1 first_missing=0
FEL72 PASS cinder_ooze/smolder_slide tiles=1 frames=43 missing=0 first_missing=-1
FEL72 PASS cinder_ooze/cinder_bloom tiles=4 frames=50 missing=0 first_missing=-1
FEL72 PASS cinder_droplet/spatter tiles=1 frames=37 missing=0 first_missing=-1
FEL72 PASS bile_bloomer/bile_burst tiles=12 frames=58 missing=0 first_missing=-1
FEL72 PASS bile_bloomer/spore_mark tiles=1 frames=49 missing=0 first_missing=-1
FEL72 PASS frostglass_lancer/glass_lunge tiles=3 frames=54 missing=0 first_missing=-1
FEL72 PASS tharokh/bedrock_breath tiles=8 frames=53 missing=0 first_missing=-1
FEL72 PASS vyraketh/kindle_ground tiles=7 frames=155 missing=0 first_missing=-1
FEL72 PASS vyraketh/cinder_maw tiles=7 frames=59 missing=0 first_missing=-1
FEL72 PASS iskaldra/whiteout_lance tiles=24 frames=61 missing=0 first_missing=-1
FEL72 PASS zekarion/skybreak tiles=9 frames=61 missing=0 first_missing=-1
FEL72 PASS zekarion/storm_claw tiles=1 frames=52 missing=0 first_missing=-1
FEL72 PASS lightning_wisp/static_lash tiles=1 frames=33 missing=0 first_missing=-1
FEL72 PASS ashen_reaver/raking_flame tiles=9 frames=59 missing=0 first_missing=-1
FEL72 PASS ashen_reaver/hooked_sweep tiles=6 frames=109 missing=0 first_missing=-1
FEL72 PASS ashen_reaver/executioners_fall tiles=4 frames=116 missing=0 first_missing=-1
FEL72 PASS rimejaw/rime_trail tiles=2 frames=72 missing=0 first_missing=-1
FEL72 PASS rimejaw/harrowing_pounce tiles=1 frames=39 missing=0 first_missing=-1
FEL72 PASS storm_cantor/lay_the_choir tiles=6 frames=61 missing=0 first_missing=-1
FEL72 PASS rime_spitter/needle tiles=1 frames=103 missing=0 first_missing=-1
FEL72 PASS bell_tender/connector tiles=2 frames=40 missing=0 first_missing=-1
FEL72 PASS arc_thrall/arc_bolt tiles=1 frames=55 missing=0 first_missing=-1
FEL72 PASS burrow_grub/erupt tiles=1 frames=126 missing=0 first_missing=-1
FEL72 PASS burrow_grub/erupt/dodged tiles=1 frames=110 missing=0 first_missing=-1
FEL72 PASS cinder_ooze/split summoned=2 new_surfaces=0
FEL72 PASS stoneback_mite/death_surface tiles=1 frames=94 missing=0 first_missing=-1
FEL72 PASS ember_tick/death_burst tiles=1 frames=62 missing=0 first_missing=-1
FEL72 PASS ember_hoarder/death_burst tiles=1 frames=61 missing=0 first_missing=-1
FEL72 HERO SUBMISSIONS samples=18 sha256=77baeb67438466412f3554acb7dd8165f9ff1ff3ad365463d8fd2df5babfe18e
FEL72 PASS hero/kindle digest=77baeb67438466412f3554acb7dd8165f9ff1ff3ad365463d8fd2df5babfe18e
FEL72 CHECK RESULT: FAIL failures=5 baseline=true
```

### Branch

```text
FEL72 PASS slag_mortar/slag_lands tiles=5 frames=44 missing=0 first_missing=-1
FEL72 PASS slag_mortar/slag_lands/replacement outgoing_ice_frames=21 final_alpha=0.0
FEL72 PASS slag_mortar/slag_lands/reduced tiles=5 frames=20 missing=0 first_missing=-1
FEL72 PASS hoarfrost_seer/icefall_land tiles=3 frames=46 missing=0 first_missing=-1
FEL72 PASS hoarfrost_seer/icefall_land/reduced tiles=3 frames=20 missing=0 first_missing=-1
FEL72 PASS cinder_ooze/smolder_slide tiles=1 frames=43 missing=0 first_missing=-1
FEL72 PASS cinder_ooze/cinder_bloom tiles=4 frames=50 missing=0 first_missing=-1
FEL72 PASS cinder_droplet/spatter tiles=1 frames=37 missing=0 first_missing=-1
FEL72 PASS bile_bloomer/bile_burst tiles=12 frames=58 missing=0 first_missing=-1
FEL72 PASS bile_bloomer/spore_mark tiles=1 frames=49 missing=0 first_missing=-1
FEL72 PASS frostglass_lancer/glass_lunge tiles=3 frames=54 missing=0 first_missing=-1
FEL72 PASS tharokh/bedrock_breath tiles=8 frames=53 missing=0 first_missing=-1
FEL72 PASS vyraketh/kindle_ground tiles=7 frames=155 missing=0 first_missing=-1
FEL72 PASS vyraketh/cinder_maw tiles=7 frames=60 missing=0 first_missing=-1
FEL72 PASS iskaldra/whiteout_lance tiles=24 frames=61 missing=0 first_missing=-1
FEL72 PASS zekarion/skybreak tiles=9 frames=61 missing=0 first_missing=-1
FEL72 PASS zekarion/storm_claw tiles=1 frames=52 missing=0 first_missing=-1
FEL72 PASS lightning_wisp/static_lash tiles=1 frames=33 missing=0 first_missing=-1
FEL72 PASS ashen_reaver/raking_flame tiles=9 frames=59 missing=0 first_missing=-1
FEL72 PASS ashen_reaver/hooked_sweep tiles=6 frames=2006 missing=0 first_missing=-1
FEL72 PASS ashen_reaver/executioners_fall tiles=4 frames=1987 missing=0 first_missing=-1
FEL72 PASS rimejaw/rime_trail tiles=2 frames=72 missing=0 first_missing=-1
FEL72 PASS rimejaw/harrowing_pounce tiles=1 frames=39 missing=0 first_missing=-1
FEL72 PASS storm_cantor/lay_the_choir tiles=6 frames=61 missing=0 first_missing=-1
FEL72 PASS rime_spitter/needle tiles=1 frames=1862 missing=0 first_missing=-1
FEL72 PASS bell_tender/connector tiles=2 frames=40 missing=0 first_missing=-1
FEL72 PASS arc_thrall/arc_bolt tiles=1 frames=55 missing=0 first_missing=-1
FEL72 PASS burrow_grub/erupt tiles=1 frames=1984 missing=0 first_missing=-1
FEL72 PASS burrow_grub/erupt/dodged tiles=1 frames=1923 missing=0 first_missing=-1
FEL72 PASS cinder_ooze/split summoned=2 new_surfaces=0
FEL72 PASS stoneback_mite/death_surface tiles=1 frames=94 missing=0 first_missing=-1
FEL72 PASS ember_tick/death_burst tiles=1 frames=61 missing=0 first_missing=-1
FEL72 PASS ember_hoarder/death_burst tiles=1 frames=61 missing=0 first_missing=-1
FEL72 HERO SUBMISSIONS samples=18 sha256=77baeb67438466412f3554acb7dd8165f9ff1ff3ad365463d8fd2df5babfe18e
FEL72 PASS hero/kindle digest=77baeb67438466412f3554acb7dd8165f9ff1ff3ad365463d8fd2df5babfe18e
FEL72 CHECK RESULT: PASS failures=0 baseline=false
```

## Focused tests

Each Godot invocation used `python3 tools/godot_task_runner.py --task-id fel-72 --stream -- godot`. Logs are in `/private/tmp/labyrinth_codex/fel72-focused/`. No existing assertion pinned the Lob or Icefall late-ground order. The full Godot and Python suites were outside this unit's proof scope.

Parser checks with `--headless --path . --check-only --script <file>` exited 0 for:

```text
PARSER scripts/run_scene.gd exit=0
PARSER scripts/enemy_mechanics/lob_view.gd exit=0
PARSER scripts/board_surface_presentation.gd exit=0
PARSER scripts/board_surface_impact_presentation.gd exit=0
PARSER tools/fel72/check.gd exit=0
PARSER tools/fel72/clip.gd exit=0
PARSER tools/fel72/focused_suites.gd exit=0
```

Observed focused results:

```text
ENC03 SLAG TEST: PASS (732 checks; 0 failures)
ENC03 CAPTION LIFECYCLE: PASS (shared non-lob caption; normal and Reduced Motion)
ENC03 LOB PROBE: PASS (5 states; 0 failures)
MRK01 MARKED TEST: PASS (69 checks, 0 failures)
EN04 ENEMIES PROBE CONTRACT: PASS (9 states, 1920x1080, UI scale 100%)
FEL72 FOCUSED board_surface: PASS failures=0
FEL72 FOCUSED surface_core_review: PASS failures=0
FEL72 FOCUSED enemy_surface_acceptance: PASS failures=0
FEL72 FOCUSED en02_enemies: PASS failures=0
FEL72 FOCUSED en04_enemies: PASS failures=0
COMBAT ACTION PACING SUITE: complete
COMBAT PACING REGRESSION SUITE: complete
FEL72 FOCUSED combat_pacing: PASS failures=0
BOARD SURFACE CONTENT SMOKE: cards=309 actions=473 intents=137 failures=0
BOARD_SURFACE_DATA_PASS checks=46788 cards=309 relics=112 equipment=72 enemies=44 active_skills=29
TEST RESULT: PASS board surface presentation
Surface parent review checks: PASS
SURFACE FEEDBACK UI TEST RESULT: PASS
Surface migration checks: PASS
TEST RESULT: PASS surface analytics batch and partial append recovery
ENEMY HURRY TEST RESULT: PASS
PASS: Rules text lint (15 existing hits)
VRB02 ENEMY ART PASS intents=137
FEL72 CAPTURE PYTHON SYNTAX: PASS
```

Fire and Icefall both printed `REAL FIGHT CAPTURE VALIDATION: PASS` through Continue and Pass in headless trace mode. These were fixture validations only.

Existing failures reproduced on both release and the branch:

```text
MRK01 MARKED PROBE CONTRACT: FAIL (9 combat states, Marked grimoire, 1920x1080, UI scale 100%; no PNGs)
COMBAT MOTION TIMING TEST RESULT: FAIL
error: command timed out after 300 seconds.
```

The Combat Motion Timing test reported existing aggregate reward, retained ground state and hero Ice overwrite failures. The timeout was in the broader Combat Feel integration, after `COMBAT FEEL SCOPES: clock/menu/drag/pause/director/card/end checked`. The isolated Combat Pacing Regression and Enemy Action Clock suites completed. These existing assertions were left in place.

## Open issues

Native Fire and Icefall captures, the outgoing material's native compositing, and the Kindle framebuffer comparison await a display-enabled run. All code and proof files remain uncommitted in `codex/fel-72`.

## Round 1 review follow-up

The director's native Lob Slag pair and branch Icefall strip confirmed contact ground on `d7bb2a641`. The original Kindle pair reported a native pixel mismatch at scattered atmosphere-mote pixels. The revised capture requires a display-enabled rerun.

1. **Lethal Lob Slag.** The cutout applies the existing resolver snapshot directly in its one-shot landing callback. It keeps that surface map through the tail. The outgoing fade starts at the same callback and samples the existing effect progress. It has no dependency on snapshot identity.
2. **Icefall across a hitch.** The Seer landing uses `_apply_animation_step` at contact. The existing step application requests validation before the same-reference state goes to the board. That request also reaches the clip's final sample when it carries no effect. The regression skips from the last fall sample straight to the final sample and reads the board's ground field on that submission.
3. **Ordinary render submissions.** The guard tests for `effect` before reading its dictionary. Ordinary submissions allocate no landing dictionaries or arrays. Break retention allocates once when an outgoing pixel floor is needed. The ordinary Lob Slag frame trace matches the previous branch on all 58 samples.
4. **Native Kindle proof.** The hero probe disables `CombatAtmosphere` motion on its private scene through the existing `set_motion_enabled` method. That hides and stops `AtmosphereMotes` while retaining `AtmosphereShade`. The proof hashes all 18 full 1920×1080 frames, with every board pixel included.
5. **Icefall capture.** Both capture arms use the same naturally clear Iskaldra seed 85 room, Seer at (2,6), and hero at (4,6), through the production Continue and Pass path. The Icefall route retains the generated floor rather than converting actor tiles to stone. The real board's projected blocker rectangles cleared the centre and four neighbours on both headless runs. The guard includes pillars, walls, doors and live terrain.

### Regression witnesses

The base run used a temporary project snapshot restored to `8fb053701` from the release project. The task runner used the same new witness scripts in the base, review and fixed runs. The base snapshot was removed after the test. Log copies are in `/private/tmp/labyrinth_codex`.

```text
8fb053701 base
FEL72 FAIL slag_mortar/slag_lands/lethal installs=1 validations=1 splash_samples=25 held_death=true full_ground=false
FEL72 FAIL hoarfrost_seer/icefall_land/hitch fall_seen=true final_without_effect=true last_samples=1 validations=0 full_ground=false
FEL72 CHECK RESULT: FAIL failures=2 baseline=true

d7bb2a641 review
FEL72 FAIL slag_mortar/slag_lands/lethal installs=26 validations=25 splash_samples=25 held_death=true full_ground=true
FEL72 FAIL hoarfrost_seer/icefall_land/hitch fall_seen=true final_without_effect=true last_samples=1 validations=0 full_ground=false
FEL72 CHECK RESULT: FAIL failures=2 baseline=false
```

### All cases on the fixed branch

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-72 && python3 tools/godot_task_runner.py --task-id fel-72 --stream -- godot --headless --path . --fixed-fps 60 --max-fps 60 --script tools/fel72/check.gd
```

```text
FEL72 PASS slag_mortar/slag_lands tiles=5 frames=44 missing=0 first_missing=-1
FEL72 PASS slag_mortar/slag_lands/replacement outgoing_ice_frames=21 final_alpha=0.0
FEL72 PASS slag_mortar/slag_lands/reduced tiles=5 frames=20 missing=0 first_missing=-1
FEL72 PASS hoarfrost_seer/icefall_land tiles=3 frames=46 missing=0 first_missing=-1
FEL72 PASS hoarfrost_seer/icefall_land/reduced tiles=3 frames=20 missing=0 first_missing=-1
FEL72 PASS slag_mortar/slag_lands/lethal installs=1 validations=1 splash_samples=25 held_death=true full_ground=true
FEL72 PASS hoarfrost_seer/icefall_land/hitch fall_seen=true final_without_effect=true last_samples=1 validations=1 full_ground=true
FEL72 PASS cinder_ooze/smolder_slide tiles=1 frames=43 missing=0 first_missing=-1
FEL72 PASS cinder_ooze/cinder_bloom tiles=4 frames=50 missing=0 first_missing=-1
FEL72 PASS cinder_droplet/spatter tiles=1 frames=37 missing=0 first_missing=-1
FEL72 PASS bile_bloomer/bile_burst tiles=12 frames=58 missing=0 first_missing=-1
FEL72 PASS bile_bloomer/spore_mark tiles=1 frames=49 missing=0 first_missing=-1
FEL72 PASS frostglass_lancer/glass_lunge tiles=3 frames=54 missing=0 first_missing=-1
FEL72 PASS tharokh/bedrock_breath tiles=8 frames=53 missing=0 first_missing=-1
FEL72 PASS vyraketh/kindle_ground tiles=7 frames=155 missing=0 first_missing=-1
FEL72 PASS vyraketh/cinder_maw tiles=7 frames=60 missing=0 first_missing=-1
FEL72 PASS iskaldra/whiteout_lance tiles=24 frames=61 missing=0 first_missing=-1
FEL72 PASS zekarion/skybreak tiles=9 frames=61 missing=0 first_missing=-1
FEL72 PASS zekarion/storm_claw tiles=1 frames=52 missing=0 first_missing=-1
FEL72 PASS lightning_wisp/static_lash tiles=1 frames=33 missing=0 first_missing=-1
FEL72 PASS ashen_reaver/raking_flame tiles=9 frames=59 missing=0 first_missing=-1
FEL72 PASS ashen_reaver/hooked_sweep tiles=6 frames=1682 missing=0 first_missing=-1
FEL72 PASS ashen_reaver/executioners_fall tiles=4 frames=1681 missing=0 first_missing=-1
FEL72 PASS rimejaw/rime_trail tiles=2 frames=72 missing=0 first_missing=-1
FEL72 PASS rimejaw/harrowing_pounce tiles=1 frames=39 missing=0 first_missing=-1
FEL72 PASS storm_cantor/lay_the_choir tiles=6 frames=61 missing=0 first_missing=-1
FEL72 PASS rime_spitter/needle tiles=1 frames=1514 missing=0 first_missing=-1
FEL72 PASS bell_tender/connector tiles=2 frames=40 missing=0 first_missing=-1
FEL72 PASS arc_thrall/arc_bolt tiles=1 frames=55 missing=0 first_missing=-1
FEL72 PASS burrow_grub/erupt tiles=1 frames=1129 missing=0 first_missing=-1
FEL72 PASS burrow_grub/erupt/dodged tiles=1 frames=1580 missing=0 first_missing=-1
FEL72 PASS cinder_ooze/split summoned=2 new_surfaces=0
FEL72 PASS stoneback_mite/death_surface tiles=1 frames=94 missing=0 first_missing=-1
FEL72 PASS ember_tick/death_burst tiles=1 frames=61 missing=0 first_missing=-1
FEL72 PASS ember_hoarder/death_burst tiles=1 frames=61 missing=0 first_missing=-1
FEL72 PASS hero/kindle atmosphere ambient_motes=hidden shade=visible
FEL72 HERO SUBMISSIONS samples=18 sha256=77baeb67438466412f3554acb7dd8165f9ff1ff3ad365463d8fd2df5babfe18e
FEL72 PASS hero/kindle digest=77baeb67438466412f3554acb7dd8165f9ff1ff3ad365463d8fd2df5babfe18e
FEL72 CHECK RESULT: PASS failures=0 baseline=false
```

### Focused verification

All Godot checks used the task runner with `--task-id fel-72`. The following direct parser checks used `--headless --path . --check-only --script <file>`.

```text
PARSER scripts/board_surface_impact_presentation.gd exit=0
PARSER scripts/run_scene.gd exit=0
PARSER scripts/enemy_mechanics/lob_view.gd exit=0
PARSER scripts/enemy_mechanics/icefall_view.gd exit=0
PARSER assets/units/slag_mortar_cutout/actions.gd exit=0
PARSER assets/units/hoarfrost_seer_cutout/actions.gd exit=0
PARSER tools/fel72/check.gd exit=0
PARSER tools/fel72/clip.gd exit=0
PARSER tools/fel72/landing_witness.gd exit=0
```

```text
TEST RESULT: PASS board surface presentation
ENC03 SLAG TEST: PASS (732 checks; 0 failures)
ENC03 CAPTION LIFECYCLE: PASS (shared non-lob caption; normal and Reduced Motion)
ENC03 LOB PROBE: PASS (5 states; 0 failures)
FEL72 FOCUSED board_surface: PASS failures=0
FEL72 FOCUSED surface_core_review: PASS failures=0
FEL72 FOCUSED enemy_surface_acceptance: PASS failures=0
FEL72 FOCUSED en02_enemies: PASS failures=0
FEL72 FOCUSED en04_enemies: PASS failures=0
FEL72 ICEFALL CLEARANCE: PASS centre=(4, 6) tiles=5 occluders=[]
REAL FIGHT CAPTURE VALIDATION: PASS
FEL72 CAPTURE PYTHON SYNTAX: PASS
FEL72 CAPTURE COMMAND LIST: PASS (6 arms; shared Icefall staging and hero digest)
```

The Icefall clearance and real-fight validation lines were observed on both worktrees. The Fire recipe also passed the branch's real-fight headless validation. No full suite ran.

### Proof for the design owner

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-72 && tools/fel72/capture.sh /Users/borgerding/workspace/Labyrinth.worktrees/release /private/tmp/labyrinth_codex/fel72-native-r1
```

The command records `release-lob`, `branch-lob`, `release-icefall`, `branch-icefall`, `release-hero` and `branch-hero` in that order. The four fight folders hold `fight.mp4`, `contact_strip.png`, `runner.json` and `godot.log`. The hero folders hold the first PNG, runner receipts and the 18-frame hash summaries. Native clearance and full-frame equality remain for the director to verify.

The code changes are in both cutout `actions.gd` files, `scripts/board_surface_impact_presentation.gd`, `scripts/run_scene.gd`, and the Lob and Icefall fallback views. The proof changes are in `tools/fel72/{check.gd,landing_witness.gd,clip.gd,capture.py,result.md}`. Chosen probe defaults are the one-HP Crawler on a Lob arm, the injected final Icefall sample, the clear seed 85 staging, and hidden atmosphere motes for the Kindle pair. There are no new `TODO_DESIGN` placeholders.

## Round 2 review follow-up

1. **Ground persists through Death Burst.** The dissolve keeps using the FIFO snapshots for the Burst's own ground and actor state. At dissolve setup it records the surface layers that differ between the final Burst snapshot and the settled action. The frame selector preserves those later changes on each dissolve frame, independently for elemental ground and Rubble. This also covers callers outside the marked attack views. The Lob regression kills an Ember Tick at the centre next to an Ice arm and separately verifies that the Burst's own centre Fire still follows its original dissolve timing. The Icefall regression kills an Ember Tick on the marked centre, replaces a Fire flank with Ice, and checks every new Ice tile through the dissolve.
2. **Skipped Icefall spear.** The Seer emits the existing puff on its first contact sample when playback skipped the puff window. The board's existing one-shot cue lands and expires. The witness retains production cue setup, sees a live falling stamp, then skips all authored submissions between the fall and final sample. It checks one puff, full Ice on that final submission, the landed stamp, and cleanup of both the cue and stamp.
3. **Fallback Lob.** The last arc sample commits the resolved state before it triggers the eruption. The fixture temporarily removes the Mortar adapter from its in-memory integration to exercise the production fallback and checks Fire under the first drawn eruption stamp.
4. **Godot UID.** The task runner's headless import exited 0 and generated `tools/fel72/landing_witness.gd.uid` with `uid://lr4leiwcswhu`. The sidecar is present beside the script. Git metadata is read-only in the implementation sandbox, so the design owner will include it in the commit.

The ordinary board submission path has zero added per-frame work. The ground comparison runs once per Death Burst dissolve. Only those frames apply the prepared layer changes. The Icefall and fallback Lob changes run inside their authored clips. The production Fire and Icefall capture path, command, and validation contract retain the round 1 setup.

### Comparison on `ea8c00849`

The same regression witnesses ran against the original production files in this worktree before the fixes. The Crawler lethal Lob witness still passed with one map install and one validation. The four new or extended cases reported:

```text
FEL72 FAIL hoarfrost_seer/icefall_land/hitch fall_seen=true falling_stamp=true last_samples=1 validations=1 full_ground=true puff_submissions=0 cue_landed=false landed_stamp=false cleared=false
FEL72 FAIL slag_mortar/slag_lands/burst tiles=4 frames=116 missing=68 dissolve_frames=68 dissolve_missing=68 burst_order=true
FEL72 FAIL hoarfrost_seer/icefall_land/burst tiles=3 frames=118 missing=68 dissolve_frames=68 dissolve_missing=68 burst_order=true
FEL72 FAIL slag_mortar/slag_lands/fallback first_eruption=atlas_cell_0 fallback_seen=true fire_under_eruption=false missing=5
FEL72 CHECK RESULT: FAIL failures=4 baseline=true
```

The raw baseline log is `/private/tmp/labyrinth_codex/fel72-r2-baseline-final-witness.log`.

### Verification of the fixes

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-72 && python3 tools/godot_task_runner.py --task-id fel-72 --stream -- godot --headless --path . --fixed-fps 60 --max-fps 60 --script tools/fel72/check.gd
```

The full focused check ran every old case plus the new witnesses. The normal Lob Slag trace matched all 58 round 1 samples. The current Kindle headless digest still matches release. Raw log at `/private/tmp/labyrinth_codex/fel72-r2-all.log`.

```text
FEL72 PASS slag_mortar/slag_lands tiles=5 frames=44 missing=0 first_missing=-1
FEL72 PASS slag_mortar/slag_lands/replacement outgoing_ice_frames=21 final_alpha=0.0
FEL72 PASS slag_mortar/slag_lands/reduced tiles=5 frames=20 missing=0 first_missing=-1
FEL72 PASS hoarfrost_seer/icefall_land tiles=3 frames=46 missing=0 first_missing=-1
FEL72 PASS hoarfrost_seer/icefall_land/reduced tiles=3 frames=20 missing=0 first_missing=-1
FEL72 PASS slag_mortar/slag_lands/lethal installs=1 validations=1 splash_samples=25 held_death=true full_ground=true
FEL72 PASS hoarfrost_seer/icefall_land/hitch fall_seen=true falling_stamp=true last_samples=1 validations=1 full_ground=true puff_submissions=1 cue_landed=true landed_stamp=true cleared=true
FEL72 PASS slag_mortar/slag_lands/burst tiles=4 frames=116 missing=0 dissolve_frames=68 dissolve_missing=0 burst_order=true
FEL72 PASS hoarfrost_seer/icefall_land/burst tiles=3 frames=118 missing=0 dissolve_frames=68 dissolve_missing=0 burst_order=true
FEL72 PASS slag_mortar/slag_lands/fallback first_eruption=atlas_cell_0 fallback_seen=true fire_under_eruption=true missing=0
FEL72 PASS cinder_ooze/smolder_slide tiles=1 frames=43 missing=0 first_missing=-1
FEL72 PASS cinder_ooze/cinder_bloom tiles=4 frames=50 missing=0 first_missing=-1
FEL72 PASS cinder_droplet/spatter tiles=1 frames=37 missing=0 first_missing=-1
FEL72 PASS bile_bloomer/bile_burst tiles=12 frames=58 missing=0 first_missing=-1
FEL72 PASS bile_bloomer/spore_mark tiles=1 frames=49 missing=0 first_missing=-1
FEL72 PASS frostglass_lancer/glass_lunge tiles=3 frames=54 missing=0 first_missing=-1
FEL72 PASS tharokh/bedrock_breath tiles=8 frames=53 missing=0 first_missing=-1
FEL72 PASS vyraketh/kindle_ground tiles=7 frames=155 missing=0 first_missing=-1
FEL72 PASS vyraketh/cinder_maw tiles=7 frames=60 missing=0 first_missing=-1
FEL72 PASS iskaldra/whiteout_lance tiles=24 frames=61 missing=0 first_missing=-1
FEL72 PASS zekarion/skybreak tiles=9 frames=61 missing=0 first_missing=-1
FEL72 PASS zekarion/storm_claw tiles=1 frames=52 missing=0 first_missing=-1
FEL72 PASS lightning_wisp/static_lash tiles=1 frames=33 missing=0 first_missing=-1
FEL72 PASS ashen_reaver/raking_flame tiles=9 frames=59 missing=0 first_missing=-1
FEL72 PASS ashen_reaver/hooked_sweep tiles=6 frames=1620 missing=0 first_missing=-1
FEL72 PASS ashen_reaver/executioners_fall tiles=4 frames=1657 missing=0 first_missing=-1
FEL72 PASS rimejaw/rime_trail tiles=2 frames=72 missing=0 first_missing=-1
FEL72 PASS rimejaw/harrowing_pounce tiles=1 frames=39 missing=0 first_missing=-1
FEL72 PASS storm_cantor/lay_the_choir tiles=6 frames=61 missing=0 first_missing=-1
FEL72 PASS rime_spitter/needle tiles=1 frames=1651 missing=0 first_missing=-1
FEL72 PASS bell_tender/connector tiles=2 frames=40 missing=0 first_missing=-1
FEL72 PASS arc_thrall/arc_bolt tiles=1 frames=55 missing=0 first_missing=-1
FEL72 PASS burrow_grub/erupt tiles=1 frames=1799 missing=0 first_missing=-1
FEL72 PASS burrow_grub/erupt/dodged tiles=1 frames=1827 missing=0 first_missing=-1
FEL72 PASS cinder_ooze/split summoned=2 new_surfaces=0
FEL72 PASS stoneback_mite/death_surface tiles=1 frames=94 missing=0 first_missing=-1
FEL72 PASS ember_tick/death_burst tiles=1 frames=61 missing=0 first_missing=-1
FEL72 PASS ember_hoarder/death_burst tiles=1 frames=61 missing=0 first_missing=-1
FEL72 PASS hero/kindle atmosphere ambient_motes=hidden shade=visible
FEL72 HERO SUBMISSIONS samples=18 sha256=77baeb67438466412f3554acb7dd8165f9ff1ff3ad365463d8fd2df5babfe18e
FEL72 PASS hero/kindle digest=77baeb67438466412f3554acb7dd8165f9ff1ff3ad365463d8fd2df5babfe18e
FEL72 CHECK RESULT: PASS failures=0 baseline=false
```

### Focused checks and sidecar

All Godot invocations used the task runner with `--task-id fel-72`. After the direct headless import, all five edited GDScript files passed the separate `--check-only` parser checks.

```text
PARSER assets/units/hoarfrost_seer_cutout/actions.gd exit=0
PARSER scripts/enemy_mechanics/death_burst_view.gd exit=0
PARSER scripts/enemy_mechanics/lob_view.gd exit=0
PARSER tools/fel72/check.gd exit=0
PARSER tools/fel72/landing_witness.gd exit=0
FEL72 FOCUSED board_surface: PASS failures=0
FEL72 FOCUSED surface_core_review: PASS failures=0
FEL72 FOCUSED enemy_surface_acceptance: PASS failures=0
FEL72 FOCUSED en02_enemies: PASS failures=0
FEL72 FOCUSED en04_enemies: PASS failures=0
FEL72 FOCUSED combat_pacing: PASS failures=0
EN01 ENEMIES TEST RESULT: PASS
TEST RESULT: PASS board surface presentation
ENC03 SLAG TEST: PASS (732 checks; 0 failures)
ENC03 CAPTION LIFECYCLE: PASS (shared non-lob caption; normal and Reduced Motion)
ENC03 LOB PROBE: PASS (5 states; 0 failures)
PASS: Rules text lint (15 existing hits)
```

Logs are in `/private/tmp/labyrinth_codex/fel72-r2-focused/`. The import log is `/private/tmp/labyrinth_codex/fel72-r2-import.log`. No full suite ran.

### Files and chosen defaults

- `assets/units/hoarfrost_seer_cutout/actions.gd` publishes the missed contact cue.
- `scripts/enemy_mechanics/death_burst_view.gd` retains settled impact ground during the Burst.
- `scripts/enemy_mechanics/lob_view.gd` applies the fallback impact on the eruption boundary.
- `tools/fel72/check.gd`, `landing_witness.gd`, `landing_witness.gd.uid`, and `result.md` contain the checks and receipts.
- Both Burst fixtures use a one-HP Ember Tick at the held centre. The hero steps two tiles away before the landing in the probe. The hitch test allows up to 60 process frames for strike cleanup. There are no new `TODO_DESIGN` placeholders.

### Native proof and handoff

The director can use the same six-arm capture kit and proof contract with a fresh output directory.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-72 && tools/fel72/capture.sh /Users/borgerding/workspace/Labyrinth.worktrees/release /private/tmp/labyrinth_codex/fel72-native-r2
```

The code and UID remain in the worktree for the design owner's commit. The native rerun remains with the director.

## Round 3 | Ground ownership through a death Burst

The old `_post_burst_ground` in `c243a3db3:scripts/enemy_mechanics/death_burst_view.gd:178` used the difference between settled ground and the last Burst snapshot. The Tick had already placed Fire at the Lob centre when that snapshot was recorded, so the initial dissolve briefly restored bare ground. The Mite's later Rubble was in the diff and appeared before its death. The full contact snapshot could also reveal that Rubble during the splash.

[The landing preparation](../../scripts/board_surface_impact_presentation.gd#L20) records Lob and Icefall tiles directly from the impact step. Other surface actions use their own placement records from the step. [The ground composition](../../scripts/enemy_mechanics/death_burst_view.gd#L178) takes the settled surface entry on each of those tiles and the current Burst snapshot everywhere else. Before the first Burst, the splash uses the pre-Burst snapshot outside the impact. During the dissolve, the Burst clock selects the prepared map for each existing snapshot. The final submission presents the settled state at the original boundary. No resolver, Burst event, cue, clock, or art changed.

### Regression check

The baseline used the production files from `c243a3db3` with the final witness script. Both runs used the task runner and the 60 Hz proof clock. Each new witness observed 116 samples beginning at Lob contact, including 68 dissolve samples. The old Lob and Icefall Burst witnesses now check cue order directly. The former Lob expectation that centre Fire disappear before the Burst contradicts the landing rule. The dedicated centre witness checks continuous Fire there.

```text
FEL72 FAIL slag_mortar/slag_lands/burst_centre frames=116 missing_fire=2 dissolve_frames=68 dissolve_missing=2
FEL72 FAIL slag_mortar/slag_lands/burst_mite frames=116 missing_fire=2 dissolve_frames=68 predeath_frames=40 early_rubble=40 final_rubble=true
FEL72 CHECK RESULT: FAIL failures=2 baseline=true
```

```text
FEL72 PASS slag_mortar/slag_lands/lethal installs=1 validations=1 splash_samples=25 held_death=true full_ground=true
FEL72 PASS hoarfrost_seer/icefall_land/hitch fall_seen=true falling_stamp=true last_samples=1 validations=1 full_ground=true puff_submissions=1 cue_landed=true landed_stamp=true cleared=true
FEL72 PASS slag_mortar/slag_lands/burst tiles=4 frames=116 missing=0 dissolve_frames=68 dissolve_missing=0 burst_order=true
FEL72 PASS hoarfrost_seer/icefall_land/burst tiles=3 frames=118 missing=0 dissolve_frames=68 dissolve_missing=0 burst_order=true
FEL72 PASS slag_mortar/slag_lands/burst_centre frames=116 missing_fire=0 dissolve_frames=68 dissolve_missing=0
FEL72 PASS slag_mortar/slag_lands/burst_mite frames=116 missing_fire=0 dissolve_frames=68 predeath_frames=40 early_rubble=0 final_rubble=true
FEL72 PASS slag_mortar/slag_lands/fallback first_eruption=atlas_cell_0 fallback_seen=true fire_under_eruption=true missing=0
FEL72 HERO SUBMISSIONS samples=18 sha256=77baeb67438466412f3554acb7dd8165f9ff1ff3ad365463d8fd2df5babfe18e
FEL72 CHECK RESULT: PASS failures=0 baseline=false
FEL72 TRACE COMPARISON: PASS (58 of 58 lines byte-for-byte equal to round 1)
```

All 42 check result lines passed in the final catalog run. Logs are in `/private/tmp/labyrinth_codex/fel72-r3-baseline.log` and `/private/tmp/labyrinth_codex/fel72-r3-all.log`. The matching reference trace is in `/private/tmp/labyrinth_codex/fel72-r1-all.log`.

### Focused results

```text
PARSER scripts/board_surface_impact_presentation.gd exit=0
PARSER scripts/enemy_mechanics/death_burst_view.gd exit=0
PARSER scripts/run_scene.gd exit=0
PARSER tools/fel72/check.gd exit=0
FEL72 FOCUSED board_surface: PASS failures=0
FEL72 FOCUSED surface_core_review: PASS failures=0
FEL72 FOCUSED enemy_surface_acceptance: PASS failures=0
FEL72 FOCUSED en02_enemies: PASS failures=0
FEL72 FOCUSED en04_enemies: PASS failures=0
FEL72 FOCUSED combat_pacing: PASS failures=0
EN01 ENEMIES TEST RESULT: PASS
TEST RESULT: PASS board surface presentation
ENC03 SLAG TEST: PASS (732 checks; 0 failures)
ENC03 CAPTION LIFECYCLE: PASS (shared non-lob caption; normal and Reduced Motion)
ENC03 LOB PROBE: PASS (5 states; 0 failures)
PASS: Rules text lint (15 existing hits)
```

The parser checks used `--check-only`. Both runs of `focused_suites.gd`, `en01_enemies_test.gd`, `board_surface_presentation_test.gd`, `enc03_slag_test.gd`, and `enc03_fixture_test.gd` exited zero. Logs are in `/private/tmp/labyrinth_codex/fel72-r3-focused/`. The macOS certificate diagnostic, the Burrow draw probe's dummy-renderer diagnostic, and the pacing leak warning also appeared in round 2. No full suite ran.

### Submission cost

Ordinary board submissions take one empty-footprint check and allocate nothing for this path. The affected splash prepares its ground map once. If that map differs from the live ground, the splash can submit a shallow board snapshot with the prepared map. The dissolve prepares its board snapshots once on clock initialization and reuses them by Burst slot. There is no per-frame deep copy of the combat snapshot or overlay and no new draw pass. The lethal Lob witness retained one state install and one validation across the splash.

### Files and chosen defaults

The implementation changes `scripts/board_surface_impact_presentation.gd`, `scripts/enemy_mechanics/death_burst_view.gd`, and the enemy surface submission in `scripts/run_scene.gd`. The two witnesses and this record are in `tools/fel72/check.gd` and `tools/fel72/result.md`.

Both fixtures use the existing one-HP setting. The Tick is on the held centre in one fixture and the east arm in the other. The one-HP Mite stands one tile farther east, outside the Lob. The hero moves two tiles east or south respectively. The fixture uses test actor IDs 2 and 3 and the existing fixed 60 Hz clock. No new `TODO_DESIGN` placeholders.

### Native proof

The director can run the existing six-arm capture contract with a fresh output directory.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-72 && tools/fel72/capture.sh /Users/borgerding/workspace/Labyrinth.worktrees/release /private/tmp/labyrinth_codex/fel72-native-r3
```
