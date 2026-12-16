# US-033 Portable Installs

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

Risk flags: Cross-platform (Windows and Linux checkouts), Public contracts
(the installer writes a new target file), Existing behavior
(`harness-check.sh` and `validate.sh` change). No hard gate: one check is
added and none is loosened.

## Product Contract

A harness install works in every checkout of the consumer repo, whichever
system committed it. Two defects break that today, both reproduced with a
temporary install on 2026-12-15:

1. With `core.autocrlf=true`, installed scripts are checked out with CRLF and
   bash on Linux or WSL stops with `set: pipefail: invalid option name`.
2. Hooks committed from Windows (`core.fileMode=false`) are stored as
   `100644`. The gate passes on Windows, and in a Linux clone `validate.sh`
   stops with `hook '.harness/quick' exists but is not executable`.

Backlog: "Installed Scripts Break Across Windows and Linux".

## Relevant Product Docs

- `docs/ADOPTION.md` (install flags, `## Upgrading an Existing Install`)
- `.harness/README.md` (hook contract)
- `docs/HARNESS.md` → `## Validation Ladder`

## Acceptance Criteria

- AC1: Every install mode that writes files (fresh, `--merge`, `--override`,
  `--force`, `--update`) leaves the target `.gitattributes` with one managed
  block, marked like the `CLAUDE.md` block, that sets `text=auto eol=lf` for
  `.harness/` files and `text eol=lf` for each shell script the harness ships
  (changed by D1 in the workpad). A file that already holds several complete
  blocks keeps them, each refreshed in place (D2).
- AC2: An existing `.gitattributes` is merged: everything outside the block
  stays byte-identical, the previous file is backed up, and a second run
  changes nothing. `--dry-run` reports the change and writes nothing. It works
  for a file with CRLF and for one with no newline at the end.
- AC3: The block changes attributes only for paths the harness ships or owns.
  With DienChan's real `.gitattributes`, `git check-attr` gives the same result
  before and after for every path that file pins.
- AC4: End to end: install into a repo, commit with `core.autocrlf=true` and
  `core.fileMode=false`, clone with `core.autocrlf=true`; the installed scripts
  and hooks have LF, and `validate.sh quick` passes when that tree is run by
  Linux bash.
- AC5: `harness-check.sh` fails, on every system, when a rung hook that
  `validate.sh` runs (`quick`, `integration`, `e2e`, `platform`, `release`) is
  tracked without the exec bit. The message gives the fix,
  `git update-index --chmod=+x <hook>`. Untracked hooks, `*.example` files and
  a target that is not a git repo do not fail.
- AC6: The "not executable" message of `validate.sh` names the same git fix,
  since `chmod` alone is lost again on Windows.
- AC7: `docs/ADOPTION.md` says what the block does, how to add the exec bit
  from Windows, and how to refresh CRLF files already checked out, with a
  command that was run and checked.

## Design Notes

- Do not run hooks through `bash`: a hook may be written in any language.
- Git uses the last matching line for each attribute, so a block appended at
  the end wins over an earlier broad rule. That is why it must be narrow.
- Derive the script paths from the install manifest if that stays simple;
  otherwise `harness-check.sh` must fail when the two lists differ.
- Attributes act at checkout. An existing CRLF working tree stays CRLF until
  its files are checked out again, and `--update` leaves a file that differs
  only in line endings alone. Keep that behavior and document the refresh.
- This repo has no `.gitattributes`, and a local install copies its working
  tree files as they are. Give it the same block.
- The exec bit is read from the git index (`git ls-files -s`), because `-x`
  always looks fine on Windows.

## Invariants & Flex

- `[INVARIANT]` Content outside the block in a consumer's `.gitattributes` is
  never changed, in any mode.
- `[INVARIANT]` Installer options, exit codes and the treatment of every other
  file stay as they are. The remote `curl | bash` path works too.
- `[INVARIANT]` The hook contract stays: any language, run directly.
- `[INVARIANT]` No existing check is removed or loosened.
- `[INVARIANT]` Proof: cases in `tests/run.sh`, each rule killed by a mutation
  confirmed to be applied, plus the AC4 rehearsal with real WSL.
- `[FLEX]` Helper functions, case names, and whether the `CLAUDE.md` merge code
  is shared.

Anything not marked is treated as `[INVARIANT]` by default.

## Declared Files

```files
.gitattributes
.harness/README.md
scripts/install-harness.sh
scripts/harness-check.sh
scripts/validate.sh
scripts/README.md
tests/run.sh
README.md
docs/ADOPTION.md
docs/HARNESS.md
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/GARDEN_LEDGER.md
docs/ROADMAP.md
docs/stories/US-033-portable-installs.md
docs/stories/US-033-portable-installs.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | New cases in `tests/run.sh` for the merge and the exec-bit check, each killed by a mutation of the rule it covers |
| Integration | `validate.sh quick` with shellcheck on `PATH`; `git check-attr` comparison on a copy of DienChan's `.gitattributes` |
| E2E | |
| Platform | The AC4 rehearsal: committed and cloned on Windows, run by WSL Debian; Linux CI `quick.yml` green |
| Release | |
| Model/Property | Not needed: no state machine or protocol |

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

- Consumers get line-ending rules and a check for hooks that would fail in a
  Linux clone. A consumer with such a hook sees `quick` fail after `--update`,
  with the fix in the message (JustMessenger has two).

## Workpad

Execution state lives in `docs/stories/US-033-portable-installs.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- Pushed `fdfa316..f8e847f` to origin/main on 2026-12-16. Linux CI `quick` run
  49698287630 green on `f8e847f`.
- `validate.sh quick` on Git Bash with shellcheck: 61 cases, passed. WSL Debian: 61
  cases, passed (shellcheck not installed there).
- AC3 and AC4 rehearsals, mutations (46/46) and the fuzz runs are in the workpad.
- Supervised twice by an independent agent. The first run found four defects, all
  fixed; the second found nothing that blocks.
