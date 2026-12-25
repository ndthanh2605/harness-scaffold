# US-075 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-075-shared-packet-lister.md. -->

**Environment:** `F:/Projects/harness-scaffold.worktrees/US-075-shared-packet-lister (from main 7d69e72, rebased onto 8838e29)`

## Plan

- [x] 1. Read the five listers; settle one rule (Notes)
- [x] 2. `scripts/list-packets.sh`: working tree and `--ref`, packets / `--workpads` / `--all`
- [x] 3. Callers: harness-check.sh, harness-doctor.sh, deviations.sh, story-worktree.sh, .harness/deviation-scan.example
- [x] 4. Ship it: manifest line in `scripts/install-harness.sh`, `.gitattributes` LF line, exec bit, `scripts/README.md`
- [x] 5. `tests/run.sh`: `packet_listers_agree`; the fixtures that copy single scripts also copy the lister
- [x] 6. `docs/TEST_MATRIX.md` row

## Acceptance Criteria

- [x] AC1 the lister — written, run deferred
- [x] AC2 five callers agree on one edge tree — written, run deferred
- [x] AC3 a missing lister is reported, nothing checked — written, run deferred
- [x] AC4 shipped, documented, case, matrix row — red-before run deferred

## Validation

- [ ] `TESTS_JOBS=1 TESTS_ONLY="packet_listers_agree" bash tests/run.sh` on main's scripts (red) and on this branch (green) — deferred to the final pass
- [ ] existing cases of the five callers (deviation_scan_*, story_worktree_*, deviations_*, doctor_*, harness_check_*, evidence_stale_*), batches of ten or fewer — deferred
- [ ] `shellcheck` 0.12.0 on the changed shell files, `bash scripts/harness-check.sh`, `bash scripts/validate.sh quick` — deferred

Red-before, how: copy `scripts/{harness-check,harness-doctor,deviations,story-worktree}.sh`
and `.harness/deviation-scan.example` from `main` over this branch's copies (keep
`list-packets.sh` and `tests/run.sh`), then run the case. Expected failures on main's
code: harness-check checks the bundle subfolder and the `E070-misc` bundle; the
doctor lists `E7-old/US-001-h.md` and the link; story-worktree names `US-001-e2`, `E7-US-001-h`, `E070-US-001-i`;
deviation-scan lists the bundle subfolder and `E070-misc`; deviations.sh lists the
`E7-old` and `E070-misc` workpads.

## Deviations

### D1 — Worktree made with plain git, not `story-worktree.sh start`  (status: ratified)
- Planned: `scripts/story-worktree.sh start US-075` creates the worktree (`harness-git-worktree`).
- Actual / proposed: `git worktree add -b story/US-075-shared-packet-lister ../harness-scaffold.worktrees/US-075-shared-packet-lister main`.
- Crosses invariant: the git workflow skill contract.
- Why: the packet is not on origin before the work, so the script refuses to start.
- Resolution: ratified by the orchestrator on 2026-12-25.

### D2 — All verification deferred to one final orchestrator pass  (status: ratified)
- Planned: red-before and green of the new case, the callers' cases, shellcheck and harness-check before human_review.
- Actual / proposed: nothing is run in this session; the orchestrator runs it all once.
- Crosses invariant: the in_progress → human_review gate (validation green).
- Why: the human asked for maximum speed (orchestrator message, 2026-12-25).
- Resolution: ratified by the orchestrator on 2026-12-25.

## Notes

- 2026-12-25: intake inline (normal lane, Phase 14, backlog "Five Scripts Each Find
  Story Packets Their Own Way", human L3 decision already made). todo → in_progress.
- How each script listed packets before:
  - harness-check.sh: root and `epics/E[0-9][0-9]-*/` `US-*.md`, regular files only
    (links out); `execplan.md` at any depth ≥ 2 (links in); a linked `epics/`
    folder followed by a second code path, linked epic folders not entered.
  - harness-doctor.sh: `epics/E*` (any name), links followed; bundles at depth 2 or
    in `epics/E*/`; workpads by the same `E*` globs, any `*.workpad.md` name.
  - deviations.sh: workpads only, `docs/stories/*` and `epics/E*/*`, any name.
  - deviation-scan: like harness-check for normal packets (`find -type f`), bundles
    at any depth ≥ 2, linked epic folders not entered.
  - story-worktree.sh: `git ls-tree` of main; any `.md` at root or in any epic
    folder (the ID filter did the rest), `execplan.md` at any depth, links in.
- The rule chosen (majority, and what docs/stories/README.md documents):
  - Epic folder `E[0-9][0-9]-*` (harness-check, deviation-scan, and harness-check's
    duplicate-ID scope). `E7-old` and `E070-misc` are not epics; their packets and
    bundles are no longer found by anyone (before: some scripts saw them). The
    deviation-scan case comment on E070/E7 now says so; its expectations hold.
  - A bundle is `<folder>/execplan.md` directly in a location; an `execplan.md`
    deeper (an artifacts or bundle subfolder) is not a packet (the doctor's rule;
    harness-check, deviation-scan and story-worktree found any depth).
  - A file that is a link is never a packet or workpad (harness-check's rule, now
    also for bundles); in a ref, git mode 120000 and submodules are skipped.
  - Linked folders: the working tree follows them (globs), as the doctor and
    deviations.sh did and harness-check did for a linked `epics/`; harness-check's
    special path for that case is gone (the backlog item about untestable fallback
    branches names it). A git ref cannot follow a link: the one difference between
    the modes, stated in the script header.
  - Workpads: `US-*.workpad.md` or `<folder>/workpad.md` in a location, mirroring
    the packet names; before, the doctor and deviations.sh took any `*.workpad.md`.
- Byte order (`LC_ALL=C sort`; `git ls-tree` is already in byte order): root before
  `epics/`, as deviations.sh printed; harness-check sorted in the user's locale
  before, and no case depends on the order across scopes.
- harness-check's SKILL.md list (the rule budget) shared the old `find`; it is now a
  glob that skips linked skill folders, as `find` did, so the gate forks bash + sort
  for packets instead of find + sort for both: same count.
- A missing or failing lister: harness-check, the doctor and deviations.sh exit 2
  (could not run); deviation-scan exits 2, the code US-074 gives its other
  nothing-scanned states; story-worktree exits 1 like all its refusals. New
  traced messages (deviation-scan `note`, story-worktree `fail`) are printed by
  `packet_listers_agree`, so no UNTESTED_MESSAGES entry; harness-check prints with
  `printf`, not `viol`, as an exit-2 path is not a violation.
- Fixtures: `mk_scan_repo` (and so `mk_wt_repo`), `mk_evidence_repo`,
  `case_evidence_stale_hook_subfolder` and `slim_manifest` now carry the lister.
- For landing: the gardener row `packet-discovery-divergent` and the backlog item
  can move to fixed/archived once the final pass is green.
- Rebased onto main after US-074 (c35bf00) and US-078 (8838e29): deviation-scan
  keeps US-074's exit 2 codes, and the lister failure exits 2 too; TEST_MATRIX
  conflicts kept both rows. US-078 put `harness-doctor.sh:die|problem` in the
  trace: the doctor's new `die` is printed by `packet_listers_agree`. US-078's
  `harness_check_linked_epics` should still pass: the lister's glob follows a
  linked `epics/` folder, which replaces harness-check's removed second path.
- in_progress → human_review.

## Confusions

- 2026-12-25: landed on main by the orchestrator; deferred verification ran in the final `validate.sh quick` pass; packet set to done.

## Backfill review (2026-12-25)

Independent post-landing review (fresh agent, harness-supervise rubric where it
applies; GARDEN_LEDGER rows not written: findings only). Reviewed 01f100f + 7f4a39b
against parent 8838e29, on main 091d101.

- Declared Files: every file in `git diff --name-only 8838e29 7f4a39b` is declared.
- Deviations: D1, D2 both `(status: ratified)`.
- Red-before: detached worktree at 8838e29 (the parent's five callers), main's
  `tests/` and `scripts/list-packets.sh` copied over it, then
  `TESTS_JOBS=1 TESTS_ONLY="packet_listers_agree" bash tests/run.sh` → rc=1:
  `FAIL: packet_listers_agree: harness-check.sh (not a packet: docs/stories/US-001-e/US-001-e2/execplan.md): expected no '...execplan.md:' in output, got: FAIL: docs/stories/US-001-e/US-001-e2/execplan.md: invalid status 'bogus' ...`
  / `tests/run.sh: 1 of 1 case(s) failed.`
- Green on main: `TESTS_JOBS=1 TESTS_ONLY="packet_listers_agree script_conventions" bash tests/run.sh`
  → `ok: packet_listers_agree` / `tests/run.sh: all 2 case(s) passed.`
- bash 3.2: static read of `scripts/list-packets.sh` and the changed caller lines finds no
  bash 4 syntax (`local`, `<<<`, `$'\t'`, `shopt -s nullglob`, `"${a[@]:-}"` are 3.2);
  harness-check.sh lost its `mapfile` in this change. No bash 3.2 binary was available to run it.
- `--ref`: reads `git ls-tree -r <rev> -- docs/stories`, skips modes 120000/160000, dies 2
  on an unreadable ref; ls-tree order equals byte order of the full paths, so both modes
  sort alike. A linked folder is followed in the working tree but not in a ref (documented).

### Findings

1. **should-fix** — non-`US-` story IDs are now invisible to every script.
   `scripts/list-packets.sh:64-65,81-82` keep only `US-*.md` / `US-*.workpad.md`, but
   `scripts/new-story.sh:33` accepts any `^[A-Za-z]+-[0-9]+$` ID and
   `scripts/story-worktree.sh:55` parses any `[A-Za-z]+-[0-9]+`. Scenario:
   `new-story.sh BUG-001 x` creates `docs/stories/BUG-001-x.md` + `.workpad.md`; before,
   `deviations.sh` listed its open deviation, the doctor checked its workpad, and
   `story-worktree.sh start BUG-001` found it; now the lister prints nothing for it, so
   `deviations.sh` says "no workpad found" and story-worktree refuses "no packet for
   BUG-001". Probe (scratch repo, main's lister + deviations.sh vs the parent's
   deviations.sh): main → `deviations: no workpad found under docs/stories`; parent →
   `BUG-001 D1 open | x | invariant: y | docs/stories/BUG-001-x.workpad.md`. Inconsistent
   too: `new-story.sh BUG-002 y --high-risk` makes a bundle the lister does list
   (`docs/stories/BUG-002-y/execplan.md`). Fix: either widen the lister to the
   `[A-Za-z]+-[0-9]+` names the other scripts accept, or narrow new-story.sh and
   story-worktree.sh to `US-` and say so.
2. **should-fix (backlog)** — epic folders not matching `E[0-9][0-9]-*`
   (`scripts/list-packets.sh:56,82-84`) vanish silently, while
   `scripts/story-worktree.sh:55,157,182`, `scripts/harness-check.sh:257,731` and
   `scripts/deviations.sh:161` all read epics as `E[0-9]+`. Scenario: the 100th epic
   `docs/stories/epics/E100-big/` — its packets, bundles and open deviations disappear
   from the doctor, deviations.sh, deviation-scan and story-worktree with no message
   (probe: parent deviations.sh prints `E100-US-500 D1 open ...`, main prints nothing).
   The workpad accepts this for `E7-`/`E070-`, but nothing reports a story file that
   the rule skips. Suggest a harness-check `warn:` for a `docs/stories/**/*.md` that
   looks like a packet (ID-shaped name, or execplan.md) but is not listed.
3. **nit** — the header says "artifacts/ ... are not packets"
   (`scripts/list-packets.sh:15`), but the glob `docs/stories/*/execplan.md` (and the
   epic form) lists `docs/stories/artifacts/execplan.md`,
   `docs/stories/epics/E01-a/artifacts/execplan.md`, `.../artifacts/workpad.md` and
   `docs/stories/epics/execplan.md` as bundles (probe confirmed). Pre-existing in the old
   find/glob rules, so not a regression; harness-check would then fail L0 on that file.
4. **nit** — process count. The workpad says harness-check keeps "the same count"; the
   new path is `$(...)` fork + `bash` + the `for ... | sort` subshell + `sort` = 4
   (`scripts/harness-check.sh:33`) against `<(find | sort)` = 3 before. The doctor
   (`scripts/harness-doctor.sh:107`) and deviations.sh (`scripts/deviations.sh:109`)
   went from pure globs (0) to the same 4 per run. Small, but the project budgets forks.
5. **nit (accept)** — a symlinked packet/workpad file is now dropped by the doctor,
   deviations.sh and story-worktree, which followed it before. Documented rule change.

Recommendation: accept the story; take finding 1 as a small fix soon (pick one ID rule
for new-story.sh, story-worktree.sh and the lister), finding 2 to the backlog, 3-5 accept.

### Decisions

- Finding 1 — decided by the orchestrator: fix now; `scripts/list-packets.sh` lists any `<ID>-*.md` with the ID shape `new-story.sh` accepts, and `packet_listers_agree` checks a `BUG-` packet and workpad through all five callers (branch `fix/backfill-findings`).
- Finding 2 — decided by the orchestrator: backlog ("Epic Folders Outside `E[0-9][0-9]-*` Vanish Without a Warning").
- Finding 3 — decided by the orchestrator: make the header comment true (any folder's `execplan.md`/`workpad.md` reads as a bundle's), no behavior change.
- Evidence — decided by the orchestrator: the packet's `## Evidence` and matrix row point at this section.
