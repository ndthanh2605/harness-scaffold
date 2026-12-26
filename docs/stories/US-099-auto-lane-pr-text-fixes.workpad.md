# US-099 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-099-auto-lane-pr-text-fixes.md. -->

**Environment:** `windows:F:/Projects/harness-scaffold.worktrees/US-099@6ec8146`

## Plan

- [x] 1 Auto lane text: git-push step 5, FEATURE_INTAKE Auto list (one list),
  HARNESS checks 1/2/4/5 + records-commit order + PR-mode merge wording,
  ADOPTION and GLOSSARY point at FEATURE_INTAKE, gardener fresh subagent,
  supervise wording, intake writes `Lane: auto`, template comment.
- [x] 2 PR mode: close-out first then supervise then push (git-push, HARNESS
  table, ADOPTION); OPEN-state check before reusing a PR; fetch before merge.
- [x] 3 Push gate: equivalent-gate rule in git-push step 2; ROADMAP Resume
  Checklist step 1; `scripts/wsl-gate.sh` comment.
- [x] 4 Intake budget: new `references/open-decisions.md`, manifest line,
  pointers for the scaffolding rule and Step 7.

## Acceptance Criteria

- [x] AC1 auto lane
- [x] AC2 PR mode
- [x] AC3 push gate
- [x] AC4 intake budget (184 lines)

## Validation

- [x] `bash scripts/harness-check.sh` — passed, 98 packets, no warn.
- [x] `TESTS_ONLY="manifest_local_only_and_missing manifest_skill_file_missing manifest_script_not_shipped seed_list_matches_manifest crlf_manifest_and_packet install_fresh_and_idempotent doctor_clean_install doctor_lists_problems doctor_drift_from_source new_story_paths" bash tests/run.sh` — 10/10 passed.

## Deviations

None.

## Notes

- 2026-12-26: todo → in_progress. Worktree
  `F:/Projects/harness-scaffold.worktrees/US-099` on branch
  `US-099-auto-lane-pr-text-fixes` from main 6ec8146 (branch name given by the
  orchestrator). HEAD: 6ec8146. Scope and every decision below were set by the
  orchestrator under the user's go-ahead; each makes a gate stricter.
- Decision (item 5, lane persistence): the packet's `## Lane` stays `normal`;
  intake writes `Lane: auto` in the workpad Notes. Reason: the Auto conditions
  require an existing normal-lane packet, and the packet is the human-approved
  contract, so an agent must not relabel it. `docs/templates/story.md` (shipped)
  keeps `tiny | normal | high-risk` and gains a comment; `harness-check.sh`
  does not parse `## Lane`, so nothing else needs to match.
- Decision (item 2): FEATURE_INTAKE → Lanes, Auto is the single list of entry
  conditions; HARNESS check 1, ADOPTION and GLOSSARY point at it.
- Decision (item 7/HARNESS): "Branch protection alone never merges: a human
  does, or an auto-merge or merge queue a human set up".
- Decision (item 9): in PR mode with the auto lane, the order is close-out
  commit, supervise, the other auto checks, the records commit (last), push and
  open the PR.
- Decision (item 12): ROADMAP Resume Checklist step 1 already names phase
  close and CI for the full rung; one sentence added that those runs also cover
  any check the WSL run skips, so it meets the new rule explicitly.
- Item 14: manifest parity is enforced by `harness-check.sh` (install manifest
  drift, L0), so no `tests/run.sh` edit was needed.
- 2026-12-26: in_progress → human_review. harness-supervise not run by this
  agent (orchestrator's final pass); Evidence filled.

## Confusions

- The task names the branch `US-099-auto-lane-pr-text-fixes`, not the
  `story/<ID>-<slug>` shape the state machine names; used as given.

## Supervise (2026-12-26)

Independent `harness-supervise` (fresh subagent) on 0443bf5: not clean. Declared
Files match (16 of 16); harness-check passed with no warn; doctor, install and
seed cases passed. It ran the missing cold start itself in a throwaway clone:
the fresh agent got the entry list, lane record, PR-mode order, who merges and
fetch-then-merge right. Findings and the orchestrator's answers (under the
user's go-ahead to settle decisions):
- Defect: PR Mode step 5 opened a new pull request after one the human closed,
  against step 7. Fixed in the follow-up commit: a CLOSED pull request stops and
  asks the human.
- L3, widened auto entry conditions: kept, decided by the orchestrator. It only
  narrows the lane the human approved on 2026-12-26.
- L3, the records commit's Declared Files exemption: kept, decided by the
  orchestrator (without it any ledger row ends the lane); now also named in the
  Plan Deviation Protocol list in docs/HARNESS.md.
- Nits fixed: check 3 names the commit before the records commit; supervise
  Inputs mention the PR-mode `done` packet. Nits left: wsl-gate.sh header
  wording, the scaffolding pointer dropping "platform shells", the US-096
  matrix row's history wording.
