# US-009 Harden Harness Validation And Adoption

## Status

done

## Lane

normal

## Product Contract

Three validation/reference defects found by upstream-reference and downstream
audit are closed, and the harness documents its provenance.

1. A hook that prints `skip` and then exits non-zero must FAIL its rung.
   Today `scripts/validate.sh:run_hook` returns `0` as soon as the trimmed
   output reads `skip`, discarding the hook's real exit status — a false
   green. The sentinel opts a rung out only when the hook genuinely exits `0`.
2. A normal-lane story packet placed where `docs/stories/README.md` tells
   people to put it (`docs/stories/epics/E01-domain-name/US-001-....md`) must
   be discovered and checked by `scripts/harness-check.sh`. Today only
   `docs/stories/*.md` at the root is scanned, so an entire epic's normal
   stories — including a broken one — pass unvalidated.
3. The installed payload must not cite files the installer does not ship.
   `harness-supervise` and four sibling skill/reference files point at
   numbered ADRs (`docs/decisions/0008-...`, `0009-...`, `0007-...`) that
   `install-harness.sh` deliberately excludes, so a consumer repo gets
   dangling citations. Shipped citations must resolve inside `docs/HARNESS.md`.
4. `README.md` carries a `## Reference Sources` index: every upstream and
   internal source the harness borrowed from, pinned to the revision read.
5. `docs/ADOPTION.md` carries an optional, non-binding comparison of two
   subagent workflows (lead-led vs. draft-review-delegate) with the criteria
   for choosing, switching, and measuring between them, linked from
   `README.md`.

Sources 4 and 5 are reference documentation only: they change no workflow,
gate, or default.

## Relevant Product Docs

- `docs/HARNESS.md` — Enforcement (L0–L3), State Machine, Growth Rule.
- `.harness/README.md` — the honest-unconfigured rule for rungs.
- `docs/stories/README.md` — canonical packet locations.

## Acceptance Criteria

- AC1: `.harness/<rung>` printing `skip` and exiting non-zero makes
  `validate.sh <rung>` exit `1`, print `hook exit <rc>`, and print no
  `passed` banner; the same hook exiting `0` still prints the skip note and
  exits `0`. `quick` behavior and the absent-hook (127) path are unchanged.
- AC2: `harness-check.sh` discovers normal `US-*.md` packets both at
  `docs/stories/` root and directly inside each
  `docs/stories/epics/E[0-9][0-9]-*` directory, excluding `*.workpad.md`;
  a packet missing `## Status` in an epic directory is reported as a
  violation; supporting artifacts under `<epic>/artifacts/` and workpad
  siblings produce no findings; high-risk `execplan.md` discovery still
  works and a root-only repo still reports exactly its root packets.
- AC3: No shipped file (`scripts/install-harness.sh` manifest, plus the
  separately merged `CLAUDE.md`) makes an unresolvable decision-record
  reference — neither a numbered path (`docs/decisions/0008-...`) nor a bare
  name — as a required read; the adjusted citations resolve to
  `docs/HARNESS.md` sections (Enforcement, State Machine, Growth Rule). No
  L2/L3 semantics change.
- AC4: `README.md` has `## Reference Sources` immediately before
  `## Product Sources`, listing repository-harness, Harness², pstack, the
  Symphony SPEC, and the internal chronicler precedent — each with a public
  link pinned to the revision read where a public source exists, the internal
  one named without a URL, and an explicit "snapshot read, not the historical
  pin" note.
- AC5: `docs/ADOPTION.md` has `## Optional: Choosing a Subagent Workflow`
  immediately before `## Shared Checkpoints`, opening with the
  optional/not-a-gate sentence, covering roles, when each wins, switch
  criteria, small-unit verification rules, and how to compare A/B — with no
  model slug, provider, or quota hard-coded. `README.md` → `## Harness
  Sources` links it.

## Design Notes

- AC1 edit is the sentinel condition only:
  `[ "$rc" -eq 0 ] && [ "$(printf '%s' "$out" | tr -d '[:space:]')" = "skip" ]`.
  No new helper, no `127` special-casing, no output-format change.
- AC2 edit is the producer of `normal_stories` in `harness-check.sh`: one
  `find` at `-maxdepth 1` on `docs/stories` plus a per-epic
  `find <epic> -maxdepth 1`, whole group sorted once. `-type f` (no symlink
  follow) keeps directories out. No suffix special-casing, no
  Status/AC-based filtering: a real story missing `## Status` must still
  fail.
- AC3 touches `.claude/skills/harness-supervise/SKILL.md`,
  `principle-enforcement-tiers/SKILL.md`, `harness-git-push/SKILL.md`,
  `harness-git-land/SKILL.md`, `harness-intake/SKILL.md`, and
  `harness-intake/references/pstack-routing.md`.
- Two shipped files outside the plan's five carry the same dangling-ADR class
  and are fixed for consistency: `CLAUDE.md`'s managed-block comment
  (`docs/decisions/0007`) and `docs/HARNESS.md`'s one-line statement of the
  `skip` opt-out contract, which the AC1 change made under-specified.
- AC4/AC5 are non-shipped files (`README.md`, `docs/ADOPTION.md` are absent
  from the install manifest), so the manifest is untouched.

## Invariants & Flex

- `[INVARIANT]` `validate.sh` CLI surface: rung names, `quick` always running
  `scripts/harness-check.sh` first, and the absent-hook rung failing with
  exit 127 semantics.
- `[INVARIANT]` `harness-check.sh` remains non-`-e`, reports every violation
  before exiting, and keeps `check_packet`/sibling naming as the single
  packet validator.
- `[INVARIANT]` The install manifest gains and loses nothing; no new shipped
  file, no numbered ADR shipped.
- `[INVARIANT]` L0–L3 tier definitions and the human `human_review` gate are
  unchanged.
- `[INVARIANT]` AC proof methods above (shell fixtures in temp dirs) do not
  change without a ratified deviation.
- `[FLEX]` Wording of the new README/ADOPTION prose, ordering inside the new
  sections, and the exact skill sentence rewrites.

## Declared Files

```files
docs/stories/US-009-harden-harness-validation-and-adoption.md
docs/stories/US-009-harden-harness-validation-and-adoption.workpad.md
docs/TEST_MATRIX.md
docs/HARNESS.md
docs/HARNESS_BACKLOG.md
scripts/validate.sh
scripts/harness-check.sh
docs/stories/README.md
README.md
docs/ADOPTION.md
CLAUDE.md
.claude/skills/harness-supervise/SKILL.md
.claude/skills/principle-enforcement-tiers/SKILL.md
.claude/skills/harness-git-push/SKILL.md
.claude/skills/harness-git-land/SKILL.md
.claude/skills/harness-intake/SKILL.md
.claude/skills/harness-intake/references/pstack-routing.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | — |
| Integration | — |
| E2E | — |
| Platform | Shell fixtures: `validate.sh` skip-vs-exit-code fixture (42 → 1, 0 → 0); `harness-check.sh` epic-discovery fixture (root-only → 1 packet; broken epic packet → exit 1 with `missing '## Status'`; fixed → exit 0, 3 packets); installer fixture into a temp dir then `quick` green there, plus absence of `README.md`, `docs/ADOPTION.md`, `docs/decisions/0008-*.md`; `bash scripts/validate.sh quick` green on the scaffold. |
| Release | — |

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

- `scripts/validate.sh`: `skip` sentinel no longer masks a non-zero hook exit.
- `scripts/harness-check.sh`: epic-directory normal packets are validated.
- `docs/stories/README.md`: states the two permitted normal-packet locations
  and reserves `US-*.md` for packets, `artifacts/` for supporting material.
- Shipped skills cite `docs/HARNESS.md` sections instead of unshipped ADRs.
- `README.md`: `## Reference Sources` provenance index.
- `docs/ADOPTION.md`: optional subagent-workflow comparison.

## Workpad

Execution state lives in
`docs/stories/US-009-harden-harness-validation-and-adoption.workpad.md`.

## Evidence

Pushed on 2026-11-29 to `origin/main`, starting at `d2f9157` (previous tip `3eb597b`).

See the workpad `## Validation` and `## Evidence` entries for the exact
commands, outputs, and exit codes.
