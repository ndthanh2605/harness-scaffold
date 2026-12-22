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

Hand-run checks (superseded — the payloads were hand-written, so these proved
only that the script agreed with the implementer's reading of the protocol):

- [x] Python / C++ / Kotlin grep, Grep tool path, single-file grep, non-search
      command, no tree-sitter, `SCOUT_ENRICH=off`

Committed proof (replaces the above; see the packet `## Evidence`):

- [x] Two payloads captured from real `claude -p` sessions, committed as fixtures
- [x] `tests/run.sh` `scout_enrich_real_payloads` — captured Grep + Bash payloads
- [x] `tests/run.sh` `scout_enrich_languages` — all 12 declared languages
- [x] `tests/run.sh` `scout_enrich_budget` — 12 files in, at most 10 enriched
- [x] `tests/run.sh` `scout_enrich_degrades` — 6 degraded paths, `{}` / exit 0
- [x] Differential: 4 mutations, 4 cases red, script restored (`git diff` empty)
- [x] `validate.sh quick` 108 cases (was 104); the one failure is `main`'s

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

### D1 — tree-sitter API differs from plan; a second import is now direct  (status: ratified)

- Planned: Design Notes declared the dependency surface as "stdlib +
  tree-sitter-language-pack", using `tslp.get_parser(language)` as SWELSP does.
- Actual: `tree_sitter_language_pack` 2.2.0 has no `get_parser`. The parser is
  built as `tree_sitter.Parser(tslp.get_language(language))`, so
  `scripts/scout-enrich.py` now imports `tree_sitter` directly as a second
  named module. It is a transitive dependency of the pack (`pip install
  tree-sitter-language-pack` pulled `tree-sitter-0.27.0`), so in practice it is
  always present when the pack is — but the declared dependency surface changed.
- Crosses invariant: Stop Condition "a planned interface, signature, dependency,
  or data model does not work as specified and must change." Dependency changes
  are an L3 category, so this needs human ratification, not agent resolution.
- Why: the upstream library's public API changed between the version SWELSP
  pinned and the current release.
- Resolution: **ratified by the human on 2026-12-22**, in preference to pinning
  an older pack release. `## Design Notes` now states the two-module surface
  instead of the old "stdlib + tree-sitter-language-pack" line, and the
  `[INVARIANT]` dep guard reads "either tree-sitter module". The top-of-file
  gate guards both imports, so a missing `tree_sitter` degrades to `{}` / exit 0
  rather than a traceback; `tests/run.sh` `scout_enrich_degrades` stubs the pack
  with a module that raises `ImportError` and asserts exactly that.

### D2 — tests/run.sh and its fixtures were not in Declared Files  (status: ratified)

- Planned: `## Declared Files` listed only the script and the two story files.
- Actual: the human chose option (a) at the rework gate — prove the hook for
  real now rather than deferring integration to the installer story — which
  needs `tests/run.sh`, 17 fixture files, a `docs/TEST_MATRIX.md` row, and the
  `docs/HARNESS_BACKLOG.md` entry for the rest of the group. All are now
  declared.
- Crosses invariant: Stop Condition "the implementation needs a file not in
  `## Declared Files`."
- Why: the story's whole proof was circular (see `## Evidence`); the fix is a
  committed test, which cannot live in the three files originally declared.
- Resolution: ratified by the human on 2026-12-22 as part of approving option
  (a). `docs/GARDEN_LEDGER.md` was already declared during the first rework
  commit for the same reason.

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
- 2026-12-22: `harness-supervise` rejected the story at the `human_review` gate.
  Accepted in full. Two defects fixed without a human decision (the
  `SCOUT_ENRICH_MAX_FILES` knob that both defeated the budget `[INVARIANT]` and
  raised `ValueError` at import, outside `main()`'s `try`; and
  `except (LookupError, ValueError, ImportError, Exception)` with its inert
  `# noqa`). Three questions went to the human, who ratified D1, chose option
  (a) — real integration proof now, not deferred — and approved narrowing the
  Product Contract to exclude shipping.
- 2026-12-22: Implementation complete. Fixed tree-sitter-language-pack API (v2.2.0 uses `get_language()` + `tree_sitter.Parser(lang)`, not `get_parser()`). Fixed Kotlin name resolution (added `simple_identifier` to identifier node types). All ACs verified with manual test fixtures (Python, C++, Kotlin).

## Confusions

<!-- only include when something was genuinely unclear during execution -->
