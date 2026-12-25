# US-075 One Shared Script Lists Story Packets

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None

## Product Contract

`scripts/list-packets.sh` is the one rule for where story packets and workpads are.
It is shipped by the installer and prints one path per line, relative to the
repository root, in byte order: the packets (default), the workpads
(`--workpads`) or both (`--all`), from the working tree or from the tree of a git
revision (`--ref <rev>`). `harness-check.sh`, `harness-doctor.sh`, `deviations.sh`,
`story-worktree.sh` and `.harness/deviation-scan` list packets (or workpads) only
through it, so a packet one of them sees is never invisible to another.

The rule: a location is `docs/stories/` or an epic folder
`docs/stories/epics/E<NN>-<slug>/` (two digits, then a dash). In a location a
packet is `US-*.md` that is not `*.workpad.md`, or `<folder>/execplan.md`; a workpad
is `US-*.workpad.md` or `<folder>/workpad.md`. Nothing deeper counts, and a file
that is a symbolic link is never listed.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → "Five Scripts Each Find Story Packets Their Own Way"
- `docs/GARDEN_LEDGER.md` → row `packet-discovery-divergent`
- `docs/ROADMAP.md` → Phase 14
- `docs/stories/README.md` (the two packet locations)
- `docs/stories/US-072-install-doctor.md` (how a new shipped script is added)

## Acceptance Criteria

- AC1: `scripts/list-packets.sh` lists the packets, the workpads, or both, of the
  working tree or of `--ref <rev>`, by the rule above; exit 2 on wrong usage or an
  unreadable ref.
- AC2: The five scripts list packets (and `deviations.sh` and the doctor workpads)
  only through it; on one edge tree (workpads, a bundle subfolder, `artifacts/`,
  `E7-` and `E070-` folders, a README, a link) all five name exactly the same four
  packets, and `deviations.sh` exactly their four workpads.
- AC3: When the lister is missing, each of the five says so and checks nothing
  (`harness-check.sh`, `harness-doctor.sh`, `deviations.sh`, `deviation-scan` exit 2;
  `story-worktree.sh` exits 1, as all its refusals do).
- AC4: The script is in the install manifest and the `.gitattributes` LF block,
  tracked with its exec bit, documented in `scripts/README.md`; `tests/run.sh`
  has `packet_listers_agree`, red on the code of main and green after;
  `docs/TEST_MATRIX.md` has a row.

## Design Notes

- Decision (L3, human, 2026-12-25): one shipped script, run as `bash
  scripts/list-packets.sh`, not a sourced helper.
- The canonical rule and the disagreements it settles are in the workpad Notes.
- Forks: one bash plus one `sort` (working tree) or one `git ls-tree` (a ref) per
  call; harness-check's SKILL.md list moved to a glob, so the gate forks no more
  than before.

## Invariants & Flex

- `[INVARIANT]` One rule, in one file; no caller globs packets on its own.
- `[INVARIANT]` `install-harness.sh` changes only by one manifest line.
- `[FLEX]` Option names, message wording, case name.

## Declared Files

```files
docs/stories/US-075-shared-packet-lister.md
docs/stories/US-075-shared-packet-lister.workpad.md
scripts/list-packets.sh
scripts/harness-check.sh
scripts/harness-doctor.sh
scripts/deviations.sh
scripts/story-worktree.sh
.harness/deviation-scan.example
scripts/install-harness.sh
scripts/README.md
.gitattributes
tests/run.sh
docs/TEST_MATRIX.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | `TESTS_JOBS=1 TESTS_ONLY="packet_listers_agree" bash tests/run.sh`, red on main's scripts, green after |
| Integration | the existing cases of the five callers, in batches of ten or fewer |
| E2E | — |
| Platform | Windows (Git Bash); CI on Linux runs the quick rung |
| Release | `bash scripts/validate.sh quick` (deferred to the orchestrator's final pass) |
| Model/Property | — |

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

New shipped script `scripts/list-packets.sh`; five scripts lose their own packet
globs.

## Workpad

Execution state lives in `docs/stories/US-075-shared-packet-lister.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

2026-12-25, Windows (Git Bash). Not run in the authoring session (speed mode);
the final `validate.sh quick` pass ran the new code. Red-before (post-landing
review): `packet_listers_agree` fails with the parent's five callers and passes on
`main`. The review also found that non-`US-` IDs were no longer listed; fixed
afterwards, with the case extended to a `BUG-` packet. Details:
`docs/stories/US-075-shared-packet-lister.workpad.md` → `## Backfill review (2026-12-25)`.
Matrix row US-075.
