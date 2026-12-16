# US-032 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-032-deviation-log.md. -->

**Environment:** `win32 Git Bash:F:/Projects/harness-scaffold.worktrees/US-032-deviation-log@0fb7713`

## Plan

- [x] 1. Cases first in `tests/run.sh` (`deviations_*`), one per parsing trap and
  per rule, registered in `ALL_CASES`; red before the script exists (AC1-AC7).
- [x] 2. `scripts/deviations.sh`: one awk pass over all workpads (comments and
  fences skipped, status and `Crosses invariant` parsed, filters, summary line).
- [x] 3. One mutation per rule, each confirmed applied (the file differs) and
  killed by a case.
- [x] 4. AC1: independent count on this repo (Python, strips comments and
  fences) compared with the script entry by entry.
- [x] 5. Ship: manifest entry (exec bit 100755), `scripts/README.md`,
  `README.md`, `docs/HARNESS.md` paragraph, `docs/TEST_MATRIX.md` row.
- [x] 6. Full gate on Git Bash and on WSL Debian (mawk).

## Acceptance Criteria

- [x] AC1 every real entry listed once with the fields; last line counts; independent count matches
- [x] AC2 all four workpad locations read
- [x] AC3 `--status`, `--story`, `--invariant` filter and combine; `US-03` does not match `US-031`
- [x] AC4 comments, fences, spacing, text after the status, CRLF, odd titles, wrapped fields
- [x] AC5 bad or missing status listed as `unknown`; missing field shown as missing
- [x] AC6 no match or no workpad exits 0 with a message; wrong usage exits 2; nothing written
- [x] AC7 help says the log covers only the current tree

## Validation

- [x] `TESTS_ONLY="<case> ..." bash tests/run.sh` — each rule, green then red under mutation: 56 applied (file differs), 56 killed
- [x] `bash scripts/deviations.sh` vs a Python count on this repo — AC1
- [x] `bash scripts/validate.sh quick` (shellcheck on `PATH`) — whole gate
- [x] the same suite on WSL Debian (mawk)

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

### D1 — AC1, AC5 and AC6 widened after supervise: warnings and the unknown count  (status: ratified)
- Planned: AC1 ends with the number of entries and how many are open; AC5 lists
  an unreadable status as `unknown`; AC6 says no match exits 0 and nothing is
  written.
- Actual / proposed: the last line also counts `unknown` entries (and the
  warnings, when there are any); a heading with several `(status: ...)` is
  `unknown`; `Invariant crossed:` is read like `Crosses invariant:`; a warning
  on stderr names the workpad when a `## Deviations` section mentions `D<n>` or
  `status:` but yields no entry, when a heading looks like an entry but is not
  `### D<n>` (`#### D2`, `### **D4**`, `### Deviation 7`), and when a workpad
  ends inside an open comment or fence. Warnings are shown for the workpads
  `--story` selects even when no entry matches, and the exit code stays 0.
- Crosses invariant: the proof and the options and exit codes of AC1, AC5 and
  AC6 (every AC is an `[INVARIANT]` by default); the exit codes themselves do
  not change.
- Why: the supervise review reproduced entries that the first version dropped
  without any sign (fence shapes, bold or non-`###` deviations, a workpad ending
  in an open comment); a report must not drop a deviation silently.
- Resolution: ratified by the main session on 2026-12-15 under the authority
  the user delegated that day, not by the user directly. The packet's AC1, AC5
  and AC6 now carry the wording.

### D2 — `.gitattributes` added to Declared Files  (status: ratified)
- Planned: Declared Files without `.gitattributes`.
- Actual / proposed: one line for `scripts/deviations.sh` in the managed block,
  written by `install-harness.sh --merge`.
- Crosses invariant: the declared file list.
- Why: US-033 landed first, and its case `install_gitattributes_manifest` requires
  the block to name every shipped script.
- Resolution: ratified by the main session on 2026-12-16, under the authority the
  user delegated on 2026-12-15; not ratified by the user directly.

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-15: Worktree F:/Projects/harness-scaffold.worktrees/US-032-deviation-log
  on branch story/US-032-deviation-log, based on main. Result: clean. HEAD: 0fb7713
- 2026-12-15: Intake done and approved by the human's delegation of 2026-12-15.
  todo → in_progress. Sibling worktree US-033 is being built by another agent;
  edits to `tests/run.sh`, the install manifest, `docs/TEST_MATRIX.md` and
  docs are kept small and local.
- 2026-12-15: Independent count (a Python script that strips comments and
  fences, written apart from the awk): this repo 27 entries, 0 open, the same
  27 lines as `deviations.sh`. A copy of DienChan's `docs/stories` (read only,
  copied to scratch): 98 entries, 0 open, identical under gawk and mawk. The
  first Python count read 97: a plain regex took `<!-- Trang N -->` inside
  backticks in E03-US-009 D3 for a comment and swallowed D2; the script and the
  second Python pass keep inline code out of comment handling.
- 2026-12-15: Mutations: 56 applied, 56 killed. Three first survived; two got
  new case lines. "CR not stripped" survives on Git Bash (its gawk opens files
  in text mode and drops the CR) and is killed on WSL (mawk keeps it).
- 2026-12-15: Gate: Git Bash with shellcheck on `PATH`, 66 cases, ends
  `=== validate:quick passed ===`. WSL Debian (mawk 1.3.4): 66 cases pass; the
  gate ends `passed with 1 skipped check(s)` because shellcheck is not
  installed there. Not done: Linux CI `quick.yml` (the branch is not pushed).
- 2026-12-15: Supervise result (tip 01ece82): the reviewer matched all real
  entries on both repos (27/27, 98/98) but reproduced silent drops: fences
  opened on a list item, inline code at the start of a line, four-backtick and
  four-tilde fences; deviations that are not `### D<n>` headings; a workpad
  ending in an open comment or fence; no test for the per-file reset; the
  `Invariant crossed:` label; a doubled `(status: ...)`. Fixes, failing cases
  first: fences follow CommonMark (list markers stripped, character and length
  remembered, only a same-character run of at least that length with nothing
  after it closes); warnings on stderr for the three unreadable shapes, shown for
  the workpads `--story` selects even when nothing matches, with `warnings: K`
  in the last line; `unknown: U` in the last line; `Invariant crossed:` read; a
  doubled status is `unknown`; `--help` and `scripts/README.md` state the heading
  form and that entries are read under any heading. Logged as D1 (ratified by
  the main session).
- 2026-12-16: Output before and after on both real repos: this repo differs only
  in the last line (`unknown: 0`; the workpad's own D1 is the one new entry
  once committed). DienChan copy (98 entries): only E05-US-010 D5 (its
  invariant is now read), the last line, and exactly two warnings, E02-US-023 and
  E07-US-009; the same under mawk. New mutations: 32 applied, 32 killed
  (`\r` not stripped only under mawk). The per-file reset of the comment and the
  fence is now killed by `deviations_warn_unclosed_and_reset`.
- 2026-12-16: Re-check N1 (tip 370bb5c): an unreadable deviation gave no warning
  when its `## Deviations` section also held a readable entry. Fixed: in that
  section a line that starts with indentation, a list marker, hashes and
  emphasis, then `D<n>`, and has `(status:` later, and is not a well-formed
  heading, warns (`**D2 (status: open).**`, `- D3 (status: open)`, ` ### D4`,
  `###D5`, `1. D8 (status: open)`). A line warning, or a lookalike-heading warning,
  inside the section suppresses the section-level warning, so one file does not
  warn twice for the same thing. Case `deviations_warn_in_section` (failed
  first). Mutations: 12 applied, 12 killed (two needed a fixed pattern or one
  more case line: a second section after a warned one). Real data unchanged:
  the same entries; DienChan copy still warns only for E02-US-023 and
  E07-US-009, one each, now with the line wording; none in this repo.
- 2026-12-16: Corrections and accepted limits. A fence indented four or more
  spaces IS treated as a fence (the script strips indentation; CommonMark would
  call it indented code). Accepted limit: a code span that wraps over several
  lines before a `<!--` can hide entries if a later `-->` closes it, because the
  backtick guard counts per line. Accepted by the re-check: only `## Deviations`
  counts as the section (N2), and rare false warnings (N3).
- 2026-12-16: **Approved under delegation** by the main session, not by the user
  directly. Supervised twice; the last fix (N1) was checked by the main session
  with its own fixtures and a DienChan copy, not by a third supervise run.
  Rebased onto `03c60f0`; the TEST_MATRIX conflict kept both rows. in_progress →
  human_review → merging.
- 2026-12-16: Pushed `03c60f0..f7e10c8`, Linux CI run 49699905103 green. merging →
  done.
