# US-094 Push Gate Runs In WSL

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal (this repository's own push gate; L3 approved by the human 2026-12-26)

## Blocked By

None.

## Product Contract

On the maintainer's Windows machine with WSL, this repository's push gate is
`bash scripts/wsl-gate.sh` (the quick rung in WSL, about 23 s) instead of the Git
Bash `bash scripts/validate.sh quick` (about 226 s). The full Git Bash quick rung
runs once when a phase closes, and Linux CI keeps running on every push. The
shipped `harness-git-push` skill only gains a generic, opt-in sentence: a
repository may name a faster equivalent of the quick rung in its own
instructions; without one, consumers run the gate exactly as before.
`scripts/validate.sh` keeps its contract; no script changes.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → "Push Gate Runs in WSL"
- `docs/ROADMAP.md` → Resume Checklist, Phase 21, Working Notes
- `docs/HARNESS.md` → `## Validation Ladder`

## Acceptance Criteria

- AC1: step 2 of `.claude/skills/harness-git-push/SKILL.md` keeps
  `bash scripts/validate.sh quick` and the deviation scan as the default gate,
  and adds that a faster equivalent named in the repository's own instructions
  (its `CLAUDE.md` or roadmap) may replace the quick line only if it runs the
  same rung and fails closed, with the full rung still run where those
  instructions say. The shipped text names no story ID, ledger id or
  repository-only file.
- AC2: `docs/ROADMAP.md` Resume Checklist step 1 states that on this Windows
  machine with WSL `bash scripts/wsl-gate.sh` is the push gate (replacing the
  quick line of `harness-git-push` step 2, deviation scan kept), that the full
  Git Bash quick rung runs once at phase close, that Linux CI stays, and what to
  do when WSL does not start.
- AC3: the `docs/ROADMAP.md` Working Notes line no longer calls Git Bash the
  final gate before landing; it points to the push gate and the phase-close Git
  Bash run, and says who covers lint when the WSL distro lacks the linters.
- AC4: no file under `scripts/`, `.harness/` or `tests/` changes.

## Design Notes

- Domain rules: the repository-specific rule lives in `docs/ROADMAP.md`, which
  the installer does not ship; the shipped skill carries only the generic
  opt-in.

## Invariants & Flex

- `[INVARIANT]` `scripts/validate.sh` contract and every shipped script unchanged.
- `[INVARIANT]` Consumers without an instruction naming a faster gate run step 2
  exactly as before.
- `[INVARIANT]` Shipped text resolves in a consumer repository (no story IDs, no
  repository-only paths).
- `[FLEX]` Wording and placement inside step 2 and the roadmap sections.

## Declared Files

```files
.claude/skills/harness-git-push/SKILL.md
docs/ROADMAP.md
docs/TEST_MATRIX.md
docs/stories/US-094-push-gate-runs-in-wsl.md
docs/stories/US-094-push-gate-runs-in-wsl.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | n/a (docs and skill text only) |
| Integration | n/a |
| E2E | `bash scripts/validate.sh quick` (harness-check: citations, skill and packet shape) in the orchestrator's final pass |
| Platform | n/a |
| Release | `git diff --stat main` lists only the declared files |
| Model/Property | n/a |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) when the change
would need a script, a `.harness/` hook or a test change, or would make the WSL
gate a requirement for consumers.

## Harness Delta

The push gate for this repository moves to WSL (roadmap only); the shipped
`harness-git-push` skill gains a generic opt-in for a documented faster
equivalent gate.

## Workpad

Execution state lives in `docs/stories/US-094-push-gate-runs-in-wsl.workpad.md`.

## Evidence

Docs and skill text only; the push gate it defines was used for this phase's push. Phase 21 final pass (orchestrator, speed mode, 2026-12-26): Git Bash `validate.sh quick` on 7f10182 failed 4 of 186 cases (`deviations_filter_story`, `doctor_clean_install`, `doctor_lists_problems`, `cdpath_root_lookup`), fixed in a984fcc; the 4 cases then passed with shellcheck 0.12.0 clean; `bash scripts/wsl-gate.sh` on a984fcc: 174 passed, 12 n/a, exit 0; pushed 934d6d5..a984fcc; Linux CI run 51895626266 green. Red-before proofs and a per-story independent review were skipped (speed mode).
