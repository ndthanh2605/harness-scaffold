# US-084 Small Edges From the Backfill Review

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

tiny

## Blocked By

None (US-082, which also edits `scripts/harness-check.sh`, is already on main).

## Product Contract

Four small edges the Phase 14–15 backfill review found are closed:

- The CRLF allowlist in `tests/run.sh` exempts only a story's `<ID>-artifacts/`
  folder (the `new-story.sh` ID shape, any prefix), not any path holding
  `-artifacts/`.
- The decision-record and story-ID citation rules of `scripts/harness-check.sh`
  keep grep's exit code: when grep cannot read a file they scan (exit 2), the
  rules did not run in full, and harness-check exits `2` unless another rule found
  a violation (then `1`, as the exit-code rule says for a rung).
- `story_worktree_remove_mount_fallback` also shows the `mount` fallback letting
  `remove` proceed when every listed mount point is outside the worktree.
- `docs/HARNESS.md` (and the five `.harness/*.example` hooks next to the mapping
  line) name make's own exit `2` for a setup error and how to keep it a "could not
  run": `make -n check >/dev/null 2>&1 || exit 2` first.

## Relevant Product Docs

- `docs/ROADMAP.md` → Phase 16
- `docs/HARNESS_BACKLOG.md` → "Small Edges Left by the Phase 14–15 Backfill
  Review" (its ID-shape bullet is US-082)
- `docs/HARNESS.md` → Validation Ladder, Exit codes

## Acceptance Criteria

- AC1: `crlf_in_index` reports a CRLF file under `tools/build-artifacts/` and still
  allows `docs/stories/US-900-artifacts/` and
  `docs/stories/epics/E01-x/BUG-002-artifacts/`; this repository's own index still
  passes. Proof: case `no_committed_crlf`.
- AC2: with a shipped file grep cannot read, harness-check exits `2` and says the
  citation rules did not run in full; with a citation violation as well, it exits
  `1` and reports both. Proof: case `citation_unreadable_file` (not applicable
  where `chmod 000` leaves the file readable: Windows, root).
- AC3: when `mount` lists only mount points outside the worktree (its parent, and a
  sibling whose name starts with the worktree's), `remove` exits `0` and the
  worktree is gone. Proof: case `story_worktree_remove_mount_fallback` (last
  sub-run).
- AC4: `docs/HARNESS.md` names make's own exit `2` next to the mapping rule with the
  `make -n check` pre-check, and the five example hooks carry the same line; no
  shipped file cites a repo story ID. Proof: review, `harness-check` (citation rule).

## Design Notes

- Domain rules: an `<ID>-artifacts/` folder is `(^|/)[A-Za-z]+-[0-9]+-artifacts/`.
  `cite_grep` stores grep's output in `cite_out` and sets `cite_unrun` on exit
  `>= 2`; the four citation greps (two rules, shipped files and CLAUDE.md) use it.

## Invariants & Flex

Mark load-bearing decisions so an implementer — especially a fast/weak model in
auto-accept — knows what must not change. See `docs/HARNESS.md` →
`### Plan Deviation Protocol`.

- `[INVARIANT]` <interface/signature, data model, dependency, architecture
  constraint, or AC proof method that must not change without a ratified
  deviation>
- `[FLEX]` <internal structure / naming / decomposition the implementer may
  decide freely>

Anything not marked is treated as `[INVARIANT]` by default.

## Declared Files

The complete list of files this story may create or modify. Adding a file not
listed here is a deviation when it crosses an `[INVARIANT]` — log it in the
workpad `## Deviations`. In a harness-only repo this lists the docs, skills, and
templates the story touches; once a project adds implementation it also lists the
product source paths. One path per line inside the fence.

```files
scripts/harness-check.sh
tests/run.sh
docs/HARNESS.md
.harness/quick.example
.harness/integration.example
.harness/e2e.example
.harness/platform.example
.harness/release.example
docs/TEST_MATRIX.md
docs/stories/US-084-backfill-small-edges.md
docs/stories/US-084-backfill-small-edges.workpad.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | n/a (shell scripts) |
| Integration | `tests/run.sh` cases `no_committed_crlf`, `citation_unreadable_file`, `story_worktree_remove_mount_fallback`; `scripts/validate.sh quick` |
| E2E | n/a |
| Platform | n/a |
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

- `docs/HARNESS.md` Exit codes: a check that ran only in part exits `2` when the
  part that ran found nothing; make's own `2` is named next to the mapping rule.

## Workpad

Execution state lives in `docs/stories/US-084-backfill-small-edges.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- final `validate.sh quick` pass after Phase 16 landed (2026-12-25, Windows Git Bash): 171 passed, 4 n/a; Linux CI run 51763225930 on `main` 4093cca: 173 passed, 2 n/a (the Linux-only cases `citation_unreadable_file` and
  `story_worktree_remove_mount_fallback` ran there).
- Red-before (backfill review, workpad): at `450f864^`, `no_committed_crlf`
  failed with the old `-artifacts/` awk filter put back ("expected notes.txt
  and tools/build-artifacts/env.sh …, got: notes.txt"); in WSL Debian
  `citation_unreadable_file` failed ("expected exit 2, got 0 … harness-check
  passed"); the mount sub-run was proven by mutation (`"$real"/*` →
  `"$real"*` makes it fail). At main 4093cca: Windows 3 passed, 2 n/a; WSL all
  5 passed.
- Backfill fixes on branch `fix/phase16-backfill` (`db0db91`): an unreadable `CLAUDE.md` now
  makes harness-check exit 2 through `cite_grep`; red-before in WSL Debian with
  the old `harness-check.sh` ("expected exit 2, got 0 … harness-check passed"),
  green after. The example hooks and `docs/HARNESS.md` keep make's stderr.
