# US-102 Commits outside Declared Files fail the deviation scan

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

<!-- An auto-lane story keeps normal here: intake writes `Lane: auto` in the
     workpad Notes (docs/FEATURE_INTAKE.md → Lanes, Auto). -->

## Blocked By

None.

<!-- Optional. Stories that must be `done` on the main branch before this one
     starts, one per bullet with an optional note after the ID:
     `- US-007`, or `- E07-US-007` when the ID repeats across epics.
     `story-worktree.sh start` refuses until they are. Write None, or delete
     this section, when there are none. Keep the `## Blocked By` heading and
     its bullets outside code fences: the parser does not read a setext
     heading and treats any line opening with three backticks or `~~~` as a
     fence. -->

## Product Contract

`.harness/deviation-scan` (shipped as `.harness/deviation-scan.example`) gains a
third check over the commits of its range (`BASE..HEAD`, the base it already
computes and prints): for each non-merge commit whose subject names one or more
story IDs in its conventional scope (`type(ID): ...`, `type(ID,ID2): ...`,
`type(ID)!: ...`, an epic story as `E07-US-007`), every file the commit changed
must be

- declared in the `## Declared Files` of one of the named stories (a line, or a
  folder line ending in `/` that holds it), or
- exempt: the named story's own packet, workpad, bundle folder or
  `<ID>-artifacts/` folder, or one of the
  records and close-out files (`docs/TEST_MATRIX.md`, `docs/HARNESS_BACKLOG.md`,
  `docs/HARNESS_BACKLOG_ARCHIVE.md`, `docs/ROADMAP.md`, `docs/GARDEN_LEDGER.md`),
  set in the hook's configure block, or
- named (as a whole path) by a `### D<n>` entry under `## Deviations` of a named
  story's workpad, outside HTML comments.

Otherwise the scan prints a `FAIL` line naming the commit, the story, the file
and the fix, and exits 1. A rename counts as its new path, a delete as the
deleted path. A commit naming no story ID is skipped (on story work the commit
scope is the story ID; `harness-git-commit` says so); commits already on the
remote's default branch are not read; a named story with no packet (or several)
is reported on a `note:` line and its files are not checked; none of these
fails the scan. An epic prefix may be in either case (`e07-us-007`). When the
commits cannot be read (git log or awk fails) the scan prints a `FAIL` line and
exits 2 (could not run), never `clean.` The summary line counts the commits
left out as already on the remote, and reads `nothing checked` when that is the
whole range. IDs in `FAIL` lines are upper-cased.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → Commits Outside Declared Files Pass Without a Deviation
- `docs/HARNESS.md` → Plan Deviation Protocol (what counts as a deviation; L1)
- `.harness/README.md` → Optional: plan-deviation marker gate
- `docs/GARDEN_LEDGER.md` → row `correction-logged-as-note-not-deviation`

## Acceptance Criteria

- AC1: a story commit that changes an undeclared, non-exempt file fails the
  scan with a line naming the commit, the story ID and the file.
- AC2: the same commit passes once the story's workpad has a `### D<n>` entry
  under `## Deviations` that names the file (an entry only in the workpad's
  HTML comment template does not count; a longer path containing the name does
  not count).
- AC3: the story's own packet and workpad and the records/close-out files pass
  undeclared; a folder line `dir/` in Declared Files covers files under it.
- AC4: a commit with no story ID in its subject is skipped (a summary line
  counts the checked and skipped commits); a merge commit is not read.
- AC5: a commit naming two stories passes for a file declared in either, and
  fails for a file declared in neither; a named story with no packet is reported
  on a `note:` line without failing; a CRLF workpad and a CRLF packet of a
  named story read the same (the active story's packet stays LF: see the
  workpad, WSL fix).
- AC7 (supervise fixes): a rename passes when its new path is declared; a
  delete of an undeclared path fails; a file in `<ID>-artifacts/` passes; a
  `### D<n>` under `## Notes` does not count; `fix(e07-us-907): ...` names the
  epic story; commits on `origin/main` are left out and counted (`nothing
  checked` for a whole range on it); a failed awk or git log prints a `FAIL`
  and exits 2; the active packet in CRLF is still found on Linux.
- AC6: the existing `deviation_scan_*` cases still pass; the scan's exit codes
  are unchanged (0 clean or skipped, 1 findings, 2 nothing scanned).

## Design Notes

- Placement (decided by the agent): `.harness/deviation-scan`, not
  `scripts/harness-check.sh`. The check needs a commit range; the scan already
  computes the story's range (workpad `HEAD:` SHA, else the merge-base with the
  main branch) and runs in `quick` before a push, while harness-check reads one
  tree and runs on every commit. It is therefore opt-in (L1) like the scan's
  other checks.
- Scope (decided by the agent): every path a story commit changed, not only
  `SOURCE_RE`: Declared Files is the story's whole file list (docs too), and the
  failure this closes (a script changed for another story) is not source in a
  docs/scripts repository either.
- Files and declarations are read from the current tree: a deviation recorded
  after the commit counts. `--find-renames`: a rename counts as its new path
  only (decided by the orchestrator after supervise); a plain delete still
  needs the path declared.
- Story IDs: the scope tokens that match the story ID shape of
  `scripts/list-packets.sh` (optionally with the epic in front); other scope
  tokens (`fix(scripts):`) name no story. IDs compare case-insensitively, as
  `deviations.sh --story`. An ID with packets in several epics and none at the
  top level is ambiguous: reported, not checked.
- Process cost: one `git log` and one `awk` for the whole range; the awk reads
  the packet list, bundle documents and log from one here-string and the named
  packets/workpads with getline.

## Invariants & Flex

- `[INVARIANT]` The scan's exit codes and existing messages do not change.
- `[INVARIANT]` Proof: test case `deviation_scan_declared_files` in
  `tests/run.sh`, red at d4d17cf; every `deviation_scan_*` and `deviations_*`
  case still passes.
- `[FLEX]` Message wording, the awk's structure, the summary line.

Anything not marked is treated as `[INVARIANT]` by default.

## Declared Files

The complete list of files this story may create or modify. Adding a file not
listed here is a deviation when it crosses an `[INVARIANT]` — log it in the
workpad `## Deviations`. In a harness-only repo this lists the docs, skills, and
templates the story touches; once a project adds implementation it also lists the
product source paths. One path per line inside the fence.

```files
.harness/deviation-scan.example
.harness/README.md
docs/HARNESS.md
tests/run.sh
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/templates/story.md
.claude/skills/harness-git-commit/SKILL.md
docs/stories/US-102-declared-files-crossing-check.md
docs/stories/US-102-declared-files-crossing-check.workpad.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | n/a |
| Integration | `TESTS_ONLY="deviation_scan_declared_files <every deviation_scan_* and deviations_* case>" bash tests/run.sh` (the new case red before, green after); shellcheck on `.harness/deviation-scan.example` and `tests/run.sh`; `bash tests/script-conventions.sh`; `bash scripts/harness-check.sh` |
| E2E | Sanity: the scan run over this repository's range `bf52742..d4d17cf` |
| Platform | n/a |
| Release | `bash scripts/validate.sh quick` (run once by the orchestrator) |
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

Document any harness updates made or proposed because of this story.

## Workpad

Execution state lives in `docs/stories/US-102-declared-files-crossing-check.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- Red before: `TESTS_ONLY=deviation_scan_declared_files bash tests/run.sh` with
  the hook at d4d17cf: "expected exit 1, got 0" (the crossing passed clean).
- Green after: the same case, and all 25 `deviation_scan_*` / `deviations_*`
  cases plus `story_id_shape_one`: 26 passed, 1 n/a.
- shellcheck 0.12.0 clean on the hook and `tests/run.sh`;
  `tests/script-conventions.sh` ok; `scripts/harness-check.sh` passed.
- Sanity on this repository: clean over bf52742..d4d17cf (5 story commits);
  a984fcc fails as the backlog item describes once its ratified deviation is
  blanked out; whole history: one finding (81862fe, US-014, `.gitignore`),
  matched by an independent recount. Details in the workpad Notes.

Optional: when text cannot carry the proof (a visual or device check), keep the
files in a `US-102-artifacts/` folder next to this story and link them by
relative path. For a repo with a UI, copy `docs/templates/feature-map.md` to
`docs/product/features/` to record how to drive each feature.
- Independent `harness-supervise`: not clean three times (9ab4caf: renames, artifacts, fail-open, upstream commits, lower-case epics; 496fd19: silent pass when every commit is on the remote, exit 1 for could-not-run; 5c593a9: exit 2 hid real findings); fixed in 496fd19, bea8ee6 (Linux CRLF step), 5c593a9 and 5d2a98f (orchestrator, red before: "expected exit 1, got 2"). Subject-based attribution and rename-as-new-path were decided by the orchestrator. `human_review → merging` approved by the orchestrator under the user's go-ahead.
- Orchestrator final pass: Git Bash `validate.sh quick` on 5c593a9: 199 passed, 5 n/a, shellcheck clean; `bash scripts/wsl-gate.sh quick` on 5d2a98f: 192 passed, 12 n/a; pushed bf52742..5d2a98f; Linux CI run 51922853916: 202 passed, 2 n/a.
