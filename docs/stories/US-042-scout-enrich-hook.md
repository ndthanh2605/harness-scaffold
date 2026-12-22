# US-042 Scout Enrich Hook

## Status

rework

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Product Contract

When an agent runs `grep -n` or `rg -n` (or the Grep tool) in a project that
has `scripts/scout-enrich.py` registered as a PostToolUse hook, the hook
appends a summary block naming the enclosing function/class for each hit.
When `tree-sitter-language-pack` is not installed, the hook outputs `{}` and
does nothing. When `SCOUT_ENRICH=off` is set, the hook is disabled.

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
- Single file, no internal imports beyond stdlib + tree-sitter-language-pack.
- Output format: summary block (not inline annotation).

## Invariants & Flex

- `[INVARIANT]` Hook protocol: reads JSON on stdin, writes JSON on stdout.
  Keys: `hookSpecificOutput.additionalContext` (string) and optionally
  `systemMessage` (string). Empty `{}` when nothing to add.
- `[INVARIANT]` Runtime dep guard: `ImportError` on tree-sitter → `{}` exit 0.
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
docs/stories/US-042-scout-enrich-hook.md
docs/stories/US-042-scout-enrich-hook.workpad.md
docs/GARDEN_LEDGER.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | Manual: pipe sample grep JSON through the script, verify output structure |
| Integration | Manual: register hook, run grep in a project with Python/C++ files, confirm summary appears |
| E2E | — |
| Platform | Confirm the script runs on both Windows (Git Bash) and Linux (bash) |
| Release | — |
| Model/Property | — |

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

Manual test suite (all passing, 2026-12-22):

```
AC3: no tree-sitter → {}              PASS (tested before pip install)
AC4: SCOUT_ENRICH=off → {}            PASS
AC2: Python grep enrichment            PASS (Parser/parse_token, Parser/_classify)
AC2: C++ grep enrichment               PASS (scanner/Lexer/next_token)
AC5: Kotlin grep enrichment            PASS (UserRepository/findById, UserRepository/findByEmail)
AC2: Grep tool path                    PASS (Parser/parse_token)
AC2: Single-file grep detection        PASS (reconstructs path from argv)
     Non-search command → noop         PASS ({})
```

Pre-existing failure in `install_update_names_local_edits` (same on `main`), unrelated.

Optional: when text cannot carry the proof (a visual or device check), keep the
files in a `US-042-artifacts/` folder next to this story and link them by
relative path. For a repo with a UI, copy `docs/templates/feature-map.md` to
`docs/product/features/` to record how to drive each feature.
