# US-082 One Story-ID and Epic Shape for Every Packet Reader

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None

## Product Contract

Every packet reader takes one epic shape and one story-ID shape:

- An epic folder is `docs/stories/epics/E<N>-<slug>/`: `E`, one or more digits,
  a dash (`E07-auth`, `E7-old`, `E100-big`). `scripts/list-packets.sh` now reads
  this shape, the one `story-worktree.sh`, `harness-check.sh`, `deviations.sh` and
  `.harness/deviation-scan` already use, so the 100th epic or an `E7-` folder no
  longer drops out of the doctor, `deviations.sh`, the deviation scan and
  `story-worktree.sh` without a word. A shared rule removes the cause; a `warn:`
  would only report it.
- A story ID is the shape `scripts/new-story.sh` accepts: letters, a dash, digits
  (`US-007`, `BUG-002`). `harness-check.sh` reads it in `story_id()` (duplicate
  IDs, status per ID), in `check_claim` (closure claims in the backlog and the
  ROADMAP) and in the evidence check's Declared Files reader, so a `BUG-` story is
  held to the same closure and evidence rules as a `US-` one.

## Relevant Product Docs

- `docs/ROADMAP.md` → Phase 16
- `docs/HARNESS_BACKLOG.md` → "Epic Folders Outside `E[0-9][0-9]-*` Vanish Without
  a Warning", and the ID-shape bullet of "Small Edges Left by the Phase 14–15
  Backfill Review" (the other bullets are US-084)
- `scripts/README.md` → `list-packets.sh`; `.harness/README.md` → active story
- `docs/stories/US-075-shared-packet-lister.md` (the lister this story widens)

## Acceptance Criteria

- AC1: `scripts/list-packets.sh` lists packets and workpads in any
  `docs/stories/epics/E<digits>-*/` folder (`E7-old`, `E070-misc`, `E100-big`),
  in the working tree and with `--ref`, and still skips a folder that is not `E`,
  digits and a dash (`Edrafts`, `E1x-bad`). Proof: case `packet_listers_agree`.
- AC2: `.harness/deviation-scan` on `story/E7-<ID>-…` and `story/E070-<ID>-…`
  takes the packet in that epic, and `story/E07-…` takes neither. Proof: case
  `deviation_scan_epic_branch`.
- AC3: a ROADMAP `[x]` item or an `implemented` backlog item that names a
  `BUG-012` story still `in_progress` fails harness-check; an ID glued to a word
  (`xBUG-012`) or a longer ID (`BUG-0120`) names no such story. Proof: case
  `status_gate_claim_any_id_shape`.
- AC4: a `BUG-901` packet in `human_review` is warned about when a declared file
  changes after its workpad and matrix row (its Declared Files are its own, not
  mistaken for a bundle's). Proof: case `evidence_stale_any_id_shape`.
- AC5: the docs that stated two-digit epics (`scripts/README.md`,
  `.harness/README.md`, `.harness/deviation-scan.example`, the `deviations.sh`
  header) state the shared shape; no shipped file cites a repo story ID.

## Design Notes

- Domain rules: epic `^E[0-9]+-`; story ID `[A-Za-z]+-[0-9]+` (as
  `scripts/new-story.sh` checks it), at the start of a file name followed by `-`
  or the end; in claim text not preceded by a letter, digit or `_`.

## Invariants & Flex

Mark load-bearing decisions so an implementer — especially a fast/weak model in
auto-accept — knows what must not change. See `docs/HARNESS.md` →
`### Plan Deviation Protocol`.

- `[INVARIANT]` <interface/signature, data model, dependency, architecture
  constraint, or AC proof method that must not change without a ratified
  deviation>
- `[FLEX]` <internal structure / naming / decomposition the implementer may
  decide freely>

Anything not marked is treated as `[INVARIANT]` by default.

## Declared Files

The complete list of files this story may create or modify. Adding a file not
listed here is a deviation when it crosses an `[INVARIANT]` — log it in the
workpad `## Deviations`. In a harness-only repo this lists the docs, skills, and
templates the story touches; once a project adds implementation it also lists the
product source paths. One path per line inside the fence.

```files
scripts/list-packets.sh
scripts/harness-check.sh
scripts/deviations.sh
scripts/README.md
.harness/README.md
.harness/deviation-scan.example
tests/run.sh
docs/TEST_MATRIX.md
docs/stories/US-082-one-story-id-shape.md
docs/stories/US-082-one-story-id-shape.workpad.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | n/a (shell scripts) |
| Integration | `tests/run.sh` cases `packet_listers_agree`, `deviation_scan_epic_branch`, `status_gate_claim_any_id_shape`, `evidence_stale_any_id_shape`; `scripts/validate.sh quick` |
| E2E | n/a |
| Platform | n/a |
| Release | n/a |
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

None beyond the scripts and docs above.

## Workpad

Execution state lives in `docs/stories/US-082-one-story-id-shape.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

- final `validate.sh quick` pass after Phase 16 landed (2026-12-25, Windows Git Bash): 171 passed, 4 n/a; Linux CI run 51763225930 on `main` 4093cca: 173 passed, 2 n/a.
- Red-before (backfill review, workpad): `TESTS_ONLY="packet_listers_agree
  deviation_scan_epic_branch status_gate_claim_any_id_shape
  evidence_stale_any_id_shape"` at `3ff89be^` with main's `tests/run.sh`: 4 of
  4 failed (the lister got six packets, not nine; `story/E7-US-007-o` found no
  packet; a ROADMAP `[x]` naming BUG-012 passed; no evidence warning for
  BUG-901); at main 4093cca: 4 of 4 passed.
- Review nit (`ev_declared` guesses a normal packet from the file name) filed
  as backlog item "ev_declared Guesses a Normal Packet From the File Name".
