# US-028 Installer Update Mode

## Status

done

<!-- State machine — transition only when the gate is fully met:
  todo         → in_progress  : agent fills in US-028-installer-update-mode.workpad.md (new-story.sh created it), runs pull skill, begins implementation
  in_progress  → human_review : workpad checked, validation green, deviations recorded + ratified, no uncommitted changes
  human_review → merging      : human approves in chat, recorded in workpad Notes
  human_review → rework       : human posts actionable feedback
  rework       → in_progress  : agent resets workpad, re-implements
  merging      → done         : pushed to origin/main, test matrix updated, Evidence complete
  any          → blocked      : external blocker documented, human action needed
-->

## Lane

normal

Risk flags: Public contracts (the installer CLI is what consumers and their
scripts call), Existing behavior (`copy_file()` runs on existing installs and
is covered by the `install_*` cases). No hard gate applies: every file that
update mode overwrites is backed up first, as `--force` already does. If a
design change would overwrite without a backup, that is the "data loss"
hard gate: stop and ask.

## Product Contract

Backlog: "Installer Cannot Update Managed Files Without Overwriting Seeds".
Today a consumer cannot take a harness upgrade safely. `--merge` keeps every
existing file, so changed managed files (skills, templates, `HARNESS.md`,
gate scripts) never arrive. `--force`/`--override` deliver them but also
replace the files the consumer has filled in, such as `docs/TEST_MATRIX.md`.

After this story, `install-harness.sh --update` brings an existing install up
to date:

- A **managed** file (a manifest entry installed at its own source path)
  that differs from the source is backed up to `.harness-backup/<stamp>/`
  and replaced. One that matches the source, line endings aside, is left
  alone.
- A **seed** (a `src:dst` manifest entry) that exists is never touched. A
  missing seed is created, as on a fresh install.
- `CLAUDE.md` is merged by marker, as in every mode.
- A target without `docs/HARNESS.md` (one this installer never set up) is
  refused, so a project with its own `docs/` is never overwritten by mistake.

Three manifest entries become seeds, because consumers fill them with their
own content. Evidence from read-only comparison on 2026-12-14:
`docs/stories/backlog.md` carries consumer content in both DienChan (+89
lines) and LeanGoes-Dict (+77); `docs/stories/README.md` is rewritten in both
(DienChan uses it as its story index, +410 lines); `docs/ARCHITECTURE.md`
says itself that a project adapts it after its spec and stack decision.
Consumers still receive them at the same paths.

`--merge`, `--override`, `--force` and `--dry-run` keep their current
behavior.

## Relevant Product Docs

- `docs/ADOPTION.md` (install modes for consumers)
- `README.md` → Overlay model
- Decision 0007 (overlay authority; `CLAUDE.md` merged by marker)

## Acceptance Criteria

- AC1: `--update` on an existing install replaces each managed file whose
  content differs from the source, writes the old copy under
  `.harness-backup/<stamp>/` at the same relative path, and logs it as
  `updated`.
- AC2: `--update` leaves every existing seed byte-identical, including the
  three new ones (`docs/ARCHITECTURE.md`, `docs/stories/README.md`,
  `docs/stories/backlog.md`), and creates a seed that is missing.
- AC3: `--update` skips a managed file that matches the source once CR
  characters are ignored, so a CRLF checkout is neither rewritten nor backed
  up. A second `--update` run in a row reports `updated: 0`.
- AC4: `--update` on a target without `docs/HARNESS.md` exits 1, writes
  nothing, and its message says how to install instead.
- AC5: A fresh install still creates the three new seeds with the same
  content as before, and the existing `install_*` cases stay green unchanged.
- AC6: `--help` and `docs/ADOPTION.md` document `--update`, and the README
  overlay diagram lists the seeds.

## Design Notes

- Commands: `scripts/install-harness.sh --update [--dry-run] [--yes]`.
- Domain rules: a seed is recognised by structure alone, `src != dst` in the
  manifest heredoc. There is no second list of kept files and no state file
  in the consumer repo.
- The update branch in `copy_file()` comes before the `FORCE` branch, so
  `--update --force` still keeps seeds.
- Comparison: `cmp -s` first; only on a difference, compare again with CR
  stripped. Remote mode downloads the source to a temporary file first.
- Out of scope: deleting files the manifest no longer ships; a menu entry
  for update in the interactive conflict prompt.

## Invariants & Flex

- `[INVARIANT]` The manifest stays the single `done <<'EOF'` heredoc in
  `src` or `src:dst` form; `scripts/harness-check.sh` parses it.
- `[INVARIANT]` `--merge`, `--override`, `--force` keep their behavior;
  `install_fresh_and_idempotent` and `install_merge_keeps_own_content` pass
  without edits.
- `[INVARIANT]` Update mode never overwrites a file without a backup, and
  never writes a seed that exists.
- `[INVARIANT]` No new state file is written into consumer repos.
- `[INVARIANT]` Installed paths stay the same for consumers: the new seeds
  install at `docs/ARCHITECTURE.md`, `docs/stories/README.md`,
  `docs/stories/backlog.md`.
- `[FLEX]` Helper names, log wording beyond `updated`, how the temporary
  source file is handled, and how the proof is split into test cases.

## Declared Files

```files
scripts/install-harness.sh
docs/templates/seed/ARCHITECTURE.md
docs/templates/seed/stories/README.md
docs/templates/seed/stories/backlog.md
tests/run.sh
docs/ADOPTION.md
README.md
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/ROADMAP.md
docs/GARDEN_LEDGER.md
docs/stories/US-028-installer-update-mode.md
docs/stories/US-028-installer-update-mode.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | |
| Integration | `tests/run.sh` new case(s): update over an edited install (AC1–AC3), refusal without `docs/HARNESS.md` (AC4); existing `install_*` cases unchanged (AC5); `bash scripts/validate.sh quick` green with shellcheck on `PATH` |
| E2E | `--update --dry-run` against a copy of `F:\Projects\DienChan` in the scratchpad (never the real repo): seeds and consumer docs reported as kept |
| Platform | Linux CI run green |
| Release | |
| Model/Property | n/a |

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

Backlog items filed: "Quick Gate Is Back Near 2m00s After the Update-Mode
Cases", "ADOPTION.md Says the Installer Overwrites CLAUDE.md".

## Workpad

Execution state lives in `docs/stories/US-028-installer-update-mode.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- Commits `83410d0` (packet, backlog accepted), `64d94a3` (`--update`,
  seeds, cases, docs, backlog items), `7b0a310` (supervise result),
  `1e3bfbb` (approval).
- Pushed: 485f0f6..1e3bfbb to origin/main on 2026-12-14.
- AC1–AC3: case `install_update_keeps_seeds`: changed
  `docs/templates/story.md` replaced and its backup holds the project line;
  the four edited seeds byte-identical; missing `GARDEN_LEDGER.md` created;
  CRLF `GLOSSARY.md` neither rewritten nor backed up; a second run over a
  `file://` source reports `Created: 0, updated: 1,` (only the file changed
  in between) and keeps `scripts/validate.sh` executable.
  `harness-supervise` reran two `--update` runs in a row: both `updated: 0`.
- AC4: case `install_update_needs_install`: exit 1, "has no
  docs/HARNESS.md. Install first", nothing written.
- Mutations (workpad Notes): M1 seed skip, M2 backup, M3 CR compare, M4
  guard, each applied (`cmp`) and killed.
- AC5: the three seeds are byte-identical to their `485f0f6` sources;
  `install_fresh_and_idempotent` and `install_merge_keeps_own_content`
  unchanged and green.
- AC6: `--help`, `docs/ADOPTION.md` "Upgrading an Existing Install", README
  overlay diagram.
- E2E: `--update --dry-run`, then `--update`, on a scratch copy of DienChan:
  created 6, updated 25, skipped 18; `TEST_MATRIX.md`,
  `HARNESS_BACKLOG.md`, `stories/README.md`, `stories/backlog.md`,
  `ARCHITECTURE.md` byte-identical to DienChan's.
- `bash scripts/validate.sh quick` with shellcheck 0.12.0: 44 cases,
  `=== validate:quick passed ===`, real 1m50.7s, 1m53.3s and 1m44.4s
  (baseline at `83410d0` the same day: 1m35.6s).
- Platform: Linux CI run 49249296255 on `1e3bfbb` green:
  `all 44 case(s) passed.`, `=== validate:quick passed ===`.
