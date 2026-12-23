# US-047 CI Runs The Scout Enrichment Cases

## Status

todo

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Product Contract

The Linux CI run of this repository runs every `scout_enrich_*` case. A change that
breaks the search hook turns CI red, also when nobody has the language pack locally.

The human approved the download that this adds to each run on 2026-12-23.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → "CI Does Not Run The Scout Enrichment Cases"
- `docs/stories/US-042-scout-enrich-hook.md` (the hook and its cases)

## Acceptance Criteria

1. CI installs a pinned `tree-sitter-language-pack` and its grammars before the rung,
   and the step fails when the grammars are not usable afterwards.
2. CI fails when any `scout_*` case reports `n/a`, so a missing pack cannot pass
   unseen.
3. A failing case still fails the job.
4. The rung itself is unchanged: on a machine without the pack it still passes, with
   the skipped cases named.

## Design Notes

- `.github/workflows/quick.yml` only. It is local to this repository and never
  installed in a consumer.
- One step makes a virtual environment, installs the pack in it, and puts it first on
  `PATH` for the later steps. The download is tried three times: it comes from GitHub
  releases, and one lost connection must not turn `main` red.
- No cache: about 25 MB takes seconds, and a cache is one more thing that can go stale.
- The rung's output is also kept in a file, which is then searched for
  `n/a: scout_`.

## Invariants & Flex

- `[INVARIANT]` The pack is pinned to an exact version.
- `[INVARIANT]` The workflow keeps `permissions: contents: read` and uses no new action.
- `[INVARIANT]` No file under `scripts/`, `tests/` or `.harness/` changes.
- `[FLEX]` Step names, the number of tries, where the environment lives.

## Declared Files

```files
.github/workflows/quick.yml
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/ROADMAP.md
docs/TEST_MATRIX.md
docs/GARDEN_LEDGER.md
docs/stories/US-047-ci-scout-cases.md
docs/stories/US-047-ci-scout-cases.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | not needed: no script changes |
| Integration | the `run` blocks of the workflow, taken from the file and executed in WSL Debian: green on this code; red with a broken `scout-enrich.py`, with an unusable grammar download, and with a case that reports `n/a` |
| E2E | not needed |
| Platform | the CI run of the pushed commit is green (`ubuntu-latest`) |
| Release | not needed |
| Model/Property | not needed |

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

Closes the backlog item "CI Does Not Run The Scout Enrichment Cases".

## Workpad

Execution state lives in `docs/stories/US-047-ci-scout-cases.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

Add commands, reports, screenshots, or links after validation exists.

Optional: when text cannot carry the proof (a visual or device check), keep the
files in a `US-047-artifacts/` folder next to this story and link them by
relative path. For a repo with a UI, copy `docs/templates/feature-map.md` to
`docs/product/features/` to record how to drive each feature.
