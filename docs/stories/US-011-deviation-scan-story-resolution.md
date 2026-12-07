# US-011 Deviation Scan Story Resolution

## Status

done

<!-- State machine: see docs/HARNESS.md → ### State Machine (stories push to
     main directly; no PR gate). -->

## Lane

normal

## Product Contract

The opt-in L1 hook `.harness/deviation-scan.example` must check the story
that is actually being worked on, in the push-to-main workflow the harness
documents (US-006). Today it is green while checking nothing:

1. Off a `story/*` branch it skips, and every story now runs on `main`.
2. On a `story/*` branch, `id="${id%%-*}"` cuts `US-010-harness-gardener`
   to `US`, so `STORY_DIR` becomes `docs/stories` and the Declared Files
   check pools every story's `files` fence.
3. On `main` after a push, `merge-base HEAD origin/main` is `HEAD`, so the
   diff is empty even when the story resolves.
4. `MARKER_RE` matches the `US-XXX` placeholder, which teaches agents to
   ignore findings.

Closes backlog items "deviation-scan Is a No-Op in the Push-to-Main
Workflow" and "deviation-scan MARKER_RE Matches the US-XXX Placeholder".

## Relevant Product Docs

- `docs/HARNESS.md` — Plan Deviation Protocol, Enforcement (L1), State Machine.
- `.harness/README.md` — optional plan-deviation marker gate.
- `docs/ROADMAP.md` — Phase 1.

## Acceptance Criteria

- AC1: On `main`, with exactly one packet whose `## Status` is
  `in_progress`, the scan resolves that packet. Committing `src/a.py`
  containing `# HACK: workaround` after the workpad's recorded sync SHA
  makes the scan exit 1 with a marker finding AND an undeclared-file
  finding, even after that commit is pushed (base = workpad sync SHA).
- AC2: On a `story/US-010-<slug>` branch the scan resolves the US-010
  packet only (its `.md` file, not `docs/stories`), by exact id prefix
  `US-010-`, never a substring.
- AC3: With no `in_progress` packet (and no `story/*` branch) the scan
  prints a line containing `skip` and exits 0. With two or more
  `in_progress` packets it names them and exits 1.
- AC4: A line containing `US-XXX` produces no marker finding; a line
  containing a bare `XXX` workaround marker still does.
- AC5: `.harness/README.md` describes how the active story and the diff
  base are resolved.

## Design Notes

- Packet discovery mirrors `scripts/harness-check.sh`: normal `US-*.md`
  (not `*.workpad.md`) at `docs/stories/` root and directly inside
  `docs/stories/epics/E[0-9][0-9]-*`; high-risk `execplan.md` in a bundle
  directory. Status is the first non-empty line after `## Status`.
- The hook keeps a list of packet files (`PACKET_FILES`) instead of a
  directory: a normal packet is one file; a high-risk bundle is its
  directory's `*.md`. The `STORY_DIR` override is kept and means "every
  `*.md` in this directory".
- Diff base, in order: `DEVIATION_BASE` override; on a `story/*` branch the
  merge-base with main; otherwise the first `HEAD: <sha>` recorded in the
  packet's workpad (normal `<packet>.workpad.md`, high-risk
  `<dir>/workpad.md`); else the merge-base with main.
- `MARKER_RE`: `XXX` becomes `(^|[^-A-Za-z])XXX([^A-Za-z]|$)`.

## Invariants & Flex

- `[INVARIANT]` The hook stays opt-in, language-agnostic bash, and keeps its
  two checks (markers on added lines; new source files not declared) and
  the `DEVIATION:` annotation escape.
- `[INVARIANT]` The `STORY_DIR` and `DEVIATION_BASE` overrides keep working.
- `[INVARIANT]` No new shipped file; the install manifest is unchanged.
- `[INVARIANT]` AC proof method: shell fixtures in a temp clone.
- `[FLEX]` Helper names, message wording, and the internal resolution code.

## Declared Files

```files
.harness/deviation-scan.example
.harness/README.md
docs/stories/US-011-deviation-scan-story-resolution.md
docs/stories/US-011-deviation-scan-story-resolution.workpad.md
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/GARDEN_LEDGER.md
docs/ROADMAP.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | — |
| Integration | — |
| E2E | — |
| Platform | Shell fixtures in a temp clone: AC1 main + `# HACK` commit (rc 1, two findings, also after advancing `origin/main`); AC2 `story/US-010-*` branch resolves the US-010 packet; AC3 no `in_progress` → `skip` rc 0, two `in_progress` → rc 1; AC4 `US-XXX` line no finding, bare `XXX` finding; `bash scripts/validate.sh quick` green. |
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

- `.harness/deviation-scan.example` resolves the active story in the
  push-to-main workflow; ledger `l1-scan-noop-on-main` → `promoted-L1`.
- Backlog: "deviation-scan Does Not Scan Untracked Files for Markers"
  (supervise finding 3).

## Workpad

Execution state lives in
`docs/stories/US-011-deviation-scan-story-resolution.workpad.md`.

## Evidence

- Commit `b299aef` (hook, README, ledger, backlog, matrix, packet), then the
  supervise-fix commit that follows it.
- Temp-clone fixtures, before the fix: every `main` case printed `no story
  packet for this branch — skipping.` rc 0; `story/US-010-*` resolved
  `docs/stories`.
- After the fix: AC1 rc 1 with marker + undeclared findings, unchanged after
  advancing `origin/main` (base = workpad SHA `51833d9`); AC2 resolves
  `docs/stories/US-010-harness-gardener.md`; AC3 none → `skip` rc 0, two →
  listed rc 1; AC4 `US-XXX` no finding, `# XXX broken` finding; AC5
  `.harness/README.md` "How it picks what to check".
- Supervise findings fixed: duplicate id on a story branch → listed rc 1
  (was silent rc 141); no `docs/stories` → `skip` rc 0 (was silent rc 1);
  base equal to HEAD → printed warning. Finding 3 (untracked files not
  marker-scanned, pre-existing) filed in `docs/HARNESS_BACKLOG.md`.
- Dogfood on this repo: resolves US-011, base `51833d9`, clean.
  `bash scripts/validate.sh quick` green (11 packets).
- Pushed: `51833d9..1f6d379` on 2026-12-07 (human approved in chat).
