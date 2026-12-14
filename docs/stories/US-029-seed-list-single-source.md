# US-029 Seed List Single Source

## Status

done

<!-- State machine — transition only when the gate is fully met:
  todo         → in_progress  : agent fills in US-029-seed-list-single-source.workpad.md (new-story.sh created it), runs pull skill, begins implementation
  in_progress  → human_review : workpad checked, validation green, deviations recorded + ratified, no uncommitted changes
  human_review → merging      : human approves in chat, recorded in workpad Notes
  human_review → rework       : human posts actionable feedback
  rework       → in_progress  : agent resets workpad, re-implements
  merging      → done         : pushed to origin/main, test matrix updated, Evidence complete
  any          → blocked      : external blocker documented, human action needed
-->

## Lane

normal

Risk flags: Public contracts (`install-harness.sh --help` text that consumers
read). No hard gate: installer behavior does not change, and the new check
only runs where `scripts/install-harness.sh` exists (this repo; it is not
shipped).

## Product Contract

Backlog: "Seed List Is Copied Into Three Docs" (promoted by the US-028 sweep,
ledger row `manifest-list-in-prose`).

The installer marks a seed by structure: a `src:dst` manifest entry. The
names of the six seeds are also written by hand in `--help`, in
`docs/ADOPTION.md` "Upgrading an Existing Install", in the `README.md`
overlay diagram, and in the README "Seeds, not copies." bullet. The last one
has already drifted: it names 3 of the 6 seeds.

After this story, `docs/ADOPTION.md` "Upgrading an Existing Install" is the
one place that names the seeds, as a fenced block with info string `seeds`,
one installed path per line. `--help` and both README spots describe seeds
by rule and point to that section. `scripts/harness-check.sh` fails when that
block and the manifest's seed targets differ in either direction, and its
message says how to fix it.

## Relevant Product Docs

- `docs/ADOPTION.md` → Upgrading an Existing Install
- `README.md` → Overlay model

## Acceptance Criteria

- AC1: `docs/ADOPTION.md` "Upgrading an Existing Install" holds a fenced
  ```` ```seeds ```` block listing each seed's installed path, one per line.
  It equals the set of `dst` of every `src:dst` manifest entry.
- AC2: `install-harness.sh --help`, the README overlay diagram and the README
  "Seeds, not copies." bullet no longer list seed names; each says a seed is
  a `src:dst` manifest entry and points to `docs/ADOPTION.md`.
- AC3: `scripts/harness-check.sh` exits 1 when (a) a manifest seed target is
  missing from the `seeds` block, (b) the block names a path that is not a
  manifest seed target, or (c) the block is missing. Each message names the
  path (or the missing block) and the fix. CRLF in either file does not
  cause a false failure.
- AC4: A new `tests/run.sh` case, registered in `ALL_CASES`, proves AC3
  (a)–(c) on a fixture and that the unmodified fixture passes.
- AC5: Installer behavior is unchanged: every `install_*` case passes without
  edits.

## Design Notes

- Commands: `bash scripts/harness-check.sh`.
- Domain rules: the rule reuses the manifest heredoc that the existing
  manifest drift check already parses, and sits behind the same
  `[ -f scripts/install-harness.sh ]` guard. The `seeds` block is read from
  `docs/ADOPTION.md` only; if that file is absent the check reports (c).
- Out of scope: generating `--help` from the manifest; any other prose list
  of manifest files.

## Invariants & Flex

Mark load-bearing decisions so an implementer — especially a fast/weak model in
auto-accept — knows what must not change. See `docs/HARNESS.md` →
`### Plan Deviation Protocol`.

- `[INVARIANT]` The manifest stays the single `done <<'EOF'` heredoc in
  `src` or `src:dst` form; a seed is still recognised by `src != dst` alone.
- `[INVARIANT]` Installer behavior does not change; only its `--help` text.
- `[INVARIANT]` The new rule runs only where `scripts/install-harness.sh`
  exists, so consumer repos see no new check.
- `[INVARIANT]` The seed list lives in `docs/ADOPTION.md` as a ```` ```seeds ````
  fenced block.
- `[FLEX]` Message wording beyond naming the path and the fix, the test case
  name, and how the rule is coded.

Anything not marked is treated as `[INVARIANT]` by default.

## Declared Files

The complete list of files this story may create or modify. Adding a file not
listed here is a deviation when it crosses an `[INVARIANT]` — log it in the
workpad `## Deviations`. In a harness-only repo this lists the docs, skills, and
templates the story touches; once a project adds implementation it also lists the
product source paths. One path per line inside the fence.

```files
scripts/harness-check.sh
scripts/install-harness.sh
tests/run.sh
docs/ADOPTION.md
README.md
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/ROADMAP.md
docs/GARDEN_LEDGER.md
docs/stories/US-029-seed-list-single-source.md
docs/stories/US-029-seed-list-single-source.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | |
| Integration | new `tests/run.sh` case for AC3 (a)–(c) plus a clean pass; one mutation of the new rule (comparison disabled) applied and killed; `bash scripts/validate.sh quick` green with shellcheck on `PATH` |
| E2E | |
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

New L0 rule in `scripts/harness-check.sh` (seed list ⇄ manifest). No backlog
item filed.

## Workpad

Execution state lives in `docs/stories/US-029-seed-list-single-source.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- Commits `4d477ed` (packet, backlog accepted), `8ff27f0` (seeds block,
  pointers, rule, case), `18771bc` (supervise result), `bc78957` (approval).
- Pushed: e433228..bc78957 to origin/main on 2026-12-14.
- AC1: `harness-supervise` diffed the ```` ```seeds ```` block against the
  `src:dst` targets of the manifest heredoc: equal, 6 paths.
- AC2: `--help`, README overlay diagram and README "Seeds, not copies." point
  to `docs/ADOPTION.md`; `--help` keeps one example seed, accepted by the
  human at approval.
- AC3/AC4: case `seed_list_matches_manifest`: CRLF ADOPTION.md rc 0; (a)
  "seeds block is missing 'docs/extra-seed.md'", (b) "seeds block names
  'docs/not-a-seed.md'", (c) "no ```seeds fenced block", each rc 1.
  Mutations M1, M3 killed on Git Bash; M2 (CR strip) killed on WSL Debian.
- AC5: `tests/run.sh` diff only adds lines; every `install_*` case green.
- `bash scripts/validate.sh quick` with shellcheck: 45 cases,
  `=== validate:quick passed ===`, real 1m46.5s (supervise: 1m51s).
- Platform: Linux CI run 49277112545 on `bc78957` green:
  `all 45 case(s) passed.`, `=== validate:quick passed ===`.
