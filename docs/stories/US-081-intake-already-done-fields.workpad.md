# US-081 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-081-intake-already-done-fields.md. -->

**Environment:** `local:F:/Projects/harness-scaffold.worktrees/US-081@04aa608`

## Plan

- [x] 1 Append one clause to the Step 6 already-done sentence (Risk flags, Hard
  gate, Relevant principles values).
- [x] 2 Add `n/a — already done` to the template's Lane values.
- [x] 3 Check for mirrored copies of the skill or template (none: the installer
  ships `.claude/skills/harness-intake/SKILL.md` from its one path).
- [x] 4 Packet, workpad, TEST_MATRIX row.

## Acceptance Criteria

- [x] AC1 Step 6 gives Risk flags, Hard gate and Relevant principles values on the
  already-done path (written; verification deferred).
- [x] AC2 template Lane line lists `n/a — already done` (written).
- [ ] AC3 skill at or under 200 lines (196 expected; deferred to final pass).
- [ ] AC4 citation rule clean (deferred to final pass).

## Validation

- [ ] `scripts/validate.sh quick` — skill budget and story-ID citation rule.
  Deferred: speed mode, one final orchestrator pass runs it. No test, lint or
  validation script was run on this branch.

## Deviations

None.

## Notes

- 2026-12-25: worktree `story/US-081-intake-already-done-fields` from `main` at
  04aa608. Status set to `human_review`; the orchestrator sets `done` at close-out.
- Decisions (decided by the subagent):
  - Field values are the ones the US-076 AC3 replay chose: `0 — none`, `no`,
    `none (no implementation)`. They match the backlog's "none / no" and keep the
    replay consistent with the new text.
  - The Lane-to-principle table is left unchanged; the Step 6 clause gives the
    principles value for the already-done path, which keeps the skill at 196 lines.
  - Lane recorded as `normal (small: text only)`, matching US-076's packet.
  - Not done here (orchestrator's scope): ROADMAP tick, backlog item move.
- Close-out 2026-12-25, decided by the orchestrator: status `done`. Verified in one final `validate.sh quick` pass after all Phase 16 stories landed.

## Backfill review (2026-12-25)

Independent post-landing review (harness-supervise steps) on branch
`review/phase16-b` from `main` at 4093cca.

- Declared Files: 28a5742 touched exactly the four declared files; 4093cca
  changed only the packet status and a workpad line.
- Deviations: none recorded.
- AC3: `.claude/skills/harness-intake/SKILL.md` is 196 lines (budget 200).
- AC3/AC4: `bash scripts/harness-check.sh` → `ok: harness-check passed — 84
  story packet(s) validated, no violations.` (skill budget and story-ID
  citation rule clean; the skill cites no `US-<n>`).
- AC1/AC2: the diff adds `**Risk flags:** 0 — none`, `**Hard gate:** no`,
  `**Relevant principles:** none (no implementation)` to Step 6 and
  `n/a — already done` to the template's Lane line, as asked.

Fresh-agent replay: not warranted. The change states literal values, so a
mental walk-through of the already-done path is enough: Step 2 gives Input
type, Step 4 "Already done" sends the agent to Step 6, which now names seven of
the nine template fields. The walk-through leaves two fields to the agent:

Findings:

1. nit — `.claude/skills/harness-intake/SKILL.md:126-130`: the clause gives no
   value for **v0 constraint** (nor **Input type**), yet the Product Contract
   and the archived backlog status say "every field". Input type comes from
   Step 2 on any path; v0 constraint would most likely be `clear` (nothing is
   built), but "the other fields read ..." can be read as covering all of the
   rest. Scenario: one agent writes `clear`, another `n/a`. Fix: add
   "**v0 constraint:** `clear`" to the clause (the skill has 4 lines left).
2. nit — the clause sets `Risk flags: 0 — none` and `Hard gate: no` outright,
   while Step 3 still asks the agent to count flags and check hard gates. For an
   already-done request that names a hard-gate area (auth), the two steps
   disagree. Fix if wanted: "Step 3 is not run on this path".

No L3 category touched; no ledger row (no defect beyond wording nits).

Decisions:

- Finding 1 (no value for v0 constraint): decided by the orchestrator: fixed in `fix/phase16-backfill` (`5016893`).
- Finding 2 (Step 3 vs the fixed risk values): decided by the orchestrator: fixed in `fix/phase16-backfill` (`5016893`).
