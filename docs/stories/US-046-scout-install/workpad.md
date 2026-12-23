# US-046 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in
     overview.md, design.md, execplan.md and validation.md. -->

**Environment:** `DESKTOP-16SL53V:C:/ndthanh/Codes/harness-scaffold.worktrees/US-046-scout-install@b45326d`

## Plan

- [x] Wrapper script and its cases
- [x] Merge of `settings.json` and its cases
- [x] Installer option, update rule, status, and their cases
- [x] Real session, timing, mutants, both platforms
- [x] Documents and the decision record
- [x] `harness-supervise`; the human approved in advance and left the review to the agent

## Acceptance Criteria

- [x] AC1: no trace without the option (`scout_install_modes`)
- [x] AC2: installed and registered once in every mode (`scout_install_modes`)
- [x] AC3: the rest of `settings.json` kept, backup, idempotent (`scout_install_merge`)
- [x] AC4: refusals before the first write (`scout_install_refusals`)
- [x] AC5: `--update` (`scout_install_modes`)
- [x] AC6: nothing downloaded, state reported (`scout_install_status`)
- [x] AC7: the hook never fails (`scout_hook_wrapper`, `scout_registered_command`)
- [x] AC8: dry run (`scout_install_modes`)

## Validation

- [x] `scripts/validate.sh quick` on Windows and Linux
- [x] 35 mutants, two real sessions, timing: see `validation.md`

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

### D1 — changes to the approved design  (status: ratified)

- Planned: `settings.json` is parsed and written again with the same layout; the
  installer reads what is missing by itself.
- Actual: the entry is inserted as text, so no other byte changes. `scout-enrich.py`
  got `--status` and `--download-grammars`, so that the list of languages stands in
  one place and the grammars command is short enough to type.
- Crosses invariant: the interface contract in `design.md` (unmarked, so
  `[INVARIANT]` by default). The marked ones hold: only a person runs
  `--download-grammars`.
- Why: writing the file again would have reformatted the project's own content.
- Resolution: ratified by the human on 2026-12-23 ("approve D1, review it yourself
  and push to main").

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-23: The human approved the design (opt-in, merge rules, nothing
  downloaded, `--update` rule) and asked for a separate worktree.
- 2026-12-23: The packet was first numbered US-045; another session pushed a story
  with that number first, so it became US-046 before it was pushed.
- 2026-12-23: `harness-supervise` found ten items. Fixed, each with a case: `py` could
  download a Python (against an `[INVARIANT]`), a read-only `settings.json` was found
  too late, a Python in a non-ASCII folder was not recognised, a project's `json.py`
  could run, a linked `.claude` was written through, the exact entry was not checked,
  and the pip advice did not work on Debian. D1 is ratified.
- 2026-12-23: Synced with origin/main (rebase onto US-045). Result:
  conflicts-resolved (`docs/TEST_MATRIX.md`, both rows kept). The branch also carries
  a one-line edit of the US-042 packet, committed at the human's request.
- 2026-12-23: On this machine `python3` and `python` are empty Store aliases that
  cost about 0.17 s each. Trying `py` first on Windows took 0.4 s off a search.

## Confusions

<!-- only include when something was genuinely unclear during execution -->
