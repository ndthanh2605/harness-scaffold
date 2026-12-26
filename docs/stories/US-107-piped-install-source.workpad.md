# US-107 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-107-piped-install-source.md. -->

**Environment:** `local:F:/Projects/harness-scaffold.worktrees/us-107@121e1c3`

## Plan

- [x] Add `install_piped_ignores_cwd_checkout` to `tests/run.sh` (and `ALL_CASES`); run it red on the unfixed script
- [x] Guard the checkout detection in `scripts/install-harness.sh` on `BASH_SOURCE[0]` being a regular file
- [x] Targeted cases + shellcheck; matrix row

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

- 2026-12-26: Opened by the orchestrator from a supervise finding (pre-existing bug, reproduced by a reviewer). Lane: normal.
- 2026-12-26: Red before the fix (`TESTS_ONLY=install_piped_ignores_cwd_checkout bash tests/run.sh` on the unfixed script):
  `FAIL: install_piped_ignores_cwd_checkout: install-harness.sh --update (piped from <project>/scripts): expected output containing 'Harness source: file:///C:/Users/Hypocrite/AppData/Local/Temp/tmp.7Zdx0IL5rl/fx.55041', got: skip     .gitattributes (managed block already current)  Done. Created: 0, updated: 0, skipped: 7.`
- 2026-12-26: Green after the fix: `install_piped_ignores_cwd_checkout`, `cdpath_root_lookup`, `install_gitattributes_every_mode`, `install_source_problems`, `install_remote_source` all ok; `script_conventions*` ok; `shellcheck scripts/install-harness.sh tests/run.sh` clean. `bash scripts/validate.sh quick` passed (5 n/a skips, Windows).
- Decision (orchestrator's delegate): the guard is "`BASH_SOURCE[0]` non-empty and a regular file", so `bash <(curl ...)` (`/dev/fd/N`) also counts as remote. The `SCRIPT_PATH` fallback to `$0` stays for the later uses of `SCRIPT_DIR`.
- Decision (orchestrator's delegate): no doc change. `docs/ADOPTION.md` and the `--help` "Source:" text already say a `curl | bash` run downloads from `HARNESS_SOURCE_BASE_URL`; they never described the bug.
- Decision (orchestrator's delegate): the base is the fixture folder itself as a `file://` URL (`file_url`, as `install_remote_source` does), not a `git archive`: the marker appended to the base's `scripts/README.md` proves which source was used.

## Confusions

<!-- only include when something was genuinely unclear during execution -->
