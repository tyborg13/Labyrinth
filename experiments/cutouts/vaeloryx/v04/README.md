# Vaeloryx v04

This fork keeps the v03 front and its clip table. The rear uses the director's
K=4 gate painting at its processed pixel size. The registration records the
painted joints, priority polygons, and donor material for this take. The
neck plates travel with a rigid neck transform over the skinned collar.

Rebuild the rear from the repository root with
`python3 tools/drr16/adopt.py tools/drr16/ref/vaeloryx_rear_raw.png`.
Use `--registration` with new anatomy. The
[drr-16 report](../../../../tools/drr16/result.md) lists native proof and rebake.
