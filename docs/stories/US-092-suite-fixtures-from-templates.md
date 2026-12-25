# US-092 Suite Fixtures From Templates

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None.

## Product Contract

`scripts/validate.sh quick` on Windows Git Bash is the gate the human wants at
2m00s (Phase 20, `docs/ROADMAP.md`). This story cuts the processes, and the
Windows file writes, that `tests/run.sh` itself spends in its setup, its shared
helpers and fixture builders, its message trace and `trace_check_fails`, with no
proof dropped and every case still independent of every other.

## Relevant Product Docs

- `docs/ROADMAP.md` → Phase 20
- `tests/run.sh` header (usage) and `docs/TEST_MATRIX.md` (unchanged: no case added)

## Acceptance Criteria

- AC1 The process creations of a full `bash tests/run.sh` drop, measured in WSL
  with strace (forks and execs, whole run, before and after on the same base),
  and the cut is attributed to the setup, the helpers, the message trace and
  `trace_check_fails`.
- AC2 No proof is dropped: every assertion of every case stays; the message
  trace prints byte-identical output to the old one on the same traces;
  `trace_check_fails` still proves both nested-run facts (a traced run of one
  case fails on each kind of broken list; an untraced run of one case passes
  with no trace line).
- AC3 Cases stay independent: each fixture is a fresh copy, no case writes to a
  shared template.
- AC4 Full suite green in WSL; `shellcheck` and `tests/script-conventions.sh`
  clean on Git Bash; `scripts/harness-check.sh` passes.

## Design Notes

- Setup: the packets (`docs/stories/US-*`, `docs/handoff/`) are left out of the
  tar copy instead of copied and deleted; `$BASE` itself becomes the fixture
  template (it gets the empty repo's `.git`), so one copy of the tree goes;
  `git config` becomes a line appended to `.git/config`; no `( cd )`, no
  `$(cd && pwd)`, `compgen -b` and `declare -F` through a file. A run of one case
  builds the empty-repo and fixture templates only when its case asks for one.
- Message trace: one `grep -rhaoE` restricted to the message functions, read
  straight from the trace files, replaces `cat | grep | sed | sort -u` over every
  traced line; an unprinted message's text is trimmed and cut with builtins
  (`cut140`), not `$(sed | cut)`; the definition filter is a bash match, not a
  second grep.
- `trace_check_fails`: both nested runs run one case added to the copy by the
  existing `sed`, `trace_probe`, which runs `new-story.sh US960 demo` from
  `$BASE` (refused before any file is read) and expects the listed message.
- Fixtures: `mk_scan_repo` and `mk_evidence_repo` get US-085 templates (built
  in the background, copied with one `cp`); `receive.autogc=false` in the
  suite's git config environment stops receive-pack starting `git maintenance`
  on every push.
- Small: `slim_manifest` without `cat`, `tree_sums` without its own `( )`, one
  `mkdir`/`rm` per group in `harness_check_skill_frontmatter`.

## Invariants & Flex

Mark load-bearing decisions so an implementer — especially a fast/weak model in
auto-accept — knows what must not change. See `docs/HARNESS.md` →
`### Plan Deviation Protocol`.

- `[INVARIANT]` Every case's assertions; the interface of helpers that
  US-091/US-093 cases call (`new_repo`, `new_fixture`, `mk_wt_repo`,
  `mk_started_repo`, `push_packet`, `gcommit`, `mk_installed_repo`,
  `mk_update_repos`, `mk_scan_repo`, `mk_evidence_repo`, `tree_sums`); the
  bodies of `story_worktree_*`, `scout_*` and `install_*` cases.
- `[INVARIANT]` The message trace's output for the same traces.
- `[FLEX]` How templates are built and copied; which case the nested runs use.

Anything not marked is treated as `[INVARIANT]` by default.

## Declared Files

The complete list of files this story may create or modify. Adding a file not
listed here is a deviation when it crosses an `[INVARIANT]` — log it in the
workpad `## Deviations`. In a harness-only repo this lists the docs, skills, and
templates the story touches; once a project adds implementation it also lists the
product source paths. One path per line inside the fence.

```files
tests/run.sh
docs/stories/US-092-suite-fixtures-from-templates.md
docs/stories/US-092-suite-fixtures-from-templates.workpad.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | `bash tests/run.sh` (full, WSL) and targeted `TESTS_ONLY` runs |
| Integration | old-vs-new message trace output on the same cases; old-vs-new fired-key set on one saved full trace |
| E2E | n/a |
| Platform | WSL strace process counts before/after; Git Bash `shellcheck`, `tests/script-conventions.sh`, `scripts/harness-check.sh`; the Git Bash quick timing is the orchestrator's |
| Release | n/a |
| Model/Property | Optional unless the story owns a state machine, protocol, or invariant that example tests cannot cover: a property test or a model check (TLA+, Lean) |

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

None.

## Workpad

Execution state lives in `docs/stories/US-092-suite-fixtures-from-templates.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

WSL strace of a full `bash tests/run.sh`, main 176ec85 vs this branch: 9,608 -> 8,950 process creations, 8,790 -> 8,352 execs, 0 `git maintenance` launches (was 19); suite 167 passed, 12 n/a both. Message trace phase in WSL ~4 s -> ~0.5 s. Details and old-vs-new comparisons: workpad `## Validation`.

Git Bash `validate.sh quick` on a039c5c (orchestrator, 2026-12-26, all three Phase 20 stories landed): exit 0, 226 s wall (269 s after Phase 19, 394 s before it), 175 passed / 4 n/a, System handles +17,876.

Optional: when text cannot carry the proof (a visual or device check), keep the
files in a `US-092-artifacts/` folder next to this story and link them by
relative path. For a repo with a UI, copy `docs/templates/feature-map.md` to
`docs/product/features/` to record how to drive each feature.
