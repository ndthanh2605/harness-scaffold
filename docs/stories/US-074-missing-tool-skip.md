# US-074 A Missing Tool Means `skip:`

## Status

human_review

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None

## Product Contract

One rule for a missing tool, stated once in `docs/HARNESS.md` → Validation Ladder,
**Exit codes**: a check whose tool is not installed prints `skip: <reason>` and the
missing tool alone never makes the exit code non-zero. Exit `2` ("could not run")
stays for anything else that stops a script or hook: bad usage, a repository it
cannot enter, a rung with no hook or a non-executable one, an unedited
`.harness/*.example` ("not configured"), a scan with nothing to scan. A hook that
wraps a tool exiting `2` on findings (GNU make, diff, grep) maps that `2` to `1`.
Human decision 2026-12-25 (L3), recorded in the backlog item's Status line.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → "Rung Hooks and Shipped Scripts Disagree on the Exit-2 Contract"
- `docs/HARNESS.md` → `## Validation Ladder`, **Exit codes**
- `.harness/README.md` → "How it works"
- `docs/ROADMAP.md` → Phase 14
- Shaped by `docs/stories/US-069-skip-reason.md` and `docs/stories/US-071-could-not-run-exit-code.md`

## Acceptance Criteria

- AC1: `docs/HARNESS.md` states the rule once (missing tool → `skip:`, exit 2 for
  everything else that stops a run, map a wrapped tool's 2 to 1); the contract list
  names `harness-doctor.sh`, rung hooks and `.harness/deviation-scan`, and says
  `deviations.sh` exits only 0 or 2. `.harness/README.md` and the `scripts/validate.sh`
  header link to it instead of restating "2 when a tool is missing".
- AC2: Every unedited `.harness/{quick,integration,e2e,platform,release}.example`
  installed as the hook exits 2 ("not configured"), so `validate.sh <rung>` exits 2
  with "could not run (hook exit 2)", the same as an absent hook. Each example's
  header points to the rule and shows the `make check || { rc=$?; ... }` mapping;
  `quick.example` shows the `if command -v ...; else echo "skip: ..."; fi` pattern.
- AC3: `.harness/deviation-scan.example` exits 2 whenever nothing could be scanned
  (bad `STORY_DIR`, no packet for the branch, ambiguous id, several `in_progress`
  stories, bad `DEVIATION_MAIN`, no diff base), still exits 1 on findings and 0 when
  clean or skipped; without `git` on `PATH` it prints
  `skip: deviation-scan: git is not installed ...` and exits 0.
- AC4: `tests/run.sh` has `validate_unedited_examples`, `validate_hook_maps_tool_exit2`
  and `deviation_scan_without_git`; the existing deviation-scan cases expect 2 where
  nothing was scanned; each new case fails on `main`'s code (red-before) and passes
  after. `docs/TEST_MATRIX.md` has a row.

## Design Notes

- "Not configured" (an unedited example) is "could not run", not a finding: it
  matches `validate.sh`'s absent hook, which already exits 2.
- A deviation scan with nothing to scan checked nothing, so it is 2, not 1. The
  `— skip.` exits (no `docs/stories`, no in_progress story, branch without an id)
  stay 0: they are "nothing to do", not "could not run".
- `validate.sh` behaviour is unchanged; only its header comment and the "could not
  run" fix hint (no longer suggesting a missing tool) change.
- Out of scope: `harness-check.sh`, `secret-scan.sh`, `commit-lint.sh`,
  `harness-doctor.sh` need no tool that can be missing in the sense of this rule;
  their codes are unchanged.

## Invariants & Flex

- `[INVARIANT]` Exit 1 still means "found problems" everywhere; exit 0 unchanged.
- `[INVARIANT]` `validate.sh` still reads a hook's 2, 126 and 127 as "could not run".
- `[INVARIANT]` `.harness/deviation-scan.example` changes are limited to exit codes,
  its header and one `git` check (US-075 rebases over the same file).
- `[FLEX]` Wording of the rule and of the example comments.

## Declared Files

```files
docs/stories/US-074-missing-tool-skip.md
docs/stories/US-074-missing-tool-skip.workpad.md
docs/HARNESS.md
.harness/README.md
.harness/quick.example
.harness/integration.example
.harness/e2e.example
.harness/platform.example
.harness/release.example
.harness/deviation-scan.example
scripts/validate.sh
tests/run.sh
docs/TEST_MATRIX.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | `validate_unedited_examples`, `validate_hook_maps_tool_exit2`, `deviation_scan_without_git`, the updated deviation-scan cases; red-before on `main`'s scripts |
| Integration | `harness-check` green on this repo's packets |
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

The missing-tool rule and the exit-2 mapping for wrapped tools are now in
`docs/HARNESS.md` → Validation Ladder, **Exit codes**; closes the backlog item
"Rung Hooks and Shipped Scripts Disagree on the Exit-2 Contract" and ledger rows
`missing-tool-contract-conflict`, `hook-tool-exit2-read-as-could-not-run` once landed.

## Workpad

Execution state lives in `docs/stories/US-074-missing-tool-skip.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

2026-12-25, Windows (Git Bash). Nothing was run here (the orchestrator asked for
maximum speed); every check, including the red-before runs, is deferred to the
orchestrator's final pass:
`TESTS_JOBS=1 TESTS_ONLY="validate_unedited_examples validate_hook_maps_tool_exit2 deviation_scan_without_git deviation_scan_rare_messages deviation_scan_main_workpad_base deviation_scan_fallback_base deviation_scan_epic_branch deviation_scan_top_level_shared_id story_worktree_scan_parallel validate_could_not_run_exit_code" bash tests/run.sh`,
the same three new cases against `main`'s `.harness/*.example` and
`scripts/validate.sh` (expected red), shellcheck on the changed shell files,
`bash scripts/harness-check.sh` and a full `bash tests/run.sh` (message trace).
Matrix row US-074.
