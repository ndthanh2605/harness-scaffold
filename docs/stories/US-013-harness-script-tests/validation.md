# Validation

## Proof Strategy

Every AC is proven by a `tests/run.sh` case or a recorded command result. A
case counts only if it fails when its fix is reverted (AC5). An independent
`harness-supervise` run in a fresh agent reruns every command below before
`human_review`.

## Test Plan

| Layer | Cases |
| --- | --- |
| Unit | — |
| Integration | `tests/run.sh`: AC2 defect cases, AC8 secret-scan cases (hit, widened `.env*`, old-regex superset list, clean, range hit/clean, `..HEAD`, `HEAD..HEAD`, unresolvable, no `..`, nothing staged; D4: added-then-deleted in range, merge-only add, staged deletion, C-quoted names), AC9 commit-lint cases (valid, valid without `🤖`, CRLF, bad type, 73 chars, 72 multi-byte chars, no `Why:`, missing file), AC10 skill-wiring case |
| E2E | AC3 golden install: fresh repo, merge into existing repo, idempotent rerun |
| Platform | `bash scripts/validate.sh quick` on Git Bash/Windows, timed (AC7) |
| Performance | AC7: record wall time; over 60 s → Note with the slowest case |
| Logs/Audit | every `FAIL:`/`Error:` line states a fix (AC8, AC9) |

## Fixtures

- Base fixture: copy of `git ls-files -co --exclude-standard` into a temp dir,
  `git init`, `core.autocrlf false`.
- CRLF fixture: `install-harness.sh` and one story packet converted with
  `sed 's/$/\r/'`, plus a `PATH` shim `awk` → real awk `-v BINMODE=3`.
- Secret paths: `.env`, `.env.local`, `.envrc`, `.env_local`, `app.env`,
  `config/.env.prod`, `id_rsa`, `id_rsa.pub`, `server.key`, `cert.pem`,
  `a.p12`, `ca.crt`, `x.secret`, `secrets/token`, `deploy/secrets/a.txt`;
  clean paths: `README.md`, `environment.md`, `docs/envelope.md`,
  `keys.md`.

## Commands

```text
bash tests/run.sh
TESTS_ONLY=<case> bash tests/run.sh      # AC5 mutation runs, one per case
time bash scripts/validate.sh quick      # AC4, AC7
bash scripts/harness-check.sh            # bundle shape
```

## Acceptance Evidence

See `execplan.md` → `## Evidence` and the workpad Mutation Log, Supervise
Log, and Notes (AC7 timing).
