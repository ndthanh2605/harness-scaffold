# US-010 Harness Gardener

## Status

done

## Lane

normal

## Product Contract

Agents copy whatever patterns the repository already contains. A workaround
that slips through review becomes the template for the next hundred changes.
This story adds a periodic, read-only "gardener" routine that finds those
patterns ("weeds") before they spread, and turns each recurring weed into a
durable rule at the cheapest enforcement layer that can catch it.

1. A new skill, `harness-gardener`, defines the routine: scope (diff or
   sweep), deterministic detection first, a weed taxonomy, a Rule-of-Three
   promotion filter, a placement ladder (structure, then L0/L1 check, then
   skill, then prose), and a rulebook-pruning pass. It reports; it never
   commits, and it escalates anything touching an L3 category.
2. A garden ledger (`docs/GARDEN_LEDGER.md`) persists weed tallies across
   runs, so the Rule of Three can count recurrences. Consumers receive an
   empty seed copy.
3. `docs/HARNESS.md` → `## Growth Rule` states where a lesson must land, in
   preference order, so lessons stop defaulting to prose.
4. `scripts/harness-check.sh` prints a non-failing `warn:` line when the
   harness-managed `CLAUDE.md` block or any `SKILL.md` exceeds a line budget
   (rule-bloat guard). Budgets are overridable by environment variable.
5. The remaining talk-derived optimizations are recorded as
   `docs/HARNESS_BACKLOG.md` proposals, each stated as a diff against a named
   surface with an honest `Evidence` field.

Sources: the samwise write-up (periodic weed routine + Rule of Three + rule
bloat / black-box cautions) and Lauren Tan, "All Code Is Slop (Except
Mine)", AI Engineer Code Summit (Potato Pyramid, verification-first,
"don't automate a bad loop").

## Relevant Product Docs

- `docs/HARNESS.md` — `**Enforcement.**` (L0–L3), `## Growth Rule`,
  `## Validation Ladder`.
- `.harness/deviation-scan.example` — the existing L1 workaround-marker gate
  the gardener reuses for detection.
- `.claude/skills/harness-intake/references/pstack-routing.md` — optional
  pstack touchpoints.

## Acceptance Criteria

- AC1: `.claude/skills/harness-gardener/SKILL.md` exists with frontmatter
  `name` + `description`, and sections for scope, detection, taxonomy, Rule
  of Three, placement ladder, rulebook pruning, output, scheduling, and a
  hard boundary (read-only, report-only, L3 escalated). It is listed in the
  install manifest and `harness-check.sh` stays green (manifest drift check
  covers it both ways).
- AC2: `docs/GARDEN_LEDGER.md` (live) and
  `docs/templates/seed/GARDEN_LEDGER.md` (empty seed) exist with the same
  table header; the manifest installs the seed as `docs/GARDEN_LEDGER.md`.
- AC3: `docs/HARNESS.md` → `## Growth Rule` carries the lesson-placement
  order and names `harness-gardener` as the routine that applies it. No L0–L3
  definition changes.
- AC4: `harness-check.sh` prints `warn: ... over budget` for an over-budget
  `SKILL.md` or managed `CLAUDE.md` block, does not change the exit code,
  and honors `HARNESS_BUDGET_SKILL` / `HARNESS_BUDGET_CLAUDE_MD`. Proven by
  a temp-dir fixture: over-budget → warn + exit 0; under-budget → no warn.
- AC5: `docs/HARNESS_BACKLOG.md` gains proposals for: justification-comment
  detection in `deviation-scan`, fix-stating check messages, a Feature Map
  template + verification artifacts, a model/property validation row, and an
  inner-loop health precondition on the existing worktree item.
- AC6: The gardener is dogfooded once on this repository (sweep mode); the
  report's findings seed `docs/GARDEN_LEDGER.md`.

## Design Notes

- No CI, cron, or scheduler is installed. The skill documents how to run it
  periodically (`/loop`, `/schedule`, `claude -p` from cron or a PR hook).
- Warnings, not violations, for the budget check: an adopting repo with a
  large existing skill must not go red on install. The gardener treats a
  budget warning as a weed.
- The managed `CLAUDE.md` block is measured between `HARNESS:BEGIN` and
  `HARNESS:END`, so a consumer's own content outside the block is not
  counted.

## Invariants & Flex

- `[INVARIANT]` L0–L3 tier definitions, the state machine, and the Harness
  Change Policy are unchanged.
- `[INVARIANT]` `harness-check.sh` exit semantics are unchanged: the budget
  check never adds a violation.
- `[INVARIANT]` The gardener is read-only and report-only; fixes go through
  the normal lanes.
- `[INVARIANT]` No CI, cron, or scheduler file is added.
- `[FLEX]` Default budget numbers, skill wording, ledger column order,
  backlog prose.

## Declared Files

```files
docs/stories/US-010-harness-gardener.md
docs/stories/US-010-harness-gardener.workpad.md
.claude/skills/harness-gardener/SKILL.md
.claude/skills/harness-intake/references/pstack-routing.md
docs/GARDEN_LEDGER.md
docs/templates/seed/GARDEN_LEDGER.md
docs/HARNESS.md
docs/HARNESS_BACKLOG.md
docs/TEST_MATRIX.md
scripts/harness-check.sh
scripts/install-harness.sh
CLAUDE.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | — |
| Integration | — |
| E2E | — |
| Platform | Budget fixture in a temp dir (over → `warn:` + exit 0; under → no warn; env override respected); manifest drift fixture (gardener entry removed → harness-check red); `bash scripts/validate.sh quick` green on the scaffold. |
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

- New skill `harness-gardener` and its ledger.
- Growth Rule gains a lesson-placement order.
- `harness-check.sh` gains a non-failing rule-budget warning.
- Five backlog proposals from the talk.

## Workpad

Execution state lives in `docs/stories/US-010-harness-gardener.workpad.md`.

## Evidence

Validation (2026-12-07, base `8034422`): budget fixture in a temp copy
(over → `warn:` rc 0; env override → silent; under → silent; managed-block
warn at `HARNESS_BUDGET_CLAUDE_MD=50`), manifest drift fixture (gardener
line removed → rc 1), `bash scripts/validate.sh quick` green with 10
packets. Dogfood sweep report and exact outputs: workpad `## Validation` and
`### Garden Report`.

Pushed: `9c1d1e7`, `452b78e`, `dacd2fe` to `origin/main` on 2026-12-07
(previous tip `8034422`). Independent `harness-supervise` rerun confirmed
all L0–L2 checks; its findings are recorded in the workpad.
