# Validation

## Proof Strategy

Docs and skill text only: no script reads the switch and no case is added. The
change is proven by review of the diff against the acceptance criteria, and by
the quick rung (`harness-check.sh`: no story number in a shipped file, links and
manifest) in the orchestrator's final pass.

## Test Plan

| Layer | Cases |
| --- | --- |
| Unit | n/a |
| Integration | n/a |
| E2E | `bash scripts/validate.sh quick` (one final orchestrator pass) |
| Platform | Git Bash (final pass); Linux CI |
| Performance | n/a |
| Logs/Audit | n/a |
| Model/Property | n/a |

## Fixtures

None.

## Commands

```text
bash scripts/validate.sh quick
```

## Acceptance Evidence

Deferred to the orchestrator's final verification pass (speed mode; see workpad).
