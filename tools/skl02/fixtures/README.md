# skl-04 regression fixtures

`push_4fa999c71.json` records the scheduled Kestrel Dive Push 1 frames from
`4fa999c71` with an empty skill tree. The fixture covers open floor and a
blocking enemy. Each position is relative to the target and expressed in the
projected horizontal and vertical displacements of one eastward tile step.
The recorded beat lists the frame numbers submitted by the production
scheduler. The test drives its presentation clock in 4 ms steps, and uses
80 ms steps as a control that causes the scheduler to skip frames.
Run `tools/skl02/check.gd` with `--record-push-baseline` from the historical
checkout with this version of the proof script to write the fixture. The
recorder verifies the checkout's Git HEAD before opening the file.

The Air HUD atlases contain lossless crops of native Metal capture frames 0
and 22 from skl-02's `.godot/skl02/director-round3b/air/`. The bottom band
(`x=0..1919, y=780..1079`) starts at atlas origin. The right band
(`x=1680..1919, y=0..779`) starts at atlas pixel `(1920, 0)`. The check
composites each atlas over the same blank image, then measures it with the
capture's sampler and projected board polygon.
