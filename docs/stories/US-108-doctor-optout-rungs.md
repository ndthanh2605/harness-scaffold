# US-108 The doctor reports an opted-out rung, and the gardener reads that line

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

<!-- An auto-lane story keeps normal here: intake writes `Lane: auto` in the
     workpad Notes (docs/FEATURE_INTAKE.md → Lanes, Auto). -->

## Blocked By

None

## Product Contract

`scripts/harness-doctor.sh` prints one `opt-out:` line for each rung hook
`.harness/<rung>` whose only command is an `echo` or `printf` of a `skip` line
(the opt-out shape `.harness/README.md` describes), with the reason it prints or
`no reason`. The line is information, not a problem: it does not change the
exit code. A hook with real commands that prints in-rung `skip:` lines in some
branches is not an opt-out, nor is a missing hook or a `*.example` file. The
`harness-gardener` sweep lists opted-out rungs from those lines instead of its
own grep over `.harness/*`, so a hook like this repository's `.harness/quick`
is no longer flagged and reread on every sweep.

## Relevant Product Docs

- `.harness/README.md` (The honest-unconfigured rule: the opt-out shape)
- `scripts/README.md` (the `harness-doctor.sh` entry)

## Acceptance Criteria

- A hook whose only command is `echo "skip: <reason>"` (comments, `set`, `trap`
  and `exit 0` lines aside) yields `opt-out: rung '<rung>' (.harness/<rung>): <reason>`;
  a bare `skip` yields `... : no reason`; `printf` works the same.
- A hook with other commands that prints `skip:` lines in some branches (this
  repository's `.harness/quick`), a missing hook, and a `*.example` file yield no
  `opt-out:` line.
- An opt-out alone leaves the doctor at exit 0 with `no problems found.`
- On each hook shape of the table case, the doctor and `validate.sh <rung>`
  give the same verdict (an opt-out with the same reason, or none); for a shape
  the doctor does not read (a heredoc, a pipe, a variable) it prints no line
  rather than a wrong one.
- The gardener's opted-out-rung step runs the doctor and takes its `opt-out:`
  lines; it no longer carries its own grep.
- The existing doctor cases still pass.

## Design Notes

- Domain rules: the doctor reads the hook's text, it never runs the hook
  (read-only, and a hook can be slow). Lines that are blank, comments, the
  shebang, `set ...`, `trap ...`, and `exit`/`exit 0` are not commands.

## Invariants & Flex

- `[INVARIANT]` The doctor's exit codes keep their meaning (0 no problem, 1
  problems, 2 could not run); an opt-out is not a problem.
- `[INVARIANT]` The doctor stays read-only and bash 3.2.
- `[FLEX]` The exact wording of the `opt-out:` line and the test case name.

## Declared Files

```files
scripts/harness-doctor.sh
scripts/README.md
.claude/skills/harness-gardener/SKILL.md
tests/run.sh
docs/TEST_MATRIX.md
docs/GARDEN_LEDGER.md
docs/stories/US-108-doctor-optout-rungs.md
docs/stories/US-108-doctor-optout-rungs.workpad.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | n/a |
| Integration | `TESTS_ONLY="doctor_optout_matches_validate doctor_reports_optout_rungs doctor_clean_install doctor_lists_problems doctor_optin_by_structure doctor_cannot_run doctor_drift_from_source doctor_in_terminal doctor_drift_cannot_run" bash tests/run.sh`; the new case red before the change |
| E2E | n/a |
| Platform | shellcheck on `scripts/harness-doctor.sh` and `tests/run.sh` |
| Release | n/a |
| Model/Property | n/a |

## Stop Conditions

Extra stop conditions: none. (The usual ones are in `docs/HARNESS.md` →
`### Plan Deviation Protocol`.)

## Harness Delta

Promotes the ledger row `skip-rung-grep-noise` to an L1 check: the doctor
reports the opt-out shape deterministically, and the gardener reads it.

## Evidence

- Red before: `doctor_reports_optout_rungs` failed against the unchanged doctor at 357bd75 (no `opt-out:` line for an `echo "skip: no browser UI"` hook); failure text in the workpad.
- Green at 329a5f7: `TESTS_ONLY="doctor_reports_optout_rungs doctor_clean_install doctor_lists_problems doctor_optin_by_structure doctor_cannot_run doctor_drift_from_source doctor_in_terminal doctor_drift_cannot_run" bash tests/run.sh` → 7 passed, 1 not applicable here (`doctor_in_terminal`, no util-linux `script` on Git Bash).
- `shellcheck scripts/harness-doctor.sh tests/run.sh` (0.12.0) clean; `scripts/harness-check.sh` and `tests/script-conventions.sh` pass.
- The doctor on this repository prints no `opt-out:` line for `.harness/quick` and exits 0.
- Supervise fix (D1 false opt-outs, D2 reasons with shell text, D3 missed shapes): case `doctor_optout_matches_validate`, 27 hook shapes, doctor and `validate.sh e2e` on the same hook; red on 18 rows against the doctor at 83042e1 (listed in the workpad, `## Supervise fix`), then green with the targeted run above (9 cases: 8 passed, 1 not applicable here); shellcheck clean; ledger row `static-mirror-diverges-from-runtime`. Fix commit b8bb2a5; the two opt-out cases also pass under mawk 1.3.4 (Debian WSL, a clone of the branch).
- Not run here, by the orchestrator's instruction: the full suite, `validate.sh`, `wsl-gate.sh` (one final gate runs after the parallel stories land).
- Pushed: 357bd75..027b2e0 and, after the supervise fix, 83042e1..5644693 to origin/main on 2026-12-28 (83042e1 is another session's workpad-template commit). Final gate on 5644693: Git Bash quick 207 passed, 5 n/a, shellcheck clean; WSL quick 200 passed, 12 n/a; Linux CI run 52208346486 green (210 passed, 2 n/a).

