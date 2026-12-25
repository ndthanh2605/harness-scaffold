# US-070 Skills Say How to Run Without Subagents or Hooks

## Status

human_review

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None

## Product Contract

Every shipped skill step that starts a subagent or fresh agent, or relies on a
Claude Code hook, says in a short "Without subagents" passage what to do in a tool
that has neither, and what assurance is lost. `harness-supervise` makes a
non-independent rerun visible in its report.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → "Skills Do Not Say How to Run Without Subagents or Hooks"
- `.claude/skills/principle-enforcement-tiers/SKILL.md` (L2: independent rerun)

## Acceptance Criteria

- AC1: `harness-supervise` has a `## Without Subagents` section: rerun inline
  (a new session if possible) and start the report with a `Not independent:` line.
- AC2: `harness-scout` has a `## Without Subagents` section: search inline with
  the same prompt rules and `Not checked:` line; the lost assurance is context, and
  the no-hook fallback already applies.
- AC3: the gardener's ablation reference (requires fresh agents per arm) says what
  to do without them and when to give no verdict. The audit reference already
  says "If you may start a fresh agent", so it is left as is.
- AC4: each added passage is 2-5 lines, cites no story or ledger id, and keeps
  every skill under the 200-line skill budget; `docs/TEST_MATRIX.md` has a row.

## Design Notes

- Found by grep over `.claude/skills` for subagent / Explore / fresh agent /
  hook: only scout, supervise and the gardener's ablation and audit references
  start an agent. `harness-intake` only points at supervise; the gardener's "PR
  hook" is CI, not a Claude Code hook.
- Wording follows the scout's existing fallback style (do the same work, say what
  is lost) rather than a new convention.

## Invariants & Flex

- `[INVARIANT]` No script, check or test changes; skill text only.
- `[INVARIANT]` `harness-intake/SKILL.md` is not edited (a sibling story owns it).
- `[FLEX]` Exact wording and section placement.

## Declared Files

```files
docs/stories/US-070-no-subagent-fallback.md
docs/stories/US-070-no-subagent-fallback.workpad.md
.claude/skills/harness-supervise/SKILL.md
.claude/skills/harness-scout/SKILL.md
.claude/skills/harness-gardener/references/ablation.md
docs/TEST_MATRIX.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | — |
| Integration | `harness-check` green (skill budget, shipped-text rules) |
| E2E | — |
| Platform | — |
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

None yet.

## Workpad

Execution state lives in `docs/stories/US-070-no-subagent-fallback.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

2026-12-25, Windows (Git Bash). Skill text only; no rung run here (speed mode).
Line counts after the change: harness-supervise 178, harness-scout 73 (budget 200).
harness-check and the quick rung are deferred to the final orchestrator pass.
