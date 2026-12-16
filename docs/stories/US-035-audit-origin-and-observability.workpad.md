# US-035 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-035-audit-origin-and-observability.md. -->

**Environment:** `win32 Git Bash:F:/Projects/harness-scaffold.worktrees/US-035-audit-origin-and-observability@b77b517`

## Plan

- [x] 1. Read the DienChan audit and the remarks of its author against `audit.md`.
- [x] 2. `audit.md`: a clone outside the repo, what may run without asking, the
  start from the docs, origin, put past fixes back, proof of done stories, the
  report template. Overlapping text replaced.
- [x] 3. `SKILL.md`: the mode description, and `unverifiable` covers proof that runs
  in no rung.
- [x] 4. Every command block extracted from the file and run on WSL and Git Bash.
- [x] 5. Dry run on a clone of this repo, with six past fixes put back.
- [x] 6. Full gate on Git Bash.
- [ ] 7. E2E: a fresh agent follows the new steps on a real repo (arranged by the
  main session).

## Acceptance Criteria

Checked means the text is there and the author's dry run used it. Whether a reader
who did not write it can follow it is what the open E2E row proves.

- [x] AC1 origin per fix group with a SHA, how to find it, other live copies
- [x] AC2 start from the docs, read outside the docs, what a clone lacks, `not run`
- [x] AC3 3 to 6 fixes put back one at a time in a clone outside the repo
- [x] AC4 what may run, what runs in the clone, what needs a question
- [ ] AC5 proof of done stories per kind; the link target `docs/EVIDENCE.md` comes
  with US-036 and is checked by the main session after that lands
- [x] AC6 report template and ledger guidance
- [ ] AC7 the commands run as written; "a first-time reader can follow it" needs E2E

## Validation

- [x] every `bash` block of `audit.md`, extracted and run on WSL Debian and Git Bash
- [x] dry run on a clone of this repo (Notes)
- [x] `bash scripts/validate.sh quick` with shellcheck on `PATH`, Git Bash
- [ ] E2E: a fresh agent given only the skill, on a real repo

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

- 2026-12-16: the packet was approved by the main session under the authority the
  user delegated, not by the user directly.
- 2026-12-16: worktree at b77b517, level with `origin/main` after a fetch.
- Before the change, `audit.md` had 136 lines and none of the new questions: it
  grouped fixes by surface only, and A1 ruled out any check with a subprocess.
- Dry run, by the author of the text, so weaker than E2E:
  - Start: `install-harness.sh` into an empty folder from the clone, `reached`. The
    clone lacked nothing. `docs/ADOPTION.md` names the local clone
    `harness-experimental`, an old name of this repo.
  - Origin, `e5b234f` (a pipe into `head` under `pipefail`): `default of bash and head
    @ 7d3f1dc`, found by the blame block. On DienChan, read only, the search block
    puts `419380f` first for the copied test server and lists the live copies.
  - Put back, on WSL, where `quick` takes 7 s (no shellcheck there):

    | fix put back | how | noticed by |
    | --- | --- | --- |
    | `e5b234f` commit-lint pipe into `head` | patch | nothing |
    | `6b20f5c` secret scan is case-sensitive | patch | `quick`, `secret_scan_mixed_case` |
    | `54deeae` install into the current folder | patch | `quick`, `install_drive_target` |
    | `d7a7892` untracked files not scanned | by hand | `quick`, `deviation_scan_untracked_markers` |
    | `ab2f446` fence rules | by hand | `quick`, `deviations_fence_shapes` |
    | `0bd0032` push skill: empty range not stopped | by hand | nothing |

    `0bd0032` is skill text; `secret-scan.sh` has refused an empty range since.
    `e5b234f` fails only under load. shellcheck did not run for these rows.
  - Proof of done stories: US-026 (script) fits: the case failed before the fix and
    after a mutation. US-024 (template text) has greps and a review, but no agent that
    used the new row.
- What the dry run changed in the text: the search block no longer needs a variable
  from the block before it; the blame block prints the file name; a patch that
  applies `with conflicts` counts as a fix that no longer applies (seven of the
  eleven fixes tried with a patch conflicted); slow rungs (382 s on Git Bash with other
  agents running) start with the closest check.

## Confusions

- The new text tells the auditor to keep the tests of a fix in place, so a
  plain `git revert` does not fit: it takes the tests out together with the fix.
- `README.md` describes the audit mode in one line that does not name the new
  questions. It is not a declared file, so it is unchanged.
