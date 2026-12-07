# Roadmap

Where harness-scaffold goes after US-010, in the order to pick work up. This
file is local to this repository. It is not in the install manifest, so
consumer repos never receive it.

Each phase names the backlog items it closes. `docs/HARNESS_BACKLOG.md` holds
the full proposal, `Evidence`, and suggested diff for each item. This file
holds only order, dependencies, and entry conditions. When an item ships,
tick it here and set its backlog `### Status`.

Last updated: 2026-12-07, after `7e316c5` (Phase 2 "check failure messages
state the fix" done, tiny lane).

## Resume Checklist (start of every session)

1. `git pull` (via `harness-git-pull` once a story is open), then
   `bash scripts/validate.sh quick`. It must be green before new work starts.
2. Read this file, then the newest story workpad
   (`docs/stories/US-011-deviation-scan-story-resolution.workpad.md` at the time of writing)
   for open decisions.
3. Pick the first unticked item below. Run `harness-intake` on it.
4. When the story is done, run `harness-gardener diff <previous tip>` on the
   story's range and update `docs/GARDEN_LEDGER.md`.
5. Update this file: tick the item, move `Last updated`.

## Phase 1 — Repair the inner loop (do first)

The L1 gate is currently green while it checks nothing. Every later phase
relies on it, so fix it before adding anything new ("don't automate a bad
loop").

- [x] **US-011 deviation-scan resolves the active story correctly** (normal
  lane). Closes the backlog items "deviation-scan Is a No-Op in the
  Push-to-Main Workflow" (both defects: the `main` skip and the `US-010` →
  `US` id truncation) and "deviation-scan MARKER_RE Matches the US-XXX
  Placeholder".
  - Declared files: `.harness/deviation-scan.example`,
    `.harness/README.md`, the story + workpad, `docs/TEST_MATRIX.md`,
    `docs/HARNESS_BACKLOG.md`, `docs/GARDEN_LEDGER.md`.
  - Proof: the 2026-12-07 reproduction (clone, commit `src/a.py` with
    `# HACK` on `main`) must exit 1 with a marker finding and an
    undeclared-file finding. A `story/US-010-*` branch must resolve
    `STORY_DIR` to the US-010 packet only. `US-XXX` in
    `scripts/new-story.sh` must produce no finding. With no `in_progress`
    story, the scan prints `skip` and exits 0.
  - Ledger: set `l1-scan-noop-on-main` to `promoted-L1`.

## Phase 2 — Cheap L0 polish

Tiny or small-normal items that only touch harness scripts. No consumer repo
needed.

- [x] **Check failure messages state the fix** (tiny). Backlog: "Check
  Failure Messages Must State the Fix". Append a remedy to every `viol`
  message in `scripts/harness-check.sh`, and state the convention in
  `.harness/README.md`. Also make every `exit` in a shipped hook print a
  message first: ledger `silent-exit-under-pipefail` (US-011 hit it 3
  times in `.harness/deviation-scan.example`) is the same failure class.
- [ ] **Mechanical check for unshipped decision citations** (normal).
  Backlog: "Shipped Files Can Cite Decision Records the Installer Does Not
  Ship". Turn the US-009 manual grep into a `harness-check.sh` rule over the
  install manifest.
- [ ] Optional tiny pull: replace the 10-line CRLF justification comment in
  `scripts/harness-check.sh` with a CRLF fixture (ledger
  `crlf-justification-comment`, tallied at count 1). Do it only if Phase 2
  is touching that file anyway.
- [ ] **deviation-scan marker-scans untracked files** (tiny). Backlog:
  "deviation-scan Does Not Scan Untracked Files for Markers" (US-011
  supervise finding 3, pre-existing). Today an untracked, declared
  `src/d.py` with `# FIXME` passes until it is committed.

## Phase 3 — Make the gardener a routine

- [ ] **Decide cadence and runner** (human decision). Options: weekly cloud
  `/schedule` running `harness-gardener sweep`, or a manual sweep at every
  story close (checklist step 4 above). A scheduler or CI file is new
  infrastructure and needs its own story under the v0 scope rule.
- [ ] After 3 or more sweeps, review the ledger. Promote any row that
  reaches count 3 (distinct locations) through a normal story. Do not
  promote earlier.
- [ ] Watch `status-gate-prose` (tallied). If it recurs, promote it as an L0
  check: a `done` packet whose `## Evidence` still reads "Pending" fails.

## Phase 4 — Talk-derived items that need a consumer repo with code

These proposals have no in-repo evidence yet, because harness-scaffold has
no application code. Run them against a real consumer, such as the
previously used `F:\Projects\LeanGoes-Dict`. Entry condition for each item:
a gardener sweep there records real ledger evidence first.

- [ ] **Justification-comment detection** in `deviation-scan` (after
  US-011). Promote when the ledger shows `justification-comment` at count
  3 or more.
- [ ] **Feature Map template + verification artifacts** as story evidence.
  Promote when a story's review needs visual proof that text cannot carry.
- [ ] **Model/Property validation row** (TLA+, Lean, property-based tests),
  plus a `pstack-routing.md` row to `create-formal-verification-skill`.
  Promote when a story owns a state machine or protocol.

## Phase 5 — Outer loop (gated)

Do not start until the inner-loop precondition recorded on the worktree
backlog item holds:
- across the last 5 done stories, no reverted commit;
- `harness-supervise` found no undeclared file or unratified deviation in
  them;
- the latest gardener sweep promoted no new weed.

- [ ] **Git worktree isolation per story.** Backlog: "Git Worktree Isolation
  Per Story".
- [ ] **`harness-cli` deviation/intervention record + `story verify`
  gate.** Backlog: "Mechanical Plan-Deviation Enforcement via
  `harness-cli`".

## Working Notes (gotchas hit in earlier sessions)

- Prove `.harness/deviation-scan.example` changes in a temp clone, never in
  this repo: `git clone` into `mktemp -d`, `git config core.autocrlf false`
  (otherwise every commit prints CRLF warnings), copy the hook to
  `.harness/deviation-scan`, commit fixtures, and simulate a push with
  `git update-ref refs/remotes/origin/main HEAD`. US-011's fixture list is
  in its TEST_MATRIX row.
- Shell gates run under `set -euo pipefail`. A loop whose last command is
  `[ test ] && cmd`, a pipe into `head`, or a failing `find` in a pipeline
  kills the script with no message. Use `if` bodies and print before every
  `exit`.
- The scan is live on this repo: `bash .harness/deviation-scan.example`
  resolves the one `in_progress` packet and uses its workpad's first
  `HEAD: <sha>` as base. Two stories `in_progress` at once make it exit 1.

## Open Decisions

| Decision | Raised in | Needed before |
| --- | --- | --- |
| Gardener cadence and runner (cloud schedule vs. per-story) | US-010 | Phase 3 |
| Which consumer repo hosts Phase 4 trials | US-010 | Phase 4 |
| Whether rule-budget `warn:` should ever become a violation | US-010 (kept as warn by choice) | after 3 or more sweeps show the warning being ignored |

## Done

- US-010 `harness-gardener` skill, garden ledger, Growth Rule placement
  order, rule-budget warning, talk-derived backlog
  (`8034422..bc67c19`, 2026-12-07).
- US-011 `deviation-scan` resolves the active story on `main` (single
  `in_progress` packet, exact-id branch match, workpad sync SHA as base),
  `US-XXX` no longer a marker (`51833d9..1f6d379`, 2026-12-07).
- Tiny lane: every `harness-check.sh` failure states its fix; every shipped
  `.harness/*.example` has a `trap ... ERR` against silent `set -e` exits
  (2026-12-07).
