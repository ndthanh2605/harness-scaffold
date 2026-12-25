# US-083 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-083-cdpath-safe-root.md. -->

**Environment:** `windows:F:/Projects/harness-scaffold.worktrees/US-083@04aa608`

## Plan

- [x] 1. `CDPATH= cd -- "${0%/*}/.."` in every root lookup: the seven scripts
  and hook with the `case "$0"` form, `harness-check.sh` (two lines become
  one), and the installer's `SCRIPT_DIR` lookup.
- [x] 2. `tests/script-conventions.sh`: blanks after `$(` and backticks in the
  process rule; a new cdpath rule; `[[ -v`/`[ -v`/`test -v`, `read -N`/`-i`,
  `shopt -s lastpipe` in the bash 4 list; its own `cd "$root"` made safe.
- [x] 3. The bash 3.2 claim line in `commit-lint.sh`, `new-story.sh`,
  `scout-hook.sh`, `story-worktree.sh`, `validate.sh`.
- [x] 4. `scripts/README.md`: the root-lookup rule and the added bash 4 forms.
- [x] 5. Cases `script_conventions_more` and `cdpath_root_lookup`, appended to
  `ALL_CASES`.

## Acceptance Criteria

- [ ] AC1 CDPATH-safe root lookup (case `cdpath_root_lookup`) — written, not run
- [ ] AC2 fuller convention check (case `script_conventions_more`) — written, not run
- [ ] AC3 five scripts claim bash 3.2 and pass (case `script_conventions`) — not run
- [x] AC4 `scripts/README.md` updated

## Validation

- [ ] `TESTS_ONLY="script_conventions script_conventions_more cdpath_root_lookup" bash tests/run.sh`
- [ ] `bash scripts/validate.sh quick` — deferred to the orchestrator's one final pass (speed mode)

## Deviations

None.

## Notes

- 2026-12-25: speed mode: no tests, linters or validation run in this session;
  verification is deferred to one final orchestrator pass. A grep probe of the
  new regexes over `scripts/*.sh` and `.harness/*.example` found no non-comment
  hit other than the seven bare `cd "${0%/*}/.."` lines (now fixed), and the
  existing bash 4 patterns found nothing in the five newly claimed scripts.
- Decision: the cd rule flags only a `cd` whose argument starts with `$0` /
  `${0…}`; `harness-check.sh` was rewritten to that direct form so the rule
  covers it. The installer's indirect `cd "$PARENT"` (line ~1021) was fixed
  by hand; the rule does not see it.
- Decision: `scripts/README.md` updated (not in the orchestrator's file list,
  but the backlog item asks for it and README is the one statement the check
  points at). The quick-rung sentence now says "first three rules".
- Decision: the `-v` rule covers `[[ -v`, `[ -v` and `test -v` (all bash 4.2);
  `read -i` is added next to `read -N` (both bash 4), as the backlog suggests.
- Decision: messages keep the `$(dirname starts a process` text for the
  `$(` forms (the existing case greps it); a backtick form prints
  `` `dirname starts a process``.
- Open edge: other `cd` calls on a relative path are still CDPATH-prone but
  are not root lookups: `install-harness.sh` line ~137 (`cd "$PARENT"` while
  resolving the target path) and `harness-doctor.sh` `--source` (`cd
  "$source_dir"`). Out of this story's file scope; candidates for a backlog item.
- Open edge: the check scans `scripts/*.sh` and `.harness/*.example` only; no
  skill ships a shell script today (checked the installer manifest).

### Final-pass fixes (decided by the fix agent)

The final `validate.sh quick` after Phase 16 failed; fixed on `fix/phase16-quick`:

- The root-lookup form is now `CDPATH='' cd -- …`: shellcheck 0.12.0 reports
  `CDPATH= cd` as SC1007. Changed in every script, the example hook, the checker,
  `scripts/README.md`, this story, `docs/TEST_MATRIX.md`, `docs/ROADMAP.md` and
  `docs/HARNESS_BACKLOG.md`. Workpads keep the old text as a record.
- The checker masks only `CDPATH='' cd`, so the older `CDPATH= cd` now counts as
  a bare cd; `script_conventions_more` proves it (fx4b.sh line 4, 11 findings).
- The process message printed `BASH_REMATCH[3]` (the character after the
  command) instead of `[2]` (the command), so `$(dirname` became `$("`. The
  convention cases stopped at that first failed expectation, so the usage,
  cannot-enter and no-scripts messages were never printed: the message trace
  findings came from that, not from a missing case. No UNTESTED_MESSAGES entry.
- `harness-check.sh`: `ROOT` was set but never read (SC2034); the assignment
  is gone, `|| exit 2` stays.
- The `ok:` line passes `$0` as a `%s` argument (SC2016).
- `tests/run.sh`: the `done` status argument of `mk_packet` is quoted (SC1010).
- Close-out 2026-12-25, decided by the orchestrator: status `done`. Verified in one final `validate.sh quick` pass after all Phase 16 stories landed.

## Backfill review (2026-12-25)

Independent post-landing review (harness-supervise steps) on branch
`review/phase16-b` from `main` at 4093cca. Targeted `TESTS_ONLY` runs only;
Git Bash, bash 5.2.37 (no bash 3.2 on this machine).

Red-before (detached worktrees, removed afterwards), cases
`script_conventions script_conventions_more cdpath_root_lookup`:

| Tree | Result |
| --- | --- |
| 3ff89be + main's `tests/run.sh` (old checker) | `script_conventions` ok; `script_conventions_more` FAIL (old checker exits 0); `cdpath_root_lookup` FAIL (`list-packets.sh` printed `<fixture>/decoy`) |
| 3ff89be + main's `tests/run.sh` and `tests/script-conventions.sh` | all 3 FAIL: `script_conventions` finds the 7 bare root lookups of the old scripts |
| aa0ea21 + main's `tests/run.sh` | `script_conventions` and `script_conventions_more` FAIL on the message (`$(  starts a process`, `` `  starts a process``: `BASH_REMATCH[3]`); `cdpath_root_lookup` ok |
| main (4093cca) | all 3 ok |

So c962d65 was needed: at aa0ea21 the process message printed the character
after the command instead of the command.

Other checks:

- Declared Files: aa0ea21 touched exactly the 17 declared files. c962d65 also
  touched `docs/HARNESS_BACKLOG.md` and `docs/ROADMAP.md` (orchestrator fix
  pass, recorded above under "Final-pass fixes").
- Deviations: none recorded.
- `bash scripts/harness-check.sh`: `ok: harness-check passed — 84 story
  packet(s) validated, no violations.`
- shellcheck 0.12.0 on `tests/script-conventions.sh` and the eleven touched or
  claimed scripts: clean.
- Every shipped root lookup (`scripts/*.sh`, `.harness/deviation-scan.example`)
  is `CDPATH='' cd -- "${0%/*}/.."`; no shipped file has a bare `cd` on `$0`.
  The remaining bare `cd`s: `install-harness.sh:1028` (`$SCRIPT_DIR/..`,
  absolute), `story-worktree.sh:74` (`$MAIN_TREE`, absolute from
  `git worktree list`), `story-worktree.sh:421` (worktree path, absolute),
  `install-harness.sh:137` and `harness-doctor.sh:76` (below).
- Installer `SCRIPT_DIR` (AC1): with CDPATH holding a decoy `scripts/` folder,
  `bash scripts/install-harness.sh --dry-run --yes <abs target>` from the repo
  root printed `Harness source: https://raw.githubusercontent.com/...` at
  3ff89be (it fell back to the remote source) and the local checkout at main.
- Shipped files cite no story ID of this repository (only example IDs
  US-001/US-007/E07-US-007/BUG-001).
- Bash 3.2: the five newly claimed scripts pass the extended checker; a grep
  for bash 4 forms the checker does not list (fractional `read -t`, zero-padded
  `{01..10}`, negative substring length, `[ ! -v`) found none; empty-array
  expansions in `story-worktree.sh` under `set -u` are guarded by count checks.
  Not run under a real bash 3.2.

Hand probes of `tests/script-conventions.sh` (a claimed fixture file):

- Flagged, though safe: `CDPATH="" cd --`, `CDPATH=''  cd` (two blanks),
  `unset CDPATH; cd "${0%/*}/.."`. Strict by design: the README asks for the
  one form.
- Not flagged: `cd -P -- "${0%/*}/.."`, `pushd "${0%/*}/.."`,
  `cd "${BASH_SOURCE[0]%/*}/.."`. No shipped script uses them today.
- bash32 not flagged: `[ ! -v x ]`, `[[ -n a && -v b ]]`, `read -t 0.5`,
  `{01..10}`, `${x:0:-1}`.
- bash32 flagged though bash 3.2 clean: `read -r line # see -i` (trailing
  comment) and `echo "read -r then -i flag"` (text in a string).
- `CDPATH='' cd /tmp; cd "${0%/*}"` is still flagged (masking only hides the
  safe cd); `grep -v -i` and `read -r` pass.

Findings:

1. pre_existing — `scripts/harness-doctor.sh:76`: `cd "$source_dir"` follows
   CDPATH. Reproduced: run from the root with `--source zz-src` and CDPATH
   holding a folder that also has `zz-src`: `cd` prints the decoy path, so
   `source_dir` becomes two lines and the doctor dies with
   `--source '<decoy>/zz-src\n<decoy>/zz-src' has no scripts/install-harness.sh`.
   A relative `--source` is also resolved from the repository root, not from
   the caller's folder (line 69 cd runs first). Fix: `CDPATH='' cd -- "$source_dir"`.
2. not a defect — `scripts/install-harness.sh:137`: `cd "$PARENT"` cannot
   follow CDPATH: `expand_path` (lines 87-113) makes every target absolute
   (`$PWD/...`, `$HOME/...`, cygpath), so `PARENT` always starts with `/`.
   The open edge in the Notes above is not reachable; making it
   `CDPATH='' cd --` would be defence in depth only.
3. nit (missing proof) — AC1's installer `SCRIPT_DIR` lookup
   (`scripts/install-harness.sh:1021`) has no case: the static rule does not
   see the indirect `cd "$PARENT"` and `cdpath_root_lookup` runs only
   `list-packets.sh`, `harness-check.sh` and `new-story.sh`. A regression
   silently switches the install source to the network. Fix: add the
   dry-run probe above to `cdpath_root_lookup`.
4. nit — `tests/script-conventions.sh:29`: the cd rule misses `cd -P --`,
   `pushd` and `BASH_SOURCE`-based root lookups. Fix if wanted: allow options
   before `--` and add `pushd`.
5. nit — `tests/script-conventions.sh:49-50`: `[ ! -v`/`&& -v` slip through
   the -v rule, and the read rule fires on `-i`/`-N` in a trailing comment or a
   string after `read`.
6. nit — the Design Notes claim the quoted-pattern masking
   (`${text//"CDPATH='' cd"/...}`) works under bash 3.2; the checker is
   repo-local and does not claim 3.2, and this was not run under 3.2.

No L3 category touched. Ledger: findings 1 and 3 are of the kinds
harness-supervise Step 7 would tally; not written here (review scope limited to
the workpads).

Decisions:

- Finding 1 (doctor `--source` follows CDPATH): decided by the orchestrator: fixed in `fix/phase16-backfill` (`7622949`).
- Finding 2 (`install-harness.sh:137`): decided by the orchestrator: accepted as is (not reachable: `expand_path` makes every target absolute).
- Finding 3 (no case for the installer's `SCRIPT_DIR`): decided by the orchestrator: fixed in `fix/phase16-backfill` (`7622949`).
- Finding 4 (cd rule misses `cd -P`, `pushd`, `BASH_SOURCE`): decided by the orchestrator: backlog 'script-conventions.sh Still Misses Some Forms'.
- Finding 5 (`-v` and `read` rule edges): decided by the orchestrator: backlog 'script-conventions.sh Still Misses Some Forms'.
- Finding 6 (bash 3.2 masking claim not run): decided by the orchestrator: accepted as is (no bash 3.2 on these machines; the checker is repo-local, pattern review only).
