# US-063 Fewer Processes in the Shipped Scripts

## Status

human_review

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None

## Product Contract

`bash scripts/validate.sh quick` is the push gate. On 2026-12-25, at `63287d1`, a
full `tests/run.sh` took 7m48s (user 4m13s, sys 14m23s) for 146 cases on the
Windows Git Bash dev machine, against the 2m00s target of US-027. The suite is
bound by process creation: about 2.7 of 12 CPUs were busy with 8 jobs, and each
Windows process creation also leaks about 2.2 kernel handles that only a reboot
frees (measured by the `multi-harness` session, 2026-12-25; US-054 Notes). A
traced run counted 11,050 external commands from the shipped scripts alone:
`install-harness.sh` 4,201, `story-worktree.sh` 3,183, `harness-check.sh` 2,918.

After this story the three shipped scripts do the same work with far fewer
processes: the same output, exit codes and files, on Git Bash and on Linux.
Consumers get the cheaper scripts with their next overlay update.

Source: the human's 2026-12-25 request to put the validate speed phase first
(ROADMAP Phase 10), with these decisions settled at intake: only the three
shipped scripts (the test-side template is a later story); `tar` may be used to
copy a fresh install's files; the 2m00s target is the acceptance bar, measured
with a Windows Defender exclusion that the human sets; if the cuts and the
exclusion do not reach it, the gap is recorded and a follow-up story is opened.

## Relevant Product Docs

- `docs/HARNESS.md` → `## Validation Ladder`
- `docs/stories/US-027-quick-gate-speed.md` (2m00s target)
- `docs/stories/US-030-quick-gate-speed-after-update-mode.md` (differential proof)
- `docs/stories/US-054-quick-gate-speed-again.md` (profile method, `TESTS_TIMES`,
  sequential A/B, Harness Delta that proposed this story)
- Backlog: "Shipped Scripts Create Most of the Quick Gate's Processes"

## Acceptance Criteria

- AC1: Before optimizing, the workpad records the profile at the base commit:
  external commands per shipped script and per source line from a traced full
  run, and the `TESTS_TIMES` phase times. Every cut in AC2–AC4 cites a line of it.
- AC2: `scripts/install-harness.sh` creates fewer processes per install: a local
  install compares source and target files by one batched `git hash-object` call
  before falling back to the current comparison; the files a run creates are
  copied in one `tar` pipe (seeds, whose path changes, by `cp`); path handling
  uses parameter expansion instead of `dirname`/`basename`/`date` where the result
  is the same. Remote installs keep their per-file download.
- AC3: `scripts/story-worktree.sh` creates fewer processes per call: its preamble
  and the repeated `git worktree list` read are cut, with the same answers.
- AC4: `scripts/harness-check.sh` creates fewer fixed processes per run: `ROOT`
  without `dirname` or a subshell, budgets without `$( )`, file lists with fewer
  `find | sort` pairs, with the same output order.
- AC5: Differential proof per script (US-030 method): the base and the branch
  script run on the same set of scenarios give the same stdout, stderr and exit
  code, and for the installer the same target tree (paths, modes, contents).
  The full suite passes with every case and the message trace unchanged.
- AC6: The traced profile is rerun on the branch: the shipped scripts' external
  commands drop by at least 30% against AC1, reported per script.
- AC7: Wall time is measured A/B, sequentially on an otherwise idle machine, two
  rounds with the order swapped (US-054 D1), first without and then with the
  human's Defender exclusion. The packet states whether `tests/run.sh` reaches
  2m00s; if not, it records the gap and the follow-up story is filed.

## Design Notes

- Commands: `bash tests/run.sh`, `TESTS_ONLY=<cases> bash tests/run.sh`,
  `TESTS_TIMES=<n> bash tests/run.sh`, `bash scripts/validate.sh quick`.
- Profile: the full run's own trace (`BASH_ENV`, US-043) records every command of
  the shipped scripts with `file:line`; count the words that are not builtins or
  functions. A builtin or parameter expansion costs no process; `$( )` of a
  builtin still forks.
- Batched compare: `git hash-object --no-filters -- <files>` prints one blob id per
  file in order. Equal ids mean equal bytes; unequal ids fall back to
  `same_ignoring_cr`, so a CRLF checkout still counts as current. Without git
  (a local source with no git on `PATH`), the current per-file path runs.
- Batched copy: `tar -C <source> -cf - <paths> | tar -C <target> -xpf -` creates
  the folders and keeps the mode; it runs once, after the loop has logged each
  file, and a failure fails the install as `cp` does now.
- Iterate with `TESTS_ONLY`; run at most one full suite at a time machine-wide:
  each full run leaks about 80k handles (2026-12-25 measurement).
- Linux CI (`quick.yml`) runs the same suite: bash, coreutils, git and tar only.

## Invariants & Flex

- `[INVARIANT]` Same stdout, stderr, exit code and files for every scenario the
  suite and the differential proof run, on Git Bash and Linux.
- `[INVARIANT]` Every case in `ALL_CASES` stays registered and runs; no assertion
  is removed or weakened (US-013 AC7); the message trace checks the same messages.
- `[INVARIANT]` No change to `tests/run.sh` beyond what a changed message or a new
  differential scenario needs, and no test-side template (later story).
- `[INVARIANT]` Remote (`curl`) installs keep their current behavior.
- `[INVARIANT]` AC7 proof method: sequential A/B, two rounds, order swapped.
- `[FLEX]` Which hot lines are cut first, helper internals, the order of the
  scenarios in the differential proof.

Anything not marked is treated as `[INVARIANT]` by default.

## Declared Files

```files
scripts/install-harness.sh
scripts/story-worktree.sh
scripts/harness-check.sh
tests/run.sh
docs/stories/US-063-fewer-processes-shipped-scripts.md
docs/stories/US-063-fewer-processes-shipped-scripts.workpad.md
docs/TEST_MATRIX.md
docs/ROADMAP.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/GARDEN_LEDGER.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | Differential runs of base and branch scripts per scenario: same stdout, stderr, exit code; installer target trees equal |
| Integration | `bash scripts/validate.sh quick` ends `=== validate:quick passed ===`, every case passed, message trace clean |
| E2E | |
| Platform | Linux CI `quick.yml` green after landing |
| Release | |
| Model/Property | |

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

## Harness Delta

- Made: the three shipped scripts start 32% fewer external commands per full run
  (11,050 → 7,511); consumers get them with their next overlay update.
- Learned: on this machine a Defender exclusion for the suite's temp folder and the
  Git install shows no gain that can be told apart from the handle-count drift
  between runs (at most small); process count is the lever.
- Proposed (backlog "Quick Gate Is Still Over 2m00s After the Shipped-Script Cuts"):
  the test-side template (step D of the original backlog item) and fewer or cheaper
  install and worktree cases, measured against the 2m00s bar.

## Workpad

Execution state lives in `docs/stories/US-063-fewer-processes-shipped-scripts.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- Commits (rebased onto local main `f6f0da6`): `afeaffa` (start, base profile),
  `4a9a1e5` (cuts), `3719db3` (new files copied before the loop logs them),
  `cca52f3` (differential, after profile), `5cb74ca` (A/B, D1), `6f39ab5` (budgets
  declared for shellcheck), `577d570` (evidence), `98154e0` (supervise fixes: bash
  3.2, linked epics; D1 ratified). Measurements ran on the pre-rebase ids the workpad
  names; the scripts were the same.
- AC1: workpad `## Profile (AC1)`: 11,050 external commands from the shipped
  scripts in a traced full run at `63287d1`, per script, command and line;
  real 7m48.3s, user 4m12.9s, sys 14m23.3s.
- AC2: `install-harness.sh` compares a local `--update` by one `git hash-object
  --no-filters` call (`load_same_as_source`), copies the files it creates in one
  `tar -ch | tar -xp` pipe before the loop (`precopy_new_files`; the loop logs them,
  and copies one by one as before when tar fails), and uses `split_path`, `cd -P .`
  and `printf '%(…)T'` instead of `dirname`, `basename`, `pwd -P` subshells and
  `date`. Remote installs are unchanged. 4,201 → 2,380 commands (−43%).
- AC3: `story-worktree.sh` reads `git worktree list` once (again after `worktree
  add`), drops `dirname` and `sed` from its preamble, sets `MAIN` without `$( )`,
  and verifies `DEVIATION_MAIN` only when it is set. 3,183 → 2,561 (−20%).
- AC4: `harness-check.sh` sets `ROOT` with builtins, lists packets, high-risk
  bundles and SKILL.md files with one `find | sort`, sets budgets with `printf -v`,
  and reads TEST_MATRIX, the CLAUDE.md block and the backlog length without `grep`,
  `wc` or `tr`. 2,918 → 1,822 (−38%).
- AC5: workpad `## Differential proof (AC5)`: 34 of 34 scenarios give the same
  stdout, stderr, exit code and tree for base `eefc782` and the branch (19
  installer, 14 harness-check, one 16-step story-worktree sequence). Full suite on
  `5852d48` before the rebase: all 146 passed, message trace clean.
- AC6: workpad `## Profile after (AC6)`: 7,511 commands, −32.0% (bar 30%).
- AC7: workpad `## A/B (AC7)`: two swapped rounds with the human's Defender
  exclusion, all 146 passed in each: CPU −23.4% and −20.3% (mean −21.9%), wall
  −20.2% and −9.8% (mean −15.4%, 8m02.8s → 6m48.7s). 2m00s is not reached (4m49s
  over); any gain from the exclusion is within the drift between runs, at most small. Follow-up filed. Proof method differs from
  the plan: deviation D1 in the workpad.
- Supervise (fresh agent, on `c71c0f6`): two defects of this story, both fixed in
  `98154e0`: the installer had become bash 4.2-only (now bash 3.2 again, by reading;
  no bash 3.2 runs here or in CI), and a linked `docs/stories/epics` went unread (now
  read; differential scenario with a junction and a bad epic packet, the same on both
  sides). Differential against base `9568f29`: 35 of 35 the same. D1 ratified by the
  human.
- Final gate on `98154e0` (`bash scripts/validate.sh quick`,
  `TMPDIR=/f/harness-tmp`): `tests/run.sh: 156 case(s) passed, 1 not applicable
  here.` (the mount-point case is Linux-only), harness-check and shellcheck clean,
  `=== validate:quick passed with 1 skipped check(s) ===`, real 6m29.2s. Linux CI
  runs after the push.
