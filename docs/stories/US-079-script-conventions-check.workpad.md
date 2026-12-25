# US-079 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-079-script-conventions-check.md. -->

**Environment:** `windows-git-bash:F:/Projects/harness-scaffold.worktrees/US-079-script-conventions-check`

## Plan

- [x] 1. Read the backlog item; list the copied comments and the violations.
- [x] 2. Write `tests/script-conventions.sh` (process and bash 3.2 checks).
- [x] 3. Run it from `.harness/quick`; add it to the shellcheck list.
- [x] 4. Fix the `$(dirname "$0")` root lookups; replace the copied comments with
      one pointer line; state the conventions in `scripts/README.md`.
- [x] 5. Case `script_conventions`, `ALL_CASES`, `GATE_MESSAGES`, trace hook.
- [ ] 6. Run the case and a full traced run (deferred to the final pass).

## Acceptance Criteria

- [x] AC1 the check (written, not run)
- [x] AC2 quick rung runs it (written, not run)
- [x] AC3 violations fixed
- [x] AC4 one statement, pointer lines
- [x] AC5 case and message trace (written, not run)

## Validation

- [ ] `TESTS_ONLY="script_conventions" bash tests/run.sh` — verification deferred to the final pass (speed mode)
- [ ] `bash scripts/validate.sh quick` (full run, message trace, shellcheck) — deferred to the final pass

## Deviations

### D1 — Worktree created directly, not by story-worktree.sh  (status: ratified)
- Planned: `scripts/story-worktree.sh start US-079` creates the worktree.
- Actual / proposed: `git worktree add -b story/US-079-script-conventions-check ../harness-scaffold.worktrees/US-079-script-conventions-check main`.
- Crosses invariant: the git-worktree skill contract (start through the script).
- Why: the packet is not on origin before the work, so `story-worktree.sh start` refuses.
- Resolution: ratified by the orchestrator, 2026-12-25.

## Notes

- 2026-12-25: decisions.
  - The check lives in `tests/script-conventions.sh` (repo-local, never
    installed), not inline in `.harness/quick`, so a case can run it on a fixture.
  - The claim marker is the exact line `# Shell conventions: scripts/README.md (bash 3.2).`;
    it doubles as the one-line pointer. `harness-check.sh` (no claim) points with
    `Shell conventions: scripts/README.md.`, a one-comment-line edit for the
    sibling story's rebase.
  - Scope: `scripts/*.sh` and `.harness/*.example` for both checks (the
    deviation-scan template ships and had the same fork). Comment lines are
    skipped; heredoc text is not (none hits today).
  - Root lookup: the `case "$0" in */*) cd "${0%/*}/.." ;; *) cd .. ;; esac`
    form that `list-packets.sh` and `story-worktree.sh` use; `ROOT` was assigned
    but unused afterwards in four files, so it is dropped there.
  - `harness-doctor.sh`: the separate `cd "$ROOT" || die "cannot enter $ROOT"` is
    gone (the case line enters the root), so its `UNTESTED_MESSAGES` entry is
    removed; "cannot find the repository root" stays on the new line.
  - The installer gets the claim line (its comment already says it runs under
    macOS bash 3.2); a scan found no bash 4 syntax in it or the other claimed files.
  - `tests/run.sh` comments about process cost stay: repo-local, not shipped.
  - Backlog item status left `proposed`; the landing step updates it.
- Unverified risks for the final pass: the fixture's expected finding count (20);
  that no ERE in the pattern table is rejected by a grep (`[[][^]]*[]]`); that
  shellcheck is clean on the new script.
- Speed mode: no test, shellcheck or validate run in this story.

## Confusions

- 2026-12-25: landed on main by the orchestrator; deferred verification ran in the final `validate.sh quick` pass; packet set to done.

## Backfill review (2026-12-25)

Independent post-landing review (fresh agent, harness-supervise rubric where it
applies; GARDEN_LEDGER rows not written: findings only). Reviewed 4603524 against
parent 656507d, on main 091d101.

- Declared Files: every file in `git diff --name-only 656507d 4603524` is declared.
- Deviations: none open.
- Red-before: detached worktree at 656507d, main's `tests/run.sh` and
  `tests/script-conventions.sh` copied over it, then
  `TESTS_JOBS=1 TESTS_ONLY="script_conventions" bash tests/run.sh` → rc=1:
  `FAIL: script_conventions: tests/script-conventions.sh (the shipped scripts): expected exit 0, got 1; output: ... scripts/validate.sh:54: $(dirname starts a process ... .harness/deviation-scan.example:38: $(dirname starts a process ... script-conventions: FAIL — 5 finding(s) above`
  / `tests/run.sh: 1 of 1 case(s) failed.`
- Green on main: `TESTS_JOBS=1 TESTS_ONLY="packet_listers_agree script_conventions" bash tests/run.sh`
  → `ok: script_conventions` / `tests/run.sh: all 2 case(s) passed.`
- Root lookup `case "$0" in */*) cd "${0%/*}/.." ;; *) cd .. ;; esac` vs the old
  `$(dirname "$0")/..`, per `$0` form: `scripts/x.sh`, `./x.sh`, `x.sh`, an absolute path,
  `../r/scripts/x.sh`, `scripts//x.sh`, `/x.sh` all resolve to the same directory. Run
  for real with `scripts/list-packets.sh`: `bash scripts/x.sh` from the root,
  `bash x.sh` and `./x.sh` from `scripts/`, an absolute path from `/c`,
  `bash ../scripts/x.sh` from `docs/` and `--ref HEAD` from `scripts/` all list the same 80
  packets. A symlinked script: neither form resolves the link (`$0` is the link path), so
  the behavior is unchanged; a native link could not be made on this machine
  (`ln: ... Operation not permitted`), so this rests on the `$0` string comparison.
  `bash x.sh` found through PATH (bash's own script lookup) gives `$0=x.sh` and so `..` of
  the caller's directory, the same as `dirname` (`./..`). No regression found.

### Findings

1. **nit (backlog, pre-existing)** — an exported `CDPATH` breaks the root lookup now
   copied into every script (`scripts/list-packets.sh:47`, `scripts/validate.sh:54`,
   `scripts/deviations.sh:105`, `scripts/harness-doctor.sh:69`, `scripts/new-story.sh:17`,
   `scripts/story-worktree.sh:64`, `.harness/deviation-scan.example:38`). `cd scripts/..`
   searches CDPATH first and prints the directory it picked. Probe with
   `CDPATH=<dir that has a scripts/ folder>`: `bash scripts/list-packets.sh` prints that
   directory as its first "packet"; `bash scripts/harness-check.sh` exits 2 with "could not
   list the story packets". The old `ROOT="$(cd "$(dirname "$0")/.." && pwd)"` failed too
   (two lines in ROOT), so not a regression. Fix: `CDPATH= cd -- "${0%/*}/.."` (or
   `unset CDPATH` once), and add the form to the check.
2. **nit (backlog)** — the check misses forms it is meant to stop. With the claim line,
   `a=$( dirname "$0")`, a backtick `` `dirname "$0"` ``, `[[ -v a ]]` (bash 4.2),
   `read -N 1 c` (bash 4) and `shopt -s lastpipe` (bash 4.2) all pass:
   `ok: script conventions: no $(dirname or $(basename in 1 files, no bash 4 syntax in the 1 that claim bash 3.2`.
   `PROCESS_RE` (`tests/script-conventions.sh:24`) needs `$(` glued to the name; the
   bash 4 list (`tests/script-conventions.sh:29-42`, and scripts/README.md) has no `-v`
   test, `read -N/-i` or `lastpipe`. None is in the tree today.
3. **nit (accept)** — the bash 3.2 claim is opt-in, so five shipped scripts that are
   3.2-clean today (`commit-lint.sh`, `new-story.sh`, `scout-hook.sh`, `story-worktree.sh`,
   `validate.sh`) are not guarded: bash 4 syntax added to them later passes. Probe (claim
   added to every script): only `harness-check.sh` (declare -A, mapfile) and
   `secret-scan.sh` (`declare -A`, `${p,,}`) hit, which matches their bash 4 status.
   Worth claiming the five clean ones.

Recommendation: accept the story; findings 1-2 to the backlog (one small change each),
3 accept or claim the five clean scripts in a follow-up.

### Decisions

- Finding 1 — decided by the orchestrator: backlog ("An Exported CDPATH Breaks the Root Lookup in Every Shipped Script").
- Findings 2 and 3 — decided by the orchestrator: backlog ("script-conventions.sh Misses Some Forms It Is Meant to Stop").
- Evidence — decided by the orchestrator: the packet's `## Evidence` and matrix row point at this section.
