# US-077 Committed CRLF Files Fail the Quick Rung

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None.

## Product Contract

A file edited with Python text-mode writes on Windows was committed with CRLF three
times (ledger `crlf-committed-from-windows-edit`, US-029 twice, US-062 in `bf18a28`);
nothing failed, as `harness-check.sh` reads CRLF on purpose. After this story the
quick rung fails when a file this repository tracks holds CRLF in the index, and
`.gitattributes` stores `docs/**/*.md` with LF whatever the editor wrote. Backlog:
"Committed CRLF Files Are Not Caught".

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` ("Committed CRLF Files Are Not Caught")
- `docs/GARDEN_LEDGER.md` (`crlf-committed-from-windows-edit`)

## Acceptance Criteria

- AC1: `tests/run.sh` case `no_committed_crlf` fails, naming the files, when
  `git ls-files --eol` shows `i/crlf` or `i/mixed` for a tracked path of this
  repository outside a story's `<ID>-artifacts/` folder (captured output kept byte
  for byte). The quick rung runs the suite, so the rung fails.
- AC2: the repo-local part of `.gitattributes` (outside the HARNESS markers) has
  `/docs/**/*.md text eol=lf`; the case proves in a fixture that a CRLF
  `docs/a/b.md` is stored with LF while a CRLF `notes.txt` is reported and an
  artifacts capture is not.
- AC3: no tracked file outside the allowlist has CRLF today, so the case passes on
  this tree.

## Design Notes

- The check lives in `tests/run.sh` as a case, not in `.harness/quick`: a case can
  prove its detector on a fixture, and the file list other stories edit in parallel
  (`harness-check.sh`, `.harness/quick`) stays untouched.
- `i/mixed` is caught as well as `i/crlf`: a mixed file holds CRLF too.
- At the start of the story `git ls-files --eol` showed no `i/crlf`; the only
  `i/mixed` files are two US-055 run captures under `US-055-artifacts/runs/`,
  hence the artifacts allowlist instead of a normalization.

## Invariants & Flex

- `[INVARIANT]` The HARNESS-managed block of `.gitattributes` is not changed.
- `[INVARIANT]` No shipped script changes.
- `[FLEX]` The allowlist's shape.

## Declared Files

```files
.gitattributes
tests/run.sh
docs/stories/US-077-crlf-quick-check.md
docs/stories/US-077-crlf-quick-check.workpad.md
docs/TEST_MATRIX.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | n/a |
| Integration | `no_committed_crlf` passes on the tree and its fixture shows detection, the docs rule and the allowlist |
| E2E | `bash scripts/validate.sh quick` |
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

- Made: committed CRLF fails the quick rung; `docs/**/*.md` is stored with LF.
- Learned: two US-055 run captures hold mixed endings on purpose; captured output
  needs an allowlist, not a normalization.
- Proposed: none.

## Workpad

Execution state lives in `docs/stories/US-077-crlf-quick-check.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- Case `no_committed_crlf` written in `tests/run.sh` and listed in `ALL_CASES`;
  not run in the authoring session (speed mode). Red-before (post-landing review):
  it fails on the parent's `.gitattributes` and passes on `main`. Details:
  `docs/stories/US-077-crlf-quick-check.workpad.md` → `## Backfill review (2026-12-25)`.
- `git ls-files --eol` at the start: no `i/crlf`; `i/mixed` only in
  `docs/stories/US-055-artifacts/runs/Q2-nohook.json` and `Q4-nohook.json`.
