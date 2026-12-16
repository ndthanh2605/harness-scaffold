# Validation

## Proof Strategy

Explain what must pass before the story is done.

## Test Plan

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Cases |
| --- | --- |
| Unit | |
| Integration | |
| E2E | |
| Platform | |
| Performance | |
| Logs/Audit | |
| Model/Property | Optional unless the story owns a state machine, protocol, or invariant that example tests cannot cover: a property test or a model check (TLA+, Lean) |

## Fixtures

List deterministic users, accounts, records, provider responses, or other
fixtures needed for repeatable proof.

## Commands

Add commands after scripts exist.

```text
TBD
```

## Acceptance Evidence

Add results after verification.

Optional: when text cannot carry the proof (a visual or device check), keep the
files in a `US-XXX-artifacts/` folder next to this story folder and link them by
relative path.
