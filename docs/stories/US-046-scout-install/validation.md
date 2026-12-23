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

All on 2026-12-23, at `5cada80` unless said otherwise.

**Gate.** `scripts/validate.sh quick`, with the pack and its grammars. Windows: all
131 cases pass, shellcheck not installed (1 skipped check). WSL Debian with
shellcheck 0.12.0: lint clean, 129 cases pass, 2 are Windows-only.

**Cases** (`tests/run.sh`):

| Case | Proves |
| --- | --- |
| `scout_hook_wrapper` | AC7: six search forms and the Grep tool are passed on; other commands and `SCOUT_ENRICH=off` start no Python; a name that fails is skipped; without a working one there is no output and exit 0 |
| `scout_install_merge` | AC3: seven existing files (empty object, one line, other hooks, CRLF with tabs, empty `hooks`, empty list, BOM): the old text is all there, only the entry is new, backup equal to the old file, second run changes nothing |
| `scout_install_refusals` | AC4: seven files that cannot be merged, a link, no Python, an old Python: exit 1, a message, target unchanged or not created |
| `scout_install_modes` | AC1, AC2, AC5, AC8, and an install from a download |
| `scout_registered_command` | AC7: the command as registered, in a folder with a space; silent when the script is gone |
| `scout_install_status` | AC6: each reported state, and the commands it names |

**Mutants**, one change each, on Linux: 24 of 24 turn a case red (6 in the wrapper,
16 in the installer, 2 in `scout-enrich.py`).

**E2E.** `install-harness.sh --with-scout` into a new repository in a folder with a
space, then two `claude -p` runs (Claude Code 2.1.357, Windows), before the change of
the interpreter order. Neither could read the file:

- Grep tool, `parse_token`: "The enclosing class is `Parser`, and the `parse_token`
  definition spans lines 5–9", and it names the hook as its source.
- Bash, `grep -rn next_token src`: "inside the class `Lexer`, in the `scanner`
  namespace ... spans lines 9–19", also from the hook.

**Performance**, Windows, mean of 10 runs, twice: an empty shell 52 and 56 ms; the
registered command on a call that is not a search 138 and 141 ms; on a search 553 and
577 ms (about 960 ms before `py` was tried first).
