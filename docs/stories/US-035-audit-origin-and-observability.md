# US-035 Audit Asks Where Mistakes Came From and What an Agent Can Observe

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

Risk flags: Public contracts (a shipped skill reference changes), Existing
behavior (what an audit reports). No hard gate: the audit stays report-only.

## Product Contract

`harness-gardener audit` traces past mistakes to what they were copied from,
and establishes by experiment whether an agent can start the app, reach a
changed behavior and have a check notice when it breaks.

Backlog: "Audit Does Not Ask Where Mistakes Came From or What an Agent Can
Observe".

## Relevant Product Docs

- `.claude/skills/harness-gardener/references/audit.md`
- `.claude/skills/harness-gardener/SKILL.md`

## Acceptance Criteria

- AC1: A2 asks, for each fix group, which commit introduced the defect and what
  it was copied from: a file in the repo, an API or library default, or
  `unknown`. Each answer cites a SHA. The audit says how to find it, and an
  origin with more than one live copy names the other copies.
- AC2: A step establishes whether an agent can start the app and reach a changed
  behavior from the repo's docs alone. It records what had to be read outside
  the docs and which files a fresh clone lacks (untracked builds, keys, tools).
  `not run: <reason>` is an allowed answer, silence is not.
- AC3: A step puts 3 to 6 past fixes back, one at a time, in a copy outside the
  repo, and records for each which check notices: a rung, a check outside the
  ladder, or nothing. It says what to do when a fix no longer applies and how
  to choose fixes. It never edits the audited tree.
- AC4: A1 no longer rules out every check that starts a subprocess. It says
  which checks are safe to run and which need a question first.
- AC5: The audit asks, per kind of output the project has, whether done stories
  hold independent proof, and points to the evidence reference of US-036.
- AC6: The report template has a place for each new answer, and the ledger
  guidance covers proof that exists but runs in no rung.
- AC7: The file stays one that a first-time reader can follow: new text replaces
  or tightens old text where they overlap, and the commands in it run as
  written on Git Bash and Linux.

## Design Notes

- The evidence is the DienChan audit of 2026-12-16: undoing six past fixes
  showed that the quick gate caught none, checks outside the ladder five, and
  nothing the sixth. It was the strongest finding and audit.md did not ask for it.
- The cold start of the same repo's Android driver failed at a file that is not
  in git, which is what AC2 has to surface.
- No new skill and no script. Text only, in the existing reference.

## Invariants & Flex

- `[INVARIANT]` The gardener's Hard Boundary: an audit writes only its report
  and the ledger, and proposes; it changes no product code.
- `[INVARIANT]` No validation requirement of the audit is dropped.
- `[FLEX]` Where each question sits in A1 to A4, wording, and commands.

## Declared Files

```files
README.md
.claude/skills/harness-gardener/references/audit.md
.claude/skills/harness-gardener/SKILL.md
docs/stories/US-035-audit-origin-and-observability.md
docs/stories/US-035-audit-origin-and-observability.workpad.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/TEST_MATRIX.md
docs/ROADMAP.md
docs/GARDEN_LEDGER.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | `bash scripts/validate.sh quick` |
| Integration | every command block added or changed is run as written on Git Bash and WSL |
| E2E | a fresh agent given only the skill follows the new steps on a real repo and answers each new question |
| Platform | Git Bash and WSL Debian |
| Release | none |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`): record in the
workpad `## Deviations` when an acceptance criterion, its proof method, or the
declared file list has to change.

## Harness Delta

The audit reference itself.

## Workpad

Execution state lives in `docs/stories/US-035-audit-origin-and-observability.workpad.md`.

## Evidence

A fresh agent ran A1 and A2 in full, part of A3 and five A4 items on DienChan and
answered every new question; the independent review found no unsafe command. Details,
and what changed after both, are in the workpad. Pushed
`54c793a..c701e1b`, Linux CI run 49746860254 green.
