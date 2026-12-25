# US-087 Install Harness Fewer Processes

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal (one shipped script, behaviour preserved; one test case added)

## Blocked By

None

## Product Contract

`scripts/install-harness.sh` starts fewer processes per run (Phase 19 of
`docs/ROADMAP.md`, toward the 2m00s quick gate) and its observable behaviour
does not change: the same output text, exit codes and files written (bytes and
modes) for every mode (install, `--merge`, `--override`/`--force`, `--update`,
`--dry-run`, `--with-scout`, local and remote source). It stays bash 3.2
compatible.

## Relevant Product Docs

- `docs/ROADMAP.md` → Phase 19
- `scripts/README.md` → `## Shell Conventions`
- `docs/stories/US-063-fewer-processes-shipped-scripts.md` (the earlier cut in this script)

## Acceptance Criteria

- AC1: No `( unset …; git … )` subshell: git in the source repository runs
  without a wrapper function, and the caller's `GIT_DIR`, `GIT_WORK_TREE` and
  `GIT_INDEX_FILE` are unset once, in `load_history`, before the first git that
  reads the source history. The two `rev-parse` probes are one call.
- AC2: The path helpers (`expand_path`, `make_absolute_parent`, the script and
  source folder lookups) set `REPLY` instead of printing into `$( )`; the
  current folder is entered back after each lookup.
- AC3: `was_shipped`, `same_ignoring_cr` and the `.gitattributes` block check
  read the text with bash (`read -d ''`, CRs removed) instead of `tr`/`cmp`/
  `head|tail`, and `was_shipped` hashes through one `git hash-object` with a
  here-string and matches with `case` instead of `grep`. A file bash cannot hold
  (a NUL byte, or no final newline for the hash) takes the old processes.
- AC4: `merge_claude_md` runs one awk (block of the source, marker test and
  merged text together) and no `mktemp`, `grep`, `cp`, `cat` or `rm`; a target
  with a NUL byte gets its merged text written to a file as before. A created
  CLAUDE.md keeps the 0600-minus-umask mode the old `cp` from `mktemp` gave it.
- AC5: Remaining single-command `$( )` get `exec`; `backup_file` and
  `find_python` set `REPLY`; the backup folder's `date` runs at the first backup
  only; `report_update` counts and prefixes lines without `grep`/`sed`.
- AC6: Process creations made by install-harness.sh in a full WSL suite run drop
  by at least half, measured with strace before and after (workpad).
- AC7: No proof dropped: the full suite is green in WSL with every existing case
  unchanged; the new case `install_update_byte_fallbacks` covers the old-process
  fallbacks and passes against both the old and the new script.

## Design Notes

- Bash 5.2 keeps an extra fork in `$( )` with a redirect or `|| true`; `exec`
  inside removes it. A function in `$( )` or a pipe costs a fork per call.
- `read -r -d ''` returns 0 only when it stops at a NUL byte, which is how
  `read_text` knows the file did not fit a bash string.
- Batched copies were not done: `cp -p` writes through an existing target
  (keeps its inode, follows a link) and a `tar` extract replaces it, so the
  per-file copies of `--update`/`--force` stay (see workpad Decisions).

## Invariants & Flex

Mark load-bearing decisions so an implementer — especially a fast/weak model in
auto-accept — knows what must not change. See `docs/HARNESS.md` →
`### Plan Deviation Protocol`.

- `[INVARIANT]` Output text, exit codes and files written by the installer, in
  every mode; bash 3.2 syntax; the install manifest.
- `[INVARIANT]` Every existing test case and assertion stays as it is.
- `[FLEX]` Helper names and structure inside the script; which sites are cut.

Anything not marked is treated as `[INVARIANT]` by default.

## Declared Files

The complete list of files this story may create or modify. Adding a file not
listed here is a deviation when it crosses an `[INVARIANT]` — log it in the
workpad `## Deviations`. In a harness-only repo this lists the docs, skills, and
templates the story touches; once a project adds implementation it also lists the
product source paths. One path per line inside the fence.

```files
scripts/install-harness.sh
tests/run.sh
docs/TEST_MATRIX.md
docs/stories/US-087-install-harness-fewer-processes.md
docs/stories/US-087-install-harness-fewer-processes.workpad.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | n/a |
| Integration | full suite green in WSL (`bash tests/run.sh`); new case `install_update_byte_fallbacks` green against the old and the new script, and red when each fallback is switched off |
| E2E | n/a |
| Platform | Git Bash `TESTS_ONLY` run of the drive-path, CRLF CLAUDE.md, Windows-commit, tilde and byte-fallback install cases; shellcheck 0.12.0 and `tests/script-conventions.sh` clean; the orchestrator's Git Bash `validate.sh quick` is the time measurement |
| Release | n/a |
| Model/Property | Optional unless the story owns a state machine, protocol, or invariant that example tests cannot cover: a property test or a model check (TLA+, Lean) |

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

Execution state lives in `docs/stories/US-087-install-harness-fewer-processes.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- WSL `bash tests/run.sh`: 165 passed, 12 n/a; the new case passes against the
  old script too, and fails with each fallback switched off (workpad).
- WSL strace of the full suite: processes created by install-harness.sh
  4,775 → 1,662 over 145 launches (workpad `## Notes`).
- Git Bash: 5 targeted install cases green; shellcheck 0.12.0 and
  `tests/script-conventions.sh` clean; `scripts/harness-check.sh` ok.
- Git Bash `validate.sh quick` on eb0bd18 (orchestrator, 2026-12-26, all four Phase 19 stories landed): exit 0, 269 s wall (394 s before), 175 passed / 4 n/a.

Optional: when text cannot carry the proof (a visual or device check), keep the
files in a `US-087-artifacts/` folder next to this story and link them by
relative path. For a repo with a UI, copy `docs/templates/feature-map.md` to
`docs/product/features/` to record how to drive each feature.
