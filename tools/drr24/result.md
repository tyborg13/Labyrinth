# drr-24 · Vyraketh scale and rear foot

Implemented in the prepared `codex/drr-24` worktree over `477b2541f`. All changes are uncommitted. The high-risk fit check remains open. The native command was rehearsed headless and needs the owner's renderer for PNGs and the rear rest rebake.

## Decisions

1. **Size.** Catalog scale is 2.02, up from 1.76. The real encounter draws 1.062566 screen px per art px in each facing, a 1.147727× increase from the base. The front rest is 1.823611× the hero's height, and the rear/front drawn-height ratio is 0.964103 on both revisions. Registered draw placement projects the painted sole centroid to the footprint centre. `art_offset_y` remains **14** because the registered cutout path supplies placement from the floor profile. The paired fixtures measured 0.000000 px centroid shift in all four views.
2. **Derived placement.** Both facings use the same catalog scale through the existing board rectangle. The revised source envelope uses the sampled horizontal and lower extrema. It retains the established −169.75 top so the room projection remains identical for other actors. The highest sampled pixel is at −171 and is inside the existing 8-source-pixel margin. The reflected front HUD now projects from the same registered draw rectangle as the art. Both shadow entries were extracted again from the rest silhouettes, including the unchanged front pixels. Collision, movement preview, strike projection, body FX, death and reduced motion continue through the production geometry and action paths. The focused suites cover the cutout lifecycle, and the body-FX capture exercises all four Vyraketh directions. The catalog stills and turn-order portrait match the baseline bytes.
3. **Raw recipe.** The composite digest, existing tone output digest and director's expected 255² preview all match. The raw composite changes zero pixels outside the binary mask. The requested `preserve_processing_frame: true` was tested and the unchanged gate returned `ART IDENTITY ERROR: edited paint extends outside the preserved raw reduction box`. The untoned raw frame ends at y=1112 exclusive. The toned tail keys paint at y=1112. Normal reduction of the finished tone uses 185×188 at (36,58) and reproduces the director's expected image exactly. The replayable kit therefore uses normal final reduction. The new kit version, receipt, processed record, rear inventory entry and gate sheet are staged, with the rear candidate awaiting owner judgment.
4. **Re-cut.** The processed plate was translated (5, 0) source pixels to line up the intact shin with the baseline grid. The revised leg keeps the old upper paint. The lower shin, foot and opaque ankle underlay use the director's pixels within the mapped edit. Only `hind_far`, `claw_hind_far` and `cap_hind_far` changed. The hip socket is above the edited region and retains its baseline pixels and mesh. The registered rest and alpha partition bind the assembly. The [per-part digest table](round0/part_digests.md) covers all 31 parts.
5. **Joints and joins.** The ankle pivot moved from (53,208) to (52,206) at the new cuff. The repainted sole moves the rear registration to (137.259484,202.792821). The other 20 joints, 12 unowned meshes, clip table and action clocks match the baseline. The CPU raster checks all 1,019 rear production samples for a connected ankle and right-facing painted toes in the unreflected view. The rear reflection mirrors the whole pose. I inspected the contact sheet and largest-rotation crops. The current clips passed the connection and orientation checks, so no rotation clamp or retiming was introduced. Native seam and dissolve inspection remains pending.
6. **Walk.** The real RunScene movement callback runs one- and two-tile routes in both facings and reflections. Each tile fits two front cycles or three rear cycles, with two or more support paws. Maximum observed planted drift is 0.000153 px on the base and 0.000173 px in drr-24. The measured route endpoints reached the requested tile.
7. **Fit.** `TODO_DESIGN_FIT`. The rehearsal tests 2,048 legal origins per encounter depth across the authored door masks and entry directions. At tile (2,1), the conservative action envelope reaches y=164.951 against a reserved banner limit of y=194.000, 29.049 px into the band. The live caption check at that origin found 0.000 px resting body overlap and zero expanded HUD failures across the sampled views and intent names. The conservative animated envelope can overlap the caption scrim by 39.049 px. Animated clearance has not been established. The existing camera, arena and starting tiles were retained.
8. **Density.** The live table below is measured in the same 1920×1080 encounter projection, using each unit's front scale. Vyraketh's density registry and output bindings were updated. The other units' projections match exactly.

## Numbered requirements

1. **Pins.** The approved-content inventory validates the staged layout and rear part/rest digests, scale, floor profile and contact pins. The Vyraketh density records were regenerated against the registered parts. The runtime cache was rebuilt for his two source silhouettes. All changed values are printed below. Front painting, rig, certificate files, catalog stills, and portrait match the baseline. The front certificate's separate height exception still binds 343.2 at the old scale. The strict gate now measures 393.9. Refresh of the front certificate metadata is outside the rear adoption scope. The shared density rest digest also awaits the native rebake.
2. **Roster parity.** Reused drr-19's placement receipt, expanded to include HUD, intent clearance and projected shadow geometry per actor. All 172 enemy views, the hero sample, the other floor profiles, ground contacts and cache entries match exactly. Moving the recorded Acolyte draw rect by 1 px fails the same comparator.
3. **Typed arrays.** New GDScript fills typed arrays through `assign()`, typed variables or typed append calls. The production cutout motion data and existing arrays retain their baseline form.

## Captures and receipts

- [Rear CPU contact sheet](round0/rear_cpu_contact.png) and [ankle registration study](round0/registration_detail.png).
- 4× crop witnesses by clip. [Rest](round0/ankle_rest_000_4x.png), [idle](round0/ankle_idle_000_4x.png), [walk](round0/ankle_walk_063_4x.png), [Maw](round0/ankle_maw_022_4x.png), [Kindle](round0/ankle_kindle_034_4x.png), [Cinderfall](round0/ankle_cinderfall_034_4x.png), [Crownfire](round0/ankle_crownfire_034_4x.png), [roar](round0/ankle_roar_062_4x.png), [hit](round0/ankle_hit_007_4x.png) and [death](round0/ankle_death_051_4x.png).
- [Gate sheet](../../spec/art_identity/adoptions/vyraketh/rear/review.png) and [exact processed preview](../../spec/art_identity/adoptions/vyraketh/rear/processed.png).
- [Verified encounter fixture](../../output/drr24/round0/fixture.json), [baseline geometry](../../output/drr24/round0/matched-1.json), [candidate geometry](../../output/drr24/round0/matched-verified.json), [headless FX map](../../output/drr24/fx-maps.json) and [native dry-run directory](../../output/drr24/native-dry/).

## Headless proof

```text
DRR24 RAW MASK box=[40, 760, 331, 1015] changed_outside=0 PASS
MATCH raw_pixel_sha256 2144982e720ffd449cfd27d1a4ca946cc29a8f5355e58e1b6bfef65f0fd6f284
MATCH pixel_sha256 9059e5ccda6ef5eb374c29239c76cbc0246862157b9dbedcab95ed8d154c01ec
INFO processed.png encoded bytes identical
ART IDENTITY REPLAY: PASS /Users/borgerding/workspace/Labyrinth.worktrees/drr-24/spec/art_identity/adoptions/vyraketh/rear/kit.json
DRR24 GATE composite=e15a5104d0ee9898a6f5cae1ca45f6a43199064bf2000dd78c8ad62228be91d7 tone=2144982e720ffd449cfd27d1a4ca946cc29a8f5355e58e1b6bfef65f0fd6f284 processed=9059e5ccda6ef5eb374c29239c76cbc0246862157b9dbedcab95ed8d154c01ec MATCH
DRR24 FOOT composite=e15a5104d0ee9898a6f5cae1ca45f6a43199064bf2000dd78c8ad62228be91d7 processed_match=true parts_changed=cap_hind_far,hind_far,claw_hind_far parts_unchanged=28/28
DRR24 POSES views=2 clips=10 PASS
DRR24 CLIP cinderfall frames=113 max_shin_rotation=0.031182rad ankle_failures=0 PASS
DRR24 CLIP crownfire frames=113 max_shin_rotation=0.028722rad ankle_failures=0 PASS
DRR24 CLIP death frames=79 max_shin_rotation=0.206095rad ankle_failures=0 PASS
DRR24 CLIP hit frames=45 max_shin_rotation=0.012486rad ankle_failures=0 PASS
DRR24 CLIP idle frames=145 max_shin_rotation=0.000000rad ankle_failures=0 PASS
DRR24 CLIP kindle frames=113 max_shin_rotation=0.031185rad ankle_failures=0 PASS
DRR24 CLIP maw frames=88 max_shin_rotation=0.015451rad ankle_failures=0 PASS
DRR24 CLIP rest frames=1 max_shin_rotation=0.000000rad ankle_failures=0 PASS
DRR24 CLIP roar frames=229 max_shin_rotation=0.047231rad ankle_failures=0 PASS
DRR24 CLIP walk frames=93 max_shin_rotation=0.048271rad ankle_failures=0 PASS
DRR24 BOUNDS facing=front rect=Rect2(-116.0000, -171.0000, 232.0000, 205.0000) -> Rect2(-116.0000, -171.0000, 232.0000, 205.0000)
DRR24 BOUNDS facing=rear rect=Rect2(-110.0000, -147.0000, 220.0000, 190.0000) -> Rect2(-102.0000, -147.0000, 204.0000, 190.0000)
DRR24 BOUNDS sampled_union=Rect2(-116.0000, -171.0000, 232.0000, 214.0000)
DRR24 BOUNDS source_union=Rect2(-143.0000, -169.7500, 286.0000, 246.7500) -> Rect2(-116.0000, -169.7500, 232.0000, 212.7500)
DRR24 PARITY others=MATCH enemies=43 placements=172
DRR24 PARITY mutation=acolyte/front_l/draw.x+1px detected=true PASS
DRR24 SIZE facing=front reflection=l scale=1.062566 drawn_h=207.200 hero_h=113.621 ratio_to_hero=1.823611 soles_shift=0.000000 PASS
DRR24 HUD facing=front_l coverage_delta=0.000000 clearance_px=4.000 PASS
DRR24 SHADOW facing=front_l source=res://assets/units/vyraketh_cutout/front/rest.png width=270.954 PASS
DRR24 SIZE facing=front reflection=r scale=1.062566 drawn_h=207.200 hero_h=113.621 ratio_to_hero=1.823611 soles_shift=0.000000 PASS
DRR24 HUD facing=front_r coverage_delta=0.000000 clearance_px=4.000 PASS
DRR24 SHADOW facing=front_r source=res://assets/units/vyraketh_cutout/front/rest.png width=270.954 PASS
DRR24 SIZE facing=rear reflection=l scale=1.062566 drawn_h=199.762 hero_h=113.621 ratio_to_hero=1.758148 soles_shift=0.000000 PASS
DRR24 HUD facing=rear_l coverage_delta=1.062561 clearance_px=4.000 PASS
DRR24 SHADOW facing=rear_l source=res://assets/units/vyraketh_cutout/rear/rest.png width=270.954 PASS
DRR24 SIZE facing=rear reflection=r scale=1.062566 drawn_h=199.762 hero_h=113.621 ratio_to_hero=1.758148 soles_shift=0.000000 PASS
DRR24 HUD facing=rear_r coverage_delta=1.062622 clearance_px=4.000 PASS
DRR24 SHADOW facing=rear_r source=res://assets/units/vyraketh_cutout/rear/rest.png width=270.954 PASS
DRR24 REAR RATIO drawn_rear/drawn_front=0.964103 PASS
DRR24 WALK facing=front reflection=l tiles=1 max_planted_drift_old=0.000136 new=0.000136 PASS
DRR24 WALK facing=front reflection=l tiles=2 max_planted_drift_old=0.000136 new=0.000136 PASS
DRR24 WALK facing=front reflection=r tiles=1 max_planted_drift_old=0.000136 new=0.000173 PASS
DRR24 WALK facing=front reflection=r tiles=2 max_planted_drift_old=0.000136 new=0.000173 PASS
DRR24 WALK facing=rear reflection=l tiles=1 max_planted_drift_old=0.000136 new=0.000136 PASS
DRR24 WALK facing=rear reflection=l tiles=2 max_planted_drift_old=0.000153 new=0.000153 PASS
DRR24 WALK facing=rear reflection=r tiles=1 max_planted_drift_old=0.000126 new=0.000136 PASS
DRR24 WALK facing=rear reflection=r tiles=2 max_planted_drift_old=0.000126 new=0.000136 PASS
DRR24 PIXELS front_unchanged=60/60 bytes_unchanged=125/125
DRR24 RIG fixed_joints=20/20 protected_meshes=12 clips_unchanged=true PASS
TODO_DESIGN_FIT vyraketh_depth4 tile=(2, 1) mask=0 entry=(0, -1) reserved_band_overlap=29.049 body=[P: (893.3563, 164.9506), S: (263.5164, 243.062)]
DRR24 FIT CAPTION encounter=vyraketh_depth4 tile=(2, 1) rest_overlap=0.000 envelope_overlap=39.049 expanded_hud_failures=0
DRR24 FIT encounter=vyraketh_depth4 worst_top=164.951 limit=194.000 FAIL
DRR24 FIT COVERAGE encounter=vyraketh_depth4 tested_origins=2048 failures=128 worst_tile=(2, 1) mask_entry=[0, 0]
TODO_DESIGN_FIT vyraketh_depth8 tile=(2, 1) mask=0 entry=(0, -1) reserved_band_overlap=29.049 body=[P: (893.3563, 164.9506), S: (263.5164, 243.062)]
DRR24 FIT CAPTION encounter=vyraketh_depth8 tile=(2, 1) rest_overlap=0.000 envelope_overlap=39.049 expanded_hud_failures=0
DRR24 FIT encounter=vyraketh_depth8 worst_top=164.951 limit=194.000 FAIL
DRR24 FIT COVERAGE encounter=vyraketh_depth8 tested_origins=2048 failures=128 worst_tile=(2, 1) mask_entry=[0, 0]
TODO_DESIGN_FIT vyraketh_depth12 tile=(2, 1) mask=0 entry=(0, -1) reserved_band_overlap=29.049 body=[P: (893.3563, 164.9506), S: (263.5164, 243.062)]
DRR24 FIT CAPTION encounter=vyraketh_depth12 tile=(2, 1) rest_overlap=0.000 envelope_overlap=39.049 expanded_hud_failures=0
DRR24 FIT encounter=vyraketh_depth12 worst_top=164.951 limit=194.000 FAIL
DRR24 FIT COVERAGE encounter=vyraketh_depth12 tested_origins=2048 failures=128 worst_tile=(2, 1) mask_entry=[0, 0]
TODO_DESIGN_FIT vyraketh_depth16 tile=(2, 1) mask=0 entry=(0, -1) reserved_band_overlap=29.049 body=[P: (893.3563, 164.9506), S: (263.5164, 243.062)]
DRR24 FIT CAPTION encounter=vyraketh_depth16 tile=(2, 1) rest_overlap=0.000 envelope_overlap=39.049 expanded_hud_failures=0
DRR24 FIT encounter=vyraketh_depth16 worst_top=164.951 limit=194.000 FAIL
DRR24 FIT COVERAGE encounter=vyraketh_depth16 tested_origins=2048 failures=128 worst_tile=(2, 1) mask_entry=[0, 0]
TODO_DESIGN_FIT vyraketh_depth20 tile=(2, 1) mask=0 entry=(0, -1) reserved_band_overlap=29.049 body=[P: (893.3563, 164.9506), S: (263.5164, 243.062)]
DRR24 FIT CAPTION encounter=vyraketh_depth20 tile=(2, 1) rest_overlap=0.000 envelope_overlap=39.049 expanded_hud_failures=0
DRR24 FIT encounter=vyraketh_depth20 worst_top=164.951 limit=194.000 FAIL
DRR24 FIT COVERAGE encounter=vyraketh_depth20 tested_origins=2048 failures=128 worst_tile=(2, 1) mask_entry=[0, 0]
DRR24 LIVE views=4 routes=8 fit_depths=5 fit=FAIL
```

| Unit | Base screen px / art px | drr-24 screen px / art px |
| --- | ---: | ---: |
| iskaldra | 0.936321 | 0.936321 |
| noctyrax | 0.978402 | 0.978402 |
| player | 0.526023 | 0.526023 |
| tharokh | 1.236154 | 1.236154 |
| vaeloryx | 0.957362 | 0.957362 |
| vyraketh | 0.925800 | 1.062566 |
| zekarion | 1.557028 | 1.557028 |


## Old → new pins

```text
DRR24 PINS approved_asset_pins.json/enemy_art/vyraketh/art_scale 1.76 -> 2.02
DRR24 PINS approved_asset_pins.json/files/assets/units/vyraketh_cutout/rear.json "56c5af8079c29e8d3bc3ea4d7141cf832b3072e5" -> "13e6aa5138b6d1bf9c3a9c0d9318a0684936e8b0"
DRR24 PINS approved_asset_pins.json/files/assets/units/vyraketh_cutout/rear/cap_hind_far.png "d2d6e1c92f06c94a762aaf8d8bebed2ae2e28ad7" -> "fec375e6fa81a915df083a77dcea33517f6e9d6e"
DRR24 PINS approved_asset_pins.json/files/assets/units/vyraketh_cutout/rear/claw_hind_far.png "c785ce65c7ecd356a46a551cfd7ab4d38f88ba3b" -> "77ead7a524c89f6641b0ff41a2344e1ea83e18a8"
DRR24 PINS approved_asset_pins.json/files/assets/units/vyraketh_cutout/rear/hind_far.png "13ce8d1e9000f0b88feb32640e05c92bcc4c62a1" -> "a9dac8bf533ff829d017e8016fd9b3b5dea88d2b"
DRR24 PINS approved_asset_pins.json/files/assets/units/vyraketh_cutout/rear/rest.png "81ac7ae654337119eb2f8c5ca4260208ba525275" -> "1fbbb088e8f2d1d9d595fe26554826e4e8113ba9"
DRR24 PINS approved_asset_pins.json/ground_contact/vyraketh/rear/half_width 31.896353 -> 31.535265
DRR24 PINS approved_asset_pins.json/ground_contact/vyraketh/rear/to [47.8,219.0] -> [54.141509,218.254717]
DRR24 PINS approved_asset_pins.json/images/assets/units/vyraketh_cutout/rear/cap_hind_far.png/alpha_bounds [0,0,20,14] -> [0,0,19,17]
DRR24 PINS approved_asset_pins.json/images/assets/units/vyraketh_cutout/rear/cap_hind_far.png/size [20,14] -> [19,17]
DRR24 PINS approved_asset_pins.json/images/assets/units/vyraketh_cutout/rear/claw_hind_far.png/alpha_bounds [0,0,33,21] -> [0,0,32,15]
DRR24 PINS approved_asset_pins.json/images/assets/units/vyraketh_cutout/rear/claw_hind_far.png/size [33,21] -> [32,15]
DRR24 PINS approved_asset_pins.json/images/assets/units/vyraketh_cutout/rear/hind_far.png/alpha_bounds [0,0,53,62] -> [0,0,60,69]
DRR24 PINS approved_asset_pins.json/images/assets/units/vyraketh_cutout/rear/hind_far.png/size [53,62] -> [60,69]
DRR24 PINS approved_asset_pins.json/images/assets/units/vyraketh_cutout/rear/rest.png/alpha_bounds [32,58,225,246] -> [41,58,225,246]
DRR24 PINS approved_asset_pins.json/registration/vyraketh/height [169.218653,144.979142] -> [169.218653,144.792821]
DRR24 PINS approved_asset_pins.json/registration/vyraketh/rear [135.674106,202.979142] -> [137.259484,202.792821]
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/claw_fore_far.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/claw_fore_near.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/claw_hind_far.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/claw_hind_near.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/fore_far.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/fore_near.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/head.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/hind_far.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/hind_near.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/jaw.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/mouth_lining.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/neck.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/socket_fore_far.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/socket_fore_near.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/socket_hind_far.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/socket_hind_near.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/socket_neck.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/socket_tail.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/socket_wing_far.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/socket_wing_near.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/tail.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/tail_spade.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/torso.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/wing_far.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/front/wing_near.png/grid 0.72 -> 0.62
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/cap_fore_far.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/cap_fore_far.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/cap_fore_near.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/cap_fore_near.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/cap_hind_far.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/cap_hind_far.png/pixel_sha256 "8c9070ccb8df0191cb6c16c19dce013efbf172dc85266ab5603a38493cc3a7aa" -> "fd4df64248d08b22843d157eecba8bb52ce3392198ba2dd1fa7e16f3258c717f"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/cap_hind_far.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/cap_hind_far.png/source_partition/source_offset [44,196] -> [41,197]
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/cap_hind_far.png/source_pixel_sha256 "8c9070ccb8df0191cb6c16c19dce013efbf172dc85266ab5603a38493cc3a7aa" -> "fd4df64248d08b22843d157eecba8bb52ce3392198ba2dd1fa7e16f3258c717f"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/cap_hind_near.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/cap_hind_near.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/claw_fore_far.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/claw_fore_far.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/claw_fore_near.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/claw_fore_near.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/claw_hind_far.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/claw_hind_far.png/pixel_sha256 "c9f4060fd9b17a897dc33d85561d3be8d8302f859a20411735477323667d31e7" -> "f7ccccdcd6851e677c295151830793c52b56c62dc38efea9c6556a860292e96f"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/claw_hind_far.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/claw_hind_far.png/source_partition/source_offset [32,199] -> [41,205]
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/claw_hind_far.png/source_pixel_sha256 "c9f4060fd9b17a897dc33d85561d3be8d8302f859a20411735477323667d31e7" -> "f7ccccdcd6851e677c295151830793c52b56c62dc38efea9c6556a860292e96f"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/claw_hind_near.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/claw_hind_near.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/fore_far.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/fore_far.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/fore_near.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/fore_near.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/head.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/head.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/hind_far.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/hind_far.png/pixel_sha256 "d5d33e72bbe694ca239ccc29bbd26c5397cdb8b00333fd549868d7bd79f354d5" -> "57781aeaeffffa1e91071fe77b3fb6aeefbb81b0627c8307e11a93480f0663d9"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/hind_far.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/hind_far.png/source_partition/source_offset [49,141] -> [42,141]
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/hind_far.png/source_pixel_sha256 "d5d33e72bbe694ca239ccc29bbd26c5397cdb8b00333fd549868d7bd79f354d5" -> "57781aeaeffffa1e91071fe77b3fb6aeefbb81b0627c8307e11a93480f0663d9"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/hind_near.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/hind_near.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/jaw.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/jaw.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/mouth_lining.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/mouth_lining.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/neck.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/neck.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/socket_fore_far.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/socket_fore_far.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/socket_fore_near.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/socket_fore_near.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/socket_head.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/socket_head.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/socket_hind_far.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/socket_hind_far.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/socket_hind_near.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/socket_hind_near.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/socket_neck.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/socket_neck.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/socket_tail.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/socket_tail.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/socket_tail_tip.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/socket_tail_tip.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/socket_wing_far.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/socket_wing_far.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/socket_wing_near.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/socket_wing_near.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/tail.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/tail.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/tail_spade.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/tail_spade.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/torso.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/torso.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/wing_far.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/wing_far.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/wing_near.png/grid 0.68 -> 0.6
DRR24 PINS outputs.json/assets/units/vyraketh_cutout/rear/wing_near.png/source_partition/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/facings/front/grid 0.72 -> 0.62
DRR24 PINS density_registry/vyraketh/facings/rear/art_scale 1.76 -> 2.02
DRR24 PINS density_registry/vyraketh/facings/rear/grid 0.68 -> 0.6
DRR24 PINS density_registry/vyraketh/facings/rear/orphan_share 0.09001706484641639 -> 0.09060814779219392
DRR24 PINS density_registry/vyraketh/facings/rear/t 1.200085324232082 -> 1.2030407389609696
DRR24 PINS density_registry/vyraketh/r 1.76 -> 2.02
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/cap_fore_far.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/cap_fore_near.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/cap_hind_far.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/cap_hind_far.png/source_offset [44,196] -> [41,197]
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/cap_hind_near.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/claw_fore_far.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/claw_fore_near.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/claw_hind_far.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/claw_hind_far.png/source_offset [32,199] -> [41,205]
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/claw_hind_near.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/fore_far.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/fore_near.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/head.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/hind_far.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/hind_far.png/source_offset [49,141] -> [42,141]
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/hind_near.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/jaw.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/mouth_lining.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/neck.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/socket_fore_far.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/socket_fore_near.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/socket_head.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/socket_hind_far.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/socket_hind_near.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/socket_neck.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/socket_tail.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/socket_tail_tip.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/socket_wing_far.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/socket_wing_near.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/tail.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/tail_spade.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/torso.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/wing_far.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS density_registry/vyraketh/source_partitions/assets/units/vyraketh_cutout/rear/wing_near.png/mask/sha256 "0721f0763495818bd0796af0676375cbe6573646ba338a47b52f1118f1bed0b0" -> "58ef8cd25d1c803f89f1055170d04b8e67b1eb0dcba50de8143656e1f5f2ab8c"
DRR24 PINS shadow_resource 29c1caadbcd5de9a040c9d4f85e044c39849c9217057e936f8d9533d22b30f54 -> 9d5e38ed0009e0daadb959273bbb6f6d22a5310b4ec27dd3561e70f7e22f833b
DRR24 PINS shadow/res://assets/units/vyraketh_cutout/front/rest.png 823f238929858223ba9952e4a2401914aee076911eed04447566d8f9a601372b -> 823f238929858223ba9952e4a2401914aee076911eed04447566d8f9a601372b
DRR24 PINS shadow_geometry/res://assets/units/vyraketh_cutout/front/rest.png f93085fd9a50dab2fb4e227f7447be1d1928e8530abe5aac975669153131a9ba -> 87f3cf005c97dbbb6cda254bc7a1c1c009d5fd7c673b0d668f904ad3dcfc6c41
DRR24 PINS shadow/res://assets/units/vyraketh_cutout/rear/rest.png 034feeb7970c3fe2dfcef404ad69fd5ead6afc1ea71793fc4a3af9bf811213e9 -> d8ad73b375618d33bf68d598ccd8cc51cc0d0d50c9687b11d763e928a18adf23
DRR24 PINS shadow_geometry/res://assets/units/vyraketh_cutout/rear/rest.png 90af29ba0aa9130d5d4f000fe828d0c4456f9337fd6e654b8970028a8dab8e40 -> 6968c13690ab5345d94026ca2a29a0e3d7208a6edc687ee1d101d5288d0f4b46
DRR24 SHADOW entries=2 refresh PASS
```

## Test results

| Check | Observed result |
| --- | --- |
| drr-19 focused Godot harness over cutout, actor presentation, dragon pressure, renderer and enemy-surface suites | `DRR19 FOCUSED GODOT PASS checks=3388 failures=0` |
| Threats at rest and compass | `INTENT CHIP SWEEP: 150 fixtures; maximum distance 23.767 px` · `THREATS AT REST TEST RESULT: PASS (15386 assertions; includes compass suite)` |
| Ground contact regressions | `PT15 OWNER FEET RESULT: PASS (55 assertions; 0 failures)` |
| Dragon body FX | `DFX-03 MAP CAPTURE: PASS` |
| Approved content manifest and production-only pack | `Ran 1 test in 13.247s` · `OK` |
| Board density `--check --only vyraketh` | Exit 1. The expected scoped diagnostics are below. The scratch rehearsal completed `RECORDED-RESTS 2 file(s)` and `DRR24 DENSITY recorded-rest rehearsal PASS (CPU bind in scratch manifest)`. |
| Art identity lint | `Ran 113 tests in 86.535s` · `FAILED (failures=1)`. The strict inventory failed the front certificate's height exception. The new rear kit replay passed. |
| UI identity lint | `Ran 25 tests in 5.526s` · `OK` |
| Rules text lint | `Ran 3 tests in 0.062s` · `OK` · `PASS: Rules text lint (16 existing hits)` |
| Python default group | `INPUT GROUP default: always run` · `SELECTED MODULES: 23 of 59` · `Ran 196 tests in 29.690s` · `FAILED (failures=1)`. The director commit lacked a tracked import sidecar for `tools/drr24/director/rear_foot_processed_expected.png`. The supplied `tools/drr24/.gdignore` will resolve this once tracked. Its projected inventory check passed. The sandbox denied the optional shared timing-cache update. |
| Python isolation audit | `ISOLATION AUDIT: 59 modules`. No new Python test module was added. |

```text
rest rebake needed: assets/units/vyraketh_cutout/front/rest.png: rig part pixels changed since recorded rebake
rest rebake needed: assets/units/vyraketh_cutout/rear/rest.png: rest pixels changed since recorded rebake
FAIL assets/units/vyraketh_cutout/front/rest.png: height_drawn=393.9 outside [226, 255]
ART IDENTITY CHECK: FAIL (1 failures, 0 pending_reart warnings, 0 skipped replays)
DRR24 SIDECAR projected inventory with tracked tools marker PASS
```

Complete logs are in [output/drr24/round0](../../output/drr24/round0/). No full Godot or full Python suite ran.

## Chosen defaults

- Proof sampling uses the authored playback frames plus a 60 Hz sampling grid. The CPU cell is 360×326 with floor at (180,222), and its ankle crops use 54 source-screen pixels enlarged 4×.
- The placement and motion rehearsal uses the standard depth-4 fixture at 1920×1080 and 100% UI scale. The walk routes start at (3,3), with the proof hero at (6,6). The fit rehearsal covers the five elemental gate depths and all 16 door masks in four entry directions.
- The native takes retain the real encounter roster and use a legal adjacent player tile for each view. Proof-only initiative gives Vyraketh tick 1 and holds the helper at tick 100 for the melee take. Eight walk frames select the first submitted position after each evenly spaced mid-bin threshold. Matched takes allow 0.04 of normalized travel distance and 0.03 of attack phase for frame quantization.
- The visual runner uses a 120-second capture timeout. Its luminance check samples the central 650×280 fight region. The comparison view sheets preserve full frame size. The walk strip uses quarter-size previews beside the individually retained full-size frames.

## Open issues and placeholders

- `TODO_DESIGN_FIT` marks the conservative action-envelope overlap at tile (2,1). The measured rest and sampled expanded HUD clear the live caption there. Animated clearance requires the owner's renderer inspection or a design decision.
- `TODO_DESIGN_CLAW_CAPTURE` names the actual Cinder Maw melee contact used for the requested mid-strike frame. Vyraketh's authored physical clip is `maw`; his production rig has no `claw` attack.
- `TODO_DESIGN_vyraketh_rear_owner_verdict` and `TODO_DESIGN_vyraketh_rear_judge` are the pending rear adoption fields.
- The unchanged gate cannot apply the requested frame-preserving flag to these protected raw inputs. The recorded fallback matches the expected processed pixels exactly.
- The native rear rest and both shared density rest records await readback. The front certificate needs its draw-height exception and combined density-part binding refreshed in the matching front candidate and inventory records. The existing pixel and approval bindings remain applicable.

## Files changed

- `data/enemies.json` sets the catalog scale. `scripts/actor_presentation.gd` records the rear registration, contact capsule and sampled source bounds. `scripts/combat_board_view.gd` uses the registered front rectangle for reflected HUD clearance.
- `assets/units/vyraketh_cutout/rear.json` contains the ankle, rear ground landmarks and shin mesh. Its `rear/{hind_far,claw_hind_far,cap_hind_far,rest}.png` contain the partial cut and staged rest. `assets/generated/unit_shadow_cache.res` contains the rebuilt front and rear entries.
- `spec/art_identity/adoptions/vyraketh/rear/{kit.json,source.md,processed.json,processed.png,review.json,review.png,candidate_entries.json,source_partition_mask.png}` bind raw replay, preview, measured review and the registered rear. `spec/art_identity/registry.json` points to the Vyraketh rear candidate.
- `spec/assets/board_pixel_density/{registry.json,outputs.json,report.md}` record Vyraketh's scale, partition and current output measurements. The matching rear `{hind_far,claw_hind_far,cap_hind_far,rest}.png` in `sources/assets/units/vyraketh_cutout/rear/` retain the registered inputs. `tests/approved_asset_pins.json` records scale, rest/part files, image bounds and anchor/contact data. `spec/vyraketh_cutout_runtime.md` records the dated runtime change.
- `tools/drr24/{adoption.py,recut.py,compare.py,poses.gd,cpu_proof.py,live.gd,fit.gd,shadow.gd,capture.gd,native.sh,fixed_godot.sh,native_results.py}` provide replay, recut, pin and placement proof, CPU raster proof and native capture. `tools/drr24/.gdignore` keeps proof files and protected reference PNGs out of the editor importer. `tools/drr24/round0/` contains the digest table and proof PNGs. This result is `tools/drr24/result.md`.

## Proof for the design owner

The launcher refuses a nonempty output directory. Native mode first rebakes the rear rest through the visual runner, validates the 255×255 alpha against the registered cut, installs and re-pins it, runs `--record-rests --only vyraketh`, binds the rear candidate from the native result, and refreshes both texture-shadow entries. It then selects `LABYRINTH_CEL_LOOK=all` and captures the game scene in a 1920×1080 SubViewport, at 100% UI scale and normal motion. Every full-size frame has a byte and decoded pixel digest. Missing and wrong-size frames fail validation.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-24 && tools/drr24/native.sh "$PWD/output/drr24/owner-native" --base-checkout ../drr-19 --release-checkout ../release
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-24 && LABYRINTH_CEL_LOOK=all python3 tools/inspection_fixture.py --task-id drr-24 --run-id drr24-owner-encounter --manifest "$PWD/output/drr24/owner-encounter.json" --scenario dragon --dragon-id vyraketh --dragon-case encounter --dragon-depth 4 --launch
```

Expected output includes `front_base_left_branch_right.png`, `rear_base_left_branch_right.png`, `rear_walk_base_top_branch_bottom.png`, each side's full-size PNGs and manifests, and the release Tharokh size reference. The headless rehearsal verified the matched initial state, capture phases and the expected 27 capture receipts. It used release `8cdd8bc50` for the reference and did not render PNGs.

```text
DRR19 REST DRY RUN PASS views=1
DRR24 SHADOW entries=2 check PASS
DRR24 CAPTURE dragon=vyraketh mode=dry-run frames=13 PASS
DRR24 CAPTURE dragon=vyraketh mode=dry-run frames=13 PASS
DRR24 CAPTURE dragon=tharokh mode=dry-run frames=1 PASS
DRR24 NATIVE CONTRACT mode=headless images=27 matched=13 PASS
DRR19 proof directory is nonempty: /Users/borgerding/workspace/Labyrinth.worktrees/drr-24/output/drr24/native-dry
```

---

## Round 1 · Accepted fitting rectangle and drawn caption proof

Round 1 is uncommitted over the owner's round-0 commit `ea76d9c0b`.

1. Restored the base `ACTION_BOUNDS["vyraketh"]` rectangle, `Rect2(-143.0000, -169.7500, 286.0000, 246.7500)`. The measured union fits inside its existing 8 px margin. Scale 2.02, offset 14, contact and placement values remain as recorded in round 0.
2. The hard limit is the bottom of the boss health overlay at y=152.000. The worst conservative envelope reaches y=164.951 across all five depths. The branch has zero viewport failures. Framing matches `477b2541f` for every rehearsed room projection, and the other actor placement check still detects a 1 px mutation. The former conservative caption overlap is superseded by the drawn-pixel counts below.
3. The normal adoption records now bind the approved height exceptions at 393.9 front and 379.76 rear, both under `vyraketh-back-rig`. The strict inventory and the art identity test pass. The front candidate and its matching inventory entry carry the exception metadata. Its other certificate files and all front art and rig files match the baseline.
4. The rear candidate's assembly binds the registered source, current density-part digest and staged expected rest. Native mode validates the rear readback, records the density rests, binds the actual output, refreshes the front certificate's shared density-part binding, and prints the decoded native and registered digests with `MATCH` or `DIFF`. The density check still identifies the outstanding native readback in this sandbox.
5. The receipt explains normal reduction in one sentence. The Cinder Maw witness and pending rear owner/judge fields retain the accepted round-0 values.

The caption sweep uses the production combat resolver and RunScene playback. It samples the actual rig and scrim rectangles at 60 Hz through the primary clip for each intent. The CPU raster composes the production pieces in the 512 px rig viewport and samples the board projection at each screen pixel centre. The count is the number of rows inside the padded caption rectangle with at least one Vyraketh pixel at alpha ≥0.1. Equivalent room projections use a single playback per encounter and tile. The proof chooses an adjacent, passable hero tile. At a tile shared with the encounter helper's initial footprint, the helper uses the room generator's second minion slot in the proof state. At depth 16, the final caption trace uses the verified depth-16 encounter. An earlier generated-layout rehearsal reached `Invalid access to property or key 'tile' on a base object of type 'Dictionary'` in `resolved_contact_bursts.gd:255` during follow-up feedback. The verified replay completed with the unmodified production effects path.

### Round 1 verification

| Check | Observed result |
| --- | --- |
| Focused actor, dragon and cutout harness | `DRR19 FOCUSED GODOT PASS checks=3388 failures=0` |
| HUD and intent | `INTENT CHIP SWEEP: 150 fixtures; maximum distance 23.767 px` · `THREATS AT REST TEST RESULT: PASS (15386 assertions; includes compass suite)` |
| Texture shadows | `DRR24 SHADOW entries=2 check PASS` in the native dry run |
| Scoped density | Exit 1 with the two native-rest diagnostics below |
| Approved content manifest | `Ran 1 test in 16.822s` · `OK` |
| Art identity | `Ran 113 tests in 93.494s` · `OK` |
| UI identity | `Ran 25 tests in 5.948s` · `OK` |
| Python default group | `INPUT GROUP default: always run` · `SELECTED MODULES: 23 of 59` · `Ran 196 tests in 34.904s` · `OK`. The sandbox denied the optional timing-cache write. |

```text
rest rebake needed: assets/units/vyraketh_cutout/front/rest.png: rig part pixels changed since recorded rebake
rest rebake needed: assets/units/vyraketh_cutout/rear/rest.png: rest pixels changed since recorded rebake
```

### Round 1 files

- `scripts/actor_presentation.gd` restores the base Vyraketh rectangle. `spec/vyraketh_cutout_runtime.md` records the split between bar fit and caption overlap.
- `spec/art_identity/adoptions/vyraketh/front/candidate_entries.json` and `spec/art_identity/registry.json` carry the approved front height exception. `spec/art_identity/adoptions/vyraketh/rear/{candidate_entries.json,kit.json,review.json,review.png,source.md}` carry the approved rear exception, restored assembly and refreshed receipt.
- `tools/drr24/{adoption.py,recut.py}` reproduce the adopted records. `tools/drr24/{cpu_proof.py,compare.py,fit.gd,live.gd}` verify the base bounds, hard bar fit, framing, parity and pixels.
- `tools/drr24/{caption_playback.gd,caption_raster.py,top_capture.gd,native.sh,native_results.py}` trace and rasterize real intent playback, select the top caption frame and retain the two native PNG paths alongside the round-0 outputs. This report appends the round-1 proof.

### Round 1 proof lines

```text
DRR24 RAW MASK box=[40, 760, 331, 1015] changed_outside=0 PASS
MATCH raw_pixel_sha256 2144982e720ffd449cfd27d1a4ca946cc29a8f5355e58e1b6bfef65f0fd6f284
MATCH pixel_sha256 9059e5ccda6ef5eb374c29239c76cbc0246862157b9dbedcab95ed8d154c01ec
INFO processed.png encoded bytes identical
ART IDENTITY REPLAY: PASS /Users/borgerding/workspace/Labyrinth.worktrees/drr-24/spec/art_identity/adoptions/vyraketh/rear/kit.json
DRR24 GATE composite=e15a5104d0ee9898a6f5cae1ca45f6a43199064bf2000dd78c8ad62228be91d7 tone=2144982e720ffd449cfd27d1a4ca946cc29a8f5355e58e1b6bfef65f0fd6f284 processed=9059e5ccda6ef5eb374c29239c76cbc0246862157b9dbedcab95ed8d154c01ec MATCH
DRR24 ARTGATE exceptions=[{"facing":"front","value":393.9,"approval":"vyraketh-back-rig"},{"facing":"rear","value":379.76,"approval":"vyraketh-back-rig"}] test=PASS
DRR24 CLIP cinderfall frames=113 max_shin_rotation=0.031182rad ankle_failures=0 PASS
DRR24 CLIP crownfire frames=113 max_shin_rotation=0.028722rad ankle_failures=0 PASS
DRR24 CLIP death frames=79 max_shin_rotation=0.206095rad ankle_failures=0 PASS
DRR24 CLIP hit frames=45 max_shin_rotation=0.012486rad ankle_failures=0 PASS
DRR24 CLIP idle frames=145 max_shin_rotation=0.000000rad ankle_failures=0 PASS
DRR24 CLIP kindle frames=113 max_shin_rotation=0.031185rad ankle_failures=0 PASS
DRR24 CLIP maw frames=88 max_shin_rotation=0.015451rad ankle_failures=0 PASS
DRR24 CLIP rest frames=1 max_shin_rotation=0.000000rad ankle_failures=0 PASS
DRR24 CLIP roar frames=229 max_shin_rotation=0.047231rad ankle_failures=0 PASS
DRR24 CLIP walk frames=93 max_shin_rotation=0.048271rad ankle_failures=0 PASS
DRR24 BOUNDS facing=front rect=Rect2(-116.0000, -171.0000, 232.0000, 205.0000) -> Rect2(-116.0000, -171.0000, 232.0000, 205.0000)
DRR24 BOUNDS facing=rear rect=Rect2(-110.0000, -147.0000, 220.0000, 190.0000) -> Rect2(-102.0000, -147.0000, 204.0000, 190.0000)
DRR24 BOUNDS sampled_union=Rect2(-116.0000, -171.0000, 232.0000, 214.0000) inside base.grow(8)=true
DRR24 ASSEMBLY staged_rest=25c26d8454e6e9d11e6b99ce1f1594756d767e8f15e00e997bea3360ebf28023 registered=25c26d8454e6e9d11e6b99ce1f1594756d767e8f15e00e997bea3360ebf28023 parts=9204b51eefd0722e4b0ad00866c542fd79de3c98bb7b5758fbc09f0cbe3febe4
ART IDENTITY CHECK: PASS (0 failures, 0 pending_reart warnings, 0 skipped replays)
DRR24 PARITY others=MATCH enemies=43 placements=172
DRR24 PARITY mutation=acolyte/front_l/draw.x+1px detected=true PASS
DRR24 SIZE facing=front reflection=l scale=1.062566 drawn_h=207.200 hero_h=113.621 ratio_to_hero=1.823611 soles_shift=0.000000 PASS
DRR24 HUD facing=front_l coverage_delta=0.000000 clearance_px=4.000 PASS
DRR24 SHADOW facing=front_l source=res://assets/units/vyraketh_cutout/front/rest.png width=270.954 PASS
DRR24 SIZE facing=front reflection=r scale=1.062566 drawn_h=207.200 hero_h=113.621 ratio_to_hero=1.823611 soles_shift=0.000000 PASS
DRR24 HUD facing=front_r coverage_delta=0.000000 clearance_px=4.000 PASS
DRR24 SHADOW facing=front_r source=res://assets/units/vyraketh_cutout/front/rest.png width=270.954 PASS
DRR24 SIZE facing=rear reflection=l scale=1.062566 drawn_h=199.762 hero_h=113.621 ratio_to_hero=1.758148 soles_shift=0.000000 PASS
DRR24 HUD facing=rear_l coverage_delta=1.062561 clearance_px=4.000 PASS
DRR24 SHADOW facing=rear_l source=res://assets/units/vyraketh_cutout/rear/rest.png width=270.954 PASS
DRR24 SIZE facing=rear reflection=r scale=1.062566 drawn_h=199.762 hero_h=113.621 ratio_to_hero=1.758148 soles_shift=0.000000 PASS
DRR24 HUD facing=rear_r coverage_delta=1.062622 clearance_px=4.000 PASS
DRR24 SHADOW facing=rear_r source=res://assets/units/vyraketh_cutout/rear/rest.png width=270.954 PASS
DRR24 REAR RATIO drawn_rear/drawn_front=0.964103 PASS
DRR24 WALK facing=front reflection=l tiles=1 max_planted_drift_old=0.000136 new=0.000136 PASS
DRR24 WALK facing=front reflection=l tiles=2 max_planted_drift_old=0.000136 new=0.000136 PASS
DRR24 WALK facing=front reflection=r tiles=1 max_planted_drift_old=0.000136 new=0.000173 PASS
DRR24 WALK facing=front reflection=r tiles=2 max_planted_drift_old=0.000136 new=0.000173 PASS
DRR24 WALK facing=rear reflection=l tiles=1 max_planted_drift_old=0.000136 new=0.000136 PASS
DRR24 WALK facing=rear reflection=l tiles=2 max_planted_drift_old=0.000153 new=0.000153 PASS
DRR24 WALK facing=rear reflection=r tiles=1 max_planted_drift_old=0.000126 new=0.000136 PASS
DRR24 WALK facing=rear reflection=r tiles=2 max_planted_drift_old=0.000126 new=0.000136 PASS
DRR24 FRAME encounter=vyraketh_depth4 origin=(960.000000,223.592773) -> (960.000000,223.592773) tile_width=130.228951 -> 130.228951
DRR24 FRAME encounter=vyraketh_depth8 origin=(960.000000,223.592773) -> (960.000000,223.592773) tile_width=130.228951 -> 130.228951
DRR24 FRAME encounter=vyraketh_depth12 origin=(960.000000,223.592773) -> (960.000000,223.592773) tile_width=130.228951 -> 130.228951
DRR24 FRAME encounter=vyraketh_depth16 origin=(960.000000,223.592773) -> (960.000000,223.592773) tile_width=130.228951 -> 130.228951
DRR24 FRAME encounter=vyraketh_depth20 origin=(960.000000,223.592773) -> (960.000000,223.592773) tile_width=130.228951 -> 130.228951
DRR24 PIXELS front_unchanged=60/60 bytes_unchanged=124/124
DRR24 RIG fixed_joints=20/20 protected_meshes=12 clips_unchanged=true PASS
DRR24 FIT BAR encounter=vyraketh_depth4 worst_top=164.951 bar_bottom=152.000 PASS
DRR24 FIT COVERAGE encounter=vyraketh_depth4 tested_origins=2080 viewport_failures=0 caption_origins=["2,1", "3,1", "1,2", "2,2", "1,3"]
DRR24 FIT BAR encounter=vyraketh_depth8 worst_top=164.951 bar_bottom=152.000 PASS
DRR24 FIT COVERAGE encounter=vyraketh_depth8 tested_origins=2048 viewport_failures=0 caption_origins=["2,1", "3,1", "1,2", "2,2", "1,3"]
DRR24 FIT BAR encounter=vyraketh_depth12 worst_top=164.951 bar_bottom=152.000 PASS
DRR24 FIT COVERAGE encounter=vyraketh_depth12 tested_origins=2048 viewport_failures=0 caption_origins=["2,1", "3,1", "1,2", "2,2", "1,3"]
DRR24 FIT BAR encounter=vyraketh_depth16 worst_top=164.951 bar_bottom=152.000 PASS
DRR24 FIT COVERAGE encounter=vyraketh_depth16 tested_origins=2048 viewport_failures=0 caption_origins=["2,1", "3,1", "1,2", "2,2", "1,3"]
DRR24 FIT BAR encounter=vyraketh_depth20 worst_top=164.951 bar_bottom=152.000 PASS
DRR24 FIT COVERAGE encounter=vyraketh_depth20 tested_origins=2048 viewport_failures=0 caption_origins=["2,1", "3,1", "1,2", "2,2", "1,3"]
DRR24 LIVE views=4 routes=8 fit_depths=5 fit=PASS
DRR24 CAPTION TRACE encounter=vyraketh_depth4 projections=5 intents=4
DRR24 CAPTION TRACE encounter=vyraketh_depth8 projections=5 intents=4
DRR24 CAPTION TRACE encounter=vyraketh_depth12 projections=5 intents=4
DRR24 CAPTION TRACE encounter=vyraketh_depth16 projections=5 intents=4
DRR24 CAPTION TRACE encounter=vyraketh_depth20 projections=5 intents=4
DRR24 FIT COVERAGE encounter=vyraketh_depth16 tested_origins=2080 viewport_failures=0 caption_origins=["2,1", "3,1", "1,2", "2,2", "1,3"]
DRR24 CAPTION encounter=vyraketh_depth4 tile=(2,1) intent=Meteorfall clip=kindle frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(2,1) intent=Cinder Breath clip=cinderfall frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(2,1) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(2,1) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(3,1) intent=Meteorfall clip=kindle frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(3,1) intent=Cinder Breath clip=cinderfall frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(3,1) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(3,1) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(1,2) intent=Meteorfall clip=kindle frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(1,2) intent=Cinder Breath clip=cinderfall frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(1,2) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(1,2) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(2,2) intent=Meteorfall clip=kindle frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(2,2) intent=Cinder Breath clip=cinderfall frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(2,2) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(2,2) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(1,3) intent=Meteorfall clip=kindle frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(1,3) intent=Cinder Breath clip=cinderfall frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(1,3) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(1,3) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth8 tile=(2,1) intent=Meteorfall clip=kindle frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth8 tile=(2,1) intent=Cinder Breath clip=cinderfall frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth8 tile=(2,1) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth8 tile=(2,1) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth8 tile=(3,1) intent=Meteorfall clip=kindle frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth8 tile=(3,1) intent=Cinder Breath clip=cinderfall frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth8 tile=(3,1) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth8 tile=(3,1) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth8 tile=(1,2) intent=Meteorfall clip=kindle frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth8 tile=(1,2) intent=Cinder Breath clip=cinderfall frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth8 tile=(1,2) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth8 tile=(1,2) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth8 tile=(2,2) intent=Meteorfall clip=kindle frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth8 tile=(2,2) intent=Cinder Breath clip=cinderfall frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth8 tile=(2,2) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth8 tile=(2,2) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth8 tile=(1,3) intent=Meteorfall clip=kindle frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth8 tile=(1,3) intent=Cinder Breath clip=cinderfall frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth8 tile=(1,3) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth8 tile=(1,3) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth12 tile=(2,1) intent=Meteorfall clip=kindle frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth12 tile=(2,1) intent=Cinder Breath clip=cinderfall frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth12 tile=(2,1) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth12 tile=(2,1) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth12 tile=(3,1) intent=Meteorfall clip=kindle frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth12 tile=(3,1) intent=Cinder Breath clip=cinderfall frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth12 tile=(3,1) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth12 tile=(3,1) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth12 tile=(1,2) intent=Meteorfall clip=kindle frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth12 tile=(1,2) intent=Cinder Breath clip=cinderfall frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth12 tile=(1,2) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth12 tile=(1,2) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth12 tile=(2,2) intent=Meteorfall clip=kindle frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth12 tile=(2,2) intent=Cinder Breath clip=cinderfall frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth12 tile=(2,2) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth12 tile=(2,2) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth12 tile=(1,3) intent=Meteorfall clip=kindle frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth12 tile=(1,3) intent=Cinder Breath clip=cinderfall frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth12 tile=(1,3) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth12 tile=(1,3) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth16 tile=(2,1) intent=Meteorfall clip=kindle frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth16 tile=(2,1) intent=Cinder Breath clip=cinderfall frames=72 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth16 tile=(2,1) intent=Crownfire clip=crownfire frames=72 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth16 tile=(2,1) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth16 tile=(3,1) intent=Meteorfall clip=kindle frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth16 tile=(3,1) intent=Cinder Breath clip=cinderfall frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth16 tile=(3,1) intent=Crownfire clip=crownfire frames=72 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth16 tile=(3,1) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth16 tile=(1,2) intent=Meteorfall clip=kindle frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth16 tile=(1,2) intent=Cinder Breath clip=cinderfall frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth16 tile=(1,2) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth16 tile=(1,2) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth16 tile=(2,2) intent=Meteorfall clip=kindle frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth16 tile=(2,2) intent=Cinder Breath clip=cinderfall frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth16 tile=(2,2) intent=Crownfire clip=crownfire frames=72 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth16 tile=(2,2) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth16 tile=(1,3) intent=Meteorfall clip=kindle frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth16 tile=(1,3) intent=Cinder Breath clip=cinderfall frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth16 tile=(1,3) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth16 tile=(1,3) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth20 tile=(2,1) intent=Meteorfall clip=kindle frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth20 tile=(2,1) intent=Cinder Breath clip=cinderfall frames=72 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth20 tile=(2,1) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth20 tile=(2,1) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth20 tile=(3,1) intent=Meteorfall clip=kindle frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth20 tile=(3,1) intent=Cinder Breath clip=cinderfall frames=72 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth20 tile=(3,1) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth20 tile=(3,1) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth20 tile=(1,2) intent=Meteorfall clip=kindle frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth20 tile=(1,2) intent=Cinder Breath clip=cinderfall frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth20 tile=(1,2) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth20 tile=(1,2) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth20 tile=(2,2) intent=Meteorfall clip=kindle frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth20 tile=(2,2) intent=Cinder Breath clip=cinderfall frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth20 tile=(2,2) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth20 tile=(2,2) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth20 tile=(1,3) intent=Meteorfall clip=kindle frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth20 tile=(1,3) intent=Cinder Breath clip=cinderfall frames=72 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth20 tile=(1,3) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth20 tile=(1,3) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR19 REST DRY RUN PASS views=1
DRR24 PINS shadow/res://assets/units/vyraketh_cutout/front/rest.png 823f238929858223ba9952e4a2401914aee076911eed04447566d8f9a601372b -> 823f238929858223ba9952e4a2401914aee076911eed04447566d8f9a601372b
DRR24 PINS shadow_geometry/res://assets/units/vyraketh_cutout/front/rest.png f93085fd9a50dab2fb4e227f7447be1d1928e8530abe5aac975669153131a9ba -> 87f3cf005c97dbbb6cda254bc7a1c1c009d5fd7c673b0d668f904ad3dcfc6c41
DRR24 PINS shadow/res://assets/units/vyraketh_cutout/rear/rest.png d8ad73b375618d33bf68d598ccd8cc51cc0d0d50c9687b11d763e928a18adf23 -> d8ad73b375618d33bf68d598ccd8cc51cc0d0d50c9687b11d763e928a18adf23
DRR24 PINS shadow_geometry/res://assets/units/vyraketh_cutout/rear/rest.png a65098932badac5b36654d7924264169c5ec6bbcd0958a9a53891dad9a3ddf14 -> 6968c13690ab5345d94026ca2a29a0e3d7208a6edc687ee1d101d5288d0f4b46
DRR24 SHADOW entries=2 check PASS
DRR24 CAPTURE dragon=vyraketh mode=dry-run frames=13 PASS
DRR24 CAPTURE dragon=vyraketh mode=dry-run frames=13 PASS
DRR24 CAPTURE dragon=tharokh mode=dry-run frames=1 PASS
DRR24 TOP mode=headless origin=(2,1) pictures=1 intents=4
DRR24 CAPTION encounter=vyraketh_depth4 tile=(2,1) intent=Meteorfall clip=kindle frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(2,1) intent=Cinder Breath clip=cinderfall frames=71 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(2,1) intent=Crownfire clip=crownfire frames=65 overlapping_frames=0 max_drawn_overlap=0
DRR24 CAPTION encounter=vyraketh_depth4 tile=(2,1) intent=Cinder Maw clip=maw frames=57 overlapping_frames=0 max_drawn_overlap=0
DRR24 TOP WITNESS intent=cinderfall clip=cinderfall frame=19 phase=0.551377 max_drawn_overlap=0
DRR24 TOP mode=headless origin=(2,1) pictures=2 intents=1
DRR24 NATIVE CONTRACT mode=headless images=29 matched=13 PASS
```

The five caption sweeps produced 100 intent measurements over 6,529 frames. None of the sampled rows contained drawn Vyraketh pixels inside the padded caption rectangle. At depth 4, tile (2,1), all four intents tied at 0 px. The native capture plan selected the tied Cinder Breath frame closest to phase 0.55, frame 19 at phase 0.551377. The selection allows 1 px of rectangle quantization between headless and native geometry.

[Round 1 logs](../../output/drr24/round1/) · [Caption measurements](../../output/drr24/round1/captions.log) · [Verified depth-16 fixture](../../output/drr24/round1/depth16-fixture.json) · [Native dry-run receipts](../../output/drr24/round1/native-proof/) · [Selected witness](../../output/drr24/round1/native-proof/caption-pick.json)

### Round 1 proof for the design owner

The launcher retains the round-0 files and adds `top/top_rest.png` with the boss bar visible and `top/top_caption.png` with the selected production caption. All 29 capture receipts passed headless. The PNGs and native rest readback require a windowed run.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/drr-24 && tools/drr24/native.sh "$PWD/output/drr24/round1/owner-native" --base-checkout ../drr-19 --release-checkout ../release
```

## Round 2 · Release integration

The task parent was `f1069f94c`, release was `4936e0cae`, and their merge base was `d4397ee6a`. The requested no-commit merge failed before Git opened a merge because the sandbox denied `ORIG_HEAD.lock`. HEAD and the index stayed at the task parent. The worktree carries the verified three-way result, including the release additions and removals. The owner can open the merge, install its verified resolutions, and stage them without committing by running the following from the task worktree in a shell with writable Git metadata.

```sh
python3 output/drr24/round2/finish_merge.py --apply
```

The helper verifies all 291 release-delta paths before touching them. It then invokes the requested merge and stages the seven saved shared files after checking the resulting bytes against the verified worktree. The read-only `--check` path passed here. The metadata-writing path awaits the owner shell.

| File and hunk | Resolution |
| --- | --- |
| `scripts/combat_board_view.gd:12235` | Kept both rear renderer lookups. The Vyraketh lookup feeds its live rear rest and shadow paths. The Zekarion lookup keeps its release HUD and contour path. |
| `scripts/combat_board_view.gd:12251` | Retained both rear HUD clearance branches and the existing generic fallback. Scoped the mirrored front clearance fix explicitly to Vyraketh. |
| `assets/generated/unit_shadow_cache.res`, binary | Started from release and installed only the two Vyraketh entries and source hashes from the project generator. All other entry data and source fingerprints matched release. |
| `scripts/actor_presentation.gd:74`, clean merge | Kept both profiles and ground contacts. Release's `rear_scale_factor` is the only rear-scale key in the two parents. |
| `scripts/combat_board_view.gd:16816`, clean merge | Kept Tharokh's renderer scale. Zekarion's live rect uses the neutral texture and applies the facing factor once. The standalone Zekarion rear texture rect applies that factor independently when it is requested directly. Vyraketh uses its branch rest-texture path with the default factor of 1. |
| `scripts/combat_board_view.gd:17443` and `:17656`, clean merge | Kept Vyraketh's mirror and type declarations, the shadow cache-key comment, and reflected geometry. The release shadow path stays in use for Zekarion. One `DRAGONS_WITH_PRODUCTION_REAR_REST` declaration survived. |
| `spec/art_identity/registry.json`, `spec/assets/board_pixel_density/{outputs,registry}.json`, `tests/approved_asset_pins.json`, clean merges | Retained Vyraketh's task records and Zekarion's release records. The gate, manifest and full density check passed on the combined records. |

`tools/drr24/merge_parity.gd` samples live board geometry in the same verified fight on each side. `tools/drr24/compare_merge.py` compares the 24 receipts. The sampling selects the actual enemy key even when Vaeloryx has a wind ghost earlier in draw order. `tools/drr24/merge_shadow.gd` installs, reloads and compares the generated cache entries. This report records the verification. The 291 release-delta paths are listed in [release-files.tsv](../../output/drr24/round2/release-files.tsv). Raw logs, fixture manifests, receipts and the merge payload are in [output/drr24/round2](../../output/drr24/round2/).

### Proof lines

```text
MERGE assets/generated/unit_shadow_cache.res conflicts=1
MERGE scripts/actor_presentation.gd conflicts=0
MERGE scripts/combat_board_view.gd conflicts=2
MERGE spec/art_identity/registry.json conflicts=0
MERGE spec/assets/board_pixel_density/outputs.json conflicts=0
MERGE spec/assets/board_pixel_density/registry.json conflicts=0
MERGE tests/approved_asset_pins.json conflicts=0
ROUND2 apply paths=291
DRR24 DECLARATIONS file=scripts/actor_presentation.gd names=12 duplicates=0
DRR24 DECLARATIONS file=scripts/combat_board_view.gd names=2022 duplicates=0
DRR24 SHADOW entries=69 vyraketh=REBUILT others_identical=67/67 PASS
DRR24 ASSETS vyraketh=118/118 zekarion=106/106 PASS
DRR24 PARITY dragon=vyraketh view=front reflection=l MATCH
DRR24 PARITY dragon=vyraketh view=front reflection=r MATCH
DRR24 PARITY dragon=vyraketh view=rear reflection=l MATCH
DRR24 PARITY dragon=vyraketh view=rear reflection=r MATCH
DRR24 PARITY dragon=tharokh view=front reflection=l MATCH
DRR24 PARITY dragon=tharokh view=front reflection=r MATCH
DRR24 PARITY dragon=tharokh view=rear reflection=l MATCH
DRR24 PARITY dragon=tharokh view=rear reflection=r MATCH
DRR24 PARITY dragon=vaeloryx view=front reflection=l MATCH
DRR24 PARITY dragon=vaeloryx view=front reflection=r MATCH
DRR24 PARITY dragon=vaeloryx view=rear reflection=l MATCH
DRR24 PARITY dragon=vaeloryx view=rear reflection=r MATCH
DRR24 PARITY dragon=iskaldra view=front reflection=l MATCH
DRR24 PARITY dragon=iskaldra view=front reflection=r MATCH
DRR24 PARITY dragon=iskaldra view=rear reflection=l MATCH
DRR24 PARITY dragon=iskaldra view=rear reflection=r MATCH
DRR24 PARITY dragon=zekarion view=front reflection=l MATCH
DRR24 PARITY dragon=zekarion view=front reflection=r MATCH
DRR24 PARITY dragon=zekarion view=rear reflection=l MATCH
DRR24 PARITY dragon=zekarion view=rear reflection=r MATCH
DRR24 PARITY dragon=noctyrax view=front reflection=l MATCH
DRR24 PARITY dragon=noctyrax view=front reflection=r MATCH
DRR24 PARITY dragon=noctyrax view=rear reflection=l MATCH
DRR24 PARITY dragon=noctyrax view=rear reflection=r MATCH
DRR24 MERGE PAYLOAD verified_paths=291 shared_resolutions=7
```

| Check | Observed result |
| --- | --- |
| Board script parse | Godot `--check-only` exit code 0. |
| Focused actor presentation and board layout | `RD02 FOCUSED: PASS (5472 checks, 0 failures)` on the combined tree and release. Both logged `SHADER ERROR: Expected a positive integer constant.` at the shot FX palette and the same resource-leak diagnostics during shutdown. The harness exited 0 on both. |
| Art identity | `Ran 113 tests in 101.374s` · `OK`. |
| Approved-content manifest | `Ran 1 test in 18.904s` · `OK`. |
| Full board density check | `CHECK-OK`. |
| Python default group | `INPUT GROUP default: always run` · `SELECTED MODULES: 23 of 59` · `Ran 196 tests in 39.109s` · `OK`. The sandbox denied the optional shared timing-cache update. |
| Whitespace | `git diff --check` exit code 0. |

The parity checks compared Vyraketh against `f1069f94c` and the other five dragons against `4936e0cae`. Each receipt includes draw scale, draw and body rects, source and screen anchors, room origin and tile width, shadow silhouette and ground contact, HUD clearance, the visible boss overlay, and the production action caption and scrim. There were no typed-array assignments added in the resolved hunks. No player-facing values or `TODO_DESIGN_*` fields changed.

### Commands

Run from the task worktree. The Vyraketh parent command ran before the three-way materialization. The other five parent commands used the release checkout.

```sh
export LABYRINTH_TASK_ID=drr-24 LABYRINTH_CEL_LOOK=off PYTHONDONTWRITEBYTECODE=1 GIT_OPTIONAL_LOCKS=0
out="$PWD/output/drr24/round2"
release="$(cd ../release && pwd)"

git merge --no-commit --no-ff codex/release
git merge-tree "$(git merge-base HEAD codex/release)" HEAD codex/release > "$out/merge-rehearsal.log"
git diff --name-status --no-renames d4397ee6a 4936e0cae > "$out/release-files.tsv"

for dragon in vyraketh tharokh vaeloryx iskaldra zekarion noctyrax; do
  depth=4
  if [ "$dragon" = noctyrax ]; then depth=24; fi
  python3 tools/inspection_fixture.py --task-id drr-24 --run-id "drr24-r2-$dragon" \
    --manifest "$out/$dragon-fixture.json" --scenario dragon --dragon-id "$dragon" \
    --dragon-case encounter --dragon-depth "$depth" > "$out/$dragon-fixture.log" 2>&1
  python3 tools/drr01/finalize_fight.py --fixture-log "$out/$dragon-fixture.log" > "$out/$dragon-fixture.path"
done

python3 tools/godot_task_runner.py --task-id drr-24 --stream -- godot \
  --headless --fixed-fps 60 --path . --script tools/drr24/merge_parity.gd -- \
  --dragon vyraketh --fixture "$(cat "$out/vyraketh-fixture.path")" --take-result "$out/parent-vyraketh.json"

python3 "$out/materialize.py" apply > "$out/materialize.log"
# Resolve the two overlapping HUD hunks using the saved merge payload.

for dragon in tharokh vaeloryx iskaldra zekarion noctyrax; do
  python3 tools/godot_task_runner.py --project "$release" --task-id drr-24 --stream -- godot \
    --headless --fixed-fps 60 --path "$release" --script "$PWD/tools/drr24/merge_parity.gd" -- \
    --dragon "$dragon" --fixture "$(cat "$out/$dragon-fixture.path")" --take-result "$out/parent-$dragon.json"
done

git show 4936e0cae:assets/generated/unit_shadow_cache.res > "$out/release-shadow.res"
python3 tools/godot_task_runner.py --task-id drr-24 --stream -- godot \
  --headless --path . --script tools/generate_unit_shadow_cache.gd -- --output "$out/generated-shadow.res"
python3 tools/godot_task_runner.py --task-id drr-24 --stream -- godot \
  --headless --path . --script tools/drr24/merge_shadow.gd -- "$out/release-shadow.res" "$out/generated-shadow.res"

for dragon in vyraketh tharokh vaeloryx iskaldra zekarion noctyrax; do
  python3 tools/godot_task_runner.py --task-id drr-24 --stream -- godot \
    --headless --fixed-fps 60 --path . --script tools/drr24/merge_parity.gd -- \
    --dragon "$dragon" --fixture "$(cat "$out/$dragon-fixture.path")" --take-result "$out/merged-$dragon.json"
done
python3 tools/drr24/compare_merge.py "$out"

python3 tools/godot_task_runner.py --task-id drr-24 --stream -- godot \
  --headless --path . --check-only --script scripts/combat_board_view.gd
python3 tools/godot_task_runner.py --task-id drr-24 --stream -- godot \
  --headless --path . --script tools/rd02/focused_checks.gd
python3 tools/godot_task_runner.py --project "$release" --task-id drr-24 --stream -- godot \
  --headless --path "$release" --script tools/rd02/focused_checks.gd
python3 tests/test_art_identity_gate.py
python3 -m unittest tests.test_approved_content_manifest
python3 tools/process_board_density.py --check
python3 tools/run_python_suite.py --shards 4 --changed-since HEAD --output-dir "$out/python-default"
git diff --check

python3 "$out/finish_merge.py" --prepare
python3 "$out/finish_merge.py" --check
```

Chosen defaults for headless proof only were the verified encounter fixture's opening boss intent, depth 4 for the elemental dragons and depth 24 for Noctyrax, and the existing round-1 adjacent hero offsets. The four views used a 1920×1080 SubViewport, 100% UI scale and normal motion. No new renderer captures were requested this round.
