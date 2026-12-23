# Validation

## Proof Strategy

Cases in `tests/run.sh`, each red against a mutation of what it covers, on Windows
and Linux; and one real Claude Code session in a repository installed with
`--with-scout`, because only that proves the registered command runs.

## Test Plan

| Layer | Cases |
| --- | --- |
| Unit | Wrapper: a search is passed on, another Bash command starts no Python, no working Python gives exit 0 and no output. Merge: no file, empty object, other hooks and settings kept, indentation and CRLF kept, second run changes nothing, each refusal leaves the target as it was |
| Integration | Install without the option leaves no trace of scout; `--with-scout` in each mode; `--update` with and without scout installed; dry run writes nothing; the remote source |
| E2E | A real `claude -p` search in an installed repository, whose reply uses the enclosing definition |
| Platform | `scripts/validate.sh quick` on Windows (Git Bash) and Linux |
| Performance | Time added to a Bash call that is not a search, measured on Windows |
| Logs/Audit | — |
| Model/Property | One change per mutant, each must turn a case red |

## Fixtures

Built inside the cases. The interpreter and the language pack are found as in the
`scout_enrich_*` cases; the merge cases need Python only, not the pack.

## Commands

```text
TESTS_ONLY="scout_install_merge" bash tests/run.sh
bash scripts/validate.sh quick
```

## Acceptance Evidence

Add results after verification.
