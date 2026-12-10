# US-019 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-019.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold@75663b8`

## Plan

- [x] 1. Add the three rules to `scripts/harness-check.sh` (story ID map,
  pending-evidence, backlog claim, roadmap claim)
- [x] 2. Add three `tests/run.sh` cases; prove each red against the
  pre-change script
- [x] 3. Drop the prose question from `CLAUDE.md` step 6; list the rule in
  `docs/HARNESS.md` and `scripts/README.md`
- [ ] 4. `validate.sh quick` green; commit, push, Linux CI green
- [ ] 5. Matrix row, ledger row, backlog note; supervise; human_review

## Acceptance Criteria

- [ ] AC1 pending Evidence on a done packet fails
- [ ] AC2 backlog `implemented` naming a non-done story fails
- [ ] AC3 ROADMAP `[x]` naming a non-done story fails
- [ ] AC4 unknown IDs and missing files are skipped
- [ ] AC5 fixtures red before, green after, with passing controls
- [ ] AC6 prose question removed; docs list the rule
- [ ] AC7 `validate.sh quick` green

## Validation

- [ ] `TESTS_ONLY="status_gate_pending_evidence status_gate_backlog_claim status_gate_roadmap_claim" bash tests/run.sh` — AC1–AC5
- [ ] same cases against `git show 75663b8:scripts/harness-check.sh` — red
- [ ] `bash scripts/validate.sh quick` — AC7
- [ ] Linux CI run on the pushed head — platform

## Deviations

None.

## Notes

- 2026-12-10: Synced main with origin/main. Result: clean. HEAD: 75663b8
- 2026-12-10: todo → in_progress (human approved story creation in chat).
- 2026-12-10: Red first: the 3 new cases against the unchanged script all
  failed (`expected exit 1, got 0`). Green after the change, 3/3.
- 2026-12-10: Replay: the new script on `git archive 0a00ac2` (the US-018
  slip) reports 2 FAILs (backlog "No CI Runs..." and `docs/ROADMAP.md:114`,
  both naming US-018 `in_progress`); the old script on the same tree passes.
- 2026-12-10: Rewrote one `A && B || C` line as `if` (SC2015) before CI;
  local shellcheck is absent (`skip:`), so lint is proven only by CI.
- 2026-12-10: CI run 48585995763 on `553e7c7` red at shellcheck:
  SC1010 (bare `done` as a `mk_packet` argument, 4 lines) and SC2016
  (backticks inside single-quoted `printf` fixtures, 3 lines), all in
  `tests/run.sh`. Fixed by quoting `"done"` and dropping the backticks; no
  disable directive. `skipped-gate-reads-green` recurred: the local green
  rung hid the lint failure, as the ledger row predicts.

## Confusions
