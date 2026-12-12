# US-022 Overlay Safety Fixes

## Status

done

<!-- State machine — transition only when the gate is fully met:
  todo         → in_progress  : agent creates US-022.workpad.md from template, runs pull skill, begins implementation
  in_progress  → human_review : workpad checked, validation green, deviations recorded + ratified, PR linked, no uncommitted changes
  human_review → merging      : human approves PR
  human_review → rework       : human posts actionable feedback
  rework       → in_progress  : agent resets workpad, re-implements
  merging      → done         : PR merged, test matrix updated, Evidence complete
  any          → blocked      : external blocker documented, human action needed
-->

## Lane

normal

## Product Contract

Three shipped files behave wrongly inside a consumer repo, where this
repo's ledger rows do not exist and the repo may already have code. All
three were found while closing US-021 and carried over at the human's
request (handoff 2026-12-12). Human decision 2026-12-12: one story for all
three.

1. `harness-gardener/references/audit.md` cites this repo's ledger id
   `skipped-gate-reads-green` as if the consumer's ledger had it; a
   consumer's seed ledger has no rows.
2. `scripts/validate.sh quick` without `.harness/quick` calls the repo
   "harness-only", which is false in a repo with code and invites an agent
   to read the green rung as complete (backlog "validate.sh Calls Any Repo
   Without .harness/quick "Harness-Only"").
3. The install-manifest drift check (`scripts/harness-check.sh`) checks
   only `SKILL.md` in the "file exists → in manifest" direction, so a new
   `references/*.md` left out of the manifest passes green and consumers
   get a `SKILL.md` that points at a missing file. Ledger row
   `manifest-reference-file-unchecked` is at count 2 (`tallied`); this
   story pulls it as known L2 debt the human asked to fix, not as a Rule
   of Three promotion.

## Relevant Product Docs

- `docs/HARNESS.md` → `## Enforcement Tiers` L0 bullet (what the drift check covers)
- `README.md` → "One manifest." bullet
- `docs/GARDEN_LEDGER.md` row `manifest-reference-file-unchecked`
- `docs/HARNESS_BACKLOG.md` item for fix 2

## Acceptance Criteria

- AC1: `audit.md` names the ledger id as a suggested id (`suggested ledger
  id \`skipped-gate-reads-green\``), so consumers converge on one id
  without implying the row exists. A sweep of every shipped file (manifest
  sources and the managed `CLAUDE.md` block) for this repo's ledger ids,
  `US-0` numbers and `DienChan` finds no other repo-local pointer; any hit
  is fixed or recorded in the workpad with why it is not a dangling
  pointer.
- AC2: `validate.sh quick` without `.harness/quick` logs `note: no
  .harness/quick hook — quick = harness-check only. Add .harness/quick
  (see .harness/quick.example) once the repo has code to lint or test.`
  and no longer says "harness-only repo"; the header comment says the
  same. A `tests/run.sh` assertion runs `validate.sh quick` in a fresh
  install and expects the new text.
- AC3: `harness-check.sh` fails when any file under a shipped skill's
  directory (not only `SKILL.md`) is missing from the install manifest,
  with a message that names the file and the fix. Files under a
  `local_only_skills` directory are exempt from that direction, and a
  manifest entry under a local-only skill's directory still fails. No
  other file is excluded.
- AC4: A new `tests/run.sh` case adds an extra
  `.claude/skills/<shipped skill>/references/x.md` absent from the
  manifest and expects rc 1 and the message; the case is red against the
  pre-change check and green after. The US-021 D1 assertion in
  `case_install_fresh_and_idempotent` stays.
- AC5: `docs/HARNESS.md` L0 bullet and `README.md` "One manifest." bullet
  describe the widened check; `docs/TEST_MATRIX.md` has a US-022 row. At
  close-out (after human approval): the backlog item is archived as
  `implemented`, and the ledger row becomes `promoted-L0`.
- AC6: `bash scripts/validate.sh quick` is green locally (with `ok:
  shellcheck`) and in Linux CI on the pushed head.

## Design Notes

- The widened direction iterates `find .claude/skills -mindepth 2 -type f`
  instead of `-maxdepth 2 -name SKILL.md`; the reverse direction (manifest
  entry → file exists) already covers every file and is unchanged.
- Out of scope: running anything in DienChan, Phase 3 (gardener cadence).

## Invariants & Flex

- `[INVARIANT]` No validation is weakened: the drift check only gets
  stricter; the existing manifest cases and the D1 assertion stay.
- `[INVARIANT]` No new script, CI, hook or test-runner file (v0 scope
  rule).
- `[INVARIANT]` AC4 proof method: the new case is shown red on the
  pre-change `harness-check.sh` and green after.
- `[FLEX]` Exact wording of the violation message and docs sentences.

## Declared Files

```files
.claude/skills/harness-gardener/references/audit.md
.claude/skills/harness-supervise/SKILL.md
scripts/validate.sh
scripts/harness-check.sh
tests/run.sh
README.md
docs/HARNESS.md
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/GARDEN_LEDGER.md
docs/stories/US-022-overlay-safety-fixes.md
docs/stories/US-022-overlay-safety-fixes.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | `bash scripts/harness-check.sh` green on the real repo (both reference files are in the manifest) |
| Integration | `TESTS_ONLY="manifest_skill_file_missing install_fresh_and_idempotent manifest_local_only_and_missing" bash tests/run.sh` green; the new case red against the pre-change check |
| E2E | Shipped-file sweep for repo-local pointers (AC1), result in the workpad |
| Platform | Linux CI run of `validate.sh quick` (`.github/workflows/quick.yml`) green on the pushed head |
| Release | `bash scripts/validate.sh quick` green with `ok: shellcheck` |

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
- The widened check fails on a file that exists today for a reason other
  than a missing manifest line.

## Harness Delta

Widens the L0 install-manifest drift check to every shipped skill file and
removes two consumer-side false statements from shipped files. Closes the
backlog item for fix 2 and promotes ledger row
`manifest-reference-file-unchecked` to L0.

## Workpad

Execution state lives in `docs/stories/US-022-overlay-safety-fixes.workpad.md`.

## Evidence

- Implementation: `08f213b` (drift check widened, validate.sh note, audit.md
  suggested id, harness-supervise `(see US-004)` removed per D1, docs, case).
- Unit: `bash scripts/harness-check.sh` green on the real repo (22 packets);
  12 of 13 files under `.claude/skills/` are in the manifest, the 13th is
  local-only `harness-git-land/SKILL.md`.
- Integration: `case_manifest_skill_file_missing` red on the `43e5bbc`
  `harness-check.sh` (rc 1, "expected exit 1, got 0"), green after;
  `case_install_fresh_and_idempotent` red on the `43e5bbc` `validate.sh`
  (old "harness-only repo" note), green after; US-021 D1 assertion kept.
- E2E: shipped-file sweep (47 manifest sources + managed `CLAUDE.md` block,
  whole-word grep for 13 ledger ids, `US-0NN`, `DienChan`): 2 real pointers
  fixed (audit.md:38, harness-supervise SKILL.md:123), the rest illustrative.
- Release: `bash scripts/validate.sh quick` green with `ok: shellcheck`, 37
  cases.
- Supervise: fresh-agent `harness-supervise` on `43e5bbc..08f213b`: every
  rerun green, both red-before claims reproduced in a scratch clone, sweep
  confirmed, no defect.
- Platform: Linux CI `quick.yml` run 48992879191 green on `fada671`
  (`ok: shellcheck`, 37 cases).
- Pushed: 43e5bbc..fada671 to origin/main on 2026-12-12 (both commits from
  this session). Human approved 2026-12-12 ("duyet"); closed out as done.
