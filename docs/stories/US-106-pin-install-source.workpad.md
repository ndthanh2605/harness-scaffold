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
