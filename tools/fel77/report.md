# Forced movement and Collision census

## Proof for the director

Run on a Mac with a window server. Use a fresh output directory.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-77 && tools/fel77/native.sh /private/tmp/labyrinth_codex/fel77-native
```

The launcher uses the [visual proof contract](proof_contract.json) and Godot MovieWriter at 60 fps, 1920×1080 and 100% UI scale. Every recipe resumes a saved room through Continue with the production HUD and `LABYRINTH_CEL_LOOK=all`. Card cases click the hand and board. The Air trap case selects the hero and clicks a Move onto the trap. Gust, the Gaoler and the dragon resolve through the production Pass handler and initiative queue. An optional case ID limits the capture.

The output includes `census.avi`, `runner.json`, `manifest.json`, a full `<case-id>-impact.png` for each case, frame-numbered crops, a strip per case, and six contact sheets. Crops are 560×400 before 2× nearest-neighbour enlargement. The strip begins four frames before body travel and samples every second frame through the boundary 16 frames after rest. The all-frame crops also preserve the exact boundary when it falls between strip samples.

The generated `report.md` compares the local frame numbers in the manifest. The native probe reads after draw and records board anchors, HUD layout, retained impact stamps, flash, number and shake submissions. The contact frame is the mover's first presented arrival. In a zero-distance Collision it is the first presentation of the Collision event or mover hit. Rest is the first of two consecutive settled path-anchor samples. Local hit recoil and the camera kick are sampled separately. Travel is reported in frame intervals. Easing fits use the observed anchor positions. A one-frame relocation has no intermediate easing samples.

Check the crops or the AVI to confirm actual pixel visibility and resolve foreground overlap. Record inclusive frame pairs for `hit_flash`, `damage_number`, `shake` and `impact_effect` in output `review.json`. Use `"absent"` if the pixels never show that cue. Confirm the chain's second frame and the in-flight foreground in `second_frame` and `occlusion`. Rerunning the builder preserves the review and refreshes the report. A hidden or repositioned HUD candidate stays flagged for frame review. The frame report limits HUD flags to the departure-to-rest window.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-77 && python3 -B tools/fel77/sheet.py /private/tmp/labyrinth_codex/fel77-native
```

The cue bank emits `cue_requested(cue_id, "played")` after its playback call. The manifest records the process tick and corresponding sample frame as well as requests that were suppressed. Playback calls measure onset at the engine boundary. Audible peaks occur inside the sample and need separate listening. [Cue-bank signal and play call](../../scripts/sfx_bank.gd#L230)

## fel-78 measurements

The inventory and observations below record the fel-77 baseline. The current
census writes a version 2 manifest and a generated report with sampled travel
intervals, the geometric peak of the Collision bump, feedback and cue onsets,
HUD-relative offsets, and board submissions during the slide. Headless runs
sample submissions. Native captures retain the existing 1920×1080 contract.

## Inventory

### Shared presentation

- **Attack result.** Card and ordinary enemy attacks publish the displacement in the resolved board snapshot at attack feedback. The displacement itself has no interpolation or dedicated slide tween on these paths. The source attack still runs its rig pose, projectile, strike trail or elemental FX. The fallback uses `ATTACK_FRAMES = 6` and `ATTACK_FRAME_SECONDS = 0.04`. Dedicated profiles use the motion's own frames or the elemental clock. The ranged Air clock has 38 samples at 0.015 seconds and contact at 12/38. Typed Push and Pull reach the ordinary ranged fallback unless a bespoke profile owns them. [Attack frame selection](../../scripts/attack_fx_library.gd#L32) · [Card snapshot](../../scripts/run_scene.gd#L24106) · [Enemy snapshot](../../scripts/run_scene.gd#L25133)
- **Surface result.** The common surface path presents the resolved board in one beat with new-event FX and numbers. A standalone beat uses 18 samples at 0.02 seconds or one held 0.1-second sample in reduced motion. Overlap playback can carry the same surface feedback. This path has no per-unit slide when there is no throw. [Surface playback](../../scripts/run_scene.gd#L35716)
- **Damage feedback.** The shared feel layer decorates a real damage number with a hit flash and camera kick. The flash has `FLASH_SECONDS = 0.140` and an ease-out power curve. The camera tweens elapsed kick progress and evaluates a damped sinusoid, with amplitude and duration selected from damage. Retained body recoil and shared tile Bursts or legacy elemental decals can accompany the hit. Reduced motion suppresses camera displacement and uses held impact poses. These clocks describe production behavior. The capture reports frame observations below. [Damage-to-feel mapping](../../scripts/combat_pacing.gd#L96) · [Hit presentation](../../scripts/combat_pacing.gd#L719) · [Camera tween and decay](../../scripts/combat_board_view.gd#L11607) · [Floating text](../../scripts/floating_combat_text.gd#L132)
- **Collision FX and sound.** A `force_collision` event supplies mover and damaged unit blocker tiles for the `impact` tile Burst. Rear and front atlas quads use `data/tile_bursts.json` and the production visibility check. Health loss can select `push.collision` in the SFX router when the damage is identified as Collision. Fully absorbed loss selects `hit.blocked`. Typed Push and Pull, area force and attack riders can request `push.slide` through the action path. The cue ID does not imply a body tween. [Collision Burst](../../scripts/resolved_contact_bursts.gd#L305) · [Burst atlas](../../data/tile_bursts.json#L1) · [Cue routing](../../scripts/sfx_cue_router.gd#L172) · [Card cue](../../scripts/run_scene.gd#L23847)

### Cards and relics

| Kind | Resolver and presentation | Capture |
| --- | --- | --- |
| Typed Push and Pull | Straight cardinal line via the common mover. Pull stops when level with its source or when its footprint reaches the source. The card's ranged attack changes the snapshot at feedback and uses the shared damage cues and FX. | Push 2, wall, unit, crate, keg, Pull, large and reduced motion |
| Melee, ranged and AoE riders | Apply force as a hit keyword. The attack's own rig, effect and sound are retained. Area hits order the targets and may measure from the pattern or hero. Slipstream Cut supplies Push 1 on a melee attack. Fan the Flames paints Fire on the path after force commits. Sleet Squall resolves Push before its follow-up hit. | Push 1 and the three arrival hazards |
| Targeted and self-centred area forces | Gale Ward, Bottled Gale, Unsealed Gale, Dust Devil, Cyclone Seal and Vortex use `force_area`. The common surface-result beat publishes all new anchors together. The route uses `push.slide` and shared surface/Collision feedback. Vortex is an authored card area Pull. | Vortex in Board |
| Swap with enemy or illusion | Changing Winds exchanges anchors with hero arrival first. Shared surface-result snap and `move.blink`. Empty Husk's `illusion_swap` is a separate sampled Blink transit with the normal Blink cue. Glassway Compass can also trade via a movement endpoint. | Changing Winds with enemy. Illusion variants need their own construct and card or movement fixtures. |
| Chain and Detonate force riders | Attack hops derive the force origin from delivery. Electrical Chain has staged hop snapshots, `HOP_SECONDS`, `HOP_CONTACT`, a Chain bolt and contact Bursts. Detonate can apply force through the attack resolver and uses the consumed ground's Burst. | Yoke and keg cover two other chain routes. Chain-hop and Detonate-specific force playback need separate precursor setups. |
| Battering Yoke knockback and Galehook Talon line force | Yoke recurses through normal force after Collision damage. Galehook translates a contiguous line as one group and gives Collision to the front member and blocker. Both use the owning attack/surface presentation. | Yoke chain. Galehook needs its own relic and line fixture. |
| Retaliate and illusion riders | Hero and enemy Retaliate apply Push through the shared keyword path. Echo uses the originating card's force. The puppet-force relic path can move protected illusions through the same resolver. Their parent attack or retort owns the result beat and the applicable hit/impact cues. | These require a counter, echo, or illusion-targeting fixture. |

[Card action dispatch](../../scripts/combat_engine.gd#L1409) · [Keyword force](../../scripts/combat_engine.gd#L6363) · [Straight-line mover](../../scripts/combat_engine.gd#L7067) · [Ordered hits and trail](../../scripts/maneuver_rules.gd#L359) · [Area force resolver](../../scripts/maneuver_rules.gd#L298) · [Vortex data](../../data/cards.json#L8839) · [Swap](../../scripts/maneuver_rules.gd#L444) · [Illusion swap](../../scripts/illusion_card_rules.gd#L357) · [Glassway trade](../../scripts/combat_engine.gd#L7177) · [Chain origins](../../scripts/board_attack_rules.gd#L187) · [Chain hop clock](../../scripts/chain_attack_feedback.gd#L8) · [Yoke](../../scripts/forced_relic_rules.gd#L176) · [Galehook](../../scripts/guardian_relic_rules.gd#L87) · [Hero Retaliate](../../scripts/retaliate_rules.gd#L108) · [Enemy Retaliate](../../scripts/retaliate_rules.gd#L181) · [Illusion force](../../scripts/illusion_relic_rules.gd#L115)

### Enemy and board routes

| Kind | Resolver and presentation | Capture |
| --- | --- | --- |
| Direct enemy Push/Pull and strike riders | Same mover for hero or enemy targets. Chainbound Gaoler's Chain Reel uses a typed Pull. Ash Hound Circle, Stoneback Mite Brace, Wick Shade Drift, Gale Herald Gust Bolt and Slag Mortar Scatter Shot use attack riders. Guardian variants include Ashen Reaver Hooked Sweep, Gallows Roc Hookwind and Razor Pinion, and Last Lamplighter Mourning Hook. Gust Shrike Dive adds Push to the swept path. Attack contact publishes the moved body and uses the shared hit cues and FX, plus the intent's own effect. | Chain Reel covers the ordinary enemy phase. Other attacks need their own authored intent/rig fixtures. |
| Dragons | Vaeloryx Skyhook Pulls and Hollow Gale Pushes. Noctyrax Night Coil Pulls. Shape attacks can lock a direction or radiate from the footprint. Dragon playback has a separate cast phase and Burst schedule. `DragonPresentation.CONTACT = 0.52` gates profiled feedback. The result snapshot supplies the displaced hero. Wind and breath use their own element cues and may carry `dragon.roar`. The engine also retains a dedicated `gale_force` handler that Pushes the hero. | Skyhook. Other profiles and the dedicated handler need specific intents. |
| Air trap wake | Entering the centre activates the trap. Each actor on the cardinal wake can Push 1 outward under the normal Collision law. The trigger publishes the resulting anchors through its parent movement or attack. The mover's landing change does not get a dedicated Air slide. It uses the trap wake Burst (`air`), `trap.trigger` and damage feedback for losses. | Air trap pushes a Warden after the hero steps onto the centre. |
| Gust and Call the Wind | Room, enemy and dragon instances share Gust's farthest-first actor mover and battlefield beat. WindView draws the travelling gust front, moving air field and source whirl. `ForcedDisplacementView` lerps start to finish at uniform progress over `MOVE_STEP_FRAMES = 8` at `MOVE_FRAME_SECONDS = 0.045`, or submits one reduced-motion sample. After the slide, the actual result and losses display. The wind step goes through the enemy-step SFX entry. The room Gust dry run recorded the fallback `shot.bow` cue. | Room Gust over a Warden and the hero. Caller and dragon Gust use the same slide and need different rule-source fixtures. |
| Burrow Grub Erupt | The centre occupant is placed in a free adjacent anchor, and the neighbor Push uses the shared Collision mover. The bespoke rig uses a parabolic throw for movers leaving the eruption centre. The shared throw uses a 0.06-second launch hold, 0.36-second linear ground travel and a parabolic half-tile-height apex. The launch plays `spell.earth` and the bespoke Grub dust lasts `DUST_SECONDS`. Landing uses damage/arrival FX. The neighbor Push arrives in the resolved eruption snapshot if it does not meet the throw selector. | Needs a burrow-mark/erupt multi-activation fixture. |
| Upheaval and Bramble | A rising Outcrop can move occupants to a free adjacent anchor, then apply arrival. Battlefield Upheaval follows the rule caption and uses the shared throw at zero launch hold, with hit pose, raised body layer, ground shadow and rock-rise FX. It requests `push.slide`. Legacy pending Bramble raises share adjacent placement and can enter the terrain/surface beat. Ordinary Bramble growth uses `TRANSITION_SECONDS = 0.25` for the prop and an earth cue. | Need marked tiles and the rule/intent raising phase. |
| Shadowstep battlefield relocation | Moves hidden eligible enemies closer through Stalker Blink and shared ground-entry rules. RunScene queues source/destination Blink bursts on the rule caption. It uses the sampled Blink transit and `move.blink`, with no Collision slide. | Departure starts concealed, so an ordinary visible full-route witness would need a different proof contract. |
| Concealed Move interruption | The resolver's stop can uncover a hidden unit. The hero's visible bump travels a quarter tile, using `OUT_SECONDS = 0.09`, `BACK_SECONDS = 0.14`, ease-out then eased return, and `SHAKE_SECONDS = 0.18` for local sway. The bump uses `push.collision` and the Interrupted popup, separate from damage Collision. | Needs a concealed blocker and a staged walk. |

[Enemy keyword force](../../scripts/combat_engine.gd#L6371) · [Chain Reel](../../data/enemies.json#L665) · [Reaver](../../data/enemies.json#L1906) · [Roc](../../data/enemies.json#L2131) · [Lamplighter](../../data/enemies.json#L2283) · [Hound](../../data/enemies.json#L2321) · [Mite](../../data/enemies.json#L2614) · [Wick Shade](../../data/enemies.json#L2672) · [Gale Herald](../../data/enemies.json#L2856) · [Mortar](../../data/enemies.json#L3428) · [Shrike](../../data/enemies.json#L3518) · [Skyhook and Hollow Gale](../../data/enemies.json#L1240) · [Night Coil](../../data/enemies.json#L1518) · [Dragon contact](../../scripts/dragon_presentation.gd#L8) · [Dedicated Gale Force](../../scripts/combat_engine.gd#L6723) · [Air trap resolution](../../scripts/combat_engine.gd#L7435) · [Gust resolver](../../scripts/battlefield_rules/gust.gd#L122) · [Gust visual](../../scripts/enemy_mechanics/wind_view.gd#L263) · [Gust playback](../../scripts/enemy_mechanics/wind_view.gd#L478) · [Linear slide](../../scripts/forced_displacement_view.gd#L4) · [Erupt resolver](../../scripts/enemy_mechanics/burrow.gd#L70) · [Erupt throw](../../assets/units/burrow_grub_cutout/actions.gd#L81) · [Upheaval relocation](../../scripts/battlefield_rules/upheaval_rise.gd#L23) · [Rise playback](../../scripts/battlefield_rules/playback.gd#L114) · [Throw clock and curve](../../scripts/displacement_throw.gd#L10) · [Bramble placement](../../scripts/enemy_mechanics/bramble.gd#L88) · [Bramble visual](../../scripts/enemy_mechanics/bramble_view.gd#L103) · [Shadowstep](../../scripts/battlefield_rules/shadowstep.gd#L13) · [Shadowstep transit](../../scripts/run_scene.gd#L25812) · [Concealed bump](../../scripts/umbra_movement_view.gd#L6)

### Stops and arrival

| Stop or entry | Observable production path | Capture |
| --- | --- | --- |
| Wall, pillar, door or edge | Each blocked grid step is categorized as `wall` by the resolver, including out-of-bounds and sealed thresholds. The mover takes Collision for lost distance. It contacts the last free tile, where the shared Collision feedback is submitted. The grid obstacle has no damage float. | Wall and reduced-motion wall. Pillar, door and edge are unshot instances of the same branch. |
| Unit and 2×2 footprint | Hero, enemy and illusion can block. Each distinct damaged entity contributes its own feedback even if the mover's footprint overlaps it on several cells. A 2×2 unit uses the same force path with footprint-wide contact checks. | Warden against Warden, Yoke chain, and 2×2 Iskaldra against a wall. Hero/illusion blockers need additional fixtures. |
| Terrain and powder keg | Live boxes, crates, Outcrops, raised cover and dragon spires block as terrain. The mover receives the Collision cue/FX. Terrain feedback is normal prop damage, with `crate.hit` or `crate.break` for crates and destruction leaving Rubble for eligible Outcrops. A destroyed keg resolves a cross Burst and can trigger traps or other kegs. The explicit keg event selects the `impact` Burst atlas, with per-tile delays and the normal loss feedback. | Crate, surviving keg and exploding keg. Outcrop, spire and raised cover share the terrain stop branch and need their own prop fixtures. |
| Fire | Arrival deals its non-direct Fire entry damage. Fire surface FX can use the per-tile fire Burst and `surface.fire`. Push can split the Fire number and cue from the combined reaction. | Push onto Fire |
| Ice | Arrival applies Expose and can trigger a skill's entry rider. The Ice status and ground result use shared elemental feedback. The entry alone does not deal damage. | Push onto Ice |
| Rubble and Electrified | Rubble affects movement cost. Electrified is conductive and can take part in Lightning Storm. The common displacement entry checks Fire/Ice and traps. It does not give ordinary Rubble or Electrified a distinct hit flash, impact or sound on landing. | Unshot. No separate entry reaction exists to stage in the generic Push route. |
| Trap | Arrival triggers the real trap ahead of shared surface contact. Non-Air traps resolve a centre hit and ground placement on the wake and centre. Board trap FX use the activated rune or trap Bursts. Trigger sound is `trap.trigger`. Created ground can request its own surface cue. Attack playback may move trap feedback to the separate ground result. | Push into a Fire trap and a separate Air wake case. Other elements need their own trap fixture. |

[Grid/contact classification](../../scripts/combat_engine.gd#L6957) · [Footprint checks](../../scripts/combat_engine.gd#L6982) · [Damage and Collision event](../../scripts/forced_relic_rules.gd#L66) · [Terrain removal](../../scripts/combat_engine.gd#L5140) · [Keg Burst](../../scripts/terrain_card_rules.gd#L84) · [Keg atlas](../../scripts/tile_burst_fx.gd#L281) · [Fire/Ice contact](../../scripts/combat_engine.gd#L11711) · [Ice Expose](../../scripts/ice_contact_rules.gd#L21) · [Fire number split](../../scripts/push_contact_feedback.gd#L23) · [Rubble cost](../../scripts/board_surface_rules.gd#L171) · [Arrival order](../../scripts/combat_engine.gd#L11760) · [Trap footage path](../../scripts/run_scene.gd#L23674) · [Trap, crate and surface cues](../../scripts/sfx_cue_router.gd#L314)

## Chosen defaults

The fixtures use seed 83 and the authored Fire, Ice, Storm and Shadow floor palettes (`vyraketh`, `iskaldra`, `zekarion`, `noctyrax`). [Recipes](cases.gd) specifies the fixture coordinates, cards, intent IDs, and collision props. The room builder preserves generated room geometry outside the fixture lane, clears conflicting props on the required tiles, prepares a valid south Snare entry for Gust, starts the Gust mover with Ice Expose to witness a status chip, and uses the authored Powder Keg payload. The headless run supplies the post-draw signal expected by production playback and samples once per process frame under a nominal 60 fps cap.

The observer waits up to 60 seconds for Continue, banks eight lead samples, follows 60 samples after rest, and limits each action hunt to 1,200 samples. Pass hunts can use up to eight normal Pass actions at least 12 frames apart. Teardown waits at most eight seconds. The runner limits are 600 seconds headless and 3,600 seconds native. The crop uses an 18-pixel guard around the staged footprint path and keeps up to 120 pre-move crop samples for review. A 1-pixel anchor tolerance suppresses subpixel position noise. The report flags changes in HUD-relative position beyond 2 pixels and overshoot beyond 2% of the path. These values control evidence only.

## Headless observations

The dry run exercises the fixture resolutions and frame sampling. The native report is pending the director's windowed capture. Headless spans reflect submission timing without a render pass. They can identify timing candidates for review, while the frame images establish visibility and actual layering.

Dry run `/private/tmp/labyrinth_codex/fel77-proof/manifest.json`. The generated `report.md` beside it includes each case's actual cue play calls, HUD tracking and timing flags.

| Case | Start / impact / rest | Travel intervals | Shape | Flash | Damage number | Shake | Impact FX |
| --- | --- | ---: | --- | --- | --- | --- | --- |
| push-1-open | 42 / 42 / 42 | 0 | one-frame relocation | 46–54 | 42–74 | 42–63 | 42–72 |
| push-2-open | 51 / 51 / 51 | 0 | one-frame relocation | 54–62 | 51–82 | 51–67 | 51–87 |
| push-wall | 50 / 50 / 50 | 0 | one-frame relocation | 54–62 | 50–83 | 50–68 | 50–80 |
| push-unit | 50 / 50 / 50 | 0 | one-frame relocation | 54–62 | 50–82 | 50–68 | 50–80 |
| push-crate | 52 / 52 / 52 | 0 | one-frame relocation | 56–64 | 52–84 | 52–69 | 52–88 |
| push-keg | 50 / 50 / 50 | 0 | one-frame relocation | 54–62 | 50–82 | 50–68 | 50–87 |
| pull-hero | 51 / 51 / 51 | 0 | one-frame relocation | 55–63 | 51–83 | 51–69 | 62–88 |
| swap | 29 / 29 / 29 | 0 | one-frame relocation | — | — | — | — |
| push-fire | 42 / 42 / 42 | 0 | one-frame relocation | 47–55 | 42–80 | 42–64 | 42–73 |
| push-ice | 42 / 42 / 42 | 0 | one-frame relocation | 47–55 | 42–75 | 42–64 | 42–79 |
| push-trap | 62 / 62 / 62 | 0 | one-frame relocation | 67–75 | 62–95 | 62–85 | 62–95 |
| chain-yoke | 50 / 50 / 50 | 0 | one-frame relocation | 55–63 | 50–83 | 50–70 | 50–81 |
| chain-keg | 50 / 50 / 50 | 0 | blocked in place | 57–65 | 50–85 | 50–71 | 50–85 |
| air-trap | 41 / 41 / 41 | 0 | one-frame relocation | — | — | 44–60 | 44–78 |
| gust | 8 / 31 / 31 | 23 | linear closest (position RMSE 0.066 of path) | — | — | — | — |
| vortex | 29 / 29 / 29 | 0 | one-frame relocation | — | — | — | — |
| enemy-pull | 120 / 120 / 120 | 0 | one-frame relocation | 125–135 | 120–161 | 120–137 | 120–157 |
| dragon-pull | 72 / 72 / 72 | 0 | one-frame relocation | 78–88 | 72–113 | 72–118 | 60–110 |
| large-2x2 | 50 / 50 / 50 | 0 | one-frame relocation | 55–63 | 50–83 | 50–69 | 50–81 |
| reduced-wall | 22 / 22 / 22 | 0 | one-frame relocation | 25–33 | 22–53 | — | 22–35 |

- Gust is the only sampled move with intermediate travel. The Warden's health-bar offset changed by 76.0 px at frame 24 and its status-chip offset by 76.0 px at frame 27. The intent chip was submitted before launch and at rest, with visibility changing during the slide. The sampled foreground actor bounds did not intersect the mover in flight. Pixel layering remains open.
- Yoke's second mover and the keg's second Burst both started at frame 50, on the first event's impact sample. Both gaps are zero frames in the dry run. The keg's committed Burst event precedes the Collision record in resolver order, even though both were submitted at frame 50.
- All sampled Collisions had damage-number or impact submissions. The report flags late flash submissions in several cases. The largest was the keg chain at +7 frames. Pull toward the hero had an impact FX submission at +11 frames. Skyhook began a Burst on the route at −12 frames.
- Reduced-motion wall submitted its Collision cue, number and impact FX at frame 22 and its flash at frame 25. The sample recorded no shake. Iskaldra's health used the fixed boss overlay while its intent and status geometry changed relative to the landing body.

## fel-78 round 1 review

The same headless fixtures ran against archived `codex/fel-77` at `8e2667420`,
the reviewed fel-78 commit `3f82bbc28`, and the round 1 worktree. Each fixture
resumes through Continue and uses the production card or Pass input.

| Witness | fel-77 | Reviewed fel-78 | Round 1 correction |
|---|---|---|---|
| Eye of the Storm | The attacker relocates in one frame. | Missing `surface_events` aborts the Retaliate step. | The open Retaliate slide runs for 11 frames and the activation releases input. |
| Enemy walk onto Air | The hero relocates 70 sampled frames after the trap. | The hero relocates 65 sampled frames after the trap. | The trap receipt starts the hero slide on the walk's landing beat. The final census sampled 9 frames for the authored 8-frame slide. |
| Three blocked Yoke movers | All three Collision events appear on the same frame. | All three bumps peak together. | The three contacts come two frames apart and start the next bumps. |
| Two Kegs and a crate | Terrain loss and destruction begin with the first blast. | Terrain loss and destruction begin 10 frames before the first blast. | Terrain loss, bystander damage, and destruction start at contact. The first cross owns overlapping cells, preserving the existing 33 ms tile delay and stamp order. |
| Millstone wall stop | Rubble and the immediate relocation share a frame. | Rubble appears 10 frames before contact. | Rubble first appears at contact. |

The lethal-wall contact popup does not reproduce on fel-77. That branch
briefly shows the hovered attacker's callout before the old immediate hit.
The reviewed fel-78 build shows that callout again on the Collision frame.
The retained dying body still carries its intent and the board's hover fallback
can expand it while input is locked. The round 1 worktree gates both layout and
paint on the callouts present at commit.

The native crops show occ-02 fading a displaced actor when the held aimed tile
remains its reveal focus. The reveal now exempts each body from its first move
frame until focus changes. The census logs the reveal alpha separately from the
hit flash, including the existing fade-out for bodies already faded at launch.

The 29-case headless pass sampled 37 displaced bodies through 30 frames
after rest. 34 traces stayed at alpha 1.0. The already-faded actors in
`vortex-blocker`, `vortex-wake`, and `yoke-blocked-3` recovered monotonically
in 11, 13, and 8 sampled frames respectively. The lethal-wall case showed no
intent callout in the sampled take.

The two-Keg witness recorded both damage events and the first destruction on
the Collision frame, at 60. The first and second visible center stamps were at
60 and 66. Fel-77 sampled those centers at 49 and 57. Both use the same
33 ms tile delay on the Burst clock, which advances with combat time.

### Crowded push HUD timing

Matched headless runs used the same fixture with nine enemies and the hero.
Timing covers the board's HUD layout work from the first slide sample through
rest. Per-frame samples are in the two manifests.

| Measurement | Reviewed fel-78 | Round 1 fix |
|---|---:|---:|
| Sampled frames | 16 | 16 |
| Board submissions | 18 | 18 |
| Extra board submissions | 13 | 13 |
| HUD layout submissions | 19 | 19 |
| Mean HUD layout time per frame | 3,047.25 µs | 148.69 µs |
| Median HUD layout time per frame | 2,605.5 µs | 60 µs |

## fel-78 round 2 review

Matched headless probes of `codex/fel-77` at `8e2667420` and round 1 at
`fe94b7e96` put the 1×1 body on the same canvas at **(4, 6)**. The bump
raised opaque coverage to 45.2%, above the 30% x-ray entry threshold.
Coverage returned to 25.9% at rest, above the 22% exit threshold. This kept
the red silhouette visible after the body had returned to its correct tile.
The fix releases the motion overrides at rest and evaluates the standing
silhouette against its entry threshold on that first draw.

The wall comparison records the body canvas, blocker canvas, and x-ray state
at contact, rest, and the final sampled frame. The native report links the
final crop directly. The round 2 alpha check counts only increases toward full
opacity. It rejects any decrease, incomplete recovery, or a recovery that
exceeds the existing advancing-frame budget.
