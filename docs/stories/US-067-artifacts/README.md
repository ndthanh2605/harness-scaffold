# US-067 Artifacts

- `build-fixture.sh HARNESS_DIR OUT_DIR with|without`: builds the replay repo (US-001 in
  `human_review`, one later commit to its declared code, so `validate.sh quick` ends with
  `warn: evidence:`). `without` drops the two Task Loop step 6 questions from `CLAUDE.md`.
- `prompt.md`: the task, verbatim, the same in both arms.
- `runs.md`: how each run was started, its final report (summarized), and its score.

The copies lived in a session scratchpad and are not kept.
