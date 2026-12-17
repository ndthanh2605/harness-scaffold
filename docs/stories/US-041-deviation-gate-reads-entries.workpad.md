# US-041 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-041-deviation-gate-reads-entries.md. -->

**Environment:** `win32 Git Bash:F:/Projects/harness-scaffold.worktrees/US-041-deviation-gate-reads-entries@cc65137`

## Plan

- [x] 1. Cases first, seen red
- [x] 2. `scripts/harness-check.sh`
- [x] 3. Replay on every committed workpad version
- [x] 4. Mutations, full gate
- [x] 5. Docs, matrix row, backlog item for the dry-run finding

## Acceptance Criteria

- [x] AC1 open entries fail, however worded
- [x] AC2 text that is not an entry passes
- [x] AC3 what may be an entry still fails
- [x] AC4 replay explained

## Validation

- [x] `bash scripts/validate.sh quick` on Git Bash with shellcheck: 103 of 103 cases, no skip
- [x] the three new cases and `harness_check_packet_rules` on WSL Debian with mawk
- [x] replay on 555 workpad versions; the new gate on clones of the three consumers
- [x] 29 mutations: 28 caught, one changes nothing

## Deviations

None.

## Notes

- 2026-12-17: HEAD: cc65137. The human approved this item in chat, up to `human_review`.
- 2026-12-17: **Replay** (versions: this repository 159, DienChan 353, JustMessenger 4,
  LeanGoes-Dict 39). Newly failing: DienChan E02 US-021 and US-023 (one version each) and
  E05 US-010 (six), all worded `(status: open, ...)` or similar. No longer failing: three
  versions of the US-032 workpad here, whose Notes quote the text.
- 2026-12-17: **The new cases did not run in the first full gate.** They were missing from
  `ALL_CASES`, so "all 100 case(s) passed" said nothing about them. The count gave it away.
  They are listed now; the runner gap is in the backlog.
- 2026-12-17: **Mutations.** Three of the first run survived through gaps in the cases
  (backtick parity, a fence left open by the workpad before, a plain `###` heading after a
  ratified entry), which were strengthened. The one left removes the workpad-only
  condition; it only saves time, as nothing reads the result for a packet.
- 2026-12-17: **Limits.** An entry inside a closed fence or comment now passes. That
  includes one between an unclosed fence and the end of a later one, which Markdown also
  shows as code. Prose that starts a line with `D1` and holds `(status: open)` still
  fails. An entry with no status, or one that is neither open nor ratified, passes as
  before; `deviations.sh` lists it as `unknown` (none today in the four repositories).
- 2026-12-17: No independent review (`harness-supervise`) was run.
- 2026-12-17: in_progress → human_review.
- 2026-12-17: The human approved in chat ("duyet"). human_review → merging.
- 2026-12-17: Pushed `cc65137..46f161d`, Linux CI run 50082314331 green. merging → done.

## Confusions

None.
