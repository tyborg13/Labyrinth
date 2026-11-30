# hud-05 proof

The worktree is based on release `4936e0cae`. Implementation and proof files are uncommitted.

## Changed files

- `scripts/combat_board_view.gd` wires the reflected anchor and visible rest bounds into the front clearance path.
- `tools/hud05/comparison_board.gd` switches between the production method and the clearance function from release. The release function was compared byte for byte against Git after accounting for the function name.
- `tools/hud05/clearance.gd`, `sweep.gd`, and `focused.gd` run the clearance matrix, encounter parity sweep, and existing focused assertions.
- `tools/hud05/capture.gd` and `placements.gd` stage reflected front rest in the production run scene, verify that expanded lines are present, and support the headless overlap comparison.
- Each of the six new Godot scripts has an adjacent `.uid`. `tools/hud05/windowed.sh` and `windowed_proof.json` run and validate the release and branch stills. This file records the evidence.

## Decisions and acceptance

1. A front-mirrored renderer returned by `_directional_enemy_renderer_for_unit` reflects the stable rest texture's visible bounds. Profiled types use the reflected front floor anchor. Tharokh uses its existing registered draw rect and board scale.
2. All sampled unmirrored fronts and rear poses matched release exactly. That includes both Zekarion rear poses, plus 44 probes for actors without a renderer. Zekarion and Veilbound Acolyte use separate renderer lookups outside the decision's named front API.
3. The existing placement code consumes the corrected rectangle. Two result gates are still red. The same contour solver uses each actor's clearance as an obstacle for other actors, and reserves placed lines between them. Across 1,165 encounters, 58 of 347 moved placements belonged to other views. The solver drops the owning actor's clearance from the external obstacles, so it can select lines that cross the owning body's corrected rectangle. The measured Noctyrax and Vaeloryx lines still cross paint even after their counts improve.
4. All production edits are within the owned front path. The probes use typed declarations and appends for typed arrays. Windows execution was unavailable.

The overlap witness uses the production fight at 1920×1080 and 100% UI scale with source rest paint. For each pose, the probe projects each nontransparent texel centre into the registered draw rect and checks the union of the expanded intent's individual line rects. The candidate geometry matched the run scene's displayed layout in both failing rows. The chosen hero tiles and opening intents yield a different release witness from the drr-23 figure in the brief.

The encounter sweep uses the production room generator and opening intents, a full 1920×1080 board, and the show-all intent state. It samples current-revision standard fights, every enabled special cohort, Guardians and dragons over 24 map seeds. It covers all 21 authored standard composition IDs. The comparison switches only the clearance function and rebuilds each side with the same board, positions, poses, typography and solver.

## Commands run

Run from the hud-05 worktree.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/hud-05
mkdir -p .godot/hud05/fixtures
python3 tools/godot_task_runner.py --task-id hud-05 --stream -- godot --headless --path . --script tools/hud05/focused.gd > .godot/hud05/focused.log 2>&1
python3 tools/godot_task_runner.py --task-id hud-05 --stream -- godot --headless --path . --script tools/hud05/clearance.gd > .godot/hud05/clearance.log 2>&1
python3 tools/godot_task_runner.py --task-id hud-05 --stream -- godot --headless --path . --script tools/hud05/capture.gd -- --measure > .godot/hud05/overlap.log 2>&1
python3 tools/godot_task_runner.py --task-id hud-05 --stream -- godot --headless --path . --script tools/hud05/sweep.gd > .godot/hud05/sweep.log 2>&1
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir .godot/hud05/python-default
python3 tests/test_ui_identity_lint.py
for dragon in noctyrax iskaldra; do
  depth=4
  if [ "$dragon" = noctyrax ]; then depth=24; fi
  python3 tools/inspection_fixture.py --task-id hud-05 --run-id "hud05-state-$dragon" --manifest "$PWD/.godot/hud05/fixtures/$dragon.json" --scenario dragon --dragon-id "$dragon" --dragon-case encounter --dragon-depth "$depth" > ".godot/hud05/fixture-$dragon.log" 2>&1
  LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id hud-05 --stream -- godot --headless --path . --script tools/hud05/capture.gd -- --verify-state --manifest "$PWD/.godot/hud05/fixtures/$dragon.json" --dragon "$dragon" --label branch > ".godot/hud05/verify-state-$dragon.log" 2>&1
done
mkdir -p .godot/hud05/staged-probe
cp tools/hud05/capture.gd tools/hud05/placements.gd .godot/hud05/staged-probe/
LABYRINTH_CEL_LOOK=all python3 tools/godot_task_runner.py --task-id hud-05 --stream -- godot --headless --path . --script .godot/hud05/staged-probe/capture.gd -- --verify-state --manifest "$PWD/.godot/hud05/fixtures/iskaldra.json" --dragon iskaldra --label branch > .godot/hud05/verify-staged-probe.log 2>&1
sh -n tools/hud05/windowed.sh
python3 -m json.tool tools/hud05/windowed_proof.json >/dev/null
git diff --check
```

## Focused checks

```text
HUD05 FOCUSED assertions=58
TEST RESULT: PASS
INPUT GROUP default: always run
SELECTED MODULES: 23 of 59
Ran 196 tests in 28.664s

OK
Ran 25 tests in 4.698s

OK
```

The default Python group passed. The runner could not write its learned timing cache under the read-only Git common directory. Full suites were outside this round.

## Clearance matrix

```text
HUD05 CLEAR type=craghide view=front reflection=l release=[P: (848.308, 756.3509), S: (208.854, 181.5037)] branch=[P: (848.308, 756.3509), S: (208.854, 181.5037)] MATCH
HUD05 CLEAR type=craghide view=front reflection=r release=[P: (848.308, 756.3509), S: (208.854, 181.5037)] branch=[P: (862.838, 756.3509), S: (208.854, 181.5037)] CHANGED
HUD05 CLEAR type=craghide view=rear reflection=l release=[P: (848.308, 756.3509), S: (208.854, 181.5037)] branch=[P: (848.308, 756.3509), S: (208.854, 181.5037)] MATCH
HUD05 CLEAR type=craghide view=rear reflection=r release=[P: (848.308, 756.3509), S: (208.854, 181.5037)] branch=[P: (848.308, 756.3509), S: (208.854, 181.5037)] MATCH
HUD05 CLEAR type=last_lamplighter view=front reflection=l release=[P: (912.9711, 741.5231), S: (106.7511, 181.7713)] branch=[P: (912.9711, 741.5231), S: (106.7511, 181.7713)] MATCH
HUD05 CLEAR type=last_lamplighter view=front reflection=r release=[P: (912.9711, 741.5231), S: (106.7511, 181.7713)] branch=[P: (899.9575, 741.5231), S: (106.7511, 181.7713)] CHANGED
HUD05 CLEAR type=last_lamplighter view=rear reflection=l release=[P: (912.9711, 741.5231), S: (106.7511, 181.7713)] branch=[P: (912.9711, 741.5231), S: (106.7511, 181.7713)] MATCH
HUD05 CLEAR type=last_lamplighter view=rear reflection=r release=[P: (912.9711, 741.5231), S: (106.7511, 181.7713)] branch=[P: (912.9711, 741.5231), S: (106.7511, 181.7713)] MATCH
HUD05 CLEAR type=ash_hound view=front reflection=l release=[P: (894.5453, 808.6826), S: (138.9918, 119.4824)] branch=[P: (894.5453, 808.6826), S: (138.9918, 119.4824)] MATCH
HUD05 CLEAR type=ash_hound view=front reflection=r release=[P: (894.5453, 808.6826), S: (138.9918, 119.4824)] branch=[P: (886.463, 808.6826), S: (138.9918, 119.4824)] CHANGED
HUD05 CLEAR type=ash_hound view=rear reflection=l release=[P: (894.5453, 808.6826), S: (138.9918, 119.4824)] branch=[P: (894.5453, 808.6826), S: (138.9918, 119.4824)] MATCH
HUD05 CLEAR type=ash_hound view=rear reflection=r release=[P: (894.5453, 808.6826), S: (138.9918, 119.4824)] branch=[P: (894.5453, 808.6826), S: (138.9918, 119.4824)] MATCH
HUD05 CLEAR type=rime_whelp view=front reflection=l release=[P: (897.3324, 811.0516), S: (138.9918, 117.8101)] branch=[P: (897.3324, 811.0516), S: (138.9918, 117.8101)] MATCH
HUD05 CLEAR type=rime_whelp view=front reflection=r release=[P: (897.3324, 811.0516), S: (138.9918, 117.8101)] branch=[P: (883.6758, 811.0516), S: (138.9918, 117.8101)] CHANGED
HUD05 CLEAR type=rime_whelp view=rear reflection=l release=[P: (897.3324, 811.0516), S: (138.9918, 117.8101)] branch=[P: (897.3324, 811.0516), S: (138.9918, 117.8101)] MATCH
HUD05 CLEAR type=rime_whelp view=rear reflection=r release=[P: (897.3324, 811.0516), S: (138.9918, 117.8101)] branch=[P: (897.3324, 811.0516), S: (138.9918, 117.8101)] MATCH
HUD05 CLEAR type=rime_spitter view=front reflection=l release=[P: (890.7828, 829.121), S: (138.4344, 96.62847)] branch=[P: (890.7828, 829.121), S: (138.4344, 96.62847)] MATCH
HUD05 CLEAR type=rime_spitter view=front reflection=r release=[P: (890.7828, 829.121), S: (138.4344, 96.62847)] branch=[P: (890.7828, 829.121), S: (138.4344, 96.62847)] MATCH
HUD05 CLEAR type=rime_spitter view=rear reflection=l release=[P: (890.7828, 829.121), S: (138.4344, 96.62847)] branch=[P: (890.7828, 829.121), S: (138.4344, 96.62847)] MATCH
HUD05 CLEAR type=rime_spitter view=rear reflection=r release=[P: (890.7828, 829.121), S: (138.4344, 96.62847)] branch=[P: (890.7828, 829.121), S: (138.4344, 96.62847)] MATCH
HUD05 CLEAR type=bell_tender view=front reflection=l release=[P: (896.3569, 775.2379), S: (108.3341, 139.5492)] branch=[P: (896.3569, 775.2379), S: (108.3341, 139.5492)] MATCH
HUD05 CLEAR type=bell_tender view=front reflection=r release=[P: (896.3569, 775.2379), S: (108.3341, 139.5492)] branch=[P: (915.309, 775.2379), S: (108.3341, 139.5492)] CHANGED
HUD05 CLEAR type=bell_tender view=rear reflection=l release=[P: (896.3569, 775.2379), S: (108.3341, 139.5492)] branch=[P: (896.3569, 775.2379), S: (108.3341, 139.5492)] MATCH
HUD05 CLEAR type=bell_tender view=rear reflection=r release=[P: (896.3569, 775.2379), S: (108.3341, 139.5492)] branch=[P: (896.3569, 775.2379), S: (108.3341, 139.5492)] MATCH
HUD05 CLEAR type=roc_fledgling view=front reflection=l release=[P: (891.0615, 811.7484), S: (138.9918, 108.8915)] branch=[P: (891.0615, 811.7484), S: (138.9918, 108.8915)] MATCH
HUD05 CLEAR type=roc_fledgling view=front reflection=r release=[P: (891.0615, 811.7484), S: (138.9918, 108.8915)] branch=[P: (889.9467, 811.7484), S: (138.9918, 108.8915)] CHANGED
HUD05 CLEAR type=roc_fledgling view=rear reflection=l release=[P: (891.0615, 811.7484), S: (138.9918, 108.8915)] branch=[P: (891.0615, 811.7484), S: (138.9918, 108.8915)] MATCH
HUD05 CLEAR type=roc_fledgling view=rear reflection=r release=[P: (891.0615, 811.7484), S: (138.9918, 108.8915)] branch=[P: (891.0615, 811.7484), S: (138.9918, 108.8915)] MATCH
HUD05 CLEAR type=stoneback_mite view=front reflection=l release=[P: (879.6346, 824.0114), S: (138.9918, 96.62847)] branch=[P: (879.6346, 824.0114), S: (138.9918, 96.62847)] MATCH
HUD05 CLEAR type=stoneback_mite view=front reflection=r release=[P: (879.6346, 824.0114), S: (138.9918, 96.62847)] branch=[P: (901.3737, 824.0114), S: (138.9918, 96.62847)] CHANGED
HUD05 CLEAR type=stoneback_mite view=rear reflection=l release=[P: (879.6346, 824.0114), S: (138.9918, 96.62847)] branch=[P: (879.6346, 824.0114), S: (138.9918, 96.62847)] MATCH
HUD05 CLEAR type=stoneback_mite view=rear reflection=r release=[P: (879.6346, 824.0114), S: (138.9918, 96.62847)] branch=[P: (879.6346, 824.0114), S: (138.9918, 96.62847)] MATCH
HUD05 CLEAR type=wick_shade view=front reflection=l release=[P: (897.1931, 774.123), S: (110.5638, 140.1066)] branch=[P: (897.1931, 774.123), S: (110.5638, 140.1066)] MATCH
HUD05 CLEAR type=wick_shade view=front reflection=r release=[P: (897.1931, 774.123), S: (110.5638, 140.1066)] branch=[P: (912.2431, 774.123), S: (110.5638, 140.1066)] CHANGED
HUD05 CLEAR type=wick_shade view=rear reflection=l release=[P: (897.1931, 774.123), S: (110.5638, 140.1066)] branch=[P: (897.1931, 774.123), S: (110.5638, 140.1066)] MATCH
HUD05 CLEAR type=wick_shade view=rear reflection=r release=[P: (897.1931, 774.123), S: (110.5638, 140.1066)] branch=[P: (897.1931, 774.123), S: (110.5638, 140.1066)] MATCH
HUD05 CLEAR type=hoarfrost_seer view=front reflection=l release=[P: (895.522, 760.8602), S: (120.2256, 161.1024)] branch=[P: (895.522, 760.8602), S: (120.2256, 161.1024)] MATCH
HUD05 CLEAR type=hoarfrost_seer view=front reflection=r release=[P: (895.522, 760.8602), S: (120.2256, 161.1024)] branch=[P: (905.1838, 760.8602), S: (120.2256, 161.1024)] CHANGED
HUD05 CLEAR type=hoarfrost_seer view=rear reflection=l release=[P: (895.522, 760.8602), S: (120.2256, 161.1024)] branch=[P: (895.522, 760.8602), S: (120.2256, 161.1024)] MATCH
HUD05 CLEAR type=hoarfrost_seer view=rear reflection=r release=[P: (895.522, 760.8602), S: (120.2256, 161.1024)] branch=[P: (895.522, 760.8602), S: (120.2256, 161.1024)] MATCH
HUD05 CLEAR type=gale_herald view=front reflection=l release=[P: (863.3613, 770.2255), S: (193.8039, 173.7371)] branch=[P: (863.3613, 770.2255), S: (193.8039, 173.7371)] MATCH
HUD05 CLEAR type=gale_herald view=front reflection=r release=[P: (863.3613, 770.2255), S: (193.8039, 173.7371)] branch=[P: (862.618, 770.2255), S: (193.8039, 173.7371)] CHANGED
HUD05 CLEAR type=gale_herald view=rear reflection=l release=[P: (863.3613, 770.2255), S: (193.8039, 173.7371)] branch=[P: (863.3613, 770.2255), S: (193.8039, 173.7371)] MATCH
HUD05 CLEAR type=gale_herald view=rear reflection=r release=[P: (863.3613, 770.2255), S: (193.8039, 173.7371)] branch=[P: (863.3613, 770.2255), S: (193.8039, 173.7371)] MATCH
HUD05 CLEAR type=arc_thrall view=front reflection=l release=[P: (886.3738, 765.8331), S: (141.7788, 158.1296)] branch=[P: (886.3738, 765.8331), S: (141.7788, 158.1296)] MATCH
HUD05 CLEAR type=arc_thrall view=front reflection=r release=[P: (886.3738, 765.8331), S: (141.7788, 158.1296)] branch=[P: (892.3196, 765.8331), S: (141.7788, 158.1296)] CHANGED
HUD05 CLEAR type=arc_thrall view=rear reflection=l release=[P: (886.3738, 765.8331), S: (141.7788, 158.1296)] branch=[P: (886.3738, 765.8331), S: (141.7788, 158.1296)] MATCH
HUD05 CLEAR type=arc_thrall view=rear reflection=r release=[P: (886.3738, 765.8331), S: (141.7788, 158.1296)] branch=[P: (886.3738, 765.8331), S: (141.7788, 158.1296)] MATCH
HUD05 CLEAR type=gloam_stalker view=front reflection=l release=[P: (882.6849, 788.806), S: (155.1567, 155.1567)] branch=[P: (882.6849, 788.806), S: (155.1567, 155.1567)] MATCH
HUD05 CLEAR type=gloam_stalker view=front reflection=r release=[P: (882.6849, 788.806), S: (155.1567, 155.1567)] branch=[P: (881.9417, 788.806), S: (155.1567, 155.1567)] CHANGED
HUD05 CLEAR type=gloam_stalker view=rear reflection=l release=[P: (882.6849, 788.806), S: (155.1567, 155.1567)] branch=[P: (882.6849, 788.806), S: (155.1567, 155.1567)] MATCH
HUD05 CLEAR type=gloam_stalker view=rear reflection=r release=[P: (882.6849, 788.806), S: (155.1567, 155.1567)] branch=[P: (882.6849, 788.806), S: (155.1567, 155.1567)] MATCH
HUD05 CLEAR type=burrow_grub view=front reflection=l release=[P: (894.6408, 855.304), S: (120.2553, 74.59212)] branch=[P: (894.6408, 855.304), S: (120.2553, 74.59212)] MATCH
HUD05 CLEAR type=burrow_grub view=front reflection=r release=[P: (894.6408, 855.304), S: (120.2553, 74.59212)] branch=[P: (904.527, 855.304), S: (120.2553, 74.59212)] CHANGED
HUD05 CLEAR type=burrow_grub view=rear reflection=l release=[P: (894.6408, 855.304), S: (120.2553, 74.59212)] branch=[P: (894.6408, 855.304), S: (120.2553, 74.59212)] MATCH
HUD05 CLEAR type=burrow_grub view=rear reflection=r release=[P: (894.6408, 855.304), S: (120.2553, 74.59212)] branch=[P: (894.6408, 855.304), S: (120.2553, 74.59212)] MATCH
HUD05 CLEAR type=ember_tick view=front reflection=l release=[P: (908.2973, 822.0906), S: (116.6581, 101.9573)] branch=[P: (908.2973, 822.0906), S: (116.6581, 101.9573)] MATCH
HUD05 CLEAR type=ember_tick view=front reflection=r release=[P: (908.2973, 822.0906), S: (116.6581, 101.9573)] branch=[P: (894.2357, 822.0906), S: (116.6581, 101.9573)] CHANGED
HUD05 CLEAR type=ember_tick view=rear reflection=l release=[P: (908.2973, 822.0906), S: (116.6581, 101.9573)] branch=[P: (908.2973, 822.0906), S: (116.6581, 101.9573)] MATCH
HUD05 CLEAR type=ember_tick view=rear reflection=r release=[P: (908.2973, 822.0906), S: (116.6581, 101.9573)] branch=[P: (908.2973, 822.0906), S: (116.6581, 101.9573)] MATCH
HUD05 CLEAR type=ember_hoarder view=front reflection=l release=[P: (908.2973, 822.0906), S: (116.6581, 101.9573)] branch=[P: (908.2973, 822.0906), S: (116.6581, 101.9573)] MATCH
HUD05 CLEAR type=ember_hoarder view=front reflection=r release=[P: (908.2973, 822.0906), S: (116.6581, 101.9573)] branch=[P: (894.2357, 822.0906), S: (116.6581, 101.9573)] CHANGED
HUD05 CLEAR type=ember_hoarder view=rear reflection=l release=[P: (908.2973, 822.0906), S: (116.6581, 101.9573)] branch=[P: (908.2973, 822.0906), S: (116.6581, 101.9573)] MATCH
HUD05 CLEAR type=ember_hoarder view=rear reflection=r release=[P: (908.2973, 822.0906), S: (116.6581, 101.9573)] branch=[P: (908.2973, 822.0906), S: (116.6581, 101.9573)] MATCH
HUD05 CLEAR type=storm_capacitor view=front reflection=l release=[P: (889.3738, 759.0773), S: (141.7788, 184.8853)] branch=[P: (889.3738, 759.0773), S: (141.7788, 184.8853)] MATCH
HUD05 CLEAR type=storm_capacitor view=front reflection=r release=[P: (889.3738, 759.0773), S: (141.7788, 184.8853)] branch=[P: (888.6306, 759.0773), S: (141.7788, 184.8853)] CHANGED
HUD05 CLEAR type=storm_capacitor view=rear reflection=l release=[P: (889.3738, 759.0773), S: (141.7788, 184.8853)] branch=[P: (889.3738, 759.0773), S: (141.7788, 184.8853)] MATCH
HUD05 CLEAR type=storm_capacitor view=rear reflection=r release=[P: (889.3738, 759.0773), S: (141.7788, 184.8853)] branch=[P: (889.3738, 759.0773), S: (141.7788, 184.8853)] MATCH
HUD05 CLEAR type=hollow_mimic view=front reflection=l release=[P: (913.1567, 773.9417), S: (94.95624, 170.021)] branch=[P: (913.1567, 773.9417), S: (94.95624, 170.021)] MATCH
HUD05 CLEAR type=hollow_mimic view=front reflection=r release=[P: (913.1567, 773.9417), S: (94.95624, 170.021)] branch=[P: (911.6703, 773.9417), S: (94.95624, 170.021)] CHANGED
HUD05 CLEAR type=hollow_mimic view=rear reflection=l release=[P: (913.1567, 773.9417), S: (94.95624, 170.021)] branch=[P: (913.1567, 773.9417), S: (94.95624, 170.021)] MATCH
HUD05 CLEAR type=hollow_mimic view=rear reflection=r release=[P: (913.1567, 773.9417), S: (94.95624, 170.021)] branch=[P: (913.1567, 773.9417), S: (94.95624, 170.021)] MATCH
HUD05 CLEAR type=briar_weaver view=front reflection=l release=[P: (890.117, 784.3467), S: (141.0356, 159.616)] branch=[P: (890.117, 784.3467), S: (141.0356, 159.616)] MATCH
HUD05 CLEAR type=briar_weaver view=front reflection=r release=[P: (890.117, 784.3467), S: (141.0356, 159.616)] branch=[P: (888.6306, 784.3467), S: (141.0356, 159.616)] CHANGED
HUD05 CLEAR type=briar_weaver view=rear reflection=l release=[P: (890.117, 784.3467), S: (141.0356, 159.616)] branch=[P: (890.117, 784.3467), S: (141.0356, 159.616)] MATCH
HUD05 CLEAR type=briar_weaver view=rear reflection=r release=[P: (890.117, 784.3467), S: (141.0356, 159.616)] branch=[P: (890.117, 784.3467), S: (141.0356, 159.616)] MATCH
HUD05 CLEAR type=slag_mortar view=front reflection=l release=[P: (888.0817, 771.444), S: (145.5841, 172.6371)] branch=[P: (888.0817, 771.444), S: (145.5841, 172.6371)] MATCH
HUD05 CLEAR type=slag_mortar view=front reflection=r release=[P: (888.0817, 771.444), S: (145.5841, 172.6371)] branch=[P: (887.3088, 771.444), S: (145.5841, 172.6371)] CHANGED
HUD05 CLEAR type=slag_mortar view=rear reflection=l release=[P: (888.0817, 771.444), S: (145.5841, 172.6371)] branch=[P: (888.0817, 771.444), S: (145.5841, 172.6371)] MATCH
HUD05 CLEAR type=slag_mortar view=rear reflection=r release=[P: (888.0817, 771.444), S: (145.5841, 172.6371)] branch=[P: (888.0817, 771.444), S: (145.5841, 172.6371)] MATCH
HUD05 CLEAR type=glacial_mirror view=front reflection=l release=[P: (882.9688, 749.0231), S: (163.3321, 178.9396)] branch=[P: (882.9688, 749.0231), S: (163.3321, 178.9396)] MATCH
HUD05 CLEAR type=glacial_mirror view=front reflection=r release=[P: (882.9688, 749.0231), S: (163.3321, 178.9396)] branch=[P: (874.1543, 749.0231), S: (163.3321, 178.9396)] CHANGED
HUD05 CLEAR type=glacial_mirror view=rear reflection=l release=[P: (882.9688, 749.0231), S: (163.3321, 178.9396)] branch=[P: (882.9688, 749.0231), S: (163.3321, 178.9396)] MATCH
HUD05 CLEAR type=glacial_mirror view=rear reflection=r release=[P: (882.9688, 749.0231), S: (163.3321, 178.9396)] branch=[P: (882.9688, 749.0231), S: (163.3321, 178.9396)] MATCH
HUD05 CLEAR type=gust_shrike view=front reflection=l release=[P: (902.7672, 806.8523), S: (115.0231, 138.9918)] branch=[P: (902.7672, 806.8523), S: (115.0231, 138.9918)] MATCH
HUD05 CLEAR type=gust_shrike view=front reflection=r release=[P: (902.7672, 806.8523), S: (115.0231, 138.9918)] branch=[P: (902.2097, 806.8523), S: (115.0231, 138.9918)] CHANGED
HUD05 CLEAR type=gust_shrike view=rear reflection=l release=[P: (902.7672, 806.8523), S: (115.0231, 138.9918)] branch=[P: (902.7672, 806.8523), S: (115.0231, 138.9918)] MATCH
HUD05 CLEAR type=gust_shrike view=rear reflection=r release=[P: (902.7672, 806.8523), S: (115.0231, 138.9918)] branch=[P: (902.7672, 806.8523), S: (115.0231, 138.9918)] MATCH
HUD05 CLEAR type=gallows_roc view=front reflection=l release=[P: (866.6841, 730.0689), S: (189.196, 198.5977)] branch=[P: (866.6841, 730.0689), S: (189.196, 198.5977)] MATCH
HUD05 CLEAR type=gallows_roc view=front reflection=r release=[P: (866.6841, 730.0689), S: (189.196, 198.5977)] branch=[P: (864.1201, 730.0689), S: (189.196, 198.5977)] CHANGED
HUD05 CLEAR type=gallows_roc view=rear reflection=l release=[P: (866.6841, 730.0689), S: (189.196, 198.5977)] branch=[P: (866.6841, 730.0689), S: (189.196, 198.5977)] MATCH
HUD05 CLEAR type=gallows_roc view=rear reflection=r release=[P: (866.6841, 730.0689), S: (189.196, 198.5977)] branch=[P: (866.6841, 730.0689), S: (189.196, 198.5977)] MATCH
HUD05 CLEAR type=storm_cantor view=front reflection=l release=[P: (906.8311, 736.1567), S: (117.9959, 186.3718)] branch=[P: (906.8311, 736.1567), S: (117.9959, 186.3718)] MATCH
HUD05 CLEAR type=storm_cantor view=front reflection=r release=[P: (906.8311, 736.1567), S: (117.9959, 186.3718)] branch=[P: (896.0544, 736.1567), S: (117.9959, 186.3718)] CHANGED
HUD05 CLEAR type=storm_cantor view=rear reflection=l release=[P: (906.8311, 736.1567), S: (117.9959, 186.3718)] branch=[P: (906.8311, 736.1567), S: (117.9959, 186.3718)] MATCH
HUD05 CLEAR type=storm_cantor view=rear reflection=r release=[P: (906.8311, 736.1567), S: (117.9959, 186.3718)] branch=[P: (906.8311, 736.1567), S: (117.9959, 186.3718)] MATCH
HUD05 CLEAR type=rimejaw view=front reflection=l release=[P: (858.2795, 760.6956), S: (209.7087, 177.2302)] branch=[P: (858.2795, 760.6956), S: (209.7087, 177.2302)] MATCH
HUD05 CLEAR type=rimejaw view=front reflection=r release=[P: (858.2795, 760.6956), S: (209.7087, 177.2302)] branch=[P: (852.0117, 760.6956), S: (209.7087, 177.2302)] CHANGED
HUD05 CLEAR type=rimejaw view=rear reflection=l release=[P: (858.2795, 760.6956), S: (209.7087, 177.2302)] branch=[P: (858.2795, 760.6956), S: (209.7087, 177.2302)] MATCH
HUD05 CLEAR type=rimejaw view=rear reflection=r release=[P: (858.2795, 760.6956), S: (209.7087, 177.2302)] branch=[P: (858.2795, 760.6956), S: (209.7087, 177.2302)] MATCH
HUD05 CLEAR type=ashen_reaver view=front reflection=l release=[P: (848.1788, 717.2302), S: (181.5037, 213.1275)] branch=[P: (848.1788, 717.2302), S: (181.5037, 213.1275)] MATCH
HUD05 CLEAR type=ashen_reaver view=front reflection=r release=[P: (848.1788, 717.2302), S: (181.5037, 213.1275)] branch=[P: (889.6317, 717.2302), S: (181.5037, 213.1275)] CHANGED
HUD05 CLEAR type=ashen_reaver view=rear reflection=l release=[P: (848.1788, 717.2302), S: (181.5037, 213.1275)] branch=[P: (848.1788, 717.2302), S: (181.5037, 213.1275)] MATCH
HUD05 CLEAR type=ashen_reaver view=rear reflection=r release=[P: (848.1788, 717.2302), S: (181.5037, 213.1275)] branch=[P: (848.1788, 717.2302), S: (181.5037, 213.1275)] MATCH
HUD05 CLEAR type=lightning_wisp view=front reflection=l release=[P: (923.0451, 806.1097), S: (70.66795, 92.90497)] branch=[P: (923.0451, 806.1097), S: (70.66795, 92.90497)] MATCH
HUD05 CLEAR type=lightning_wisp view=front reflection=r release=[P: (923.0451, 806.1097), S: (70.66795, 92.90497)] branch=[P: (926.0773, 806.1097), S: (70.66795, 92.90497)] CHANGED
HUD05 CLEAR type=lightning_wisp view=rear reflection=l release=[P: (923.0451, 806.1097), S: (70.66795, 92.90497)] branch=[P: (923.0451, 806.1097), S: (70.66795, 92.90497)] MATCH
HUD05 CLEAR type=lightning_wisp view=rear reflection=r release=[P: (923.0451, 806.1097), S: (70.66795, 92.90497)] branch=[P: (923.0451, 806.1097), S: (70.66795, 92.90497)] MATCH
HUD05 CLEAR type=veilbound_acolyte view=front reflection=l release=[P: (891.3403, 747.9247), S: (118.7391, 170.021)] branch=[P: (891.3403, 747.9247), S: (118.7391, 170.021)] MATCH
HUD05 CLEAR type=veilbound_acolyte view=front reflection=r release=[P: (891.3403, 747.9247), S: (118.7391, 170.021)] branch=[P: (891.3403, 747.9247), S: (118.7391, 170.021)] MATCH
HUD05 CLEAR type=veilbound_acolyte view=rear reflection=l release=[P: (891.3403, 747.9247), S: (118.7391, 170.021)] branch=[P: (891.3403, 747.9247), S: (118.7391, 170.021)] MATCH
HUD05 CLEAR type=veilbound_acolyte view=rear reflection=r release=[P: (891.3403, 747.9247), S: (118.7391, 170.021)] branch=[P: (891.3403, 747.9247), S: (118.7391, 170.021)] MATCH
HUD05 CLEAR type=crawler view=front reflection=l release=[P: (916.996, 830.0352), S: (88.38621, 92.19147)] branch=[P: (916.996, 830.0352), S: (88.38621, 92.19147)] MATCH
HUD05 CLEAR type=crawler view=front reflection=r release=[P: (916.996, 830.0352), S: (88.38621, 92.19147)] branch=[P: (914.6177, 830.0352), S: (88.38621, 92.19147)] CHANGED
HUD05 CLEAR type=crawler view=rear reflection=l release=[P: (916.996, 830.0352), S: (88.38621, 92.19147)] branch=[P: (916.996, 830.0352), S: (88.38621, 92.19147)] MATCH
HUD05 CLEAR type=crawler view=rear reflection=r release=[P: (916.996, 830.0352), S: (88.38621, 92.19147)] branch=[P: (916.996, 830.0352), S: (88.38621, 92.19147)] MATCH
HUD05 CLEAR type=acolyte view=front reflection=l release=[P: (889.4822, 744.9518), S: (118.7391, 170.021)] branch=[P: (889.4822, 744.9518), S: (118.7391, 170.021)] MATCH
HUD05 CLEAR type=acolyte view=front reflection=r release=[P: (889.4822, 744.9518), S: (118.7391, 170.021)] branch=[P: (911.7786, 744.9518), S: (118.7391, 170.021)] CHANGED
HUD05 CLEAR type=acolyte view=rear reflection=l release=[P: (889.4822, 744.9518), S: (118.7391, 170.021)] branch=[P: (889.4822, 744.9518), S: (118.7391, 170.021)] MATCH
HUD05 CLEAR type=acolyte view=rear reflection=r release=[P: (889.4822, 744.9518), S: (118.7391, 170.021)] branch=[P: (889.4822, 744.9518), S: (118.7391, 170.021)] MATCH
HUD05 CLEAR type=harrier view=front reflection=l release=[P: (853.0646, 770.5928), S: (154.4135, 152.9271)] branch=[P: (853.0646, 770.5928), S: (154.4135, 152.9271)] MATCH
HUD05 CLEAR type=harrier view=front reflection=r release=[P: (853.0646, 770.5928), S: (154.4135, 152.9271)] branch=[P: (912.522, 770.5928), S: (154.4135, 152.9271)] CHANGED
HUD05 CLEAR type=harrier view=rear reflection=l release=[P: (853.0646, 770.5928), S: (154.4135, 152.9271)] branch=[P: (853.0646, 770.5928), S: (154.4135, 152.9271)] MATCH
HUD05 CLEAR type=harrier view=rear reflection=r release=[P: (853.0646, 770.5928), S: (154.4135, 152.9271)] branch=[P: (853.0646, 770.5928), S: (154.4135, 152.9271)] MATCH
HUD05 CLEAR type=warden view=front reflection=l release=[P: (869.616, 718.9542), S: (176.3829, 203.5698)] branch=[P: (869.616, 718.9542), S: (176.3829, 203.5698)] MATCH
HUD05 CLEAR type=warden view=front reflection=r release=[P: (869.616, 718.9542), S: (176.3829, 203.5698)] branch=[P: (874.001, 718.9542), S: (176.3829, 203.5698)] CHANGED
HUD05 CLEAR type=warden view=rear reflection=l release=[P: (869.616, 718.9542), S: (176.3829, 203.5698)] branch=[P: (869.616, 718.9542), S: (176.3829, 203.5698)] MATCH
HUD05 CLEAR type=warden view=rear reflection=r release=[P: (869.616, 718.9542), S: (176.3829, 203.5698)] branch=[P: (869.616, 718.9542), S: (176.3829, 203.5698)] MATCH
HUD05 CLEAR type=cinder_ooze view=front reflection=l release=[P: (885.1022, 786.4803), S: (145.7327, 141.4667)] branch=[P: (885.1022, 786.4803), S: (145.7327, 141.4667)] MATCH
HUD05 CLEAR type=cinder_ooze view=front reflection=r release=[P: (885.1022, 786.4803), S: (145.7327, 141.4667)] branch=[P: (889.1651, 786.4803), S: (145.7327, 141.4667)] CHANGED
HUD05 CLEAR type=cinder_ooze view=rear reflection=l release=[P: (885.1022, 786.4803), S: (145.7327, 141.4667)] branch=[P: (885.1022, 786.4803), S: (145.7327, 141.4667)] MATCH
HUD05 CLEAR type=cinder_ooze view=rear reflection=r release=[P: (885.1022, 786.4803), S: (145.7327, 141.4667)] branch=[P: (885.1022, 786.4803), S: (145.7327, 141.4667)] MATCH
HUD05 CLEAR type=cinder_droplet view=front reflection=l release=[P: (920.0402, 852.7241), S: (81.25134, 65.85191)] branch=[P: (920.0402, 852.7241), S: (81.25134, 65.85191)] MATCH
HUD05 CLEAR type=cinder_droplet view=front reflection=r release=[P: (920.0402, 852.7241), S: (81.25134, 65.85191)] branch=[P: (918.7084, 852.7241), S: (81.25134, 65.85191)] CHANGED
HUD05 CLEAR type=cinder_droplet view=rear reflection=l release=[P: (920.0402, 852.7241), S: (81.25134, 65.85191)] branch=[P: (920.0402, 852.7241), S: (81.25134, 65.85191)] MATCH
HUD05 CLEAR type=cinder_droplet view=rear reflection=r release=[P: (920.0402, 852.7241), S: (81.25134, 65.85191)] branch=[P: (920.0402, 852.7241), S: (81.25134, 65.85191)] MATCH
HUD05 CLEAR type=frostglass_lancer view=front reflection=l release=[P: (888.7643, 731.1567), S: (158.1296, 186.3718)] branch=[P: (888.7643, 731.1567), S: (158.1296, 186.3718)] MATCH
HUD05 CLEAR type=frostglass_lancer view=front reflection=r release=[P: (888.7643, 731.1567), S: (158.1296, 186.3718)] branch=[P: (873.1567, 731.1567), S: (158.1296, 186.3718)] CHANGED
HUD05 CLEAR type=frostglass_lancer view=rear reflection=l release=[P: (888.7643, 731.1567), S: (158.1296, 186.3718)] branch=[P: (888.7643, 731.1567), S: (158.1296, 186.3718)] MATCH
HUD05 CLEAR type=frostglass_lancer view=rear reflection=r release=[P: (888.7643, 731.1567), S: (158.1296, 186.3718)] branch=[P: (888.7643, 731.1567), S: (158.1296, 186.3718)] MATCH
HUD05 CLEAR type=grave_surgeon view=front reflection=l release=[P: (881.344, 772.8967), S: (124.5362, 145.6584)] branch=[P: (881.344, 772.8967), S: (124.5362, 145.6584)] MATCH
HUD05 CLEAR type=grave_surgeon view=front reflection=r release=[P: (881.344, 772.8967), S: (124.5362, 145.6584)] branch=[P: (914.1198, 772.8967), S: (124.5362, 145.6584)] CHANGED
HUD05 CLEAR type=grave_surgeon view=rear reflection=l release=[P: (881.344, 772.8967), S: (124.5362, 145.6584)] branch=[P: (881.344, 772.8967), S: (124.5362, 145.6584)] MATCH
HUD05 CLEAR type=grave_surgeon view=rear reflection=r release=[P: (881.344, 772.8967), S: (124.5362, 145.6584)] branch=[P: (881.344, 772.8967), S: (124.5362, 145.6584)] MATCH
HUD05 CLEAR type=chainbound_gaoler view=front reflection=l release=[P: (900.8298, 735.4933), S: (125.7254, 184.5881)] branch=[P: (900.8298, 735.4933), S: (125.7254, 184.5881)] MATCH
HUD05 CLEAR type=chainbound_gaoler view=front reflection=r release=[P: (900.8298, 735.4933), S: (125.7254, 184.5881)] branch=[P: (894.2895, 735.4933), S: (125.7254, 184.5881)] CHANGED
HUD05 CLEAR type=chainbound_gaoler view=rear reflection=l release=[P: (900.8298, 735.4933), S: (125.7254, 184.5881)] branch=[P: (900.8298, 735.4933), S: (125.7254, 184.5881)] MATCH
HUD05 CLEAR type=chainbound_gaoler view=rear reflection=r release=[P: (900.8298, 735.4933), S: (125.7254, 184.5881)] branch=[P: (900.8298, 735.4933), S: (125.7254, 184.5881)] MATCH
HUD05 CLEAR type=bile_bloomer view=front reflection=l release=[P: (898.1014, 791.5965), S: (123.689, 152.4514)] branch=[P: (898.1014, 791.5965), S: (123.689, 152.4514)] MATCH
HUD05 CLEAR type=bile_bloomer view=front reflection=r release=[P: (898.1014, 791.5965), S: (123.689, 152.4514)] branch=[P: (897.4623, 791.5965), S: (123.689, 152.4514)] CHANGED
HUD05 CLEAR type=bile_bloomer view=rear reflection=l release=[P: (898.1014, 791.5965), S: (123.689, 152.4514)] branch=[P: (898.1014, 791.5965), S: (123.689, 152.4514)] MATCH
HUD05 CLEAR type=bile_bloomer view=rear reflection=r release=[P: (898.1014, 791.5965), S: (123.689, 152.4514)] branch=[P: (898.1014, 791.5965), S: (123.689, 152.4514)] MATCH
HUD05 CLEAR type=tharokh view=front reflection=l release=[P: (811.2977, 697.218), S: (355.5648, 306.6612)] branch=[P: (811.2977, 697.218), S: (355.5648, 306.6612)] MATCH
HUD05 CLEAR type=tharokh view=front reflection=r release=[P: (756.6306, 697.218), S: (355.5648, 306.6612)] branch=[P: (753.1375, 697.218), S: (355.5648, 306.6612)] CHANGED
HUD05 CLEAR type=tharokh view=rear reflection=l release=[P: (783.1705, 745.6509), S: (334.6061, 306.6612)] branch=[P: (783.1705, 745.6509), S: (334.6061, 306.6612)] MATCH
HUD05 CLEAR type=tharokh view=rear reflection=r release=[P: (802.2234, 745.6509), S: (334.6061, 306.6612)] branch=[P: (802.2234, 745.6509), S: (334.6061, 306.6612)] MATCH
HUD05 CLEAR type=vyraketh view=front reflection=l release=[P: (867.021, 728.6519), S: (242.1427, 263.0716)] branch=[P: (867.021, 728.6519), S: (242.1427, 263.0716)] MATCH
HUD05 CLEAR type=vyraketh view=front reflection=r release=[P: (867.021, 728.6519), S: (242.1427, 263.0716)] branch=[P: (810.8364, 728.6519), S: (242.1427, 263.0716)] CHANGED
HUD05 CLEAR type=vyraketh view=rear reflection=l release=[P: (867.021, 728.6519), S: (242.1427, 263.0716)] branch=[P: (867.021, 728.6519), S: (242.1427, 263.0716)] MATCH
HUD05 CLEAR type=vyraketh view=rear reflection=r release=[P: (867.021, 728.6519), S: (242.1427, 263.0716)] branch=[P: (867.021, 728.6519), S: (242.1427, 263.0716)] MATCH
HUD05 CLEAR type=vaeloryx view=front reflection=l release=[P: (846.4974, 806.6029), S: (248.7722, 179.7869)] branch=[P: (846.4974, 806.6029), S: (248.7722, 179.7869)] MATCH
HUD05 CLEAR type=vaeloryx view=front reflection=r release=[P: (846.4974, 806.6029), S: (248.7722, 179.7869)] branch=[P: (824.7303, 806.6029), S: (248.7722, 179.7869)] CHANGED
HUD05 CLEAR type=vaeloryx view=rear reflection=l release=[P: (846.4974, 806.6029), S: (248.7722, 179.7869)] branch=[P: (846.4974, 806.6029), S: (248.7722, 179.7869)] MATCH
HUD05 CLEAR type=vaeloryx view=rear reflection=r release=[P: (846.4974, 806.6029), S: (248.7722, 179.7869)] branch=[P: (846.4974, 806.6029), S: (248.7722, 179.7869)] MATCH
HUD05 CLEAR type=iskaldra view=front reflection=l release=[P: (835.0638, 708.5228), S: (295.0745, 300.3662)] branch=[P: (835.0638, 708.5228), S: (295.0745, 300.3662)] MATCH
HUD05 CLEAR type=iskaldra view=front reflection=r release=[P: (835.0638, 708.5228), S: (295.0745, 300.3662)] branch=[P: (789.8616, 708.5228), S: (295.0745, 300.3662)] CHANGED
HUD05 CLEAR type=iskaldra view=rear reflection=l release=[P: (835.0638, 708.5228), S: (295.0745, 300.3662)] branch=[P: (835.0638, 708.5228), S: (295.0745, 300.3662)] MATCH
HUD05 CLEAR type=iskaldra view=rear reflection=r release=[P: (835.0638, 708.5228), S: (295.0745, 300.3662)] branch=[P: (835.0638, 708.5228), S: (295.0745, 300.3662)] MATCH
HUD05 CLEAR type=noctyrax view=front reflection=l release=[P: (870.1902, 756.8123), S: (231.9458, 230.5634)] branch=[P: (870.1902, 756.8123), S: (231.9458, 230.5634)] MATCH
HUD05 CLEAR type=noctyrax view=front reflection=r release=[P: (870.1902, 756.8123), S: (231.9458, 230.5634)] branch=[P: (817.864, 756.8123), S: (231.9458, 230.5634)] CHANGED
HUD05 CLEAR type=noctyrax view=rear reflection=l release=[P: (745.8781, 691.4947), S: (342.5363, 345.301)] branch=[P: (745.8781, 691.4947), S: (342.5363, 345.301)] MATCH
HUD05 CLEAR type=noctyrax view=rear reflection=r release=[P: (831.5856, 691.4947), S: (342.5363, 345.301)] branch=[P: (831.5856, 691.4947), S: (342.5363, 345.301)] MATCH
HUD05 CLEAR type=zekarion view=front reflection=l release=[P: (816.7045, 636.9069), S: (348.9874, 348.9874)] branch=[P: (816.7045, 636.9069), S: (348.9874, 348.9874)] MATCH
HUD05 CLEAR type=zekarion view=front reflection=r release=[P: (816.7045, 636.9069), S: (348.9874, 348.9874)] branch=[P: (816.7045, 636.9069), S: (348.9874, 348.9874)] MATCH
HUD05 CLEAR type=zekarion view=rear reflection=l release=[P: (791.7206, 675.9868), S: (387.222, 361.4829)] branch=[P: (791.7206, 675.9868), S: (387.222, 361.4829)] MATCH
HUD05 CLEAR type=zekarion view=rear reflection=r release=[P: (741.0575, 675.9868), S: (387.222, 361.4829)] branch=[P: (741.0575, 675.9868), S: (387.222, 361.4829)] MATCH
HUD05 CLEAR SUMMARY rows=176 changed=41 dragons=6 no_renderer=44 PASS
```

## Painted texel overlap

```text
HUD05 OVERLAP type=tharokh view=front reflection=l painted_texel_centres_under_intent release=0 branch=0 PASS
HUD05 OVERLAP type=tharokh view=front reflection=r painted_texel_centres_under_intent release=0 branch=0 PASS
HUD05 OVERLAP type=vyraketh view=front reflection=l painted_texel_centres_under_intent release=70 branch=70 PASS
HUD05 OVERLAP type=vyraketh view=front reflection=r painted_texel_centres_under_intent release=0 branch=0 PASS
HUD05 OVERLAP type=vaeloryx view=front reflection=l painted_texel_centres_under_intent release=6 branch=6 PASS
HUD05 OVERLAP type=vaeloryx view=front reflection=r painted_texel_centres_under_intent release=42 branch=21 FAIL
HUD05 OVERLAP DETAIL type=vaeloryx displayed_matches=true branch_clear=[P: (929.3923, 393.7263), S: (171.139, 124.397)] branch_lines=[[P: (1033.531, 315.674), S: (148.0, 42.0)], [P: (1055.531, 357.674), S: (73.0, 47.0)], [P: (1066.531, 404.674), S: (205.0, 47.0)]]
HUD05 OVERLAP type=iskaldra view=front reflection=l painted_texel_centres_under_intent release=0 branch=0 PASS
HUD05 OVERLAP type=iskaldra view=front reflection=r painted_texel_centres_under_intent release=0 branch=0 PASS
HUD05 OVERLAP type=zekarion view=front reflection=l painted_texel_centres_under_intent release=0 branch=0 PASS
HUD05 OVERLAP type=zekarion view=front reflection=r painted_texel_centres_under_intent release=0 branch=0 PASS
HUD05 OVERLAP type=noctyrax view=front reflection=l painted_texel_centres_under_intent release=0 branch=0 PASS
HUD05 OVERLAP type=noctyrax view=front reflection=r painted_texel_centres_under_intent release=1584 branch=100 FAIL
HUD05 OVERLAP DETAIL type=noctyrax displayed_matches=true branch_clear=[P: (923.6764, 347.2672), S: (164.9005, 163.9319)] branch_lines=[[P: (766.6764, 406.0984), S: (170.0, 42.0)], [P: (736.6764, 448.0984), S: (200.0, 47.0)], [P: (629.6764, 495.0984), S: (307.0, 77.0)]]
```

## Encounter parity

```text
HUD05 SWEEP DIFFERENCE seed=1 room=(7, -5) type=frostglass_lancer view=rear reflected=false release=[[P: (1053.61, 533.0419), S: (336.0, 194.0)], [[P: (1053.61, 533.0419), S: (203.0, 42.0)], [P: (1075.61, 575.0419), S: (70.0, 47.0)], [P: (1086.61, 622.0419), S: (204.0, 58.0)], [P: (1097.61, 680.0419), S: (292.0, 47.0)]], (-72.0, 36.0), "right"] branch=[[P: (1056.384, 533.0419), S: (336.0, 194.0)], [[P: (1056.384, 533.0419), S: (203.0, 42.0)], [P: (1078.384, 575.0419), S: (70.0, 47.0)], [P: (1089.384, 622.0419), S: (204.0, 58.0)], [P: (1100.384, 680.0419), S: (292.0, 47.0)]], (-69.22583, 36.0), "right"]
HUD05 SWEEP DIFFERENCE seed=1 room=(19, -16) type=warden view=rear reflected=false release=[[P: (940.999, 485.3175), S: (240.0001, 89.00003)], [[P: (940.999, 485.3175), S: (147.0, 42.0)], [P: (962.999, 527.3175), S: (218.0, 47.0)]], (0.0, 0.0), "right"] branch=[[P: (940.999, 503.3175), S: (240.0001, 89.00003)], [[P: (940.999, 503.3175), S: (147.0, 42.0)], [P: (962.999, 545.3175), S: (218.0, 47.0)]], (0.0, 18.0), "right"]
HUD05 SWEEP DIFFERENCE seed=2 room=(7, -2) type=warden view=rear reflected=false release=[[P: (648.2789, 340.002), S: (239.0, 89.0)], [[P: (648.2789, 340.002), S: (147.0, 42.0)], [P: (670.2789, 382.002), S: (217.0, 47.0)]], (-16.72009, -7.315521), "right"] branch=[[P: (647.0, 340.002), S: (239.0, 89.0)], [[P: (647.0, 340.002), S: (147.0, 42.0)], [P: (669.0, 382.002), S: (217.0, 47.0)]], (-17.99902, -7.315521), "right"]
HUD05 SWEEP DIFFERENCE seed=2 room=(7, -2) type=briar_weaver view=rear reflected=false release=[[P: (825.7264, 537.3156), S: (178.0, 89.00006)], [[P: (825.7264, 537.3156), S: (178.0, 42.0)], [P: (847.7264, 579.3157), S: (122.0, 47.0)]], (-8.426147, 31.96896), "right"] branch=[[P: (819.6263, 537.3156), S: (178.0, 89.00006)], [[P: (819.6263, 537.3156), S: (178.0, 42.0)], [P: (841.6263, 579.3157), S: (122.0, 47.0)]], (-14.52625, 31.96896), "right"]
HUD05 SWEEP DIFFERENCE seed=2 room=(9, -7) type=acolyte view=rear reflected=false release=[[P: (710.996, 534.3784), S: (232.0, 136.0)], [[P: (710.996, 534.3784), S: (232.0, 42.0)], [P: (732.996, 576.3784), S: (73.0, 47.0)], [P: (743.996, 623.3784), S: (73.0, 47.0)]], (-8.225281, 40.30249), "right"] branch=[[P: (708.6177, 534.3784), S: (232.0, 136.0)], [[P: (708.6177, 534.3784), S: (232.0, 42.0)], [P: (730.6177, 576.3784), S: (73.0, 47.0)], [P: (741.6177, 623.3784), S: (73.0, 47.0)]], (-10.60364, 40.30249), "right"]
HUD05 SWEEP DIFFERENCE seed=2 room=(10, -5) type=bile_bloomer view=rear reflected=false release=[[P: (937.1818, 403.013), S: (254.0001, 156.0)], [[P: (937.1818, 403.013), S: (196.0, 42.0)], [P: (959.1819, 445.013), S: (70.0, 47.0)], [P: (970.1819, 492.013), S: (221.0, 67.0)]], (-72.0, 0.0), "right"] branch=[[P: (939.5178, 403.013), S: (254.0001, 156.0)], [[P: (939.5178, 403.013), S: (196.0, 42.0)], [P: (961.5178, 445.013), S: (70.0, 47.0)], [P: (972.5178, 492.013), S: (221.0, 67.0)]], (-69.66406, 0.0), "right"]
HUD05 SWEEP DIFFERENCE seed=2 room=(10, -5) type=harrier view=rear reflected=false release=[[P: (871.1819, 549.4644), S: (107.0, 136.0)], [[P: (871.1819, 549.4644), S: (91.0, 42.0)], [P: (893.1819, 591.4644), S: (73.0, 47.0)], [P: (904.1819, 638.4644), S: (74.0, 47.0)]], (-31.29614, 29.7475), "right"] branch=[[P: (873.5178, 549.4644), S: (107.0, 136.0)], [[P: (873.5178, 549.4644), S: (91.0, 42.0)], [P: (895.5178, 591.4644), S: (73.0, 47.0)], [P: (906.5178, 638.4644), S: (74.0, 47.0)]], (-28.96021, 29.7475), "right"]
HUD05 SWEEP DIFFERENCE seed=3 room=(10, -3) type=harrier view=rear reflected=false release=[[P: (902.478, 405.6328), S: (107.0, 136.0)], [[P: (902.478, 405.6328), S: (91.0, 42.0)], [P: (924.478, 447.6328), S: (73.0, 47.0)], [P: (935.478, 494.6328), S: (74.0, 47.0)]], (0.0, -18.0), "right"] branch=[[P: (843.4204, 405.6328), S: (107.0, 136.0)], [[P: (843.4204, 405.6328), S: (91.0, 42.0)], [P: (865.4204, 447.6328), S: (73.0, 47.0)], [P: (876.4204, 494.6328), S: (74.0, 47.0)]], (-59.05762, -18.0), "right"]
HUD05 SWEEP DIFFERENCE seed=3 room=(10, -3) type=bile_bloomer view=rear reflected=false release=[[P: (1001.478, 583.0129), S: (246.0, 89.0)], [[P: (1001.478, 583.0129), S: (246.0, 42.0)], [P: (1023.478, 625.0129), S: (73.0, 47.0)]], (-7.703796, 0.0), "right"] branch=[[P: (993.6345, 583.0129), S: (246.0001, 89.0)], [[P: (993.6345, 583.0129), S: (246.0, 42.0)], [P: (1015.635, 625.0129), S: (73.0, 47.0)]], (-15.54736, 0.0), "right"]
HUD05 SWEEP DIFFERENCE seed=3 room=(18, -14) type=crawler view=rear reflected=false release=[[P: (901.478, 453.6176), S: (232.0, 136.0)], [[P: (901.478, 453.6176), S: (232.0, 42.0)], [P: (923.478, 495.6176), S: (73.0, 47.0)], [P: (934.4781, 542.6176), S: (72.0, 47.0)]], (-90.90424, 0.0), "right"] branch=[[P: (898.7264, 453.6176), S: (231.9999, 136.0)], [[P: (898.7264, 453.6176), S: (232.0, 42.0)], [P: (920.7264, 495.6176), S: (73.0, 47.0)], [P: (931.7264, 542.6176), S: (72.0, 47.0)]], (-93.65588, 0.0), "right"]
HUD05 SWEEP DIFFERENCE seed=3 room=(22, -18) type=hollow_mimic view=rear reflected=false release=[[P: (913.7568, 581.7076), S: (161.0001, 136.0)], [[P: (913.7568, 581.7076), S: (86.0, 42.0)], [P: (935.7568, 623.7076), S: (139.0, 47.0)], [P: (946.7568, 670.7076), S: (73.0, 47.0)]], (-81.3562, 13.76599), "right"] branch=[[P: (906.8069, 581.7076), S: (161.0, 136.0)], [[P: (906.8069, 581.7076), S: (86.0, 42.0)], [P: (928.8069, 623.7076), S: (139.0, 47.0)], [P: (939.8069, 670.7076), S: (73.0, 47.0)]], (-88.30609, 13.76599), "right"]
HUD05 SWEEP DIFFERENCE seed=4 room=(3, 3) type=storm_capacitor view=rear reflected=false release=[[P: (588.5471, 226.0773), S: (202.0, 89.0)], [[P: (588.5471, 226.0773), S: (124.0, 42.0)], [P: (610.5471, 268.0773), S: (180.0, 47.0)]], (-61.60547, -140.0), "right"] branch=[[P: (596.1526, 226.0773), S: (202.0, 89.0)], [[P: (596.1526, 226.0773), S: (124.0, 42.0)], [P: (618.1526, 268.0773), S: (180.0, 47.0)]], (-54.0, -140.0), "right"]
HUD05 SWEEP COVERAGE placements=4282 composition_ids=21/21 missing=[] off_scope=58
HUD05 SWEEP encounters=1165 placements_changed=347 changed_only_on_mirrored_fronts=false FAIL
```

## Inspection fixture and capture state

```text
INSPECTION_FIXTURE_VERIFIED {"mode":"combat","namespace":"Escape the Umbra Parallel hud05-state-noctyrax","ok":true,"save_path":"/private/tmp/labyrinth-godot-home/hud05-state-noctyrax/Library/Application Support/Escape the Umbra Parallel hud05-state-noctyrax/current_run.save","scenario":"dragon","state_contract":{"current_room":"24,0","enemy_types":["noctyrax","veilbound_acolyte","veilbound_acolyte"],"hand":["leather_roll","storm_beacon","bodkin_arrow","frostbolt","rallying_breath"],"mode":"combat","progression_embers":0,"progression_level":4,"progression_sha256":"6e089da53a85f3b8f9b95455b9a5be0eefd036612f58be7357580d42ba291fb6","relic_choices":[],"reward_cards":[],"run_state_sha256":"48bf04a402c03da679785791727ae7232ffa667e585baca548fca6c3465da846","surface_rules_version":5,"surfaces":{},"trap_elements":[],"trap_positions":[]}}
Inspection fixture manifest: /Users/borgerding/workspace/Labyrinth.worktrees/hud-05/.godot/hud05/fixtures/noctyrax.json
HUD05 CAPTURE type=noctyrax revision=branch view=front reflection=r pose=rest intent_lines=3 size=(1920, 1080) ui_scale=1.0 HEADLESS
INSPECTION_FIXTURE_VERIFIED {"mode":"combat","namespace":"Escape the Umbra Parallel hud05-state-iskaldra","ok":true,"save_path":"/private/tmp/labyrinth-godot-home/hud05-state-iskaldra/Library/Application Support/Escape the Umbra Parallel hud05-state-iskaldra/current_run.save","scenario":"dragon","state_contract":{"current_room":"4,0","enemy_types":["iskaldra","rime_spitter","rime_spitter"],"hand":["stone_plate","needle_flurry","molten_reach","kite_bash","crimson_draught"],"mode":"combat","progression_embers":0,"progression_level":1,"progression_sha256":"5d0c1f950083bd60fc11449638823330a3ad757b19c248936b621fda1ba98d3c","relic_choices":[],"reward_cards":[],"run_state_sha256":"b05f83082bf191de47a757e7f8c2157dafa53d37dcf4a902ded2cf7bb1f0579e","surface_rules_version":5,"surfaces":{},"trap_elements":["ice","ice"],"trap_positions":["3,6","6,6"]}}
Inspection fixture manifest: /Users/borgerding/workspace/Labyrinth.worktrees/hud-05/.godot/hud05/fixtures/iskaldra.json
HUD05 CAPTURE type=iskaldra revision=branch view=front reflection=r pose=rest intent_lines=4 size=(1920, 1080) ui_scale=1.0 HEADLESS
HUD05 CAPTURE type=iskaldra revision=branch view=front reflection=r pose=rest intent_lines=4 size=(1920, 1080) ui_scale=1.0 HEADLESS
```


## Proof for the design owner

Run the following in a macOS window-server session. The script checks the release revision and stages the two capture scripts in its ignored `.godot` directory. It generates and verifies a production fight for each dragon in each checkout, then runs the windowed visual probe with the full cel look. The capture checks the front pose, reflection, rest phase, and expanded intent before writing a PNG. The runner checks the 1920×1080 dimensions and rendered board variation.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/hud-05 && sh tools/hud05/windowed.sh /Users/borgerding/workspace/Labyrinth.worktrees/release "/private/tmp/labyrinth_codex/hud05-windowed-$(date +%s)"
```

The exact `tools/inspection_fixture.py` and `tools/visual_probe_runner.py` invocations are in `tools/hud05/windowed.sh`. Compare these sibling images in the proof directory.

| Fight | Release | Branch |
| --- | --- | --- |
| Noctyrax, depth 24 | `noctyrax-release-front-reflected.png` | `noctyrax-branch-front-reflected.png` |
| Iskaldra, depth 4 | `iskaldra-release-front-reflected.png` | `iskaldra-branch-front-reflected.png` |

Each take also writes `<dragon>-<revision>-fixture.json` and `<dragon>-<revision>-visual.json`. The headless verification manifests below are scratch inputs, separate from the owner's captures. Windowed captures were unavailable in the worker sandbox. No PNGs were produced here.

## Chosen defaults

- Clearance fixture origin `(4, 4)`, hero tile `(4, 7)`, and placeholder HP 20. A missing renderer is exercised with an invalid actor ID.
- Encounter sample seeds 1–24, a 24 HP starter profile, and at most 12 detailed parity differences in the log.
- The capture uses the existing dragon fixture seed 7262026, depth 24 for Noctyrax and depth 4 for the elemental dragons. The hero takes the closest legal tile to the original spawn for each pose, with row-major tie order. The probe enables reduced motion to sample rest and allows 600 frames for readiness and 12 frames to settle.
- The PNG contract checks the middle 60% of the frame with luma range 24 and standard deviation 4. The renderer uses its standard camera and the brief's 1920×1080, 100% UI scale, and full cel look.

## Open issues

- The Noctyrax and Vaeloryx overlap gates and the full encounter placement parity gate fail. Passing those gates would require a decision about the shared solver's treatment of an actor's own bounds and its effects on neighbours. The brief fixes the clearance calculation and leaves solver changes outside hud-05.
- The Noctyrax headless run reported `ERROR: Missing icon texture: light` from the unchanged brazier-marker path. The Godot runner also reported the sandbox's macOS CA diagnostic.
- Owner review of the native stills remains open.

## TODO_DESIGN placeholders

None added. The reflected-front implementation follows the supplied values and shapes.
