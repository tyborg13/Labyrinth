# fel-27 round 3: the merge is started for you; carry on with round 2

I started `git merge --no-ff --no-commit codex/release` (1e56b4fbf) in this worktree. It stopped with conflicts in
`scripts/run_scene.gd` only; everything else merged. Git metadata stays read-only for you, so:
- resolve the conflict markers in the working tree and leave the files as plain edits; do not run `git add`,
  `git commit`, `git merge --abort` or anything else that writes Git metadata. I will stage and commit the result;
- list every resolved hunk in `tools/fel27/result.md` (what release had, what fel-27 had, what you kept).

Then do everything in `feedback_2.md` unchanged: the floor root cause with the FEL27 FLOOR check (it must fail on
fe8628201 and pass after), release's board slide kept exactly as release has it (your read is right: keep
`_sync_board_view_rect()`'s 0.42 s cubic ease-in-out move; `settle_board()` must not kill or snap it), the kept fel-27
pieces, and the native command that runs every take until both sides are input-ready + 0.5 s.
Proof as in feedback_2. Don't commit.
