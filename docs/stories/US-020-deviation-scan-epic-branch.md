# US-020 Deviation Scan Epic Branch

## Status

done

<!-- State machine — transition only when the gate is fully met:
  todo         → in_progress  : agent creates US-020.workpad.md from template, runs pull skill, begins implementation
  in_progress  → human_review : workpad checked, validation green, deviations recorded + ratified, PR linked, no uncommitted changes
  human_review → merging      : human approves PR
  human_review → rework       : human posts actionable feedback
  rework       → in_progress  : agent resets workpad, re-implements
  merging      → done         : PR merged, test matrix updated, Evidence complete
  any          → blocked      : external blocker documented, human action needed
-->

## Lane

normal

## Product Contract

A consumer whose epics each restart story ids at `US-001` can still name a
story branch the scan resolves. `.harness/deviation-scan.example` accepts an
epic-qualified branch `story/<epic>-<ID>-<slug>` (for example
`story/E07-US-007-login`) and resolves the one packet whose id is `<ID>` inside
`docs/stories/epics/<epic>-*/`. The canonical story id stays `US-NNN`; the epic
prefix is a branch-name qualifier only (human decision 2026-12-12, option (b)
of the backlog item "Story IDs Are Unique Only Within an Epic").

## Relevant Product Docs

- `.harness/README.md` (deviation-scan section)
- `docs/HARNESS_BACKLOG.md` → "Story IDs Are Unique Only Within an Epic"

## Acceptance Criteria

- AC1: On `story/E07-US-007-x`, with `US-007` packets in epics `E02` and `E07`,
  the scan resolves the `E07` packet (normal packet or high-risk bundle) and
  reports its findings. Before this story the branch printed `has no story id
  — skip` and exited 0.
- AC2: On `story/E09-US-007-x` with no `US-007` packet in an `E09-*` epic, the
  scan exits 1 and says no packet matches that epic and id.
- AC3: On an unqualified `story/US-007-x` with several `US-007` packets, the
  scan still exits 1, and its message names the epic-qualified branch form as
  the fix. An unqualified branch with one matching packet resolves as before.
- AC4: The epic prefix matches the folder prefix exactly (`E07` matches
  `epics/E07-auth/`, not `epics/E7-auth/` or `epics/E070-x/`).

## Design Notes

- Branch parse: if `${branch#story/}` matches `^E[0-9]+-[A-Za-z]+-[0-9]+`, the
  first field is the epic and the id follows; otherwise the id parse is
  unchanged.
- A packet's epic is the `E<digits>` before the first `-` of its
  `docs/stories/epics/<folder>` segment; root packets have none.

## Invariants & Flex

- `[INVARIANT]` Canonical story id stays `US-NNN`; `scripts/new-story.sh`,
  packet file names and `harness-check.sh` are unchanged.
- `[INVARIANT]` Unqualified `story/<ID>-<slug>` branches and the push-to-main
  (single `in_progress`) resolution behave as before, except for the wording
  of the several-packets message.
- `[INVARIANT]` AC proof is a committed `tests/run.sh` case, red on the hook
  before this story.
- `[FLEX]` Helper names and the exact message wording.

## Declared Files

```files
.harness/deviation-scan.example
.harness/README.md
tests/run.sh
docs/stories/US-020-deviation-scan-epic-branch.md
docs/stories/US-020-deviation-scan-epic-branch.workpad.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/ROADMAP.md
docs/TEST_MATRIX.md
docs/GARDEN_LEDGER.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | `TESTS_ONLY=deviation_scan_epic_branch bash tests/run.sh`: green on the new hook, red on the hook at `2a9c0e6` |
| Integration | `bash scripts/validate.sh quick` green with `ok: shellcheck` |
| E2E | n/a |
| Platform | CI `quick.yml` (ubuntu-latest) green on the pushed commit |
| Release | n/a |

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

Closes backlog item "Story IDs Are Unique Only Within an Epic" with option (b).

## Workpad

Execution state lives in `docs/stories/US-020-deviation-scan-epic-branch.workpad.md`.

## Evidence

- Red: `case_deviation_scan_epic_branch` on the hook at `2a9c0e6` → `has no story id — skip` rc 0; green after. A prefix epic-match mutation (`== "$epic"*`) fails it.
- `bash scripts/validate.sh quick`: 36/36 cases, `ok: shellcheck`. CI `quick.yml` green: runs 48966787635 (`632a22d`), 48967683538 (`3236bef`).
- harness-supervise (fresh agent) on `2a9c0e6..632a22d`: no defects; two notes applied in `3236bef`.
- Human approved 2026-12-12 (review in chat).
- Pushed: `2a9c0e6..3236bef` to origin/main on 2026-12-12; the close-out commit follows.
