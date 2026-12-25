# US-083 CDPATH-Safe Root Lookup and Fuller Convention Checks

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal (touches the root-lookup line of every shipped script)

## Blocked By

None.

## Product Contract

Every shipped script found the repository root with a bare
`cd "${0%/*}/.."`. With `CDPATH` exported, `cd scripts/..` searches CDPATH
first, may enter another folder and prints its name: `list-packets.sh` then
lists that name as a packet and `harness-check.sh` exits 2. After this story
every root lookup is `CDPATH='' cd -- …`, and `tests/script-conventions.sh`
fails on the bare form. The check also catches the forms it let through:
`$( dirname` with a blank, backtick `dirname`/`basename`, and in a file that
claims bash 3.2 the `-v` test, `read -N`/`read -i` and `shopt -s lastpipe`.
The five scripts that are bash 3.2 clean today claim it, so bash 4 syntax
added to them later fails the quick rung. Backlog: "An Exported CDPATH Breaks
the Root Lookup in Every Shipped Script" and "script-conventions.sh Misses
Some Forms It Is Meant to Stop".

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` (the two items above)
- `scripts/README.md` ("Shell Conventions")
- `docs/ROADMAP.md` (Phase 16)

## Acceptance Criteria

- AC1: the root lookup of `validate.sh`, `harness-check.sh`, `new-story.sh`,
  `story-worktree.sh`, `deviations.sh`, `harness-doctor.sh`, `list-packets.sh`,
  `.harness/deviation-scan.example` and the installer's own `SCRIPT_DIR`
  lookup in `install-harness.sh` is `CDPATH='' cd -- …`; run by a relative path
  with CDPATH holding a decoy folder with a `scripts/` folder, `list-packets.sh`,
  `harness-check.sh` and `new-story.sh` stay in the repository (case
  `cdpath_root_lookup`).
- AC2: `tests/script-conventions.sh` reports a non-comment `cd` whose argument
  starts with `$0` or `${0…}` unless written `CDPATH='' cd`, in any checked file;
  `$( dirname`/`$( basename` with blanks and the backtick forms; and, in a file
  that claims bash 3.2, `[[ -v`/`[ -v`/`test -v`, `read -N`/`read -i` and
  `shopt -s lastpipe`. `CDPATH='' cd`, `read -r` and `grep -v` pass (case
  `script_conventions_more`).
- AC3: `commit-lint.sh`, `new-story.sh`, `scout-hook.sh`, `story-worktree.sh`
  and `validate.sh` carry the line
  `# Shell conventions: scripts/README.md (bash 3.2).`, and the shipped scripts
  still pass the check (case `script_conventions`, first run).
- AC4: `scripts/README.md` states the CDPATH-safe root lookup and the added
  bash 4 forms.

## Design Notes

- The cd rule is narrow on purpose: it flags a `cd` whose argument starts
  with `$0`, the root lookup. A `cd` to a path held in another variable is not
  flagged (the check cannot tell an absolute path from a relative one).
- `CDPATH='' cd` is masked before the match (bash 3.2 pattern substitution), so
  ERE needs no look-behind.
- `cd ..` (the `*)` branch) is left bare: CDPATH is not searched for a path
  that starts with `..`.
- `harness-check.sh` set `ROOT` from `$0` and then ran `cd "$ROOT"`; its two
  lines become the same one-line form as the other scripts, then `ROOT="$PWD"`.

## Invariants & Flex

- `[INVARIANT]` No behaviour change in a shipped script other than how it
  enters the repository root (same folder, now CDPATH-proof) and comment lines.
- `[INVARIANT]` In `scripts/harness-check.sh` and `scripts/list-packets.sh`
  only the root-lookup line changes (siblings US-082 and US-084 edit them).
- `[INVARIANT]` Shipped files cite no story ID of this repository.
- `[FLEX]` The regexes, labels and messages of the check; the test fixtures.

## Declared Files

```files
scripts/validate.sh
scripts/harness-check.sh
scripts/new-story.sh
scripts/story-worktree.sh
scripts/deviations.sh
scripts/harness-doctor.sh
scripts/list-packets.sh
scripts/commit-lint.sh
scripts/scout-hook.sh
scripts/install-harness.sh
scripts/README.md
.harness/deviation-scan.example
tests/script-conventions.sh
tests/run.sh
docs/stories/US-083-cdpath-safe-root.md
docs/stories/US-083-cdpath-safe-root.workpad.md
docs/TEST_MATRIX.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | n/a |
| Integration | cases `script_conventions`, `script_conventions_more`, `cdpath_root_lookup` pass; a full `tests/run.sh` has a clean message trace |
| E2E | `bash scripts/validate.sh quick` (runs the check on the real tree) |
| Platform | Git Bash and Linux CI |
| Release | n/a |
| Model/Property | n/a |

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

- Made: the CDPATH-safe root lookup is a stated and checked convention; the
  convention check catches six more forms; five more scripts claim bash 3.2.
- Proposed: none. Open edges in the workpad (`## Notes`).

## Workpad

Execution state lives in `docs/stories/US-083-cdpath-safe-root.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- final `validate.sh quick` pass after Phase 16 landed (2026-12-25, Windows Git Bash): 171 passed, 4 n/a; Linux CI run 51763225930 on `main` 4093cca: 173 passed, 2 n/a.
- Red-before (backfill review, workpad), cases `script_conventions
  script_conventions_more cdpath_root_lookup`: at 3ff89be with main's
  `tests/run.sh`, `script_conventions_more` and `cdpath_root_lookup` failed
  (`list-packets.sh` printed `<fixture>/decoy`); with main's checker too, all
  3 failed on the 7 bare root lookups; at aa0ea21 both convention cases failed
  on the message (fixed by c962d65); at main 4093cca all 3 passed.
- Backfill fixes on branch `fix/phase16-backfill` (`7622949`): `harness-doctor.sh --source`
  uses `CDPATH='' cd --`, and `cdpath_root_lookup` now also runs the
  installer's `--dry-run` and the doctor's relative `--source` with a CDPATH
  decoy. Red-before: with the doctor fix reverted the case fails on a two-line
  `--source` (exit 2); with the installer's `SCRIPT_DIR` lookup reverted to a
  bare `cd` it fails on `Harness source: http://127.0.0.1:9/cdpath-decoy`.
  Green after on Git Bash and WSL Debian.
