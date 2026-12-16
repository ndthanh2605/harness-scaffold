# US-036 Evidence Fits the Kind of Project

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

Risk flags: Public contracts (a shipped reference, template and skill change),
Existing behavior (what supervise reports). No hard gate: a check is added to
supervise and none is removed. Covers two ROADMAP items, "Evidence by domain"
and "Supervise checks the kind of evidence", because the second only applies the
first.

## Product Contract

One shared reference says what counts as proof for each kind of output. The
story template points to it when the proof is planned, and `harness-supervise`
applies it when the proof is checked.

Backlog: "Nothing Says What Proof Fits Which Kind of Change".

## Relevant Product Docs

- `docs/HARNESS.md` (enforcement tiers, validation)
- `docs/templates/story.md`, `docs/templates/feature-map.md`
- `.claude/skills/harness-supervise/SKILL.md`

## Acceptance Criteria

- AC1: A shipped reference covers at least: UI, mobile or device build, data or
  generated content, pipeline or compiler, service or API, command-line tool or
  script, and docs or skills for agents. For each: what is proof, what looks
  like proof but is not, and who or what should produce it.
- AC2: It states the rules that hold for every kind: proof is independent of the
  method that made the result; a check is shown to fail when the behavior is
  broken; proof that should keep holding runs in a rung; and evidence says what
  it does not cover.
- AC3: It stays short enough to read at planning time, about one page, and gives
  no tool or framework as a requirement.
- AC4: The story template (normal and high-risk) points to it from the
  Validation section, in one line.
- AC5: `harness-supervise` flags evidence that does not fit the kind of change,
  naming the kind and the missing proof, under "Needs your decision". It requires
  a cold start by a fresh agent for a new or changed driver, setup script or
  feature map: given only the document, did it work.
- AC6: The installer ships the reference on install and `--update`.
- AC7: Applied to two closed stories of this repo or a consumer, one with fitting
  and one with poor evidence, the new supervise step separates them.

## Design Notes

- Evidence of the need, from DienChan: E02 US-023 closed with positions
  "independently verified correct", checked with the same tables that produced
  them; two days later US-026 corrected 169 records. E04 US-003 and US-004 were
  closed on web proof and needed a device check later. UI proof was good when
  written but no rung reruns it.
- The place of the reference is open, but it must be a file the installer already
  knows how to ship, and one file, not one per kind.

## Invariants & Flex

- `[INVARIANT]` Supervise reports and never approves; its Hard Boundary and its
  existing steps stay.
- `[INVARIANT]` One shared reference; the template and the skill link to it and do
  not repeat it.
- `[FLEX]` File name and place, wording, the number of kinds above the minimum.

## Declared Files

```files
README.md
docs/EVIDENCE.md
docs/README.md
docs/templates/story.md
docs/templates/high-risk-story/validation.md
.claude/skills/harness-supervise/SKILL.md
scripts/install-harness.sh
tests/run.sh
docs/stories/US-036-evidence-fits-the-domain.md
docs/stories/US-036-evidence-fits-the-domain.workpad.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/TEST_MATRIX.md
docs/ROADMAP.md
docs/GARDEN_LEDGER.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | `bash scripts/validate.sh quick` (manifest parity, template links, installer cases) |
| Integration | the installer into an empty folder and `--update` over an older install both deliver the reference |
| E2E | AC7: a fresh agent applies the supervise step to the two closed stories |
| Platform | Git Bash and WSL Debian |
| Release | none |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`): record in the
workpad `## Deviations` when an acceptance criterion, its proof method, or the
declared file list has to change.

## Harness Delta

The reference, the template line and the supervise step.

## Workpad

Execution state lives in `docs/stories/US-036-evidence-fits-the-domain.workpad.md`.

## Evidence

Commands, installer runs and the author's AC7 run are in the workpad `## Notes`.
AC7 was repeated by two fresh agents that were not told the outcome; both separated
the two stories. Independent review: ready to land. Pushed
`b77b517..346c8ba`, Linux CI run 49743306976 green.
