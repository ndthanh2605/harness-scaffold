# US-024 Model/Property validation row

## Status

done

## Lane

normal

## Product Contract

A story whose risk is a state machine, protocol, or invariant that example
tests cannot cover has a validation row that asks for a model or property
proof. The row is optional for every other story. Agents with `pstack`
installed are pointed at `pstack:create-formal-verification-skill`; agents
without it have a fallback.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` — "Model / Property Validation Row (TLA+, Lean,
  Property-Based Testing)"
- `docs/ROADMAP.md` Phase 4
- `docs/HARNESS.md` → `## Growth Rule` item 4 (property test or model check
  only when the work owns a state machine, protocol, or invariant)

## Acceptance Criteria

- AC1: the `## Validation` table in `docs/templates/story.md` has a
  `Model/Property` row after `Release`, whose cell says it is optional unless
  the story owns a state machine, protocol, or invariant that example tests
  cannot cover, and names property tests and model checks (TLA+, Lean) as
  examples. Proof: read the file.
- AC2: the `## Test Plan` table in
  `docs/templates/high-risk-story/validation.md` has the same row with the
  same condition. Proof: read the file.
- AC3: `.claude/skills/harness-intake/references/pstack-routing.md` has a row
  for writing a Model/Property proof that names
  `pstack:create-formal-verification-skill` and a fallback that works without
  `pstack`; the touchpoint count in its intro matches the number of rows.
  Proof: read the file; count the rows.
- AC4: no existing row is removed or reworded, and the new row requires
  nothing of a story that owns no state machine, protocol, or invariant that
  example tests cannot cover. Proof: `git diff` of the two templates shows
  additions only.
- AC5: the shipped files name no story id or consumer repo. Proof:
  `grep -nwE 'US-[0-9]+|DienChan|MySpending'` over the three files.
- AC6: `validate.sh quick` is green. Proof: run it with shellcheck on PATH.

## Design Notes

- The row sits in the same table as Unit..Release so intake and supervise read
  it where they already look; a separate section would be skipped.
- The condition text matches `docs/HARNESS.md` Growth Rule item 4, so the two
  places do not drift into different triggers.
- No installer change: all three files are already in the install manifest.
- No new check: an optional row has nothing to enforce. Promotion to a gate
  waits for a story that skipped the row and paid for it.

## Invariants & Flex

- Invariant: every existing validation row and its wording stays as is
  (removing or weakening validation is a hard gate).
- Invariant: `pstack` stays optional; the new routing row has a fallback.
- Flex: exact cell wording.

## Declared Files

```files
docs/templates/story.md
docs/templates/high-risk-story/validation.md
.claude/skills/harness-intake/references/pstack-routing.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/TEST_MATRIX.md
docs/ROADMAP.md
docs/GARDEN_LEDGER.md
docs/stories/US-024-model-property-validation-row.md
docs/stories/US-024-model-property-validation-row.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | none (template text only) |
| Integration | none (files already in the install manifest) |
| E2E | none |
| Platform | `validate.sh quick` with shellcheck on PATH |
| Release | none |

## Stop Conditions

Follow the Plan Deviation Protocol (`docs/HARNESS.md`) if a file outside
Declared Files is needed or a proof method has to change.

## Harness Delta

Closes the backlog item "Model / Property Validation Row" and ticks the
matching `docs/ROADMAP.md` Phase 4 entry.

## Workpad

`docs/stories/US-024-model-property-validation-row.workpad.md`

## Evidence

- Commits `38984e9` (rows), `2c2f231` (wording aligned with Growth Rule item 4
  after supervise).
- `git diff --numstat cf8ecbf -- docs/templates`: `1 0` for each template.
- `grep -nwE 'US-[0-9]+|DienChan|MySpending'` over the three shipped files: no
  match.
- `pstack-routing.md`: 7 table rows, intro says "seven touchpoints".
- `bash scripts/validate.sh quick` with shellcheck on PATH: harness-check passed
  (24 packets), `shell gates clean`, all 37 cases passed.
- `harness-supervise` (fresh agent): L0-L2 checks pass, no defects; one wording
  drift noted and fixed in `2c2f231`.
- Pushed: `cf8ecbf..bbaeb5c` to origin/main on 2026-12-13. CI run 49098823520:
  success.
