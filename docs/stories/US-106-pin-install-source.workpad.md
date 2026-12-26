# US-106 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-106-pin-install-source.md. -->

**Environment:** `local:F:/Projects/harness-scaffold.worktrees/us-106@2a1e8b5`

## Plan

- [x] 1. ADOPTION.md Step 1: pinned (checkout, curl with one ref) first, then `main`.
- [x] 2. ADOPTION.md upgrade section: keeping `--update` pinned.
- [x] 3. `install-harness.sh` usage text: Source paragraph and pinned examples.
- [x] 4. README.md and scripts/README.md: say `main` is moving, point to the pinned forms.
- [x] 5. Packet, workpad, TEST_MATRIX row.

## Acceptance Criteria

- [x] AC1 (text written; check deferred)
- [x] AC2 (text written; check deferred)
- [x] AC3 (text written; check deferred)
- [x] AC4 (text written; check deferred)

## Validation

Speed mode: nothing run here; verification deferred to one final orchestrator pass.

- [ ] `bash scripts/validate.sh quick` — harness self-check
- [ ] `bash tests/run.sh` — install cases unchanged; no case pins the help text (grep found none)
- [ ] `bash scripts/install-harness.sh --help` — prints the Source paragraph and pinned examples

## Deviations

None.

## Notes

- 2026-12-26: worktree from main at 2a1e8b5; packet made with `scripts/new-story.sh`.
- 2026-12-26: Decision (decided by the orchestrator's delegate): the installer
  has no `--source` option (that flag belongs to `harness-doctor.sh`). The
  "vendored checkout or internal mirror" form is running the installer from a
  checkout (`bash <checkout>/scripts/install-harness.sh`), which the script
  already detects by `../CLAUDE.md` and `../docs/HARNESS.md`. Documented that,
  not a new flag (no behaviour change allowed).
- 2026-12-26: Decision (delegate): the pinned `curl` form sets
  `HARNESS_SOURCE_BASE_URL` on `bash`, not `curl`, in a `base=` variable shared
  with the script URL; a pinned script URL alone would still fetch `main`'s files.
- 2026-12-26: Decision (delegate): an internal mirror is any `base` serving raw
  files at `<base>/<path>`; the installer's downloads send no credentials, so a
  login-only mirror is told to use the checkout form. No code change for auth.
- 2026-12-26: Decision (delegate): no `?$(date +%s)` cache-buster on pinned URLs
  (a commit's content does not change); README `main` lines keep theirs.
- 2026-12-26: Decision (delegate): README.md and scripts/README.md get one
  pointer paragraph each rather than duplicated pinned commands; scripts/README.md
  is shipped and ADOPTION.md is not, so it names "the harness repository's
  `docs/ADOPTION.md`" and `install-harness.sh --help`.
- 2026-12-26: Existing `/path/to/harness-experimental` placeholder kept for
  consistency with the rest of ADOPTION.md.

## Confusions

- The brief named `--source <path>` for the installer; that option does not
  exist (see the first decision).

## Supervise (backfill, 2026-12-26)

Independent `harness-supervise` pass on 9f819f0 (closing docs c82d664), run on
branch `us-106-supervise` from c82d664. Reviewer did not do the work.

### Verified (L0-L2)

- Declared Files: 9f819f0 touched 7 files, all declared; c82d664 touched only
  this packet, `docs/TEST_MATRIX.md` and record files (backlog, archive, ROADMAP).
- Deviations: `None.`; nothing open.
- Invariant "only the `usage` heredoc changes": the 9f819f0 hunk of
  `scripts/install-harness.sh` sits inside `usage()` (lines 48-64); no tag added.
- Rerun `bash scripts/validate.sh quick` on c82d664 (Git Bash): harness-check 106
  packets clean, `tests/run.sh` 200 passed, 5 n/a, shellcheck clean; install cases
  `install_gitattributes_every_mode` (script piped into `bash -s` with a `file://`
  base), `install_source_problems` (remote mode by base URL) and
  `cdpath_root_lookup` (checkout run with a dead base URL downloads nothing) green.
- Rerun `bash scripts/install-harness.sh --help`: Source paragraph, then the
  pinned `curl` examples before the `main` ones (AC3).
- Checkout form, offline: clone, `checkout 2a1e8b5`, install into a fresh repo with
  `HARNESS_SOURCE_BASE_URL=http://127.0.0.1:9/dead`: `Harness source: <checkout>`,
  59 created, rc 0; move the checkout to c82d664, `--update --dry-run`: 10 updated,
  rc 0, no download.
- `curl` form, offline: `git archive c82d664` served as `file://` base;
  `curl -fsSL "$base/scripts/install-harness.sh" | HARNESS_SOURCE_BASE_URL="$base" bash -s -- --yes`
  from the project folder: source is the base, 59 created, `scripts/*.sh` +x;
  `--update --dry-run` the same way: 0 changes. `HARNESS_SOURCE_BASE_URL=x true | bash -c ...`
  prints `unset`, so the variable must sit on `bash`, as documented.
- Every remote fetch goes through `$SOURCE_BASE_URL/<path>` (install-harness.sh
  lines 493, 552, 580); no other hard-coded URL. One HEAD request to the public
  raw URL of `scripts/install-harness.sh` returned 200 for both the full SHA and
  the short `c82d664`.
- Cold start (fresh agent, offline, `docs/ADOPTION.md` only): pinned install at
  2a1e8b5 from a checkout, pinned upgrade to c82d664 (dry run, then real), and the
  `curl` form over `file://`: all worked. Guesses it reported: no clone URL is
  given; two install commit messages (finding 2); no commit step after `--update`.
- Shipped text: the lines US-106 added to `scripts/README.md` and the usage text
  cite no story ID, ledger id or ROADMAP. `docs/ADOPTION.md` is not in the
  manifest, so "the harness repository's `docs/ADOPTION.md`" is the right pointer,
  as the existing `--update` help text already says "harness docs/ADOPTION.md".
- AC1, AC2, AC3, AC4 met by the diff.

### Needs your decision

1. Doc claim false in one case (main claim): `install-harness.sh --help` lines
   49-51 and `docs/ADOPTION.md:45` say a piped run downloads every file from
   `$HARNESS_SOURCE_BASE_URL`. Read from stdin, the script takes `$0` (`bash`), so
   its folder is the current one (install-harness.sh:1221-1235); from a direct
   subfolder of a harnessed repository it uses that repository as the source.
   Reproduced: the pinned `--update --dry-run --directory <project>` run from
   `<project>/scripts` with a dead base URL prints `Harness source: <project>` and
   `updated: 0`, so the pin is ignored with no warning. Pre-existing code; the
   story forbids a behaviour change, so a follow-up story: skip checkout detection
   when the script comes from stdin (`BASH_SOURCE[0]` empty), plus a case. Until
   then the docs could say to run the `curl` form from the project root.
   Ledger `piped-install-reads-cwd-as-checkout`.
2. `docs/ADOPTION.md:52` says to commit as `chore: install harness <commit>`; the
   same step's example at line 75 still commits `chore: install harness v0`. Fix:
   change line 75 to `<commit>`. Ledger `doc-contradicts-own-example`.
3. Command-line/docs: missing a run of the documented pinned commands in the
   story's Evidence (only `--help` was read); not disclosed. Now supplied by the
   runs above. Ledger `doc-command-never-run`.
4. `docs/TEST_MATRIX.md:125`: the `implemented` row keeps Integration `pending`
   and "verification deferred" though the final pass ran; fix: `yes` and cite the
   cases above. Ledger `status-gate-prose`. In 9f819f0 the row was also appended
   outside the `## Matrix` table (after `## Evidence Rules`), moved into it by
   c82d664. Ledger `matrix-row-outside-table`.
- Missing or partial: none.
- Wrong: finding 1 (AC3 "explains the source": the explanation is wrong for a
  piped run from a subfolder of a harnessed repository).
- Not asked for: none.
- L3 touch: none.

### Backfill fixes (2026-12-26, orchestrator)

- Finding 2: the step's example commit now reads
  `chore: install harness <commit>`, as the text above it says.
- Finding 3: the supervisor's offline runs of the checkout and curl forms are
  the proof the Evidence lacked; the matrix row now cites them.
- Finding 4: matrix row Integration set to `yes`, with the install cases.
- Finding 1 (a piped run inside a harnessed repository's subfolder treats
  that repository as the source): pre-existing installer behaviour, outside
  this story's no-behaviour-change scope; opened as its own story (decided by
  the orchestrator).
