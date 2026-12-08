# US-012 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-012.md. -->

**Environment:** `local:F:/Projects/harness-scaffold@76d7605`

## Plan

- [x] 1. Add the shipped-citation rule to `scripts/harness-check.sh` (manifest block)
- [x] 2. Fixtures AC1–AC5 in a temp clone
- [x] 3. `docs/HARNESS.md` L0 description; `validate.sh quick` (AC6)
- [x] 4. TEST_MATRIX row, backlog status, ROADMAP tick
- [x] 5. harness-supervise

## Acceptance Criteria

- [x] AC1 path citation in a shipped skill → rc 1, file:line + fix
- [x] AC2 bare `Decision 0009` / `ADR-0009` (any case) → rc 1
- [x] AC3 CLAUDE.md: inside managed block fails, outside does not
- [x] AC4 non-shipped files → no finding
- [x] AC5 no `install-harness.sh` → rule does not run
- [x] AC6 this repo green; HARNESS.md L0 names the rule

## Validation

- [x] fixtures (temp clone) — AC1–AC5
- [x] `bash scripts/validate.sh quick` — AC6

## Deviations

None.

## Notes

- 2026-12-08: Intake cleared (normal lane, 1 flag: existing behavior, stricter only). Scope from ROADMAP Phase 2 at the human's request ("lam 1 va 2"). Pre-check: a grep over all 45 manifest sources plus CLAUDE.md finds 0 citations today, so the rule starts green.
- 2026-12-08: Synced with origin/main. Result: clean (already up to date; local is 1 commit ahead with the unpushed survey commit). HEAD: 76d7605
- 2026-12-08: Status todo → in_progress.
- 2026-12-08: Rule added in the manifest block of `scripts/harness-check.sh`. `cite_viol` reads grep output through `< <(...)`, not a pipe: a pipe would run the loop in a subshell and lose the `violations` count. [FLEX] internal code.
- 2026-12-08: First fixture run printed only `docs/decisions/0008`; widened the path part of the regex to print the whole file name. A sed edit dropped the `\.` escape (`(.md)?`); caught on reread, fixed to `(\.md)?`. [FLEX] regex spelling.
- 2026-12-08: All fixtures pass on the final rule (see TEST_MATRIX US-012 row), plus edges: `ADR 0003` fails; `Decision 12345` and `docs/decisions/README.md` do not. `validate.sh quick` green on this repo.
- 2026-12-08: Committed `f6a9d40`, then ran harness-supervise.

### harness-supervise (2026-12-08, fresh agent, range 76d7605..f6a9d40)

Verified: Declared Files 7/7 touched files declared; Deviations "None."; invariants hold (rule inside the installer guard, old HARNESS.md check kept, manifest unchanged); AC1–AC6 reproduced with the agent's own fixtures (plus CRLF shipped file, CRLF CLAUDE.md, 3 citations on one line, exit code really 1, no `set -u` errors). Needs a decision: backlog/ROADMAP closed before the gate; Evidence still `Pending.`. Gaps with repros:
1. Citations on the `HARNESS:BEGIN`/`END` marker lines were skipped, though the installer ships both lines.
2. The check matched `HARNESS:END` anywhere, the installer only `<!-- HARNESS:END -->`; a prose mention truncated the scan.
3. Regex misses: `../decisions/0008-*.md`, relative `decisions/NNNN-*` links, `Decisions 0012`, `Decision #0014`, `ADR_0015`, `decision record 0016`.
4. False positives: `decision 2026`, `ADR 2026`.
Unverified: `` under BSD grep.

- 2026-12-08: All four gaps fixed in US-012 (regex spelling and internal code are [FLEX]; no AC changed). Markers matched exactly as the installer does, range inclusive; regex drops `` for a portable leading-char class, trimmed in `cite_viol`; a citation needs exactly 4 digits that do not read as a year 19xx/20xx. All AC fixtures and all supervise probes rerun green (TEST_MATRIX US-012 row). Backlog status set back to "implemented, awaiting human review" and the ROADMAP tick removed until the story is done.
- 2026-12-08: Status in_progress → human_review. Awaiting human approval in chat.
- 2026-12-08: A concurrent session on the same `main` checkout pushed to `b0d36ef`, which carried `76d7605..aacbd95` to origin/main before review. Rule and status verified intact after its push; `validate.sh quick` green.
- 2026-12-08: Human approved US-012 in chat ("duyet"). Status human_review → merging → done.

## Confusions
