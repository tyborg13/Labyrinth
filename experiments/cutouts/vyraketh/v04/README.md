# Vyraketh v04

The new front forks `feedback_seams_v03`, the promoted attachment case.
`cutout.json` selects the new front and the inherited rear. The writable
front registration is in `tools/drr06/front_registration.json`. Its source
receipt and pending art gate kit are in
`spec/art_identity/adoptions/vyraketh/front/`.

From the task worktree, replay the composite with
`python3 tools/drr06/process_source.py`, rebuild the registered parts and
meshes with `python3 tools/drr06/build_case.py`, and validate with
`python3 tools/cutout_workflow.py validate experiments/cutouts/vyraketh/v04`.
`motion.gd` is the case-local copy of the production sampler. The inherited
sources, recipes and authoring scripts document the older baseline.

`tools/drr06/result.md` records the verification and owner capture commands.
