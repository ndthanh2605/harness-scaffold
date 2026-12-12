# US-021 Gardener Audit Mode

## Status

done

<!-- State machine — transition only when the gate is fully met:
  todo         → in_progress  : agent creates US-021.workpad.md from template, runs pull skill, begins implementation
  in_progress  → human_review : workpad checked, validation green, deviations recorded + ratified, PR linked, no uncommitted changes
  human_review → merging      : human approves PR
  human_review → rework       : human posts actionable feedback
  rework       → in_progress  : agent resets workpad, re-implements
  merging      → done         : PR merged, test matrix updated, Evidence complete
  any          → blocked      : external blocker documented, human action needed
-->

## Lane

normal

## Product Contract

`harness-gardener` gains a third, one-shot mode, `audit`, that gives a repo a
baseline the pattern-based `diff` and `sweep` modes cannot: feedback-loop
timings, failures mined from `git log`, and one verdict per enforcement
layer. It stays read-only and report-only. Source: backlog "Gardener Has No
One-Shot Audit Mode", `docs/ROADMAP.md` Phase 2b (last open item; human
go-ahead 2026-12-12). Human decision 2026-12-12: the first run on
`F:\Projects\DienChan` is report-only — nothing is written to that repo.

## Relevant Product Docs

- `.claude/skills/harness-gardener/SKILL.md` (modes, Hard Boundary, Rule of
  Three `impact` clause, report)
- `docs/HARNESS.md` → `## Growth Rule` (the six-rung placement ladder)
- `docs/GARDEN_LEDGER.md` (row format)
- `docs/HARNESS_BACKLOG.md` item "Gardener Has No One-Shot Audit Mode"

## Acceptance Criteria

- AC1: `SKILL.md` Step 1 lists `audit` as a third mode (use when: once after
  installing the harness, or on request; range: whole repo and its full
  history) and points to `references/audit.md` for the procedure. The
  frontmatter description names the mode. `SKILL.md` stays within the
  200-line skill budget (no `warn:` from `harness-check.sh`).
- AC2: `references/audit.md` defines four steps, each with the exact
  commands to run:
  1. Feedback: run each configured `validate.sh` rung, record wall time,
     output line count and exit code; a rung with no hook is recorded as
     "not configured", not run. `git status --porcelain` before and after
     must match; a rung that dirties the tree is itself a finding.
  2. History: count `fix`/`revert` commits and list the top churn files;
     each cluster of fixes to one surface becomes a ledger row whose
     `impact` cites the SHAs, reusing an existing `id` when one matches.
  3. Layers: one table row per layer (shape, static, testing, formal,
     runtime, feedback, judgment), each with evidence or
     `Not warranted: <reason>`.
  4. Items: 8–12 items, each with an effort and a verification command,
     written in backlog-entry shape (Title, Evidence, Suggested
     Improvement against a named surface, Risk).
- AC3: The Hard Boundary is unchanged: `audit` writes only its report and
  `docs/GARDEN_LEDGER.md`; filing the items as backlog entries goes through
  `harness-intake`.
- AC4: `scripts/install-harness.sh` ships `references/audit.md`; the
  manifest check and the golden install case in `tests/run.sh` stay green.
- AC5: A trial `audit` run on `F:\Projects\DienChan` follows
  `references/audit.md` end to end; its full report is recorded in the
  workpad and summarized under `## Evidence`. `git -C F:/Projects/DienChan
  status --porcelain` is identical before and after, and the ledger rows it
  would seed are listed in the report, not written.
- AC6: `README.md` (skill table) and `docs/HARNESS.md` (Growth Rule
  gardener sentence) mention `audit`; `docs/TEST_MATRIX.md` has a US-021
  row; the backlog item is `implemented` and archived; ROADMAP Phase 2b is
  ticked.
- AC7: `bash scripts/validate.sh quick` is green locally (with
  `ok: shellcheck`) and in Linux CI on the pushed head.

## Design Notes

- Domain rules: an `audit` history row qualifies for promotion through the
  existing Step 4 `impact` clause (a real bug or revert), not by a new
  threshold. Rows found by audit are tallied like any other.
- Out of scope: a helper script for the audit steps, a scheduler, writing
  to DienChan, and running the audit on this repo.

## Invariants & Flex

- `[INVARIANT]` The gardener Hard Boundary (read-only; writes only the
  report and the ledger; L3 escalated) is not weakened.
- `[INVARIANT]` No new script, CI, hook or test-runner file (v0 scope
  rule); the only new file is `references/audit.md`.
- `[INVARIANT]` AC5 proof method: a real run on DienChan with a
  before/after `git status --porcelain` comparison.
- `[FLEX]` Wording, section order inside `references/audit.md`, the exact
  churn window and the effort scale.

## Declared Files

```files
.claude/skills/harness-gardener/SKILL.md
.claude/skills/harness-gardener/references/audit.md
scripts/install-harness.sh
tests/run.sh
README.md
docs/HARNESS.md
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/ROADMAP.md
docs/GARDEN_LEDGER.md
docs/stories/US-021-gardener-audit-mode.md
docs/stories/US-021-gardener-audit-mode.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | `bash scripts/harness-check.sh` green with no `warn:` for the gardener SKILL.md |
| Integration | `TESTS_ONLY="install_fresh_and_idempotent" bash tests/run.sh` green; its `references/audit.md` assertion is red with the manifest line removed (D1) |
| E2E | Trial `audit` run on `F:\Projects\DienChan`; `git status --porcelain` identical before and after; report in the workpad |
| Platform | Linux CI run of `validate.sh quick` (`.github/workflows/quick.yml`) green on the pushed head |
| Release | `bash scripts/validate.sh quick` green with `ok: shellcheck` |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) — record in the
workpad `## Deviations`, do not silently work around — when any of these occur:

- A planned interface, signature, dependency, or data model does not work as
  specified and must change.
- The implementation needs a file not in `## Declared Files`.
- An acceptance criterion's proof method has to change.
- The only way to make something pass is a workaround, `TODO`/`FIXME`/`HACK`,
  or a suppressed warning / type error.
- An architecture constraint must be bent.
- A DienChan rung would need a write outside its working tree, network
  access or a long build to run (record it as "not run: <reason>" and ask).

## Harness Delta

Adds the `audit` gardener mode and its reference file to the install
payload. Closes backlog "Gardener Has No One-Shot Audit Mode" and the last
ROADMAP Phase 2b item.

## Workpad

Execution state lives in `docs/stories/US-021-gardener-audit-mode.workpad.md`.

## Evidence

- Implementation: `4f3f2a8` (mode, `references/audit.md`, manifest line,
  docs); supervise fixes and D1 in the follow-up commit.
- Unit: `bash scripts/harness-check.sh` green, no `warn:`; gardener
  `SKILL.md` 180 lines.
- Integration: `TESTS_ONLY="install_fresh_and_idempotent" bash tests/run.sh`
  red (rc 1) with the `references/audit.md` manifest line removed, green
  with it (D1, ratified 2026-12-12).
- E2E: report-only trial run on `F:\Projects\DienChan` @ `a33d576`, full
  report in the workpad. quick 31 s (harness-check only), 4 rungs not
  configured; 55 of 398 commits are fixes, 25 of them from review or
  supervise; 10 items and 1 L3 item; `git status --porcelain` identical
  before and after (rechecked by harness-supervise).
- Release: `bash scripts/validate.sh quick` green with `ok: shellcheck`,
  36 cases.
- Platform: Linux CI `quick.yml` run 48979175780 green on `0022181`.
- Pushed: eedfcb0..0022181 to origin/main on 2026-12-12 (both commits from
  this session). Human approved 2026-12-12; closed out as done.
