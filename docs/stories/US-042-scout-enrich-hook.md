# US-042 Scout Enrich Hook

## Status

in_progress

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Product Contract

`scripts/scout-enrich.py` exists and behaves as a PostToolUse hook: given a
hook payload for `grep -n` / `rg -n` / the Grep tool, it returns a summary
block naming the enclosing function or class for each hit. When
`tree-sitter-language-pack` is not installed it outputs `{}` and does nothing;
when `SCOUT_ENRICH=off` is set it is disabled.

Scope note: this story delivers the script and proves its behaviour. It does
not ship it — the script is deliberately in no install manifest and registered
in no `.claude/settings.json`. Getting it to a consumer repository (dependency
probe, hook registration, status message) and documenting it are later stories
in this group; see `docs/HARNESS_BACKLOG.md` → "Scout Enrichment". Until then
the only way to run it is to point a hook at it by hand, as the ## Evidence
session did.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` (no prior item — this is new capability)
- `docs/ADOPTION.md` (future story will add "Optional: Scout Enrichment" section)

## Acceptance Criteria

- AC1: `scripts/scout-enrich.py` exists as a single self-contained file.
- AC2: Given grep output with `path:line:content` format and tree-sitter
  installed, the hook returns a `hookSpecificOutput.additionalContext` string
  listing enclosing definitions (file:start-end symbol <- hit lines).
- AC3: Without `tree-sitter-language-pack`, the hook outputs `{}` and exits 0.
- AC4: With `SCOUT_ENRICH=off`, the hook outputs `{}` and exits 0.
- AC5: Kotlin `.kt`/`.kts` files are supported (class, object, interface,
  function declarations).
- AC6: Budget: at most 10 new files parsed per hook invocation; at most 30
  symbols in the summary.
- AC7: Languages covered: Python, C, C++, Go, Rust, Java, Ruby, JavaScript,
  TypeScript, PHP, C#, Kotlin.

## Design Notes

- Ported from SWELSP (THU-WingTecher/swelsp), specifically:
  - `structural_fallback.py` → tree-sitter parser, StructuralSymbol, generic walker
  - `hooks/grep.py` → Annotator, LINE_RE, budget, single-file detection
  - `hooks/symbols.py` → symbol_context summary format
  - `claude_hook.py` → hook stdin/stdout JSON protocol
- Single file, no internal imports beyond stdlib, `tree_sitter_language_pack`
  and `tree_sitter`. The second module is the one SWELSP did not need: the
  pack's `get_parser()` is gone as of 2.2.0, so the parser is built as
  `tree_sitter.Parser(tslp.get_language(lang))`. `tree_sitter` is a dependency
  of the pack, so installing the pack brings it. Ratified 2026-12-22 (D1).
- Output format: summary block (not inline annotation).

## Invariants & Flex

- `[INVARIANT]` Hook protocol: reads JSON on stdin, writes JSON on stdout.
  Keys: `hookSpecificOutput.additionalContext` (string) and optionally
  `systemMessage` (string). Empty `{}` when nothing to add.
- `[INVARIANT]` Runtime dep guard: `ImportError` on either tree-sitter module
  → `{}` exit 0.
- `[INVARIANT]` Env kill-switch: `SCOUT_ENRICH=off` → `{}` exit 0.
- `[INVARIANT]` Budget: `MAX_NEW_FILES=10`, `MAX_SYMBOLS=30`.
- `[INVARIANT]` Kotlin support via `tree-sitter-language-pack` with node types:
  `class_declaration`, `object_declaration`, `interface_declaration`,
  `function_declaration`.
- `[FLEX]` Internal function names, variable names, code layout within the file.
- `[FLEX]` Exact wording of the summary header line.

## Declared Files

```files
scripts/scout-enrich.py
scripts/validate.sh
scripts/README.md
tests/run.sh
tests/fixtures/scout-enrich/payload-grep-tool.json
tests/fixtures/scout-enrich/payload-bash-grep.json
tests/fixtures/scout-enrich/src/example.py
tests/fixtures/scout-enrich/src/lexer.cpp
tests/fixtures/scout-enrich/src/models.kt
tests/fixtures/scout-enrich/langs/Holder.cs
tests/fixtures/scout-enrich/langs/Holder.java
tests/fixtures/scout-enrich/langs/Holder.kt
tests/fixtures/scout-enrich/langs/holder.c
tests/fixtures/scout-enrich/langs/holder.cpp
tests/fixtures/scout-enrich/langs/holder.go
tests/fixtures/scout-enrich/langs/holder.js
tests/fixtures/scout-enrich/langs/holder.php
tests/fixtures/scout-enrich/langs/holder.py
tests/fixtures/scout-enrich/langs/holder.rb
tests/fixtures/scout-enrich/langs/holder.rs
tests/fixtures/scout-enrich/langs/holder.ts
docs/TEST_MATRIX.md
docs/GARDEN_LEDGER.md
docs/HARNESS_BACKLOG.md
docs/stories/US-042-scout-enrich-hook.md
docs/stories/US-042-scout-enrich-hook.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | `tests/run.sh` `scout_enrich_*`, run by `.harness/quick`: the captured payloads, all 12 languages, both halves of the budget, the four Kotlin declaration kinds, and every degraded path |
| Integration | A real `claude -p` session with the hook registered, whose Grep and Bash grep payloads are captured and then committed as the unit fixtures |
| E2E | — |
| Platform | Windows (Git Bash) and Linux (bash). Windows is proven here. **Linux is required but deferred, not waived** — it is confirmed when the harness is next installed on Linux (D3, ratified 2026-12-23; `docs/HARNESS_BACKLOG.md` → "Scout Enrichment On Linux Is Unconfirmed"). Until then a Linux run reports `n/a` for the enrichment cases, which `scripts/validate.sh` now counts into "passed with N skipped check(s)" rather than letting the rung read green |
| Release | — |
| Model/Property | Differential: each case must go red against a mutation of the behaviour it covers |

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

## Harness Delta

Document any harness updates made or proposed because of this story.

## Workpad

Execution state lives in `docs/stories/US-042-scout-enrich-hook.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

An earlier version of this section listed eight `PASS` lines from payloads the
implementer had hand-written from their own reading of the PostToolUse
contract — the assumed shape checked only against itself. `harness-supervise`
rejected it (`docs/GARDEN_LEDGER.md` → `validation-row-without-evidence`,
`code-reading-as-evidence`). What replaced it:

**Integration — two real sessions, 2026-12-22.** A scratch project with the
hook registered in its own `.claude/settings.json`, pointing at a wrapper that
tees stdin to a file before piping it to `scripts/scout-enrich.py`:

```
cd <scratch> && claude -p "Use the Grep tool ... to search for parse_token" --allowedTools Grep
  → model replied: "src\example.py:5 — parse_token is a method defined in class Parser (lines 5-9)"
    with only Grep allowed, so it could not have read the file; the span came from the hook
  → hook stdout: additionalContext "... src\\example.py:5-9 Parser/parse_token <- 5"

cd <scratch> && claude -p "Run exactly this ...: grep -rn next_token src" --allowedTools "Bash(grep:*)"
  → hook stdout: additionalContext "... src/lexer.cpp:9-19 scanner/Lexer/next_token <- 9"
```

The payload shape the hook must read was then observed, not assumed: the Grep
tool delivers the hit text under `tool_response.content`, Bash under
`tool_response.stdout`. Both payloads are committed as
`tests/fixtures/scout-enrich/payload-*.json` with **every captured key kept** —
including the envelope the hook ignores (`session_id`, `prompt_id`,
`permission_mode`, `effort`, `model`, `context_window`, `tool_use_id`,
`duration_ms`), so a future change to which key it reads is tested against the
real envelope. Three keys are templated to `__ROOT__` because they held this
machine's absolute project path: `cwd`, `transcript_path`, and (Grep only)
`tool_input.path`. `tool_response` — the one object the hook actually parses —
is byte-identical to the capture, re-checked key by key against the originals
in the scratch project. An earlier revision of these fixtures was hand-trimmed
to the keys the hook reads while this section still called them verbatim;
`harness-supervise` caught that (`docs/GARDEN_LEDGER.md` →
`fixture-presented-as-verbatim`).

**Unit — `tests/run.sh` `scout_enrich_*`, 5 cases, run by `.harness/quick`:**

```
scout_enrich_real_payloads       the two captured payloads → the expected summary lines
scout_enrich_languages           all 12 declared languages resolve their enclosing def
scout_enrich_kotlin_declarations all four declared Kotlin node types: interface, class,
                                 object, function (AC5, src/models.kt)
scout_enrich_budget              12 files in one hit list → at most 10 reach the summary,
                                 and 40 symbols in one file → at most 30 (both AC6 halves)
scout_enrich_degrades            SCOUT_ENRICH=off, ImportError (stubbed via PYTHONPATH),
                                 a non-search command, non-JSON stdin, a non-PostToolUse
                                 event → `{}` on stdout, exit 0, no traceback on stderr
```

AC7 is no longer a code reading: `langs/` holds one fixture per declared
language and each is asserted individually. C and Go resolve `target` at the
top level (neither a receiver nor a C file has an enclosing type) and C++
qualifies it `app/Holder/target`; those are the pinned expectations.

**Model/Property — each case kills its mutant.** All seven re-run together
after the fixes below, one mutation at a time, each asserted to have actually
changed the file before its result was read (`docs/GARDEN_LEDGER.md` →
`mutation-not-applied`). Restored afterwards: `scripts/scout-enrich.py` back to
a 0-byte diff, `scripts/validate.sh` back to exactly the intended 8+/5− fix and
nothing else.

```
MAX_NEW_FILES = 10 → 999                      scout_enrich_budget              FAIL
MAX_SYMBOLS = 30 → 9999                       scout_enrich_budget              FAIL
"simple_identifier" removed from identifiers  scout_enrich_languages           FAIL
object_declaration + interface_declaration
  removed from the kotlin walker table        scout_enrich_kotlin_declarations FAIL
SCOUT_ENRICH=off gate disabled                scout_enrich_degrades            FAIL
("content","stdout") reader broken            scout_enrich_real_payloads       FAIL
validate.sh collector back to '^skip:'        validate_na_line_counted         FAIL
```

Rows 2, 4 and 7 are the ones added after the second `harness-supervise` pass
found the original four-mutant set circular: it mutated only behaviour the
cases already covered, so `MAX_SYMBOLS=30` and two of the four Kotlin node
types — both halves of a declared `[INVARIANT]` — had **surviving** mutants
while this section claimed "4 of 4 killed" (`docs/GARDEN_LEDGER.md` →
`gate-rule-no-case`). Each now dies with a symptom that names the mechanism,
not just a red case: dropping `simple_identifier` degrades Kotlin to
`Holder.kt:3-7 Holder` (the container resolves, the function name is lost), and
dropping `object_declaration` degrades the object hit to a bare
`models.kt:26-26 get` with no `UserCache/` qualifier.
The cases were extended until those mutants died.

**Gate.** `scripts/validate.sh quick`: 104 cases before this story, 110 after,
with `ok: shellcheck: shell gates clean` — the lint was re-run with shellcheck
0.12.0 prepended to `PATH` so it actually ran, since a rung that prints
`skip: shellcheck not installed` and `passed` is this story's own subject
matter (`docs/GARDEN_LEDGER.md` → `skipped-gate-reads-green`).
`install_update_names_local_edits` is the single failure and is not this
story's: it fails on clean `main` with a byte-identical message (`expected only
docs/HARNESS.md to be named, got: docs/HARNESS.md scripts/README.md`), checked
there again at `1add8ab` after this story edited `scripts/README.md`, since that
file is in the install manifest and the coincidence was worth ruling out by run.

**Not proven here: Linux.** The enrichment path is exercised on Windows Git
Bash only. Linux is **required and deferred, not waived** (D3, ratified
2026-12-23) — it is confirmed when the harness is next installed on Linux, and
`docs/HARNESS_BACKLOG.md` → "Scout Enrichment On Linux Is Unconfirmed" carries
the steps so the debt cannot be lost. Deferring it is safe only because the
rung now says out loud that the proof did not run. Without Python 3.9+ all five
cases report `n/a:`; without `tree-sitter-language-pack` four do, and
`scout_enrich_degrades` still runs (it proves the degraded paths, and guards its
one enrichment assertion behind a probe). `scripts/validate.sh` collects that
prefix into "passed with N skipped check(s)" instead of printing a plain
`passed`. Before this story it collected only `^skip:`, so those cases would
have vanished and a Linux CI would have read green with zero coverage of
AC2/AC5/AC6/AC7.

Optional: when text cannot carry the proof (a visual or device check), keep the
files in a `US-042-artifacts/` folder next to this story and link them by
relative path. For a repo with a UI, copy `docs/templates/feature-map.md` to
`docs/product/features/` to record how to drive each feature.
