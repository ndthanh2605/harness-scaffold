# US-013 Harness Script Tests — Exec Plan

## Status

done

<!-- State machine: see docs/HARNESS.md → ### State Machine (stories push to
     main directly; no PR gate). -->

## Lane

high-risk. Hard gate: audit/security, because the story moves the secret-file
pattern into a script and changes the commit and push gates. The human
acknowledged the lane on 2026-12-08 ("gop lane B va US013"). Converted from
the normal-lane packet `docs/stories/US-013-harness-script-tests.md`
(`b0d36ef`), keeping AC1–AC7 and adding lane B as AC8–AC11.

## Workpad

Execution state lives in `docs/stories/US-013-harness-script-tests/workpad.md`.

## Goal

The gate scripts get a committed regression suite that `validate.sh quick`
runs, and the commit and push rules move from skill prose into two shipped
scripts. Design: `design.md`. Proof: `validation.md`.

## Scope

In scope:

- `tests/run.sh` and a repo-local `.harness/quick` that runs it.
- `scripts/secret-scan.sh` and `scripts/commit-lint.sh`, shipped.
- `harness-git-commit` and `harness-git-push` call the scripts.
- The AC6 comment shrink in `scripts/harness-check.sh`.

Out of scope:

- Content-based secret scanning, linting over a push range, shellcheck, CI.
  See `overview.md` → Non-Goals.

## Acceptance Criteria

- AC1: `bash tests/run.sh` runs every case in its own `mktemp -d` copy and
  never writes to the repository tree. It prints one `ok:` or `FAIL:` line per
  case, and each `FAIL:` line names the case and the expected outcome. It
  exits 1 if any case fails and 0 otherwise.
- AC2: It covers one case per fixed defect:
  - `validate.sh`: a hook that prints `skip` and exits non-zero fails the rung
    (`d2f9157`). A hook that prints `skip` and exits 0 passes.
  - `harness-check.sh`: an epic packet under `docs/stories/epics/E01-*/`
    that is missing `## Status` fails (`d2f9157`).
  - `harness-check.sh`: with a CRLF `scripts/install-harness.sh` and a CRLF
    story packet that has every section, the check passes. A CRLF packet
    missing `## Status` fails (`8ea0076`). The case runs with the `BINMODE=3`
    awk shim (`design.md`).
  - `harness-check.sh`: a non-numeric `HARNESS_BUDGET_*` prints one `warn:`
    line and no shell error (`452b78e`).
  - `harness-check.sh`: a shipped file citing `docs/decisions/0008-*.md` or
    `Decision 0009` fails (`f6a9d40`).
  - `harness-check.sh`: a local-only skill re-added to the manifest fails,
    and a new skill missing from the manifest fails (`26c95be`).
- AC3: Golden install. Run `install-harness.sh --yes` into a fresh git repo,
  then run `harness-check.sh` inside it: it passes, `harness-git-land` is not
  installed, and `scripts/secret-scan.sh` and `scripts/commit-lint.sh` are
  installed. Run it with `--merge --yes` into a repo that already has a
  `CLAUDE.md` with content outside the managed block and a non-harness
  `docs/own.md`: both survive unchanged (`1f76407`). A second install run is
  idempotent: `git status --porcelain` is empty afterwards.
- AC4: A repo-local `.harness/quick` runs `tests/run.sh`.
  `bash scripts/validate.sh quick` runs it and fails when it fails. Neither
  `tests/` nor `.harness/quick` ships.
- AC5: Mutation proof. For each AC2 case, reverting its original fix in a
  temp copy of the script makes that case print `FAIL:`. For each AC8 and AC9
  rule, removing it from a temp copy makes its case print `FAIL:`. Recorded in
  the workpad, one line per case.
- AC6: The 10-line CRLF justification comment in `scripts/harness-check.sh`
  shrinks to one line that points at the AC2 CRLF case. Ledger row
  `crlf-justification-comment` moves to `promoted-test`.
- AC7: Wall time of `bash scripts/validate.sh quick` is measured on Git
  Bash/Windows and recorded in the workpad. If it exceeds 60 s, record that as
  a Note with the slowest case. Do not drop cases to meet it.
- AC8: `scripts/secret-scan.sh` follows the contract in `design.md`:
  - `--staged` and `<a>..<b>` modes. Exit 1 with one `FAIL:` line per
    matching path, each with its fix.
  - Exit 2, without scanning, on: no argument, nothing staged, an argument
    without `..`, an unresolvable range, or a range that lists no commits
    (`..HEAD`, `HEAD..HEAD`).
  - The pattern is the one in `design.md`. It matches `.envrc` and
    `.env_local`, and it matches every path in a fixed list that the old push
    regex matched.
  - D4: names git would C-quote are matched; a file added then deleted inside
    the range, or added only by a merge commit, is a hit; a staged deletion is
    not.
- AC9: `scripts/commit-lint.sh --message-file <f>` follows the contract in
  `design.md`. It accepts a valid message with or without a `🤖` line and a
  CRLF copy of it. It rejects a bad type, a 73-character subject (a
  72-character subject containing multi-byte characters passes), and a missing
  `Why:` line. Each `FAIL:` line states the fix. A missing file or empty
  message exits 2.
- AC10: `harness-git-commit` calls `secret-scan.sh --staged` after staging and
  `commit-lint.sh --message-file` before `git commit -F`. `harness-git-push`
  step 4 calls `secret-scan.sh "$BASE..HEAD"`. No `SKILL.md` contains a copy
  of the secret-file pattern or glob list; a `tests/run.sh` case asserts this.
  Both scripts are in the install manifest.
- AC11: `tests/run.sh` has cases for AC8, AC9, and AC10, including the
  empty-range fail-closed case. `TESTS_ONLY` selecting no case exits 2, and
  `.harness/quick` ignores a `TESTS_ONLY` from the caller's environment.

## Invariants & Flex

- `[INVARIANT]` Stricter only: no existing `harness-check.sh` or
  `validate.sh` rule is removed or weakened. The only change to
  `harness-check.sh` is the comment in AC6, plus the ratified D2 fix
  (CRLF `## Status` parse).
- `[INVARIANT]` Secret-file pattern: exactly the string in `design.md`
  (widening ratified by the human on 2026-12-08, workpad D1). Path selection
  as in `design.md` (workpad D4, D5). Any other change needs a new ratified
  deviation.
- `[INVARIANT]` Commit lint runs at commit time only, never over a push range.
- `[INVARIANT]` Exit codes: `0` pass, `1` rule hit, `2` usage or fail-closed,
  for both scripts.
- `[INVARIANT]` No new dependency: bash, git, and coreutils only (no bats, no
  shellcheck).
- `[INVARIANT]` The install manifest changes only by adding
  `scripts/secret-scan.sh` and `scripts/commit-lint.sh`. `tests/` and
  `.harness/quick` are repo-local.
- `[INVARIANT]` AC proof method: `tests/run.sh` output plus the AC5 mutation
  log in the workpad.
- `[FLEX]` Case names, helper layout inside `tests/run.sh`, message wording,
  and step numbering inside the two skills, provided AC1 and AC10 hold.

## Declared Files

```files
tests/run.sh
.harness/quick
scripts/secret-scan.sh
scripts/commit-lint.sh
scripts/harness-check.sh
scripts/install-harness.sh
scripts/README.md
.claude/skills/harness-git-commit/SKILL.md
.claude/skills/harness-git-push/SKILL.md
docs/stories/US-013-harness-script-tests.md
docs/stories/US-013-harness-script-tests.workpad.md
docs/stories/US-013-harness-script-tests/overview.md
docs/stories/US-013-harness-script-tests/design.md
docs/stories/US-013-harness-script-tests/execplan.md
docs/stories/US-013-harness-script-tests/validation.md
docs/stories/US-013-harness-script-tests/workpad.md
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/GARDEN_LEDGER.md
docs/ROADMAP.md
```

The two `docs/stories/US-013-harness-script-tests.*` paths are deleted
(replaced by this bundle).

## Risk Classification

Risk flags:

- Audit/security: the secret-file pattern and the commit and push gates.
- Existing behavior: two shipped skills change their steps.
- Public contracts: two new shipped scripts with a CLI and exit codes.
- Weak proof: the gate scripts have no committed tests.

Hard gates:

- Audit/security.

## Work Phases

1. Discovery: done (handoff, fix commits, MSYS awk CR behavior).
2. Design: `design.md`.
3. Validation planning: `validation.md`.
4. Implementation: tests red first, then scripts, then skills and manifest.
5. Verification: `tests/run.sh`, AC5 mutation log, `validate.sh quick`
   timing, fresh `harness-supervise`.
6. Harness update: TEST_MATRIX, ledger, backlog, ROADMAP.

## Stop Conditions

Pause for human confirmation if:

- The secret-file pattern would need any change beyond D1.
- A gate would get weaker anywhere (a path the old regex caught, a commit rule
  the skill stated).
- Architecture direction changes.

Additionally, stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`):
record it in the workpad `## Deviations`, do not silently work around it, when
a planned interface, dependency, or data model must change, the work needs a
file not in `## Declared Files`, an AC's proof method must change, the only way
to pass is a workaround or suppressed warning, or a case cannot be made to
fail by reverting its fix (AC5). Such a case proves nothing: record it instead
of keeping it.

## Harness Delta

- This repo's `validate.sh quick` gains a regression suite for its own gates.
- Growth Rule rung 3 (test or fixture) gets its first promotion
  (`crlf-justification-comment`).
- Commit and push rules move from prose (L-prose) to shipped scripts.

## Evidence

- `bash scripts/validate.sh quick` green on Git Bash/Windows: harness-check
  14 packets, `tests/run.sh` 22 of 22 cases ok, real 1m37s (AC7 Note in the
  workpad; over 60 s, no case dropped).
- AC5: 33 of 33 mutations killed on the final code (workpad Mutation Log).
- Two fresh `harness-supervise` runs (workpad Supervise Log); every finding
  fixed under D4/D5 or recorded (case-sensitive pattern → backlog proposal;
  SIGPIPE nit fails closed).
- Deviations D1–D5 ratified by the human in chat on 2026-12-08.
- Pushed: 81862fe..f381374 to origin/main on 2026-12-08. All three commits
  (`7d3f1dc`, `4eaa730`, `f381374`) are from this session.
- Evidence recorded in `237681b`. Approved by the human in chat on
  2026-12-09 ("approve, mark US-013 done").
