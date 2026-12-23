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

All on 2026-12-23, on the code of the commit "close the gaps the supervise pass
found", rebased onto US-045.

**Gate.** `scripts/validate.sh quick`, with the pack and its grammars. Windows: all
133 cases pass, shellcheck not installed (1 skipped check). WSL Debian with
shellcheck 0.12.0: lint clean, 131 cases pass, 2 are Windows-only.

Pushed: 035c6af..9638c5c to origin/main on 2026-12-23, with one commit for the
US-042 packet.

**Cases** (`tests/run.sh`):

| Case | Proves |
| --- | --- |
| `scout_hook_wrapper` | AC7: six search forms and the Grep tool are passed on; other commands and `SCOUT_ENRICH=off` start no Python; a name that fails is skipped; without a working one there is no output and exit 0 |
| `scout_install_merge` | AC3: seven existing files (empty object, one line, other hooks, CRLF with tabs, empty `hooks`, empty list, BOM): the old text is all there, only the entry is new, backup equal to the old file, second run changes nothing |
| `scout_install_refusals` | AC4: seven files that cannot be merged, a link, a linked or unusable `.claude`, a read-only file, no Python (and none installed by `py`), an old Python: exit 1, a message, target unchanged or not created |
| `scout_install_modes` | AC1, AC2, AC5, AC8, and an install from a download |
| `scout_registered_command` | AC7: the command as registered, in a folder with a space; silent when the script is gone |
| `scout_install_status` | AC6: each reported state, and the commands it names |
| `scout_python_isolated` | a project file named `json.py` and the like never runs; a Python in a folder with a non-ASCII name is found |

**Mutants**, one change each, on Linux: 34 of 35 turn a case red.

- Wrapper (8): the `off` switch, the search filter, the `\n` form, the `{}` answer,
  going on to the next name, Python's errors, the pipe error, the `py` setting.
- Installer (24): old Python, link, linked folder, unusable folder, read-only file,
  repeated key, wrong type at `hooks` and at `PostToolUse`, line ending, BOM,
  indentation, already present, backup, LF rule, `--update` refresh, check before the
  first write, always on, dry run, the missing-script guard, `"shell"`, the `py`
  setting, imports, the pip advice, and the comparison below.
- `scout-enrich.py` (3): an old pack, `--download-grammars` without the pack, imports.

The survivor is the comparison of the merged file with the original. It guards against
a mistake in the insertion that no known input triggers: the supervise pass merged
19,993 random files without one.

**The `py` launcher.** With no Python configured and the download index blocked,
`py -c` tried to download for 14 s; with `PYTHON_MANAGER_AUTOMATIC_INSTALL=false` it
stopped at once without a network attempt.

**E2E.** `install-harness.sh --with-scout` into a new repository in a folder with a
space, then two `claude -p` runs (Claude Code 2.1.357, Windows), with the final code.
Neither could read the file:

- Grep tool, `parse_token`: "The enclosing class is `Parser`, spanning lines 5–9 ... I
  took that span from the tool hook's output".
- Bash, `grep -rn next_token src`: "The enclosing class is `Lexer`, and `next_token`
  spans lines 9–19 ... come from a PostToolUse hook note".

**Performance**, Windows, before the supervise fixes, mean of 10 runs, twice: an empty shell 52 and 56 ms; the
registered command on a call that is not a search 138 and 141 ms; on a search 553 and
577 ms (about 960 ms before `py` was tried first).
