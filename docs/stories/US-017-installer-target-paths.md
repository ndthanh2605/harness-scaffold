# US-017 Installer Target Paths

## Status

done

<!-- State machine: see docs/HARNESS.md → ### State Machine (stories push to
     main directly; no PR gate). -->

## Lane

normal

## Product Contract

`scripts/install-harness.sh` installs into the directory the user names, in
the two forms it gets wrong today:

1. A quoted `~/dir` (`--directory "~/proj"`, `HARNESS_TARGET_DIR=~/proj`
   set without expansion, or typed at the prompt) installs into
   `$HOME/proj`. Today it installs into `$HOME/~/proj`, because the strip
   pattern `${1#~/}` is itself tilde-expanded and never matches.
2. A Windows drive path (`C:/proj` or `C:\proj`) is absolute where
   `cygpath` exists (Git Bash, MSYS2, Cygwin) and installs there. Today it
   is read as relative and fails with "Parent directory does not exist".
   Where `cygpath` does not exist, `C:/proj` keeps its current meaning: a
   relative path.

Human decision on 2026-12-10: fix both backlog items ("Installer Mangles a
Quoted `~/` Directory", "Installer Rejects a Windows Drive Path") in one
story.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` — the two items above.
- `README.md` — install section (`--directory`).

## Acceptance Criteria

1. With `HOME` set to a temp dir, `install-harness.sh --directory "~/proj"
   --yes` exits 0, installs `scripts/harness-check.sh` under `$HOME/proj`,
   and creates no `$HOME/~` directory. Red before the fix.
2. With a `cygpath` on `PATH`, `--directory 'C:/proj'` and
   `--directory 'C:\proj'` install into the directory `cygpath -u` returns
   for that argument. Red before the fix. A `cygpath` that fails or prints
   nothing stops the install with exit 1 and `cygpath could not convert`,
   and writes nothing to the current directory (found by supervise).
3. On this Git Bash machine, with the real `cygpath`, `--directory` given
   as a `C:/...` temp path installs there (manual proof in the workpad).
4. The other path forms keep their behavior: `~`, `/abs`, and a relative
   path. All existing cases stay green, none dropped.
5. `shellcheck` over the quick scope stays at 0 findings, no disable
   directive.

## Design Notes

- Tilde: `"${1#\~/}"`. The case pattern `\~/*` is already escaped (US-016).
- Drive path: a new `expand_path` branch, `[A-Za-z]:[/\\]*`, calls
  `cygpath -u` when `command -v cygpath` succeeds, and otherwise falls
  through to the relative branch, so non-Windows behavior is unchanged.
- A failed or empty `cygpath -u` calls `fail`. The call site expands the
  path in its own assignment first, so that failure stops the script under
  `set -e` instead of passing an empty path to `make_absolute_parent`
  (which would resolve to the current directory).
- The AC2 test puts a stub `cygpath` first on `PATH` that records its
  argument and prints a temp dir. It runs on every platform (Linux CI is
  next on the ROADMAP), so no skip path is needed. The real `cygpath` is
  proven by AC3 by hand.

## Invariants & Flex

- `[INVARIANT]` The installer's interface is unchanged: flags, exit codes,
  and output lines. Only the meaning of the two path forms above changes.
- `[INVARIANT]` Where `cygpath` is absent, a `C:/...` argument behaves
  exactly as before.
- `[INVARIANT]` No test case is dropped or narrowed (US-013 AC7).
- `[FLEX]` Test case names and the stub's shape.

## Declared Files

```files
scripts/install-harness.sh
tests/run.sh
docs/stories/US-017-installer-target-paths.md
docs/stories/US-017-installer-target-paths.workpad.md
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/ROADMAP.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | — |
| Integration | `TESTS_ONLY="install_tilde_target install_drive_target" bash tests/run.sh`: red on the unfixed installer, green after (AC1, AC2) |
| E2E | — |
| Platform | Real `cygpath`: `--directory C:/<tmp>/proj` installs there (AC3); `bash scripts/validate.sh quick` green with shellcheck 0 findings and all cases passing (AC4, AC5) |
| Release | — |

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

- The installer gains regression cases for its path forms.

## Workpad

Execution state lives in `docs/stories/US-017-installer-target-paths.workpad.md`.

## Evidence

- Validation: AC1–AC5 proofs in the workpad `## Validation`. `bash
  scripts/validate.sh quick` green: shellcheck 0 findings, 25/25 cases.
- harness-supervise (fresh agent, 2026-12-10, range `984cec4..a626f65`)
  reran every claim: 7/7 touched files declared, no deviations, red in a
  temp copy and green reproduced, real `cygpath` in `-m`, `-w` and
  lowercase forms, no-`cygpath` output identical to `984cec4` except the
  intended `~/` fix, no L3 touch. It found one fail-open: a failing
  `cygpath` installed silently into `$PWD`. Fixed in the follow-up commit
  with a red-first regression check in `case_install_drive_target`.
- Pushed: `984cec4..064467a` to origin/main on 2026-12-10 (74a7c2d fix,
  a626f65 docs, 54deeae cygpath guard, 064467a supervise evidence). No
  other session's commits.
- Human approved in chat on 2026-12-10.
