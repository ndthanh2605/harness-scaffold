# US-023 Feature Map template and verification artifacts

## Status

done

## Lane

normal

## Product Contract

An install ships a feature-map skeleton. A consumer repo with a UI copies it to
record how to reach and drive each feature, and a story can cite verification
artifacts stored next to it as evidence.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` — "Feature Map Template and Verification Artifacts
  as Evidence"
- `docs/ROADMAP.md` Phase 4

## Acceptance Criteria

- AC1: `docs/templates/feature-map.md` holds an index skeleton (feature, file,
  drive command) and a per-feature skeleton with `Sub-features`,
  `How to get to it (user POV)`, `Driving it with <tool>`, `Gotchas`, and an
  optional `End state`; the index has an optional `Proof` section. Proof: read the file.
- AC2: the template says the map lives in git-tracked `docs/product/features/`,
  may be partial, and grows with the features stories touch. Proof: read the
  file.
- AC3: `## Evidence` in `docs/templates/story.md` allows links to a sibling
  `US-XXX-artifacts/` folder, does not require one, and points to the template.
  Proof: read the file.
- AC4: a fresh install contains the template. Proof: golden install case in
  `tests/run.sh`, red before the manifest line and green after;
  `validate.sh quick` green.
- AC5: the template names no story id, consumer repo, or file local to this
  repo. Proof: `grep -wE` over the template.
- AC6: the state-machine comment in `docs/templates/story.md` matches
  `docs/HARNESS.md` → `### State Machine` (no PR gate). Proof: compare the two.
- AC7: the high-risk templates carry the same state machine and artifact
  guidance, and `docs/product/README.md` points to the feature-map template.
  Proof: read the files; no `PR` wording left under `docs/templates/`.

## Design Notes

- One pattern, proven on 2 apps: copy the file skeleton only. Drivers and map
  self-checks stay per-repo.
- `.harness/e2e.example` is not changed: the hook does not know which story is
  running, so an evidence path there would be invented.

## Invariants & Flex

- `[INVARIANT]` The four required H2 names above and their order; `End state`
  is a fifth, optional one.
- `[INVARIANT]` Artifacts stay optional; no new gate or check.
- `[FLEX]` Wording inside the template.

## Declared Files

```files
docs/templates/feature-map.md
docs/templates/story.md
docs/templates/high-risk-story/execplan.md
docs/templates/high-risk-story/validation.md
docs/product/README.md
scripts/install-harness.sh
tests/run.sh
docs/HARNESS_BACKLOG.md
docs/TEST_MATRIX.md
docs/ROADMAP.md
docs/GARDEN_LEDGER.md
docs/stories/US-023-feature-map-template.md
docs/stories/US-023-feature-map-template.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | none (no code logic) |
| Integration | golden install case asserts the template is installed |
| E2E | none |
| Platform | `validate.sh quick` with shellcheck on PATH |
| Release | none |

## Stop Conditions

Follow the Plan Deviation Protocol (`docs/HARNESS.md`) if a file outside
Declared Files is needed or a proof method has to change.

## Harness Delta

New shipped template; `story.md` template comment brought in line with the
state machine.

## Workpad

`docs/stories/US-023-feature-map-template.workpad.md`

## Evidence

- Commit `5d83826`.
- `tests/run.sh`: `install_fresh_and_idempotent` failed with
  `docs/templates/feature-map.md not installed` before the manifest line.
- `bash scripts/validate.sh quick` with shellcheck on PATH: harness-check passed
  (23 packets), `shell gates clean`, all 37 cases passed.
- `grep -rnE '\bPRs?\b' docs/templates`: no match.
- `grep -nwE 'US-[0-9]+|DienChan|MySpending|ROADMAP'
  docs/templates/feature-map.md`: no match.
- `harness-supervise` (fresh agent): L0-L2 checks pass, no defects.
- Pushed: `a858b8d..fbcf72f` to origin/main on 2026-12-13. CI run 49086609539:
  success.
