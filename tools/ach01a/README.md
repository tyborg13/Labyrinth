# Achievement engine proof

The director catalog is the source of the 29 API names. The proof drives the
run-scoring, progression, checkpoint, and Steam service paths with fixture data.
It runs each positive case, a near-miss, and the positive case in a demo build.

Run from the ach-01a worktree. The last argument is a production-format profile
written by release `81af17a39`. The proof copies the fixture into its isolated
user directory before loading it.

```sh
python3 tools/godot_task_runner.py --task-id ach-01a --stream -- godot --headless --path . --script tools/ach01a/achievement_proof.gd -- "$PWD/output/ach-01a/patch14/progression.json"
python3 tools/godot_task_runner.py --task-id ach-01a --stream -- godot --headless --path . --script tools/ach01a/focused_suites.gd
```

To create the patch-14 fixture, use `tools/seed01/patch14_save.gd` with the `write`
argument and a new fixture directory while running the exact patch-14 project
through the task runner. The existing `tests/starter_deck_roundtrip_test.gd` can
also take the generated profile and run checkpoint as its two arguments to
verify the title Continue path.

The feature has no windowed proof contract. Its Steam integration is exercised
with a stub that observes achievement and stats calls.
