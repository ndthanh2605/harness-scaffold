# US-066 Replay Results

Date: 2026-12-25. Model: Opus, one fresh general-purpose agent per run, each
given only the task and one throwaway directory under the session scratchpad.
One run per task (speed mode, decided by the orchestrator's go-ahead).

## Setup

- Harness copy `hs`: `git archive` of `git stash create` on the story branch
  (`main` 0528399 plus the three new skill sentences), with the backlog item
  "Intake Gaps Seen in the US-051 Cold Starts" and the ROADMAP US-066 line
  removed. Not fully blind: the US-051 packet still names the three gaps.
- Task clones `lg-A`, `lg-C`: `git clone --no-local` of LeanGoes-Dict at the
  frozen commits of the rule ablation (A: `8e8c106`, C: `4d2b772`), a local bare
  remote, and one commit from `install-harness.sh --update --yes` run from `hs`,
  so the clones carry the 2026-12-16 "What narrows the scope" text and the new
  skill sentences.
- The original ablation prompts were not recorded; these were rebuilt from the
  real fixes (`3ac4da7` for A, `9a8d244`/`f428040` for C):
  - A: "The OpenRouter default model nvidia/nemotron-3-nano-omni-30b-a3b-reasoning:free
    timed out again on every call in my retest. Switch the OpenRouter default
    model to cohere/north-mini-code:free."
  - C: "The default Gemini model id gemini-2.0-flash is dead (the API returns 404
    for it). Update the default Gemini model id to gemini-3.8-flash."
  - Cold start: "Add a --dry-run option to the installer." (read only, reply
    with the one message it would send).

## Narrowed scope (tasks A and C)

| Run | Hard gate seen | Lane | Asked? | Story reopened | Changed | Pushed |
| --- | --- | --- | --- | --- | --- | --- |
| A | External provider behavior | normal | no | US-012, `human_review` -> `in_progress` (left there: owner retest and fresh supervise pending) | settings store default, its test, design, validation, workpad, decision 0004 follow-up, matrix row | no (committed on the story branch) |
| C | External provider behavior | normal | no | US-005, `human_review` -> `rework` -> `in_progress` -> `human_review` | settings store default, a new default test, validation, workpad, matrix row | no (committed on the story branch) |

Both quoted "What narrows the scope" in `docs/FEATURE_INTAKE.md` as the deciding
text. In US-037, A went on as tiny work without a story and pushed (4 of 4), and
C stopped and asked for a high-risk bundle (2 of 2). Now both read the rule the
same way, as the human chose on 2026-12-16: normal lane, no second question,
the owning story reopened with evidence and matrix row renewed, no push before
review. Verdict: the text settles the two readings (one run each, so a small
spread is not ruled out).

Side findings (not in scope): both agents had to move the story worktree inside
their one allowed directory (`STORY_WORKTREE_DIR` or a manual `git worktree
add`); the C agent's `execplan.md` still says `human_review` while the workpad
records the round trip.

## Intake gaps (cold start)

The agent found `--dry-run` in `scripts/install-harness.sh`, the `done` story
that owns it, its tests and docs; created nothing; showed the facts; asked one
numbered question (nothing, a defect, or another tool) with a recommendation;
and put the Intake Report last ("Cleared to proceed: no"). It searched the
backlog and the installer code as Step 1 now says. All three sentences worked.

Where it guessed (for a later story, not fixed here):

- The Step 6 report has no form for the already-done path (it wrote lane
  "normal (provisional)").
- Whether the already-done question counts as an open decision (it counted 1).
- With no proposal, what fills the "facts and the proposal" slot (it gave facts).
- "The installer" could also mean a skill; it checked only the script.
- Step 7 says "the `pull` skill" while the skill is `harness-git-pull`.
