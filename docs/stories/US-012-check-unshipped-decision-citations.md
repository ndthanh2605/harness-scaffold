# US-012 Check Unshipped Decision Citations

## Status

done

<!-- State machine: see docs/HARNESS.md → ### State Machine (stories push to
     main directly; no PR gate). -->

## Lane

normal

## Product Contract

The installer (`scripts/install-harness.sh`) ships skills, templates, docs, and
hooks, but no numbered decision records (`docs/decisions/<NNNN>-*.md`). A
shipped file that cites one gives every consumer a citation it cannot resolve.
This class recurred three times in this repo (US-006, US-007, US-009) and three
times from the consumer side in `F:\Projects\DienChan` (decision 0008 cited but
absent; decision 0009 citation drift in `CLAUDE.md`, `HARNESS.md`, and the
git-land/git-push skills). Every time a human or a downstream install found it.

`scripts/harness-check.sh` must fail when a shipped file cites a numbered
decision record, so the next occurrence is caught by the L0 self-check before
it ships. Closes backlog item "Shipped Files Can Cite Decision Records the
Installer Does Not Ship".

## Relevant Product Docs

- `docs/HARNESS.md` — Enforcement (L0), Validation Ladder.
- `docs/HARNESS_BACKLOG.md` — the item above, including consumer evidence.
- `docs/ROADMAP.md` — Phase 2.

## Acceptance Criteria

- AC1: A shipped file (a manifest source path) containing
  `docs/decisions/0008-tiered-enforcement.md` makes `harness-check.sh` exit 1
  with a `FAIL:` line that names the file and line and states the fix.
- AC2: A bare name in a shipped file, `Decision 0009` or `ADR-0009` (any
  case), makes it exit 1 the same way.
- AC3: In `CLAUDE.md`, a citation inside the `HARNESS:BEGIN/END` block fails;
  the same citation outside the block (consumer-owned content) does not.
- AC4: Citations in files the installer does not ship (`docs/ROADMAP.md`, a
  story packet, a decision record itself) produce no finding.
- AC5: Where `scripts/install-harness.sh` is absent (a consumer repo), the new
  rule does not run, so a consumer's own decision citations never fail.
- AC6: On this repo the check passes and `bash scripts/validate.sh quick` is
  green; `docs/HARNESS.md` L0 description names the new rule.

## Design Notes

- The rule sits in the existing `if [ -f scripts/install-harness.sh ]` block
  and reuses its parsed `manifest_entries`. A seed entry reads `src:dst`; the
  shipped content is `src`, so the rule scans the part before `:`.
- `CLAUDE.md` is merged by marker, so only its `HARNESS:BEGIN/END` block is
  scanned, with line numbers from the real file.
- Pattern (extended, case-insensitive):
  `docs/decisions/[0-9]{4}` or `\b(decision|adr)[ -]?[0-9]{4}\b`.
- Message: `<file>:<line>: cites decision record '<match>', which the
  installer does not ship — cite the docs/HARNESS.md section that states the
  rule instead` (US-011-era convention: every failure states its fix).

## Invariants & Flex

- `[INVARIANT]` Stricter only: no existing `harness-check.sh` rule is removed
  or weakened, and the existing `docs/HARNESS.md` decision-path existence
  check stays.
- `[INVARIANT]` The rule runs only where `scripts/install-harness.sh` exists.
- `[INVARIANT]` No new shipped file; the install manifest is unchanged.
- `[INVARIANT]` AC proof method: shell fixtures in a temp clone.
- `[FLEX]` Variable names, the exact regex spelling (as long as AC1–AC4 hold),
  and message wording.

## Declared Files

```files
scripts/harness-check.sh
docs/HARNESS.md
docs/stories/US-012-check-unshipped-decision-citations.md
docs/stories/US-012-check-unshipped-decision-citations.workpad.md
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/GARDEN_LEDGER.md
docs/ROADMAP.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | — |
| Integration | — |
| E2E | — |
| Platform | Shell fixtures in a temp clone: AC1 path citation in a skill (rc 1); AC2 `Decision 0009` and `adr-0009` in a template (rc 1); AC3 citation inside vs. outside the CLAUDE.md managed block; AC4 citations in ROADMAP, a story, a decision record (rc 0); AC5 same skill citation with `install-harness.sh` removed (rc 0); AC6 `bash scripts/validate.sh quick` green on this repo. |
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

- `scripts/harness-check.sh` gains an L0 rule: shipped files cite no numbered
  decision record.

## Workpad

Execution state lives in
`docs/stories/US-012-check-unshipped-decision-citations.workpad.md`.

## Evidence

- Commit `f6a9d40` (rule, HARNESS.md L0, matrix, packet), then the
  supervise-fix commit that follows it.
- Pre-check: a grep over all 45 manifest sources plus the `CLAUDE.md`
  managed block found 0 citations, so the rule starts green.
- Temp-clone fixtures on the final rule: AC1 `decisions/0008-tiered-enforcement.md`
  in `harness-supervise/SKILL.md` → FAIL rc 1; AC2 `Decision 0009`,
  `adr-0009`, `ADR 0003`, `ADR0004` in `docs/templates/story.md` and
  `decision 0005` in the seed `TEST_MATRIX.md` → 5 FAILs rc 1; AC3 inside the
  managed block → FAIL, outside → none; AC4 ROADMAP, a story, a decision
  record → rc 0; AC5 installer removed → rc 0; AC6 `validate.sh quick` green
  on this repo, HARNESS.md L0 names the rule.
- harness-supervise (fresh agent) reproduced AC1–AC6 independently and found
  4 gaps (marker lines skipped, loose marker match, 6 missed citation forms,
  year false positives). All fixed and re-proved; see the workpad.
- Pushed: `76d7605..aacbd95` on 2026-12-08 (reached `origin/main` with a
  concurrent session's push to `b0d36ef`, before review); human approved in
  chat afterwards.
