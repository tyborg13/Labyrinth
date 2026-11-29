# drr-11 round 2

The two edits reuse the approved raw tail pixels. Each destination pixel within the round-1 strip and socket cut is projected onto the director polyline. The warp evaluates the source at the same arc-length fraction and takes one nearest source texel at the corresponding signed cross-section offset. It preserves the stump and protected raw paint. The erased area and keyed backdrop use `#00FF00`. The round-0 masked composite remains responsible for which raw pixels the installer adopts.

The source data was derived once from the round-1 old-tail masks. Distance-ordered thinning produced the medial axes. On each principal component, the farthest geodesic from the skeleton point nearest the socket led to the tip. The trace was smoothed and resampled at approximately 40 raw pixels. Each stored full width measures the local perpendicular mask span, including plates and spines. The rear cross-sections use the local arc of the track so the width does not include the separate returning length. The warp reads the recorded source points and `mirror_cross_section` values. The director's destination points and root radii match HEAD. [One-time derivation script](../../output/drr11/warp/derive_source.py) · [Section measurements](../../output/drr11/warp/derive_source.log)

A miss behind protected paint within the section, or in an enclosed source mask hole, searches for the nearest owned texel at the same signed offset. The search traverses the raw texels along that fixed-offset track. Exterior misses remain transparent under the green key. The copy audit compares every pasted texel's RGBA to its mapped approved texel.

## Edits and overlays

| View | Edit | Source overlay | Destination overlay | 1× comparison |
| --- | --- | --- | --- | --- |
| Front | [RGB PNG](../../output/drr11/warp/iskaldra_front_tail_warp.png) | [With width ticks](../../output/drr11/warp/front_source.png) | [Strip and path](../../output/drr11/warp/front_dest.png) | [Approved and warp](../../output/drr11/warp/front_side.png) |
| Rear | [RGB PNG](../../output/drr11/warp/iskaldra_rear_tail_warp.png) | [With width ticks](../../output/drr11/warp/rear_source.png) | [Strip and path](../../output/drr11/warp/rear_dest.png) | [Approved and warp](../../output/drr11/warp/rear_side.png) |

```text
b3f7b6540ae4d4b542c833bcbfa549472d0ffe106f8ad7eb540fa0735dfe75ea  iskaldra_front_tail_warp.png
08f0730ccf4ffbe7b47f102f871e91db0663483c4ef1fbe3bc0e71ea731d120b  iskaldra_rear_tail_warp.png
```

## Commands

Run from `/Users/borgerding/workspace/Labyrinth.worktrees/drr-11`. The retained headless geometry cache is `output/drr11/geometry.json`.

```sh
out="$PWD/output/drr11/warp"
for view in front rear; do
    PYTHONDONTWRITEBYTECODE=1 python3 tools/drr11/warp_tail.py --view "$view" --out "$out/iskaldra_${view}_tail_warp.png" --overlay-dir "$out"
done
for view in front rear; do
    PYTHONDONTWRITEBYTECODE=1 python3 -u tools/drr11/install_tail.py --view "$view" --edit "$out/iskaldra_${view}_tail_warp.png" --dry-run --out "$out/install-$view"
done
PYTHONPATH=tools/drr11 PYTHONDONTWRITEBYTECODE=1 python3 "$out/check_warp.py"
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest tests.test_art_identity_gate.GateTests.test_masked_composite_binds_mask_and_preserves_processing_frame
python3 tools/godot_task_runner.py --task-id drr-11 --stream -- godot --headless --path . --script tools/drr01/focused.gd
```

The one-time data derivation used `PYTHONPATH=tools/drr11 PYTHONDONTWRITEBYTECODE=1 python3 output/drr11/warp/derive_source.py`. For the guide regression, `guide.py front` and `guide.py rear` wrote to `output/drr11/warp/guide-regression` and were compared with the round-1 blockout bytes, mask bytes and clip rows.

## Files changed

- `tools/drr11/warp_tail.py` maps and verifies raw pixels, writes the edit and overlays, and checks rebuilt footprints.
- `tools/drr11/warp_geometry.py` implements the polyline frames and nearest owned lookup.
- `tools/drr11/guide.py` exposes the shared round-1 tail region for both blockout and warp.
- `tools/drr11/tail_path.json` records the source lists and the two `mirror_cross_section: false` values.
- `tools/drr11/result_2.md` records the proof.

The source data is recorded in the worktree. Changes are uncommitted. The installer, footprint rule, gate, and native launcher use their existing code.

## Chosen defaults

The one-time derivation uses a triangular smoothing window with a half-width of half the 40 raw px sample spacing. Proof overlays use cyan for source ownership, grey for the destination strip, and yellow for the path and ticks. There are no new design placeholders.

## Native handoff

The installer dry runs reach the software rest preview. The owner runs the native step on the chosen edit. The same native launch and fixture commands are in [result.md](result.md).

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-11 && python3 tools/drr11/install_tail.py --view rear --edit "$PWD/output/drr11/warp/iskaldra_rear_tail_warp.png"
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-11 && python3 tools/drr11/install_tail.py --view front --edit "$PWD/output/drr11/warp/iskaldra_front_tail_warp.png"
```

## Observed proof

Both installer dry runs reached their review sheet and passed the software rest, density and rig checks. All required clips had zero outside pixels. Walk and death retained their exemptions, and all 39 non-tail textures matched in each replay. [Front review sheet](../../output/drr11/warp/install-front/review_front.png) · [Rear review sheet](../../output/drr11/warp/install-rear/review_rear.png)

### Front warp

```text
DRR11 WARP front source_points=16 dest_px=30021 occluded_filled_px=1639 copied_only=true
DRR11 REGISTERED front tail_polygons=101 protected_border_px=28
DRR01 SOURCE front bbox=(20, 22, 237, 243) owned=13 rigid=17 meshes=4
DRR11 WARP_CLIP front death frames=40 tail_floor_px=36671 outside_px=528 max_outside_px=28 worst=tail_socket@25 EXEMPT air_px=59980
DRR11 WARP_CLIP front hit frames=23 tail_floor_px=35002 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=15661
DRR11 WARP_CLIP front idle frames=121 tail_floor_px=185526 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=81637
DRR11 WARP_CLIP front lance frames=56 tail_floor_px=85288 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=37520
DRR11 WARP_CLIP front mantle frames=30 tail_floor_px=45690 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=20100
DRR11 WARP_CLIP front rest frames=1 tail_floor_px=1523 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=670
DRR11 WARP_CLIP front roar frames=115 tail_floor_px=175726 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=77506
DRR11 WARP_CLIP front storm frames=37 tail_floor_px=56351 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=24790
DRR11 WARP_CLIP front talon frames=35 tail_floor_px=53305 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=23450
DRR11 WARP_CLIP front walk frames=51 tail_floor_px=77997 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT air_px=34707
DRR11 PAWS front outside_px=0
DRR11 WARP_CLIPS front PASS
```

<details>
<summary>Front installer receipts</summary>

```text
DRR11 CANDIDATE /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/warp/install-front
DRR11 OUTSIDE_EDIT changed_px=0
ART IDENTITY REPLAY: PASS /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/warp/install-front/project/spec/art_identity/adoptions/iskaldra/front/kit.json
DRR11 REGISTERED front tail_polygons=101 protected_border_px=28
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
DRR11 FOOTPRINT front death frames=40 tail_floor_px=36671 outside_px=528 max_outside_px=28 worst=tail_socket@25 EXEMPT air_px=59980
DRR11 FOOTPRINT front hit frames=23 tail_floor_px=35002 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=15661
DRR11 FOOTPRINT front idle frames=121 tail_floor_px=185526 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=81637
DRR11 FOOTPRINT front lance frames=56 tail_floor_px=85288 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=37520
DRR11 FOOTPRINT front mantle frames=30 tail_floor_px=45690 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=20100
DRR11 FOOTPRINT front rest frames=1 tail_floor_px=1523 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=670
DRR11 FOOTPRINT front roar frames=115 tail_floor_px=175726 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=77506
DRR11 FOOTPRINT front storm frames=37 tail_floor_px=56351 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=24790
DRR11 FOOTPRINT front talon frames=35 tail_floor_px=53305 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=23450
DRR11 FOOTPRINT front walk frames=51 tail_floor_px=77997 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT air_px=34707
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
DRR11 SHEET front /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/warp/install-front/review_front.png
```

</details>

### Rear warp

```text
DRR11 WARP rear source_points=18 dest_px=46229 occluded_filled_px=962 copied_only=true
DRR11 REGISTERED rear tail_polygons=121 protected_border_px=56
DRR01 SOURCE rear bbox=(33, 16, 223, 235) owned=13 rigid=18 meshes=4
DRR11 WARP_CLIP rear death frames=40 tail_floor_px=28946 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT air_px=75313
DRR11 WARP_CLIP rear hit frames=23 tail_floor_px=44690 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=16133
DRR11 WARP_CLIP rear idle frames=121 tail_floor_px=233673 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=84073
DRR11 WARP_CLIP rear lance frames=56 tail_floor_px=107800 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=38920
DRR11 WARP_CLIP rear mantle frames=30 tail_floor_px=57750 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=20850
DRR11 WARP_CLIP rear rest frames=1 tail_floor_px=1925 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=695
DRR11 WARP_CLIP rear roar frames=115 tail_floor_px=222505 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=80142
DRR11 WARP_CLIP rear storm frames=37 tail_floor_px=71225 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=25715
DRR11 WARP_CLIP rear talon frames=35 tail_floor_px=67375 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=24325
DRR11 WARP_CLIP rear walk frames=51 tail_floor_px=99226 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT air_px=35800
DRR11 PAWS rear outside_px=0
DRR11 WARP_CLIPS rear PASS
```

<details>
<summary>Rear installer receipts</summary>

```text
DRR11 CANDIDATE /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/warp/install-rear
DRR11 OUTSIDE_EDIT changed_px=0
ART IDENTITY REPLAY: PASS /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/warp/install-rear/project/spec/art_identity/adoptions/iskaldra/rear/kit.json
DRR11 REGISTERED rear tail_polygons=121 protected_border_px=56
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
DRR11 FOOTPRINT rear death frames=40 tail_floor_px=28946 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT air_px=75313
DRR11 FOOTPRINT rear hit frames=23 tail_floor_px=44690 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=16133
DRR11 FOOTPRINT rear idle frames=121 tail_floor_px=233673 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=84073
DRR11 FOOTPRINT rear lance frames=56 tail_floor_px=107800 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=38920
DRR11 FOOTPRINT rear mantle frames=30 tail_floor_px=57750 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=20850
DRR11 FOOTPRINT rear rest frames=1 tail_floor_px=1925 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=695
DRR11 FOOTPRINT rear roar frames=115 tail_floor_px=222505 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=80142
DRR11 FOOTPRINT rear storm frames=37 tail_floor_px=71225 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=25715
DRR11 FOOTPRINT rear talon frames=35 tail_floor_px=67375 outside_px=0 max_outside_px=0 worst=-@0 PASS air_px=24325
DRR11 FOOTPRINT rear walk frames=51 tail_floor_px=99226 outside_px=0 max_outside_px=0 worst=-@0 EXEMPT air_px=35800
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
DRR11 SHEET rear /Users/borgerding/workspace/Labyrinth.worktrees/drr-11/output/drr11/warp/install-rear/review_rear.png
```

</details>

### Focused checks

```text
DRR11 WARP_LOOKUP PASS same_u=1 mirror=1 exterior=transparent
DRR11 WARP_OUTPUT front PASS saved_pixels_match=1 owner_path_unchanged=1
DRR11 WARP_OUTPUT rear PASS saved_pixels_match=1 owner_path_unchanged=1
DRR11 WARP_OUTPUT_GUARD PASS
DRR11 WARP_INSTALL_PARITY front PASS clip_rows=10 protected_textures=39
DRR11 WARP_INSTALL_PARITY rear PASS clip_rows=10 protected_textures=39
DRR11 WARP_GUIDE_REGRESSION front PASS blockout_bytes=identical mask_bytes=identical clip_rows=identical
DRR11 WARP_GUIDE_REGRESSION rear PASS blockout_bytes=identical mask_bytes=identical clip_rows=identical
Ran 1 test in 2.448s
OK
DRR01 FOCUSED GODOT PASS failures=0
```
