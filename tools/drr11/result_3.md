# drr-11 round 3

Both warped edits keep the director's path data, widths and root radii byte-identical to HEAD. The staged software rests passed all required footprints and were scored with `art_identity_gate.measure`, using the shipped rests as the approved comparison.

| View | Approved edge light | Round 2 | Round 3 | Target | Round 3 thin share |
| --- | ---: | ---: | ---: | ---: | ---: |
| Front | 0.068060 | 0.101643 | 0.079952 | 0.073060 | 0.103753 |
| Rear | 0.043109 | 0.121384 | 0.093481 | 0.048109 | 0.133918 |

Both edge-light targets remain open. On these staged silhouettes, the unchanged non-tail textures alone contribute 124 of 1,651 front edge pixels (0.075106) and 91 of 1,626 rear edge pixels (0.055966) above the art gate's luminance threshold. The score for these silhouettes would still exceed the targets with a fully dark tail edge. The rear thin share is above 0.12, so the proof includes the [2× rear thin map](../../output/drr11/warp/rear_thin_map.png). Red marks the art gate's thin pixels projected from the staged rest onto the raw edit.

## What changed

1. The lookup traces the local tail-owned edge on each source normal. It projects that edge using the existing width ratio and preserves the outer 8 raw px one-for-one. The interior maps linearly between the centre and the band. At a join or strip clip, the 8 px measurement follows the exposed raster edge where it lies inside the radial contour. This keeps the band on the visible edge without extending the director strip.
2. A donor side counts as a true edge when the texel immediately beyond its last owned cell is transparent under the approved raw's green key. A false edge uses the nearest true section on the same side for the band.
3. An occluded source section uses one nearest fully owned section for the cross-section. The false-edge donor rule still applies to each affected band. A transparent gap connected to the exterior ends the local section, including where a normal meets the returning branch of the old rear curl.
4. The final ownership keeps the main connected tail, including its continuation behind an opaque protected paw. Enclosed editable holes inherit a neighbouring approved source index. Protected pixels and the original stump retain their approved bytes. Both exported warps have `interior_holes=0 stray_px=0`, with every pasted RGBA pixel checked against its donor.

The raw section grid is at most 0.5 px apart. Connectivity uses four neighbours, matching the gate's silhouette edge neighbourhood. These are sampling and proof choices. No new design placeholders were needed.

## Artifacts

| View | RGB edit | Root comparison | Bend comparison |
| --- | --- | --- | --- |
| Front | [Edit](../../output/drr11/warp/iskaldra_front_tail_warp.png) | [Nearest 3×](../../output/drr11/warp/front_root_3x.png) | [Nearest 3×](../../output/drr11/warp/front_bend_3x.png) |
| Rear | [Edit](../../output/drr11/warp/iskaldra_rear_tail_warp.png) | [Nearest 3×](../../output/drr11/warp/rear_root_3x.png) | [Nearest 3×](../../output/drr11/warp/rear_bend_3x.png) |

Each comparison has the approved raw on the left and the edit on the right, using the requested crop on both. Other overlays remain under `output/drr11/warp/`. The round-2 edits and comparisons are retained in [round-3-baseline](../../output/drr11/warp/round-3-baseline/).

## Commands

Run from `/Users/borgerding/workspace/Labyrinth.worktrees/drr-11`.

```sh
out="$PWD/output/drr11/warp"
for view in front rear; do
    PYTHONDONTWRITEBYTECODE=1 python3 -u tools/drr11/warp_tail.py --view "$view" --out "$out/iskaldra_${view}_tail_warp.png" --overlay-dir "$out"
done
for view in front rear; do
    PYTHONDONTWRITEBYTECODE=1 python3 -u tools/drr11/install_tail.py --view "$view" --edit "$out/iskaldra_${view}_tail_warp.png" --dry-run --out "$out/install-r3-$view"
done
PYTHONPATH=tools/drr11 PYTHONDONTWRITEBYTECODE=1 python3 "$out/check_round_3.py"
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest tests.test_art_identity_gate.GateTests.test_masked_composite_binds_mask_and_preserves_processing_frame
python3 tools/godot_task_runner.py --task-id drr-11 --stream -- godot --headless --path . --script tools/drr01/focused.gd
```

## Files changed

- `tools/drr11/warp_geometry.py` measures source sections and chooses edge and whole-section donors.
- `tools/drr11/warp_tail.py` maps the 8 px band and interior, repairs topology using approved texels, and writes staged metrics and proof crops.
- `tools/drr11/result_3.md` records commands, receipts and open metrics.

The work remains uncommitted. The native rebake and inspection are pending with the owner. The previous native launcher and fixture commands are in [result.md](result.md).

## Observed proof

Both dry runs reached the review sheet. The installers reproduced the warp clip rows and both art gate metrics, with zero changes outside the edit mask, zero outside paw pixels and all 39 non-tail textures matching. [Front review sheet](../../output/drr11/warp/install-r3-front/review_front.png) · [Rear review sheet](../../output/drr11/warp/install-r3-rear/review_rear.png)

### Front warp

```text
DRR11 WARP front source_points=16 dest_px=28131 copied_only=true band_px=8 false_edge_sections=1481 shifted_sections=332 interior_holes=0 stray_px=0 edge_light_share=0.079952 (approved 0.068060) thin_rel=0.103753 (approved 0.092175)
DRR11 WARP_EDGE_TARGET front target=0.073060 FAIL
DRR11 WARP_CLIP front death frames=40 tail_floor_px=35557 outside_px=528 max_outside_px=28 worst=tail_socket@25 EXEMPT air_px=58100
DRR11 WARP_CLIP front hit frames=23 tail_floor_px=33291 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=15616
DRR11 WARP_CLIP front idle frames=121 tail_floor_px=176716 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=81315
DRR11 WARP_CLIP front lance frames=56 tail_floor_px=81200 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=37408
DRR11 WARP_CLIP front mantle frames=30 tail_floor_px=43500 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=20040
DRR11 WARP_CLIP front rest frames=1 tail_floor_px=1450 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=668
DRR11 WARP_CLIP front roar frames=115 tail_floor_px=167577 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=77179
DRR11 WARP_CLIP front storm frames=37 tail_floor_px=53650 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=24716
DRR11 WARP_CLIP front talon frames=35 tail_floor_px=50750 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=23380
DRR11 WARP_CLIP front walk frames=51 tail_floor_px=74301 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT air_px=34568
DRR11 PAWS front outside_px=0
DRR11 WARP_CLIPS front PASS
```

<details>
<summary>Front installer dry-run receipts</summary>

```text
DRR11 CANDIDATE /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/warp/install-r3-front
DRR11 OUTSIDE_EDIT changed_px=0
ART IDENTITY REPLAY: PASS /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/warp/install-r3-front/project/spec/art_identity/adoptions/iskaldra/front/kit.json
DRR11 REGISTERED front tail_polygons=100 protected_border_px=27
DRR01 SOURCE front bbox=(20, 22, 237, 243) owned=13 rigid=17 meshes=4
DRR11 PARTS_UNCHANGED head mean_abs=0 view=front
DRR11 PARTS_UNCHANGED wing_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED wing_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED talon_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED talon_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED arm_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED arm_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED foot_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED leg_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED foot_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED leg_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED torso mean_abs=0 view=front
DRR11 PARTS_UNCHANGED neck_socket mean_abs=0 view=front
DRR11 PARTS_UNCHANGED wing_socket_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED wing_socket_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED arm_socket_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED arm_socket_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED hip_fill_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED hip_fill_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED head mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED wing_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED wing_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED talon_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED talon_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED arm_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED arm_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED foot_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED leg_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED foot_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED leg_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED torso mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED neck_socket mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED wing_socket_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED wing_socket_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED arm_socket_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED arm_socket_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED hip_fill_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED hip_fill_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED pelvic_bridge mean_abs=0 view=rear
DRR11 FOOTPRINT front death frames=40 tail_floor_px=35557 outside_px=528 max_outside_px=28 worst=tail_socket@25 EXEMPT air_px=58100
DRR11 FOOTPRINT front hit frames=23 tail_floor_px=33291 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=15616
DRR11 FOOTPRINT front idle frames=121 tail_floor_px=176716 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=81315
DRR11 FOOTPRINT front lance frames=56 tail_floor_px=81200 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=37408
DRR11 FOOTPRINT front mantle frames=30 tail_floor_px=43500 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=20040
DRR11 FOOTPRINT front rest frames=1 tail_floor_px=1450 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=668
DRR11 FOOTPRINT front roar frames=115 tail_floor_px=167577 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=77179
DRR11 FOOTPRINT front storm frames=37 tail_floor_px=53650 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=24716
DRR11 FOOTPRINT front talon frames=35 tail_floor_px=50750 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=23380
DRR11 FOOTPRINT front walk frames=51 tail_floor_px=74301 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT air_px=34568
DRR11 PAWS front outside_px=0
DRR01 death front frames=40 budget=PASS tears=0
DRR01 hit front frames=23 budget=PASS tears=0
DRR01 idle front frames=121 budget=PASS tears=0
DRR01 lance front frames=56 budget=PASS tears=0
DRR01 mantle front frames=30 budget=PASS tears=0
DRR01 rest front frames=1 budget=PASS tears=0
DRR01 roar front frames=115 budget=PASS tears=0
DRR01 storm front frames=37 budget=PASS tears=0
DRR01 talon front frames=35 budget=PASS tears=0
DRR01 walk front frames=51 budget=PASS tears=0
DRR11 REST front check PASS
DRR11 REST front software_preview=PASS native=PENDING
RECORDED-RESTS 2 file(s)
CHECK-OK
DRR11 SHADOW PASS entries=1 cache=updated
DRR11 SHEET front /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/warp/install-r3-front/review_front.png
```

</details>

### Rear warp

```text
DRR11 WARP rear source_points=18 dest_px=43459 copied_only=true band_px=8 false_edge_sections=1478 shifted_sections=472 interior_holes=0 stray_px=0 edge_light_share=0.093481 (approved 0.043109) thin_rel=0.133918 (approved 0.110317)
DRR11 WARP_EDGE_TARGET rear target=0.048109 FAIL
DRR11 WARP_CLIP rear death frames=40 tail_floor_px=26642 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT air_px=70733
DRR11 WARP_CLIP rear hit frames=23 tail_floor_px=41147 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=15638
DRR11 WARP_CLIP rear idle frames=121 tail_floor_px=215260 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=81326
DRR11 WARP_CLIP rear lance frames=56 tail_floor_px=99232 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=37632
DRR11 WARP_CLIP rear mantle frames=30 tail_floor_px=53160 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=20160
DRR11 WARP_CLIP rear rest frames=1 tail_floor_px=1772 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=672
DRR11 WARP_CLIP rear roar frames=115 tail_floor_px=204760 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=77730
DRR11 WARP_CLIP rear storm frames=37 tail_floor_px=65564 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=24864
DRR11 WARP_CLIP rear talon frames=35 tail_floor_px=62020 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=23520
DRR11 WARP_CLIP rear walk frames=51 tail_floor_px=91422 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT air_px=34721
DRR11 PAWS rear outside_px=0
DRR11 WARP_CLIPS rear PASS
```

<details>
<summary>Rear installer dry-run receipts</summary>

```text
DRR11 CANDIDATE /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/warp/install-r3-rear
DRR11 OUTSIDE_EDIT changed_px=0
ART IDENTITY REPLAY: PASS /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/warp/install-r3-rear/project/spec/art_identity/adoptions/iskaldra/rear/kit.json
DRR11 REGISTERED rear tail_polygons=153 protected_border_px=51
DRR01 SOURCE rear bbox=(33, 16, 223, 235) owned=13 rigid=18 meshes=4
DRR11 PARTS_UNCHANGED head mean_abs=0 view=front
DRR11 PARTS_UNCHANGED wing_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED wing_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED talon_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED talon_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED arm_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED arm_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED foot_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED leg_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED foot_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED leg_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED torso mean_abs=0 view=front
DRR11 PARTS_UNCHANGED neck_socket mean_abs=0 view=front
DRR11 PARTS_UNCHANGED wing_socket_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED wing_socket_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED arm_socket_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED arm_socket_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED hip_fill_near mean_abs=0 view=front
DRR11 PARTS_UNCHANGED hip_fill_far mean_abs=0 view=front
DRR11 PARTS_UNCHANGED head mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED wing_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED wing_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED talon_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED talon_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED arm_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED arm_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED foot_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED leg_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED foot_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED leg_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED torso mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED neck_socket mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED wing_socket_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED wing_socket_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED arm_socket_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED arm_socket_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED hip_fill_near mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED hip_fill_far mean_abs=0 view=rear
DRR11 PARTS_UNCHANGED pelvic_bridge mean_abs=0 view=rear
DRR11 FOOTPRINT rear death frames=40 tail_floor_px=26642 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT air_px=70733
DRR11 FOOTPRINT rear hit frames=23 tail_floor_px=41147 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=15638
DRR11 FOOTPRINT rear idle frames=121 tail_floor_px=215260 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=81326
DRR11 FOOTPRINT rear lance frames=56 tail_floor_px=99232 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=37632
DRR11 FOOTPRINT rear mantle frames=30 tail_floor_px=53160 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=20160
DRR11 FOOTPRINT rear rest frames=1 tail_floor_px=1772 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=672
DRR11 FOOTPRINT rear roar frames=115 tail_floor_px=204760 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=77730
DRR11 FOOTPRINT rear storm frames=37 tail_floor_px=65564 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=24864
DRR11 FOOTPRINT rear talon frames=35 tail_floor_px=62020 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=23520
DRR11 FOOTPRINT rear walk frames=51 tail_floor_px=91422 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT air_px=34721
DRR11 PAWS rear outside_px=0
DRR01 death rear frames=40 budget=PASS tears=0
DRR01 hit rear frames=23 budget=PASS tears=0
DRR01 idle rear frames=121 budget=PASS tears=0
DRR01 lance rear frames=56 budget=PASS tears=0
DRR01 mantle rear frames=30 budget=PASS tears=0
DRR01 rest rear frames=1 budget=PASS tears=0
DRR01 roar rear frames=115 budget=PASS tears=0
DRR01 storm rear frames=37 budget=PASS tears=0
DRR01 talon rear frames=35 budget=PASS tears=0
DRR01 walk rear frames=51 budget=PASS tears=0
DRR11 REST rear check PASS
DRR11 REST rear software_preview=PASS native=PENDING
RECORDED-RESTS 2 file(s)
CHECK-OK
DRR11 SHADOW PASS entries=1 cache=identical
DRR11 SHEET rear /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/warp/install-r3-rear/review_rear.png
```

</details>

### Focused checks

```text
DRR11 WARP_SECTION_CHECK PASS true_edge=1 false_edge=1 whole_donor=1 interior_scale=1
DRR11 WARP_TOPOLOGY_CHECK PASS filled=1 stray_removed=1
DRR11 WARP_OUTPUT front PASS saved_pixels_match=1 crops_match=2 director_data_unchanged=1
DRR11 WARP_OUTPUT rear PASS saved_pixels_match=1 crops_match=2 director_data_unchanged=1
DRR11 WARP_INSTALL_PARITY front PASS clip_rows=10 protected_textures=39 art_gate_metrics=identical
DRR11 WARP_EDGE_BREAKDOWN front bright_tail_px=8 bright_non_tail_px=124 edge_px=1651 non_tail_share=0.075106
DRR11 WARP_INSTALL_PARITY rear PASS clip_rows=10 protected_textures=39 art_gate_metrics=identical
DRR11 WARP_EDGE_BREAKDOWN rear bright_tail_px=61 bright_non_tail_px=91 edge_px=1626 non_tail_share=0.055966
DRR11 WARP_THIN_MAP rear PASS size=2508x2508
Ran 1 test in 0.523s
OK
DRR01 FOCUSED GODOT PASS failures=0
```
