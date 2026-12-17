# US-040 Update Names the Replaced Files That Had Local Edits

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

Risk flags: Public contracts (the installer's output and one exit code), Existing
behavior (`--update` on consumer repos). No hard gate: what is replaced, kept and backed
up stays the same.

## Product Contract

`install-harness.sh --update` says which of the files it replaces, or with `--dry-run`
would replace, held edits of the project, and which files of an older harness are still
there. Nothing a project wrote drops out of use without being named.

Backlog: "Installer Update Does Not Say Which Replaced Files Had Local Edits".

## Relevant Product Docs

- `docs/ADOPTION.md` ("Upgrading an Existing Install")

## Acceptance Criteria

- AC1: After an update, and after its dry run, the last lines name each replaced file
  whose text matches no version this harness ever committed at that path, and the
  managed `CLAUDE.md` block by the same rule. Line endings do not count as an edit.
- AC2: A file that is only an older harness version is not named.
- AC3: When the source has no full git history (a remote install, a download, a shallow
  clone), the installer says it cannot tell, and does not stay silent.
- AC4: A file an older harness shipped and this one does not is named when it is still
  there, and it is never deleted. A file outside `.claude/skills/` that the project
  has changed since, such as its `README.md`, is not named.
- AC5: Backups are ignored by git without a change to the project's `.gitignore`.
- AC6: Without a terminal, `--dry-run` works without `--yes`; any other run without
  `--yes` stops before it writes and names the option.
- AC7: Replayed on the three consumers as they were before their last update, it names
  the files whose edits were found by hand then.

## Design Notes

- The backlog asked for hashes recorded at install time. The three consumers have no
  such record, so their next update would still be blind. The git history of the source
  holds every shipped version, needs no new file in the consumer, and works for them now.

## Invariants & Flex

- `[INVARIANT]` The set of files written, kept and backed up does not change.
- `[INVARIANT]` When in doubt a file is named: a false name costs a look, a missing one
  loses work.
- `[FLEX]` Wording, the git and awk calls.

## Declared Files

```files
scripts/install-harness.sh
tests/run.sh
docs/ADOPTION.md
docs/stories/US-040-update-names-local-edits.md
docs/stories/US-040-update-names-local-edits.workpad.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/GARDEN_LEDGER.md
docs/TEST_MATRIX.md
docs/ROADMAP.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | new cases in `tests/run.sh`, red first, each rule killed by a mutation; `bash scripts/validate.sh quick` |
| Integration | replay on clones of the three consumers before and after their last update |
| E2E | none |
| Platform | Git Bash; Linux CI after the push |
| Release | none |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`): record in the workpad
`## Deviations` when an acceptance criterion, its proof method, or the declared file
list has to change.

## Harness Delta

The change is the delta.

## Workpad

Execution state lives in `docs/stories/US-040-update-names-local-edits.workpad.md`.

## Evidence

`bash scripts/validate.sh quick`: 100 of 100 cases, shellcheck clean, no skip. On the
three consumers as they were before their last update it names every file found by hand
then (DienChan 4, JustMessenger 2, LeanGoes-Dict 0) and two real one-line edits in
DienChan that were missed. Mutations, limits and a fixed defect: the workpad `## Notes`.

Pushed: aafb841..7439256 to origin/main on 2026-12-17. Linux CI run 50070470850 green.
