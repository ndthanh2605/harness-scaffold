# US-042 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-042-scout-enrich-hook.md. -->

**Environment:** `DESKTOP-16SL53V:C:/ndthanh/Codes/harness-scaffold.worktrees/US-042-scout-enrich-hook@0a8c09d`

## Plan

- [x] Port SWELSP structural parser (tree-sitter walker + StructuralSymbol)
- [x] Port Annotator + LINE_RE + budget from hooks/grep.py
- [x] Port symbol_context summary from hooks/symbols.py
- [x] Add Kotlin support (`.kt`/`.kts` extensions + walker table)
- [x] Add hook protocol (stdin JSON → stdout JSON)
- [x] Add runtime dep guard + env kill-switch
- [x] Add single-file detection (grep on one file omits filename)
- [x] Test: no tree-sitter → `{}`
- [x] Test: with tree-sitter → correct summary output
- [x] Test: SCOUT_ENRICH=off → `{}`

## Acceptance Criteria

- [x] AC1: `scripts/scout-enrich.py` exists as a single self-contained file
- [x] AC2: Returns `hookSpecificOutput.additionalContext` with enclosing defs
- [x] AC3: Without tree-sitter-language-pack → `{}` exit 0
- [x] AC4: SCOUT_ENRICH=off → `{}` exit 0
- [x] AC5: Kotlin `.kt`/`.kts` files supported (fixed: `simple_identifier` node type)
- [x] AC6: Budget MAX_NEW_FILES=10, MAX_SYMBOLS=30 (code review: constants set)
- [x] AC7: All 12 languages covered (walker tables + extension map verified)

## Validation

- [x] Python grep → `Parser/parse_token`, `Parser/_classify` (correct)
- [x] C++ grep → `scanner/Lexer/next_token`, `scanner/Lexer` (correct)
- [x] Kotlin grep → `UserRepository/findById`, `UserRepository/findByEmail` (correct)
- [x] Grep tool path → `Parser/parse_token` (correct)
- [x] Single-file grep (no filename prefix) → correctly reconstructs path from argv
- [x] Non-search Bash command → `{}` (correct noop)
- [x] No tree-sitter installed → `{}` exit 0
- [x] SCOUT_ENRICH=off → `{}` exit 0

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

None.

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-22: Story created, worktree started. Porting from SWELSP repo (THU-WingTecher/swelsp). Key source files already downloaded and analyzed: structural_fallback.py, hooks/grep.py, hooks/symbols.py, claude_hook.py.
- 2026-12-22: Implementation complete. Fixed tree-sitter-language-pack API (v2.2.0 uses `get_language()` + `tree_sitter.Parser(lang)`, not `get_parser()`). Fixed Kotlin name resolution (added `simple_identifier` to identifier node types). All ACs verified with manual test fixtures (Python, C++, Kotlin).

## Confusions

<!-- only include when something was genuinely unclear during execution -->
