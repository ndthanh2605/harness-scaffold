# US-105 HARNESS.md States Each Rule Once and Links the Script Detail

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

<!-- An auto-lane story keeps normal here: intake writes `Lane: auto` in the
     workpad Notes (docs/FEATURE_INTAKE.md → Lanes, Auto). -->

## Blocked By

None.

## Product Contract

`docs/HARNESS.md`, read at the start of every task, states each rule once in a
sentence and links the script detail: `scripts/README.md` for what
`harness-check.sh` and `harness-doctor.sh` check, `.harness/README.md` for how a
hook author applies the exit-code contract and for the rules of the
`deviation-scan` Declared Files commit check (including the exempt record files,
named by `RECORD_FILES` in the hook). Where `HARNESS.md` held the only or the
more correct copy of a detail, the detail moves to the README it links to. No
rule, check or meaning changes.

Source: backlog item "Docs Restate Script Behaviour, and the Rung Examples Break
the Exit Contract" (`docs/HARNESS_BACKLOG.md`), approved by the human
2026-12-26 with **reduced scope: the docs half only**. The rung-example half is
already done on the main branch (every `.harness/{quick,integration,e2e,platform,release}.example`
exits 2 on "not configured", and `.harness/deviation-scan.example` exits 1 only
on findings), so those files are not touched. Gardener ledger rows
`tool-features-restated` and `exit-contract-not-applied`; the orchestrator added
the deviation-scan Check 3 restatements (row `tool-features-restated`, count 5)
to the scope.

## Relevant Product Docs

- `docs/HARNESS.md` → Plan Deviation Protocol (Enforcement), Validation Ladder
- `scripts/README.md` → Validation And Support Scripts
- `.harness/README.md`

## Acceptance Criteria

- AC1: the L0 and L1 bullets of `docs/HARNESS.md` → Enforcement each state what
  the level is for in a few sentences and link `scripts/README.md` →
  `harness-check.sh` and `.harness/README.md` → Optional: plan-deviation marker
  gate; the full list of `harness-check.sh` checks (each one in the script) is
  in `scripts/README.md`.
- AC2: the Validation Ladder keeps the exit-code contract (0/1/2, the scripts it
  binds, missing tool is a skip, a mixed `quick` exits 1) and links
  `.harness/README.md` → Writing a hook: exit codes, which now holds the
  hook-author detail (what is exit 2, the GNU `make` mapping and `make -n`).
- AC3: the Plan Deviation Protocol names the exempt record files by pointing at
  `RECORD_FILES` in `.harness/deviation-scan.example` instead of copying the list.
- AC4: links that point at `docs/HARNESS.md` → Validation Ladder, Exit codes
  still resolve; the State Machine table and the Stop Conditions, workpad and
  Task Loop sections are unchanged.

## Design Notes

- Domain rules: where copies disagreed, the script is the truth.
  `scripts/README.md` gained the checks it lacked (one packet per ID, `Pending`
  Evidence on `human_review` and `merging` too, the manifest and seeds checks,
  shipped-file citations, the rule budget and evidence warnings).

## Invariants & Flex

- `[INVARIANT]` No new rule, no new check, no change to any rule's meaning.
- `[INVARIANT]` `.harness/*.example`, `docs/templates/*`, `CLAUDE.md`,
  `docs/ADOPTION.md`, `scripts/install-harness.sh` and the skills are not
  touched (sibling stories own them).
- `[INVARIANT]` `docs/TEST_MATRIX.md` is append-only.
- `[FLEX]` Wording, which sentence stays in `HARNESS.md`, README layout.

## Declared Files

```files
docs/stories/US-105-harness-doc-links.md
docs/stories/US-105-harness-doc-links.workpad.md
docs/HARNESS.md
scripts/README.md
.harness/README.md
docs/TEST_MATRIX.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | n/a (docs) |
| Integration | `bash scripts/validate.sh quick` (harness-check reads `docs/HARNESS.md` for decision records; `tests/run.sh` case `status_hints_follow_state_machine` reads its State Machine table) |
| E2E | n/a |
| Platform | n/a |
| Release | n/a |
| Model/Property | n/a |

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

- `docs/HARNESS.md`: 531 → 477 lines.
- Ledger rows `tool-features-restated` and `exit-contract-not-applied`: the
  `HARNESS.md` copies are gone; counts left to the orchestrator.

## Workpad

Execution state lives in `docs/stories/US-105-harness-doc-links.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- Approved by the human (2026-12-26) with a reduced scope: the docs half only (the rung examples already exit 2). Scope widened by the orchestrator to the Check 3 restatements the gardener sweep reported. `docs/HARNESS.md` 531 → 477 lines.
- Orchestrator final pass (speed mode): Git Bash `validate.sh quick` on fb3b725: 200 passed, 5 n/a, shellcheck SC2016 in the new case fixed in c346039 (shellcheck clean, case rerun green); `bash scripts/wsl-gate.sh quick` on c346039: 193 passed, 12 n/a; harness-check 106 packets clean. Pushed: 2a1e8b5..c346039 to origin/main on 2026-12-26 (7d8cb49 is the gardener sweep's ledger commit). Linux CI run 51933319806: 203 passed, 2 n/a, shellcheck clean.
- Skipped by speed mode: red-before proof and an independent `harness-supervise` pass; `human_review → merging` approved by the orchestrator under the user's go-ahead.
- Backfill (2026-12-26): independent supervise not clean (conditions lost in the trim: the new-source-file check, the installer-only citation rules); fixed in d70badd; re-check found one more (merges and remote commits), fixed in 775b520. Pushed: c82d664..b4ac82b to origin/main on 2026-12-26. Final pass on b4ac82b: Git Bash `validate.sh quick` 201 passed, 5 n/a, shellcheck clean; `wsl-gate.sh quick` 194 passed, 12 n/a; Linux CI run 51950523058: 204 passed, 2 n/a.
