# US-099 Fix The Auto-Lane, PR-Mode And Push-Gate Text Defects

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal (docs and skill text; every change makes a gate stricter, none relaxes
review; decided by the orchestrator under the user's go-ahead 2026-12-26)

## Blocked By

None.

## Product Contract

The Phase 21 backfill found text defects in the auto lane (US-097), PR mode
(US-096) and the push-gate sentence (US-094). This story fixes the text so the
shipped docs and skills agree with each other and no gate is weaker than
intended. No script behaviour changes; the only script edits are one install
manifest line and one comment.

## Relevant Product Docs

- `docs/HARNESS.md` → `### State Machine` (Git mode table, **Auto lane**)
- `docs/FEATURE_INTAKE.md` → Lanes, Auto
- `docs/ADOPTION.md` → Optional: PR Mode, Optional: Auto Lane
- `docs/ROADMAP.md` → Resume Checklist step 1

## Acceptance Criteria

- AC1 (auto lane): `harness-git-push` step 5 allows a story-branch push after
  the auto-lane checks stood in for approval; the FEATURE_INTAKE Auto list also
  excludes `.claude/skills/`, gate and rung scripts, `docs/HARNESS.md`,
  `docs/FEATURE_INTAKE.md` and CI config, and is the one list (ADOPTION and
  GLOSSARY point at it); HARNESS check 1 rechecks no L3 category and that list;
  check 2 requires the scan not to print `skip` and reads "no new source file
  outside Declared Files"; check 4 reads "every item under Needs your decision
  reads none" (also in supervise); check 5 runs the gardener in a fresh
  subagent that classifies nits (also in the gardener skill); the records
  commit comes last and touches only the workpad and `docs/GARDEN_LEDGER.md`;
  intake writes `Lane: auto` in the workpad Notes; ADOPTION says branch
  protection never merges, auto-merge or a merge queue does, the agent may not
  enable auto-merge, and in PR mode the lane only adds the reports.
- AC2 (PR mode): the close-out commit comes first, then `harness-supervise`,
  then the push that opens the pull request, in `harness-git-push` PR Mode,
  the HARNESS Git mode table and ADOPTION; step 5 opens a new pull request
  unless one is OPEN; step 6 fetches before merging the newer main branch.
- AC3 (push gate): a faster equivalent counts only if it skips no check the
  quick rung runs, or the instructions name where skipped checks run, and the
  instructions name where the full rung runs; ROADMAP Resume Checklist step 1
  names where the WSL skips run; the `scripts/wsl-gate.sh` header comment
  matches.
- AC4 (budget): `harness-intake/SKILL.md` is at most 200 lines with no rule
  lost: the open-decisions round and the PR-mode ID paragraph move to
  `references/open-decisions.md` (in the install manifest), the scaffolding
  rule and the Step 7 supervise paragraph become pointers.

## Design Notes

- Lane persistence: the packet's `## Lane` stays `normal`, because the Auto
  conditions require an existing normal-lane packet and the packet is the
  human-approved contract; `Lane: auto` lives in the workpad Notes. The story
  template's lane line is unchanged and gains a comment saying so.
  `harness-check.sh` does not parse `## Lane`, so nothing else must follow.
- The new reference file is enforced by the existing manifest drift check in
  `harness-check.sh`; no test edit is needed.

## Invariants & Flex

- `[INVARIANT]` No script behaviour changes; `scripts/wsl-gate.sh` comment
  only; `scripts/install-harness.sh` one manifest line only.
- `[INVARIANT]` Shipped text cites no US-number, ledger id or ROADMAP.
- `[FLEX]` Wording and placement inside each named section.

## Declared Files

```files
.claude/skills/harness-intake/SKILL.md
.claude/skills/harness-intake/references/open-decisions.md
.claude/skills/harness-git-push/SKILL.md
.claude/skills/harness-supervise/SKILL.md
.claude/skills/harness-gardener/SKILL.md
docs/HARNESS.md
docs/FEATURE_INTAKE.md
docs/ADOPTION.md
docs/GLOSSARY.md
docs/templates/story.md
docs/ROADMAP.md
docs/TEST_MATRIX.md
scripts/install-harness.sh
scripts/wsl-gate.sh
docs/stories/US-099-auto-lane-pr-text-fixes.md
docs/stories/US-099-auto-lane-pr-text-fixes.workpad.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | n/a (text) |
| Integration | `bash scripts/harness-check.sh` passes with no warn (skill budget, manifest drift); targeted `tests/run.sh` manifest, install and doctor cases |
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

Shipped auto-lane, PR-mode and push-gate text tightened (see AC1-AC3);
`harness-intake` back under its 200-line budget with a new
`references/open-decisions.md`.

## Workpad

Execution state lives in `docs/stories/US-099-auto-lane-pr-text-fixes.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- `bash scripts/harness-check.sh` in the worktree: "ok: harness-check passed —
  98 story packet(s) validated, no violations", no warn
  (`harness-intake/SKILL.md` now 184 lines, was 214).
- `TESTS_ONLY="manifest_local_only_and_missing manifest_skill_file_missing
  manifest_script_not_shipped seed_list_matches_manifest
  crlf_manifest_and_packet install_fresh_and_idempotent doctor_clean_install
  doctor_lists_problems doctor_drift_from_source new_story_paths"
  bash tests/run.sh`: all 10 case(s) passed (24 s, Git Bash).
- Shipped-text scan: no added line in the shipped files cites a US-number,
  ledger id or ROADMAP; all touched files are LF.
- Independent `harness-supervise` on 0443bf5: not clean (a closed pull request was reopened); fixed in 77a210e, with the two L3 items decided by the orchestrator (workpad `## Supervise`); the supervisor's cold start in a throwaway clone found the main steps right. `human_review → merging` approved by the orchestrator under the user's go-ahead. Push: 6ec8146..b8b7bb4.
- Orchestrator final pass: Git Bash `validate.sh quick` on 1f586a6 (US-098 first commit, US-099 and the records): 190 passed, 5 n/a; `bash scripts/wsl-gate.sh` on b8b7bb4: 184 passed, 12 n/a; pushed 6ec8146..b8b7bb4; Linux CI run 51903498502: 194 passed, 2 n/a.
