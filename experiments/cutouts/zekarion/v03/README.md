# Zekarion front v03

Forked from the production-derived 2026-09-27 `feedback_v02` case. The front
uses the protected fang-edited painting replayed by
`tools/drr07/process_source.py`. Its rig retains the live 22-joint topology.
Ownership and blend recipes are in this case. Joint, landmark and hidden
donor registration is in `tools/drr07/front_registration.json`.

`tools/drr07/build_case.py` reconstructs the visible bind exactly and rebuilds
the meshes. `tools/drr07/stage_assets.py stage` promotes the front closure.
The rear case retains the fork's assets and layout. See
`tools/drr07/result.md` for headless receipts and native commands.
