# US-015 Case Insensitive Secret Scan — Exec Plan

## Status

done

<!-- State machine: see docs/HARNESS.md → ### State Machine (stories push to
     main directly; no PR gate). -->

## Lane

high-risk. Hard gate: audit/security, because the story changes how the
secret-file pattern matches, an `[INVARIANT]` of US-013. The human approved
the behavior in chat on 2026-12-09 ("duyet": `.ENV`, `X.PEM`, `Secrets/a`,
`ID_RSA` become hits; `KEYS.md` stays clean) and delegated the ROADMAP order
to the agent (placed before shellcheck: a fail-open security gate outranks a
lint).

## Workpad

Execution state lives in
`docs/stories/US-015-case-insensitive-secret-scan/workpad.md`.

## Goal

`scripts/secret-scan.sh` refuses case variants of secret file names in both
modes, without changing its pattern string, exit codes or output format.
Design: `design.md`. Proof: `validation.md`.

## Acceptance Criteria

- AC1: `--staged` with the mixed-case secret list in `validation.md` exits 1
  and prints one `FAIL: <path> matches` line per path, the path in its
  original case.
- AC2: the mixed-case clean list (`README.MD`, `KEYS.md`, `ENVIRONMENT.md`,
  `Docs/Envelope.md`) produces no `FAIL:` line, and staged alone exits 0.
- AC3: a range whose commit adds `X.PEM` exits 1 with `FAIL: X.PEM matches`.
- AC4: every existing `tests/run.sh` case still passes, including
  `secret_scan_superset_of_old_regex` with the old lowercase lists unchanged.
- AC5: mutation proof. Each mutation (M1–M5) in `validation.md` makes the new case
  print `FAIL:`. Recorded in the workpad Mutation Log.
- AC8 (added after the supervise run): the fold is ASCII-only in every
  locale. `ID_RSA` is a hit under `LC_ALL=tr_TR.UTF-8`; `İD_RSA` (U+0130)
  is not a hit under `LC_ALL=C.UTF-8`.
- AC6: `scripts/README.md`, `docs/TEST_MATRIX.md`, `docs/HARNESS_BACKLOG.md`
  (item status) and `docs/ROADMAP.md` are current.
- AC7: a fresh `harness-supervise` run before `human_review`; every finding
  fixed or recorded.

## Scope

In scope:

- The match line in `scripts/secret-scan.sh` and one line of its header.
- A new `tests/run.sh` case `secret_scan_mixed_case`.
- Docs listed in AC6.

Out of scope:

- See `overview.md` → Non-Goals.

## Invariants & Flex

- `[INVARIANT]` The fold is ASCII-only and locale-independent (`LC_ALL=C`).
- `[INVARIANT]` `SECRET_PATH_RE` string is byte-identical to US-013's.
- `[INVARIANT]` Exit codes, usage, and `ok:`/`FAIL:`/`Error:` formats of
  `scripts/secret-scan.sh` are unchanged; `FAIL:` names the original path.
- `[INVARIANT]` No existing `tests/run.sh` case is weakened or removed; the
  `SECRET_PATHS`, `CLEAN_PATHS` and `OLD_PUSH_RE` fixtures are unchanged.
- `[INVARIANT]` AC5 proof method: mutation of a temp copy, `TESTS_ONLY` run,
  expect `FAIL:`.
- `[FLEX]` Name and internal layout of the new case and its path lists.

## Declared Files

```files
scripts/secret-scan.sh
scripts/README.md
tests/run.sh
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/ROADMAP.md
docs/stories/US-015-case-insensitive-secret-scan/overview.md
docs/stories/US-015-case-insensitive-secret-scan/design.md
docs/stories/US-015-case-insensitive-secret-scan/execplan.md
docs/stories/US-015-case-insensitive-secret-scan/validation.md
docs/stories/US-015-case-insensitive-secret-scan/workpad.md
```

## Risk Classification

Risk flags:

- Audit/security: the secret-file gate.
- Existing behavior: a shipped gate script changes what it refuses.
- Public contracts: consumers receive the script; new refusals reach them.

Hard gates:

- Audit/security.

## Work Phases

1. Discovery: done (handoff, US-013 design and Mutation Log, backlog item).
2. Design: `design.md`.
3. Validation planning: `validation.md`.
4. Implementation: new case red first, then the one-line fix.
5. Verification: `tests/run.sh`, AC5 mutations, `validate.sh quick`, fresh
   `harness-supervise`.
6. Harness update: TEST_MATRIX, backlog, ROADMAP.

## Stop Conditions

Pause for human confirmation if:

- Any path the old pattern matched would stop matching.
- A new hit appears that is not a case variant of an old hit.
- The pattern string or an exit code would need to change.

Additionally, stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`)
when a planned interface must change, the work needs a file not in
`## Declared Files`, an AC's proof method must change, or a mutation in AC5
survives.

## Harness Delta

- The commit and push gates stop failing open on case variants of secret
  names, here and in every consumer on its next install.

## Evidence

- Red first: `secret_scan_mixed_case` failed before each fix (18 paths
  checked, exit 0; then `İD_RSA` a hit under `C.UTF-8`).
- `bash scripts/validate.sh quick` green on Git Bash/Windows: harness-check
  15 packets, `tests/run.sh` 23 of 23 cases ok, real 1m54s.
- AC5: M1–M5 killed (workpad Mutation Log).
- AC7: one fresh `harness-supervise` run on `6b20f5c` (workpad Supervise
  Log): no blocker; the locale finding fixed in `70c32e3` as AC8, the
  Unicode nit fixed by the same change.
- Deviations: none.
- Pushed: a2f1053..70c32e3 to origin/main on 2026-12-10 (`9577ed5` backlog
  docs, `6b20f5c`, `70c32e3`; all from this session). `a2f1053` (garden
  sweep) was pushed earlier, 80f07b7..a2f1053, on 2026-12-09.
- Evidence recorded in `9877f88`. Approved by the human in chat on
  2026-12-10 ("approve US-015, mark done").
