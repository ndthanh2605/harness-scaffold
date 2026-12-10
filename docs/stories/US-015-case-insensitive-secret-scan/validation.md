# Validation

## Proof Strategy

Every AC is proven by a `tests/run.sh` case or a recorded command result. The
new case counts only if each AC5 mutation makes it fail. A fresh
`harness-supervise` run reruns every command below before `human_review`.

## Test Plan

| Layer | Cases |
| --- | --- |
| Unit | — |
| Integration | `tests/run.sh` `secret_scan_mixed_case`: staged mixed-case secret list (AC1), mixed-case clean list (AC2), range adding `X.PEM` (AC3), `ID_RSA` under `LC_ALL=tr_TR.UTF-8` still a hit and `İD_RSA` (U+0130) under `LC_ALL=C.UTF-8` not a hit (AC8); every existing case (AC4) |
| E2E | — |
| Platform | `bash scripts/validate.sh quick` on Git Bash/Windows |
| Performance | — |
| Logs/Audit | `FAIL:` names the original-case path (AC1) |

## Fixtures

Each in its own `new_repo`, so case-insensitive file systems never see two
names that differ only by case.

- Mixed-case secret paths (14): `.ENV`, `.Env.Local`, `.ENVRC`, `APP.ENV`,
  `Config/.ENV.prod`, `ID_RSA`, `Id_Rsa.pub`, `SERVER.KEY`, `Cert.PEM`,
  `A.P12`, `CA.CRT`, `X.Secret`, `Secrets/token`, `Deploy/SECRETS/a.txt`.
  Each is a case variant of a `SECRET_PATHS` entry.
- Mixed-case clean paths (4): `README.MD`, `KEYS.md`, `ENVIRONMENT.md`,
  `Docs/Envelope.md`.

## Mutations (AC5)

| id | change to `scripts/secret-scan.sh` | expected |
| --- | --- | --- |
| M1-no-lowercase | `"${p,,}" =~` → `"$p" =~` | `secret_scan_mixed_case` FAIL |
| M2-fail-prints-lowercase | `FAIL: %s` arguments `"$p"` → `"${p,,}"` (staged message) | `secret_scan_mixed_case` FAIL |
| M3-uppercase | `"${p,,}"` → `"${p^^}"` | `secret_scan_mixed_case` FAIL |
| M4-range-fail-prints-lowercase | range `FAIL: %s` argument `"$p"` → `"${p,,}"` | `secret_scan_mixed_case` FAIL |
| M5-no-locale-pin | delete `export LC_ALL=C` | `secret_scan_mixed_case` FAIL |

## Commands

```text
TESTS_ONLY=secret_scan_mixed_case bash tests/run.sh   # red before the fix, green after
bash tests/run.sh                                     # AC4
bash scripts/validate.sh quick                        # gate, ~1m40s on Git Bash
bash scripts/harness-check.sh                         # bundle shape
```

## Acceptance Evidence

See `execplan.md` → `## Evidence` and the workpad Mutation Log and Supervise
Log.
