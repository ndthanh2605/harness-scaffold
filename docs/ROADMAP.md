# Roadmap

Where harness-scaffold goes after US-010, in the order to pick work up. This
file is local to this repository. It is not in the install manifest, so
consumer repos never receive it.

Each phase names the backlog items it closes. `docs/HARNESS_BACKLOG.md` holds
the full proposal, `Evidence`, and suggested diff for each item. This file
holds only order, dependencies, and entry conditions. When an item ships,
tick it here, set its backlog `### Status`, and move the item to
`docs/HARNESS_BACKLOG_ARCHIVE.md` (one index line stays under `## Archived`).

Last updated: 2026-12-28, US-108 to US-110 landed with independent supervise and fixes; previously 2026-12-26, backfill of US-104 to US-106 done: each through an
independent supervise until clean, US-107 opened for the installer bug it
found; Linux CI run 51950523058 green. Before that, the three review
proposals done (US-104 to US-106,
human-approved; US-105 reduced to the docs half): speed mode, no per-story
supervise; Git Bash quick 200 passed, Linux CI run 51933319806 green. Before
that, the four backfill proposals done (US-100 to US-103,
human-approved; tracker-key shape widened by the human's decision): built by
parallel agents, each through an independent supervise pass until clean; Git
Bash quick 199 passed, Linux CI run 51922853916 green. Before that, Phase 21 complete: US-094 to US-097 landed in parallel
by an orchestrator in speed mode (Git Bash quick on the combined tree, fixes in
a984fcc, Linux CI run 51895626266 green; per-story independent review and
red-before proofs skipped). The backfill the same day (independent supervise
over US-094 to US-097, red-before, gardener sweep 4093cca..6ec8146) found real
defects, fixed in US-098 (PR-mode scripts) and US-099 (auto-lane, PR-mode and
push-gate text), each after its own supervise pass; pushed to b8b7bb4, Linux CI
run 51903498502 green. Earlier that day, after the over-harness review:
Phase 21 added (three L3 items approved by the human). Before that, 2026-12-25, after US-074 to US-080 (Phases 14 and 15) and the review of
the backfill items (Phases 16 and 17). Phases 9 to 13 are complete (US-068 landed
later that day, taken over at the human's request). Phase 16 is complete.
Phase 7 is complete.
Phases 2, 2b, 3, 4b and 5 are complete. Phase 4 has only the parked
justification-comment item left. Phase 6: 6a and 6b are complete. Rule
ablation (US-037) ran on replays of closed stories, at the human's request,
instead of waiting for five consumer stories. 6c stays parked. 6d is
complete. 6e (Scout) is complete. Phase 8 (US-056 to US-058) is complete.
2026-12-25: every open backlog item reviewed and placed in Phases 9 to 12, or
parked with a recommendation. Later that day Phases 9, 11, 12 and 13 (US-059
to US-062, US-064 to US-067, US-069 to US-072) were landed in parallel by an
orchestrator in speed mode, then verified after landing (one full quick on the
combined tree, Linux CI run 51737181687, an independent supervise pass and a
gardener sweep). Phase 10 is complete: US-068 (WSL gate) was taken over from
another session at the human's request and landed after a supervise pass. The two Task Loop step 6 questions were deleted (human decision).

## Resume Checklist (start of every session)

1. `git pull` (via `harness-git-pull` once a story is open), then
   `bash scripts/wsl-gate.sh` (quick in WSL, about 23 s; human decision
   2026-12-26). It must be green before new work starts. On this Windows
   machine with WSL, `bash scripts/wsl-gate.sh` is also the push gate: it
   replaces `bash scripts/validate.sh quick` in step 2 of `harness-git-push`
   (the deviation scan still runs there). The full Git Bash
   `bash scripts/validate.sh quick` runs once when a phase closes, before the
   phase is ticked; Linux CI keeps running on every push. Those two runs also
   cover any check the WSL run skips (it prints `skipped` when the distro lacks
   shellcheck). When WSL does not
   start (`wsl-gate.sh` exits 2), the push gate falls back to the Git Bash run.
2. Read this file, then the newest story workpad
   (`docs/stories/US-097-narrow-autonomous-lane/workpad.md` at the time
   of writing)
   for open decisions.
3. Pick the next item from **Next up** below (not the first unticked line in the
   file: Phase 4 and 6c hold parked items). Run `harness-intake` on it.
4. When the story is done, run `harness-gardener diff <previous tip>` on the
   story's range and update `docs/GARDEN_LEDGER.md`.
5. Update this file: tick the item, move `Last updated`.

## Next up (set 2026-12-26, after US-104 to US-106)

Phase 21, its backfill and every 2026-12-26 review proposal (US-100 to US-106)
are complete, and so is their backfill (US-104 to US-106 supervised and
fixed; US-107 for the installer bug it found). The
Phase 5 precondition stays not met on 2026-12-26 (see the US-097 workpad).
Next: pilot one team repository read-only (`harness-doctor`,
`harness-gardener audit`), as Phase 21 says. This repository has no
`.harness/deviation-scan` yet, so the Declared Files check (Check 3) does not
gate its own pushes until the hook is copied from the `.example`.

From the gardener sweep over bf52742..2a1e8b5 (ledger 7d8cb49): done on 2026-12-28 as US-108 (the doctor reports
opted-out rungs; the gardener reads those lines) and US-109 (commit-lint holds story-branch commits
to the story scope, `<epic>-<ID>` on an epic branch); US-110 closed the script-conventions backlog
item; this repository now runs `.harness/deviation-scan` (narrowed to `scripts/`). New in the ledger:
`rebase-orphans-cited-sha` reached three and is `proposed` (harness-check could require each cited
SHA to be an ancestor of HEAD). `RECORD_FILES` in the shipped deviation-scan example keeps
`docs/ROADMAP.md` (decided by the orchestrator under the human's go-ahead, 2026-12-26: `harness-check.sh`
already treats that file as optional; fff4190). "Detect Justification Comments" stays parked (kept open by
the human).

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
- [x] **Mechanical check for unshipped decision citations** (normal).
  Backlog: "Shipped Files Can Cite Decision Records the Installer Does Not
  Ship". Turn the US-009 manual grep into a `harness-check.sh` rule over the
  install manifest. Next up (US-012). DienChan logged this failure 3 times
  from the consumer side (see the backlog item's consumer evidence).
- [x] Optional tiny pull: replace the 10-line CRLF justification comment in
  `scripts/harness-check.sh` with a CRLF fixture (ledger
  `crlf-justification-comment`, tallied at count 1). Do it only if Phase 2
  is touching that file anyway. Done in US-013 (one-line comment plus
  `tests/run.sh` case_crlf_manifest_and_packet; ledger row
  `promoted-test`); ticked 2026-12-12 as stale.
- [x] **deviation-scan marker-scans untracked files** (tiny). Backlog:
  "deviation-scan Does Not Scan Untracked Files for Markers" (US-011
  supervise finding 3, pre-existing). Done 2026-12-12: Check 1 treats
  every line of an untracked source file as added.
- [x] **deviation-scan fallback base for a non-`main` default branch**
  (tiny/normal). Backlog: "deviation-scan Fallback Base Assumes the Main
  Branch Is `main`". Found in DienChan (`master`, stale `origin/main`).
  Done 2026-12-12 (tiny): base from `origin/HEAD`, then `main`, `master`;
  `DEVIATION_MAIN` override; the scan prints the ref it used.
- [x] **Story ids unique only within an epic** (normal, needs a human
  naming decision). Backlog: "Story IDs Are Unique Only Within an Epic".
  DienChan reuses 14 ids; a `story/US-007-*` branch is ambiguous there.
  Done 2026-12-12 in US-020 with option (b): ids stay `US-NNN`; the scan
  resolves `story/<epic>-<ID>-<slug>` (for example `story/E07-US-007-x`).

## Phase 2b — Prove the harness's own scripts (from the 2026-12-08 audit)

The audit found that 6 of 13 `fix` commits were defects caught by
`harness-supervise` (L2) or by a consumer, never by L0. The scripts that
keep the gates honest have no committed tests. Do this before Phase 3, so
every later sweep and check runs on proven gates.

- [x] **Committed tests + golden install test + commit-lint/secret-scan**
  (do first). Story: `docs/stories/US-013-harness-script-tests/` (high-risk
  bundle), done 2026-12-09; pushed `81862fe..237681b`. Follow-up backlog:
  "Secret-File Pattern Is Case-Sensitive".
  Lane B of US-014 (`scripts/commit-lint.sh`, `scripts/secret-scan.sh`)
  folds in by human decision on 2026-12-08. Its audit/security hard gate
  makes US-013 high-risk.
  Backlog: "Harness Scripts Have No Committed Tests (Including a Golden
  Install Test)". One fixture per past defect. Proof: reverting each
  original fix makes its fixture fail.
- [x] **Git skills branch-agnostic + push gate** (normal). Story:
  `docs/stories/US-014-git-skills-branch-agnostic.md`, done 2026-12-08.
  Its lane B moved into US-013.
- [x] **Case-insensitive secret scan** (high-risk, audit/security hard gate),
  done 2026-12-10; pushed `a2f1053..9877f88`.
  Story: `docs/stories/US-015-case-insensitive-secret-scan/`. Before
  shellcheck: a gate that fails open on `.ENV` outranks a lint. Backlog:
  "Secret-File Pattern Is Case-Sensitive".
- [x] **shellcheck in this repo's `.harness/quick`** (normal: the 37
  baseline findings edited shipped gates), done 2026-12-10.
  Story: `docs/stories/US-016-shellcheck-quick-gate.md`. Backlog: "Shell
  Gates Are Not Linted".
- [x] **Installer target paths** (normal, from US-016 findings), done
  2026-12-10. Story: `docs/stories/US-017-installer-target-paths.md`.
  Backlog: "Installer Mangles a Quoted `~/` Directory", "Installer Rejects
  a Windows Drive Path".
- [x] **Linux CI for `validate.sh quick`** (normal, own story), done
  2026-12-10. Story: `docs/stories/US-018-linux-ci-quick-gate.md`. Backlog:
  "No CI Runs the Harness Gates on a Second Platform".
- [x] **Supervise findings feed the ledger** (tiny), done 2026-12-10.
  Backlog: "harness-supervise Findings Are Not Fed Back Into the Garden
  Ledger".
- [x] **Promote `status-gate-prose` to an L0 check** (normal, own story;
  human decision 2026-12-10), done 2026-12-10. Story:
  `docs/stories/US-019-status-gate-l0-check.md`. Ledger row `status-gate-prose` reached count
  3 in the US-018 garden sweep (`docs/HARNESS_BACKLOG.md` item set
  `implemented` and this file ticked while US-018 was `in_progress`; one
  act across two files, caught only by `harness-supervise`). Proposed rule
  in `scripts/harness-check.sh`: a backlog `### Status` of `implemented`
  or a ROADMAP `[x]` that names a story fails unless that story is `done`;
  a `done` packet whose `## Evidence` still reads "Pending" fails. Each
  message states the fix. Backlog: "Task Loop Step 6 Questions Are Prose
  That Checks Could Answer".
- [x] **Status-gate check edges** (tiny, from US-019 supervise), done
  2026-12-11. Backlog: "Status-Gate Check Misses Common Spellings".
- [x] **Archive closed backlog items** (tiny), done 2026-12-11. Backlog:
  "HARNESS_BACKLOG.md Grows Without Bound".
- [x] **Gardener `audit` mode** (normal), done 2026-12-12; pushed
  `eedfcb0..0022181`. Story: `docs/stories/US-021-gardener-audit-mode.md`.
  Backlog: "Gardener Has No One-Shot Audit Mode". First run: report-only on
  DienChan (human decision), report in the US-021 workpad.
- [x] Human decisions (2026-12-08): `harness-git-land` dropped from the
  payload (kept local, guarded by `local_only_skills` in
  `harness-check.sh`); Growth Rule ladder now has six rungs (adds test and
  invariant/model).
- Not warranted here (no application code): formal methods and runtime
  assertions in this repo. They stay in Phase 4 for consumers.

## Phase 3 — Make the gardener a routine

- [x] **Decide cadence and runner** (human decision), decided 2026-12-12:
  a manual sweep at every story close (checklist step 4 above), with no
  scheduler. The other option, a weekly cloud `/schedule` running
  `harness-gardener sweep`, was not chosen. Revisit it only if story closes
  become too sparse to keep the ledger current. Adding one later is new
  infrastructure and needs its own story under the v0 scope rule.
- [x] After 3 or more sweeps, review the ledger. Promote any row that
  reaches count 3 (distinct locations) through a normal story. Do not
  promote earlier. Reviewed 2026-12-13: only `skipped-gate-reads-green`
  needs work (it recurred at count 4 because the 2026-12-12 PATH fix did
  not reach a new session); the result is in `docs/GARDEN_LEDGER.md` under
  "Last ledger review".
- [x] **Promote `skipped-gate-reads-green`** (normal, human decision
  2026-12-13), done 2026-12-14; pushed `c6a6a4f..49d4d2f`. Story:
  `docs/stories/US-025-skipped-gate-visible.md`. Backlog: "A Skipped Gate
  Still Reads as Passed". `validate.sh` now ends a rung that skipped a check
  with `passed with N skipped check(s)`; the skip path stays for machines
  without shellcheck.
- [x] Watch `status-gate-prose` (tallied). It recurred in the 2026-12-10
  sweep (count 3); promotion is now a Phase 2b story, above.
- [x] **Promote `template-workpad-path-wrong`** (normal, human decision
  2026-12-14), done 2026-12-14; pushed `7d3b5d0..1bb1371`. Story: `docs/stories/US-026-workpad-path-from-generator.md`.
  Backlog: "Story Templates Name a Workpad File That new-story.sh Does Not
  Create". `new-story.sh` writes the real workpad path into the packet; the
  9 old packets stay as history.

## Phase 4 — Talk-derived items that need a consumer repo with code

These proposals have no in-repo evidence, because harness-scaffold has no
application code. The trial consumer is `F:\Projects\DienChan` (decided
2026-12-08). Entry condition for each item: real evidence from that repo.
The 2026-12-08 read-only survey (an older harness install, 66 `done`
stories) recorded it on each backlog item under "Consumer evidence".

- [ ] **Justification-comment detection** in `deviation-scan` (after
  US-011). Promote when the ledger shows `justification-comment` at count
  3 or more. DienChan survey: 0 real hits (16 heuristic lines, all domain
  rationale). Stays parked.
- [x] **Feature Map template + verification artifacts** as story evidence.
  Done in US-023 (2026-12-13): `docs/templates/feature-map.md`, derived from
  the layout shared by two consumer apps; story and high-risk templates allow
  a sibling `US-XXX-artifacts/` folder.
- [x] **Model/Property validation row** (TLA+, Lean, property-based tests).
  Done in US-024 (2026-12-13): optional row in the story and high-risk
  validation templates, worded as Growth Rule item 4; `pstack-routing.md` row
  to `create-formal-verification-skill` with a fallback.

## Phase 4b — Gate cost and installer upkeep (unscheduled items, 2026-12-14)

- [x] **Quick gate ≤ 2m00s on Git Bash** (US-027). Done 2026-12-14:
  `validate.sh quick` 4m26s → 1m25s on Git Bash (one-pass `harness-check.sh`,
  default `TESTS_JOBS` 8). Next hot spots, if the rung slows again:
  `deviation_scan_*` cases (~19 s each) and the install cases (~14 s).
- [x] **Installer update mode** (US-028). Done 2026-12-14:
  `install-harness.sh --update` refreshes managed files after a backup and
  keeps seeds (now six). The quick rung went 1m36s → about 1m50s on Git Bash.
- [x] **Quick gate back under target after update mode** (US-030). Done
  2026-12-14: fewer forks in `.harness/deviation-scan.example` and
  `scripts/install-harness.sh`, same behavior; the rung went 1m35s → about
  1m24s under the same load (consumer scan on a 31-packet repo 6.9s → 2.3s).

## Phase 5 — Outer loop (gated)

Do not start until the inner-loop precondition recorded on the worktree
backlog item holds:
- across the last 5 done stories, no reverted commit;
- `harness-supervise` found no undeclared file or unratified deviation in
  them;
- the latest gardener sweep promoted no new weed.

Recheck 2026-12-14 over US-026..US-030: **holds**.
- No reverted commit (`git log --oneline | grep -i revert` is empty).
- Supervise found no undeclared file in any of the five. Deviations: US-026
  D1 was still `open` when supervise ran; supervise surfaced it and the human
  ratified it at approval, before push. US-027 D1 was ratified before
  supervise. US-028..US-030 had none. The human decided that a deviation
  ratified before push, even if after supervise, does not count as
  "unratified".
- The latest sweep (`5fefab2`) promoted no new weed.

- [x] **Git worktree isolation per story.** Backlog: "Git Worktree Isolation
  Per Story". Done 2026-12-15 in US-031: `scripts/story-worktree.sh` and
  `harness-git-worktree` (decision 0010).
- [x] **US-032 Deviation log across stories**: a bash script, no
  `harness-cli` (human decision, 2026-12-14). Done 2026-12-16. Backlog: "Queryable Deviation
  Log Across Stories".

## Phase 6 — Consumer rollout and SDLC audit gaps

Source: a 2026-12-15 comparison of the overlay with the audit prompt shared
alongside <https://grok.com/news/reinvent-the-sdlc-around-superintelligence>
(the prompt was read, not the article). Most of the prompt is already covered
by the Growth Rule, `harness-gardener` and `harness-supervise`. This phase
holds only what is missing.

Placement: extend `harness-gardener` and its `references/`. Do not add a new
skill, and do not put audit work into `harness-intake`, which runs on every
task. Each audit finding enters through `harness-intake` as its own story.

Entry condition: US-031 is `done`, because the installer copies from this
repo. The items below have no backlog entry yet; intake files one, with its
`Evidence`, before work starts.

**6a. Make installs portable, then roll out to DienChan** (in this order; the
`.harness/quick` item does not depend on the others)

- [x] **US-033 Portable installs** (normal, this repo, before any consumer
  `--update`). Done 2026-12-16. Installed scripts and hooks must survive a Windows checkout
  (CRLF) and a commit made on Windows (lost exec bit). Backlog: "Installed
  Scripts Break Across Windows and Linux".

- [x] **US-034 Worktree remove data loss** (high-risk, this repo, before any
  consumer `--update`). Done 2026-12-16. Backlog: "Worktree Remove Can Delete Files Outside the
  Worktree".
- [x] **Fix the brownfield audit contradiction in `docs/ADOPTION.md`** (tiny,
  this repo, do first so that `--update` ships it). `README.md` says to run
  `harness-gardener audit` once after installing. `ADOPTION.md` never mentions
  the gardener and says "Do not audit your existing codebase". Add the audit
  step and limit that sentence to not writing stories for past work. Done
  2026-12-15.
- [x] **Update the DienChan install.** Merged and pushed 2026-12-16 with the
  quick hook, the audit, the browser checks and the driver cold start
  (`98dca3a`).
- [x] **Configure `.harness/quick` in DienChan.** Wire in the existing
  `scripts/check-*.mjs`, each only after confirming it is fast and writes no
  files. Without the hook, `quick` is `harness-check.sh` only.
- [x] **Run `harness-gardener audit` on DienChan** and take 2–3 items through
  intake: at least one that removes a copied bad pattern and one that improves
  self-verification. Record what the audit missed; that is the evidence for 6b.
- [x] **Cold-start the DienChan driver.** A fresh agent given only the feature
  map launches the app, reaches one feature and captures evidence. Fix the
  driver or the map wherever it gets stuck.
- [x] **Roll out to JustMessenger and LeanGoes-Dict** after DienChan works.
  Both have the same gaps in their install; LeanGoes-Dict also has no
  `.harness/quick`. Merged 2026-12-16: LeanGoes-Dict `f61acb4` (pushed),
  JustMessenger `364d44e` (no remote).

**6b. Close the gaps in the overlay** (each needs evidence from 6a)

- [x] **US-035 Extend `references/audit.md`** (normal): trace a past agent mistake to
  the file or API it was copied from, and ask whether an agent can launch the
  app, reach the changed behavior and observe the result.
- [x] **US-036 Evidence by domain** (normal): one shared reference that says what
  counts as proof per kind of project (UI, pipeline or compiler, service). The
  story template points to it.
- [x] **US-036 Supervise checks the kind of evidence** (normal, same story):
  `harness-supervise` flags proof that does not fit the domain, and requires a
  cold-start run for a new driver, script or feature map.
- [x] **US-037 Rule ablation** (normal): `harness-gardener/references/ablation.md`.
  Run representative tasks with and without 1–3 costly rules, then keep,
  demote or propose deleting each. Start after about 5 consumer stories, with
  the Task Loop step 6 questions (backlog: "Task Loop Step 6 Questions Are
  Prose That Checks Could Answer"). Removing a validation requirement stays L3.
  Done 2026-12-16 on replays; the verdicts are provisional and the check it
  proposes is in that backlog item.

**6c. Outer feedback loop** (parked)

- [ ] **Triage-to-evidence loop, or one narrow autonomous lane.** The narrow
  autonomous lane was approved by the human on 2026-12-26 (L3) and moved to
  Phase 21; the triage loop stays parked here. Do not start
  until a consumer driver passes a cold start and the Phase 5 precondition
  still holds. This is the one item that may justify its own skill, since its
  input and cadence differ from the gardener's. Relaxing human review for a
  lane changes the feature workflow, so it needs an L3 decision.

**6d. Gate and installer gaps found on the consumers** (added 2026-12-16 at the
human's request; no story opened yet for the unticked items)

- [x] **US-038 Warn when presented evidence is older than its code** (normal), the
  check that US-037 proposed. Done 2026-12-16.
- [x] **US-039 Quick runs and reports both the harness check and the project's
  checks** (normal), and fails when either fails. Done 2026-12-16.
- [x] **US-040 Update names the replaced files that held local edits** (normal), and
  the retired files still present. Done 2026-12-17. The overlay update of DienChan,
  JustMessenger and LeanGoes-Dict can now run.
- [x] **US-041 The open-deviation gate reads entries, not text** (normal). Done
  2026-12-17. The consumers get it with their next overlay update.
- [x] **US-043 Every gate message has a case** (normal). Done 2026-12-23. A full run of
  `tests/run.sh` fails when a gate message is printed by no case and not listed.
- [x] **US-044 Two packets never share a story ID** (normal). Done 2026-12-23.
  `harness-check.sh` fails on a second packet with one ID in one scope, and
  `new-story.sh` refuses a used ID.
- [x] **US-045 Evidence is written before review** (normal). Done 2026-12-23.
  `harness-check.sh` fails a packet in `human_review` or `merging` whose
  `## Evidence` still has a line starting "Pending".

**6e. Scout: agents find code with less reading** (added 2026-12-23; the full
proposal for the open item is in the backlog, "Scout Enrichment Has No Skill")

- [x] **US-042 The search hook** (normal): each search hit comes with the function or
  class around it. Done 2026-12-23.
- [x] **US-046 `install-harness.sh --with-scout`** (high-risk): the opt-in install, and
  the entry in the project's `.claude/settings.json`. Done 2026-12-23.
- [x] **`harness-scout` skill** (normal; step 1 is US-048, steps 2–3 are US-055).
  Done 2026-12-24: the skill ships in the main manifest; without the hook two runs and
  a cold start were right, reading windows around hits
  (`docs/stories/US-055-artifacts/results.md`, `cold-start.md`). In this order:
  1. Measure first (done in US-048, 2026-12-23: by its rule the text helps, 8/8 right
     in both conditions, 20 → 0 lines read, cost −24%, but the hook alone already
     answered every question; `docs/stories/US-048-artifacts/results.md`). Give the same few "where is X, what calls it" questions to an
     Explore subagent in a repository with the hook, with and without the skill's
     text, and compare right answers, files read and tokens. The hook may already be
     enough: a skill is prose, which the Growth Rule puts last.
  2. If the text helps, write `.claude/skills/harness-scout/SKILL.md`: when to send a
     subagent to search instead of searching in the main session; the prompt to give
     it (the question, where to look, and that hits already name their enclosing
     definition, so it reads only that line range and not the whole file); and what
     it returns (`file:start-end`, the symbol, one line on why it matters, and what it
     did not check).
  3. It must also work where the hook is not installed or a grammar is missing: the
     skill then says to read around the hit. It goes into the main manifest only if
     that holds; otherwise it is installed with `--with-scout`.
  4. If the text does not help, record the numbers and close the item without a skill.
- [x] **`docs/ADOPTION.md` → "Optional: Scout Enrichment"** (tiny): what it costs, how
  to install, check, turn off and remove it. Done 2026-12-23.
- [x] **US-047 CI runs the enrichment cases** (normal). Done 2026-12-23. CI is red when
  a scout case is skipped.
- [x] **Name JavaScript and TypeScript functions held in a variable** or a class field
  (tiny): `const f = () => {...}` is the common form there. Done 2026-12-23. A function
  passed to a call, as in `const f = useCallback(() => {...})`, still has no name.

## Phase 7 — Backlog proposals, run in parallel (added 2026-12-24)

The human picked these `proposed` backlog items on 2026-12-24 to finish the overlay
while US-048 runs in another session. Each story has its own worktree; none touches
the files US-048 declares. They land one at a time as fast-forwards.

- [x] **US-049 Skill frontmatter and hook mode checks** (normal). Backlog: "Skill
  Frontmatter Is Not Checked", "Hook Exec-Bit Check Misses a Symlinked Hook and a
  Pre-Commit Run".
- [x] **US-050 Supervise checks the acceptance criteria** (normal). Backlog:
  "Supervise Does Not Compare the Diff With the Acceptance Criteria".
- [x] **US-051 Intake settles open decisions** (normal). Backlog: "Intake Does Not
  Settle Open Decisions Before the Story Is Written".
- [x] **US-052 A story says which stories block it** (normal). Backlog: "A Story
  Cannot Say Which Stories Block It".
- [x] **US-053 Story worktree edge cases** (normal). Backlog: "Story Worktree Script
  Edge Cases Left After US-034", without its two data-loss entries (mount point,
  `refs/worktree/*`), which need a later high-risk story.
- [x] **US-054 Quick gate speed, again** (normal, human request 2026-12-24). The
  rung takes about 9 minutes on Git Bash against the 2-minute target of US-027.
  Time each case, then cut the slowest without dropping what any case proves.
- [x] **Faked data and ablation reads** (tiny, no story). Backlog: "Evidence Rules
  Do Not Say Where Faked Data May Come From", "Rule Ablation Does Not Check That the
  Rule Was Read".

## Phase 8 — Backlog proposals, in order (added 2026-12-24)

The human picked these `proposed` backlog items on 2026-12-24, once Phase 7 was
done and only parked items were left. They run one after another, not in
parallel: US-056 and US-057 both change `scripts/harness-check.sh`, and all three
change `tests/run.sh`. Each packet's `## Blocked By` names the one before it.

- [x] **US-056 Gate hints name allowed transitions** (normal). Backlog: "A Gate Fix
  Hint Names a Transition the State Machine Does Not Have", widened by the human to
  every status hint in `harness-check.sh`, checked against the State Machine table.
- [x] **US-057 Every script under `scripts/` ships** (normal). Backlog: "A New
  Script Can Go Unshipped Unnoticed".
- [x] **US-058 Python scripts survive a non-UTF-8 code page** (normal). Backlog:
  "Python Scripts Use the Windows Code Page for Standard Streams". The case runs on
  every platform; no `PYTHONUTF8=1` in the hook (human decision).

## Phases 9 to 12 — Remaining backlog proposals (added 2026-12-25)

On 2026-12-25 the human asked for a review of every open backlog item and its
placement in phases. The agent grouped them by the files they change, so that
stories in one phase do not collide, and ordered the phases by cost against payoff.
Story IDs are provisional; `harness-intake` assigns them. Items that need a human
decision first are under "Parked or waiting for a decision" and in Open Decisions.

### Phase 9 — Gate and CI correctness (small, in order)

Each item makes a gate report the truth. They run one after another: all of them
change `tests/run.sh`, and US-061 and US-062 both touch the gate messages that
`case_status_hints_follow_state_machine` scans.

- [x] **US-059 CI lint and pack gaps** (normal). Backlog: "Local and CI Shellcheck
  Versions Differ", "CI Does Not Flag a Python Stream Case That Went n/a". Both change
  `.github/workflows/`. First, because a pinned shellcheck stops later stories from
  pushing a red `main` (it happened on 2026-12-23 and 2026-12-24).
- [x] **US-060 One helper for pipes into the program under test** (normal). Backlog:
  "A Pipe Under pipefail Reports the Writer's SIGPIPE". Ledger count 2; it made a
  push gate flaky. Structure first, the L0 grep only if it has no false hits.
- [x] **US-061 Evidence-stale check under a hook's GIT_DIR** (tiny to normal).
  Backlog: "Evidence-Stale Warning Is Blind Under GIT_DIR".
- [x] **US-062 The deviation-scan note names its target status** (normal). Backlog:
  "A Deviation-Scan Note Names No Target Status". Widens the US-056 case to `note`
  lines and `new-story.sh`. Consumers get the scan with their next overlay update.

### Phase 10 — Quick gate speed in shipped scripts

- [x] **US-068 Run a validation rung inside WSL** (normal). Added 2026-12-25 at the
  human's request. Every Windows process leaks kernel handles on the maintainer's
  machine; a repo-local `scripts/wsl-gate.sh` runs the rung on a copy in WSL,
  where processes leak nothing and start about 18 times faster. Before US-063,
  so US-063 can iterate without the leak.

- [x] **US-063 Fewer processes in the shipped scripts** (normal). Done 2026-12-25:
  32% fewer external commands, CPU −22%, wall −15%; 2m00s not reached, the test-side
  template and the gap went to a new backlog item. Backlog: "Shipped
  Scripts Create Most of the Quick Gate's Processes". Cut forks in
  `install-harness.sh`, `harness-check.sh` and `story-worktree.sh`, each with the
  US-030 differential proof; then the pre-installed test template. Before Phase 11,
  because every later story pays the 8-minute rung, and Phase 11 changes
  `story-worktree.sh` again. The Defender exclusion is the human's machine setting.

### Phase 11 — Story worktree identity and data loss (in order)

Both change `scripts/story-worktree.sh`.

- [x] **US-064 A top-level packet that shares an epic packet's ID** (normal).
  Backlog: "A Top-Level Packet That Shares Its ID With an Epic Packet Cannot Be
  Started". Changes `.harness/deviation-scan.example` too, so consumers need the new
  copy.
- [x] **US-065 Worktree remove keeps mounts and `refs/worktree/*`** (high-risk:
  data loss is a hard gate). Backlog: the two entries left in "Story Worktree Script
  Edge Cases Left After US-034". After US-064, so `remove` already refuses every
  ambiguous ID.

### Phase 12 — Intake text, proved by fresh-agent replays (may run beside any phase)

Changes only skill and doc text, so it touches no file of Phases 9 to 11. The two
items share one replay setup.

- [x] **US-066 Intake gaps from the US-051 cold starts, and the narrowed-scope
  replay** (normal). Backlog: "Intake Gaps Seen in the US-051 Cold Starts" (three
  sentences in `harness-intake`), and the open check of "A Hard Gate Does Not Say
  What 'Narrowed Scope' Means" (replay tasks A and C with the 2026-12-16 text).
- [x] **US-067 Replay whether agents act on the US-038 warning** (normal). Backlog:
  "Task Loop Step 6 Questions Are Prose That Checks Could Answer". The result decides
  whether the two workpad and validation questions leave `CLAUDE.md`; deleting them
  stays the human's call (see Open Decisions).

### Phase 13 — Items from the Impeccable comparison (added 2026-12-25)

The human asked on 2026-12-25 to review the four backlog items added from the
pbakaus/impeccable comparison. All four fit the overlay. Two touch no file of
US-063 and ran in parallel; the other two change `scripts/harness-check.sh` or the
install manifest in `scripts/install-harness.sh`, so they wait for US-063.

- [x] **US-069 A skipped rung states a reason and is listed** (normal). Backlog:
  "A Rung Opted Out With `skip` Is Never Asked Again".
- [x] **US-070 Skills say how to run without subagents or hooks** (normal). Backlog:
  "Skills Do Not Say How to Run Without Subagents or Hooks".
- [x] **US-071 A distinct exit code for "could not run"** (normal). Backlog: "Checks
  Use One Exit Code for "Found Problems" and "Could Not Run"".
- [x] **US-072 A read-only doctor for a broken or stale install** (normal). Backlog:
  "No Doctor Command for a Broken or Stale Install".
- [x] **US-073 The doctor never asks the install question** (normal). Done 2026-12-25. Found
  2026-12-25 when the full suite, run from `wsl.exe` with a terminal, hung in
  `harness-doctor.sh`: its `--update --dry-run` installer call has no `--yes`.

### Phase 14 — Decisions from the post-landing sweep (added 2026-12-25)

The human settled the two L3 questions of the 2026-12-25 gardener sweep. The two
stories touch `.harness/deviation-scan.example` both, so the second to land rebases.

- [x] **US-074 A missing tool means `skip:`** (normal). Backlog: "Rung Hooks and
  Shipped Scripts Disagree on the Exit-2 Contract". Human decision: a missing tool
  prints `skip: <reason>` and exits 0; exit 2 only when a script cannot run at all.
- [x] **US-075 One shared script lists story packets** (normal). Backlog: "Five
  Scripts Each Find Story Packets Their Own Way". Human decision: one shipped script,
  used by the five that list packets today.

### Phase 15 — Leftovers from the post-landing sweep (added 2026-12-25)

The five `proposed` items of the 2026-12-25 sweep. US-076 and US-077 touch no file
that Phase 14 touches and run first; US-078 to US-080 share `tests/run.sh`,
`.harness/quick` and `scripts/harness-check.sh` with each other and with US-075, so
they land after US-075 and rebase in order.

- [x] **US-076 Intake names the already-done path** (small). Backlog: "Intake Gaps
  Left From the US-066 Cold Start". Text only; the skill stays under its line budget.
- [x] **US-077 Committed CRLF files fail the quick rung** (small). Backlog:
  "Committed CRLF Files Are Not Caught".
- [x] **US-078 Cases for the untested fallback paths** (normal). Backlog: "Untested
  Fallback Paths and Messages After US-063 and US-072".
- [x] **US-079 Shipped-script conventions as an L1 check** (normal). Backlog:
  "Shipped-Script Conventions Live Only in Comments".
- [x] **US-080 Shipped files cite no repo-local story IDs** (normal). Backlog:
  "Shipped Files Cite This Repository's Story IDs".

### Phase 16 — Items from the Phase 14–15 backfill review (added 2026-12-25)

The backfill review of US-074 to US-080 filed five items. Four are placed here; the
fifth is the two-minute gate below. US-081, US-082 and US-083 touch different lines
and may run in parallel (US-083 edits the root-lookup line of every shipped script,
US-082 the ID and epic patterns); US-084 lands after US-082, both edit
`scripts/harness-check.sh`.

- [x] **US-081 Intake fills every field on the already-done path** (small). Backlog:
  "harness-intake Leaves Some Fields Open on the Already-Done Path". One clause in
  Step 6 and `n/a — already done` in the template's lane values; the skill stays
  under its 200-line budget. Text only, any time.
- [x] **US-082 One story-ID and epic shape for every packet reader** (normal).
  Backlog: "Epic Folders Outside `E[0-9][0-9]-*` Vanish Without a Warning", plus the
  ID-shape bullet of "Small Edges Left by the Phase 14–15 Backfill Review".
  Recommendation: `list-packets.sh` reads epics as `E[0-9]+-*`, the shape the three
  other readers already use (a shared rule removes the cause; a `warn:` only reports
  it), and harness-check's `story_id()` / `check_claim` read the `new-story.sh` ID
  shape. `packet_listers_agree` changes its `E7-old` / `E070-misc` expectations.
- [x] **US-083 CDPATH-safe root lookup and fuller convention checks** (normal, every
  shipped script). Backlog: "An Exported CDPATH Breaks the Root Lookup in Every
  Shipped Script" and "script-conventions.sh Misses Some Forms It Is Meant to Stop":
  both change the same root-lookup lines and `tests/script-conventions.sh`, so one
  story. `CDPATH='' cd -- …` everywhere, the check catches the bare `cd` form, `$( dirname`,
  backtick `dirname`, `[[ -v`, `read -N`, `shopt -s lastpipe`, and the five
  3.2-clean scripts declare bash 3.2.
- [x] **US-084 Small edges from the backfill review** (small, after US-082). Backlog:
  "Small Edges Left by the Phase 14–15 Backfill Review" (the ID-shape bullet goes to
  US-082). Anchor the CRLF allowlist to `<ID>-artifacts/`, let the two citation
  rules fail with exit 2 when grep cannot read a file, add the mount case's proceed
  sub-run, and name make's own exit 2 next to the mapping rule.

### Phase 17 — Quick gate back toward two minutes (unblocked: US-068 is done)

- [x] **US-085 Test-side cuts toward the 2m00s quick gate** (normal). Backlog: "Quick
  Gate Is Still Over 2m00s After the Shipped-Script Cuts". US-068 (the WSL rung,
  `scripts/wsl-gate.sh`) is done: profiling and A/B runs on Git
  Bash leak about 80k handles each, so iterate in WSL and measure on Git Bash once.
  Pre-installed template for `mk_update_repos` and the scout install cases, then
  fewer or cheaper duplicate cases without dropping a proof. If 2m00s stays out of
  reach, the human decides whether the target changes (hard gate).

### Phase 18 — Leftovers from the Phase 16 backfill review (added 2026-12-25)

- [x] **US-086 Doctor reads a relative `--source` from the caller's folder**
  (tiny). Backlog: "harness-doctor Resolves a Relative `--source` From the
  Repository Root". Resolve the path before the root lookup; one sub-run with a
  relative path from a subfolder. Any time; touches only `scripts/harness-doctor.sh`
  and its case in `tests/run.sh`.

### Phase 19 — Quick gate to 2m00s: fewer forks and execs (added 2026-12-25)

The human kept the 2m00s target (Open Decisions, 2026-12-25) and asked for cuts in
both the suite and the shipped scripts, no proof dropped. Profile of e6540d7 (WSL
strace of the whole rung, 2026-12-25): 21,416 process creations, 32% of them bare
forks; shipped scripts about 70%, `tests/run.sh` 29%. Bash 5.2 keeps a fork in a
`$( )` that has a redirect, `|| true` or an EXIT trap; an explicit `exec` inside
removes it. The four stories touch disjoint files and run in parallel.

- [x] **US-087 Fewer processes in `install-harness.sh`** (normal). `source_git`
  without a subshell, path helpers into variables, batched `was_shipped`
  hashing, one awk in `merge_claude_md`, batched copies and compares.
- [x] **US-088 Fewer processes in `story-worktree.sh` and `list-packets.sh`**
  (normal). One `for-each-ref` and one multi-query `rev-parse` per launch,
  list-packets sourced as a function, `sort <<<` instead of a loop subshell.
- [x] **US-089 Fewer processes in `harness-check.sh`, `validate.sh` and the
  deviation scan** (normal). One awk pass per input file, `exec` in single
  command `$( )`, parameter expansion in `run_hook`, one `git diff` plus one
  filter in the scan.
- [x] **US-090 Cheaper suite driver and fixtures in `tests/run.sh`** (normal).
  `exec` in `run()` for external commands, git auto maintenance off for the
  suite, driver bookkeeping without forks, longest-first scheduling and a jobs
  default from the core count, cheaper fixture commits and pushes.

### Phase 20 — Quick gate to 2m00s, second pass (added 2026-12-26)

Phase 19 took the Git Bash quick rung from 394 s to 269 s. The slowest cases are
now `story_worktree_blocked_by_format` (114 s under load), `trace_check_fails`,
`story_worktree_remove_scan_fails`, `story_worktree_blocked_by_ids` and
`scout_install_modes`. Each story profiles its own area again (WSL strace) and
cuts what is left, no proof dropped. Disjoint files, run in parallel.

- [x] **US-091 Slowest story-worktree cases and the script paths they drive**
  (normal). `scripts/story-worktree.sh`, `scripts/list-packets.sh`, and only
  those cases' bodies in `tests/run.sh`.
- [x] **US-092 Suite fixtures: repos, commits and pushes from templates**
  (normal). `tests/run.sh` helpers and fixture builders, `trace_check_fails`.
- [x] **US-093 Remaining processes in harness-check, the installer and the
  scout cases** (normal). `scripts/harness-check.sh`, `scripts/install-harness.sh`,
  `scripts/validate.sh`, the scout hook scripts, and only the scout and install
  cases' bodies in `tests/run.sh`.

### Phase 21 — Team repositories and unattended work (added 2026-12-26)

From the 2026-12-26 over-harness review. The human approved the three L3 items
below. The harness will run on private team repositories (Linux, likely a
protected main and PR review), which the pet projects on this machine do not
cover, so pilot one such repository read-only (`harness-doctor`, `harness-gardener
audit`) before more polish. Keep that repository's names, paths and code out of
this repository.

Story IDs were renumbered by the orchestrator on 2026-12-26: the structure part
became its own story, US-095, so PR mode is US-096 and the autonomous lane US-097.

- [x] **US-094 Push gate runs in WSL** (normal, this repository only). Backlog: "Push
  Gate Runs in WSL". Ends the Git Bash speed work; full Git Bash quick at phase
  close. Do first: it cuts the cost of every later story.
- [x] **US-095 Story-ID shape in one place** (normal). Backlog: "Story-ID Shape Is
  Defined in Six Places" and "ev_declared Guesses a Normal Packet From the File
  Name". The structure prerequisite of PR mode; epic is uppercase `E` only.
- [x] **US-096 PR mode for a protected main branch** (high-risk). Backlog: "PR Mode for a
  Protected Main Branch", with tracker-key story IDs (`.harness/git-mode`).
- [x] **US-097 Narrow autonomous lane** (high-risk). Backlog: "Narrow Autonomous Lane".
  Opt-in with `.harness/auto-lane`; the Phase 5 precondition recheck could not
  confirm US-089..US-093 (see Next up).
- [x] **US-098 PR-mode script fixes** (normal, from the backfill). Remote-only
  story branches, a squash check decided from git alone, git-mode parsing,
  `deviations.sh` id list on stdin.
- [x] **US-099 Auto-lane, PR-mode and push-gate text fixes** (normal, from the
  backfill). One list of auto entry conditions, gardener in a fresh subagent,
  close-out before supervise in PR mode, harness-intake back under budget.
- [x] **US-100 Story-ID shape takes tracker keys** (normal; widening decided by
  the human 2026-12-26). `[A-Za-z][A-Za-z0-9_]*-[0-9]+` in `lp_id_shape` and
  every checked copy; a matrix row's epic matches only as a whole token.
- [x] **US-101 harness-doctor opt-in paths by shape** (normal). An extensionless
  `.harness/<name>` is opt-in; typos are caught in this repository by
  `optin_settings_documented` against `.harness/README.md`.
- [x] **US-102 Story commits outside Declared Files fail the deviation-scan**
  (normal). Check 3 of `.harness/deviation-scan.example`; commits are found by
  the story ID in the subject; renames count as their new path.
- [x] **US-103 Process-cost comments pruned** (normal). The `$(exec git ...)`
  idiom is stated once in `scripts/README.md`; `tests/script-conventions.sh`
  flags comments that restate it.

Proposed in the same review and accepted by the human on 2026-12-26:
- [x] **US-104 Story templates without copied boilerplate** (normal). One
  `## Stop Conditions` line, no workpad pointer or AC/Validation mirrors, a
  sync recorded only when it resolved a conflict; tiny work states
  `Lane: tiny` instead of loading `harness-intake`.
- [x] **US-105 HARNESS.md states each rule once** (normal, reduced to the docs
  half). Check lists, exit-code detail and Check 3 rules link to
  `scripts/README.md` and `.harness/README.md`; 531 → 477 lines.
- [x] **US-106 Pinned install source** (tiny). `docs/ADOPTION.md` and the
  installer's help show a pinned commit, or a run from a checkout, before the
  moving `main`.
- [x] **US-107 A piped install keeps its pinned source** (normal, opened by
  the orchestrator from the US-106 backfill). `curl | bash -s` run inside a
  harnessed project no longer takes that project for the checkout; a
  backslash drive path names its checkout on Windows.

### Parked or waiting for a decision

- **Justification-comment detection**: stays parked in Phase 4 (ledger count 0).
  The human kept it open on 2026-12-26: do not close it.
- **Blocked By parser known gaps**: closed 2026-12-25 (human decision). The gaps
  are accepted and named in the `## Blocked By` note of `docs/templates/story.md`.
  Reopen if a packet hits one.
- **Installer manifest from a tracked file**: closed 2026-12-25 (human decision).
  The two-way parity check (US-002) and the unshipped-script check (US-057) fail on
  drift, so a generated manifest is not needed.
- **Worktree with submodules**: no supported way out in git; the message names them.
  No story.

## Working Notes (gotchas hit in earlier sessions)

- Hiding `/proc` in a test (`unshare -Urm` + `mount --bind <empty> /proc`) also hides
  `/dev/fd` (a link to `/proc/self/fd`), so bash process substitution `< <(…)` in the
  script under test fails with `/dev/fd/63: No such file or directory` (CI run
  51754730515). Bind the real `/proc` elsewhere first and keep `self/fd` in the empty
  one (`story_worktree_remove_mount_fallback`, 091d101). Windows marks the case n/a,
  so only Linux CI sees it.
- shellcheck versions disagree. On 2026-12-23 CI failed on three SC2016 findings that
  0.11 reports and 0.12 does not. Since US-059, CI downloads the version pinned in
  `.harness/quick` (`SHELLCHECK_PIN`, 0.12.0); lint locally with that version (the
  quick rung prints a `skip:` line when yours differs).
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
- Without shellcheck, local `validate.sh quick` prints `skip: shellcheck not
  installed` and still passes; then only CI (`.github/workflows/quick.yml`)
  lints. US-019 and the status-gate edges pushed a red `main` this way
  (SC1010, SC2016, SC2129). Since 2026-12-12 the Windows dev machine has
  shellcheck 0.12.0 on its user PATH (winget `koalaman.shellcheck`); a
  shell started before that needs the folder prepended to `PATH`, and a
  Claude Code session does not inherit it either (2026-12-13). Since US-025
  the rung then ends `passed with 1 skipped check(s)`. In Git Bash, convert
  the folder first, since a raw `C:\...` entry splits at its `:` and is lost
  (US-027): `export PATH="$(cygpath -u "$LOCALAPPDATA")/Microsoft/WinGet/Packages/koalaman.shellcheck_Microsoft.Winget.Source_8wekyb3d8bbwe:$PATH"`,
  then check `shellcheck --version` and rerun until the rung ends
  `=== validate:quick passed ===`. After every push touching `*.sh` or
  `tests/run.sh`, watch the run: `gh run list --workflow quick.yml
  --limit 1`, then `gh run watch <id> --exit-status`.
- Since US-019, `harness-check.sh` fails a backlog `implemented` or a
  ROADMAP `- [x]` that names a story not yet `done`. Tick and close only in
  the same commit that sets the story `done`.
- `harness-supervise` now writes `docs/GARDEN_LEDGER.md` rows (Step 6), so
  a supervise agent is no longer strictly read-only.
- The quick rung is bound by process creation on Git Bash (US-054): about 8 min
  wall and 19 CPU-min for 143 cases on an idle machine. The shipped scripts create
  about 55% of the suite's processes; suite-side cuts gave about −6% CPU. Run at
  most two full `validate.sh quick` at a time: several full suites in parallel
  exhausted kernel resources on 2026-12-24 (`git` failed with 0xC000009A, the
  System process held about 8.4M handles, and only a reboot cleared it).
- On the maintainer's Windows machine, every Windows process (Git Bash or `cmd.exe`)
  leaks about 1 to 2 kernel handles into the System process until a reboot, and a
  Git Bash command takes about 150 ms to start; one quick rung leaks about 80,000
  (US-068). `bash scripts/wsl-gate.sh [rung]` runs the rung in WSL on a copy of the
  checkout, with no leak and processes about 18 times faster: on 2026-12-25 the
  quick rung took 23 s and +394 System handles in WSL against 450 s and +37,497 in
  Git Bash. It is the push gate (Resume Checklist step 1). Run the rung in Git
  Bash too when a change touches Windows behaviour (CRLF, `cygpath`, NTFS paths,
  `.exe` aliases), and once when a phase closes. If the WSL distro lacks
  shellcheck or tree-sitter-language-pack, the WSL run ends "passed with N
  skipped" and does not lint; the phase-close Git Bash run and Linux CI cover
  the lint. When WSL refuses to start (HCS 0x800705aa), the machine needs a
  reboot.
  Measure the leak only when no other suite runs: a running suite adds about 90
  handles per second to the counter.

## Open Decisions

| Decision | Raised in | Needed before |
| --- | --- | --- |
| ~~Gardener cadence and runner (cloud schedule vs. per-story)~~ — decided 2026-12-12: manual sweep at every story close | US-010 | Phase 3 |
| ~~Which consumer repo hosts Phase 4 trials~~ — decided 2026-12-08: `F:\Projects\DienChan` | US-010 | Phase 4 |
| Whether rule-budget `warn:` should ever become a violation | US-010 (kept as warn by choice) | after 3 or more sweeps show the warning being ignored |
| ~~Drop deprecated `harness-git-land` from the install payload~~ — decided 2026-12-08: yes | 2026-12-08 audit | Phase 2b |
| ~~Add test/fixture and runtime/formal rungs to the Growth Rule placement ladder~~ — decided 2026-12-08: yes | 2026-12-08 audit | Phase 2b gardener `audit` mode |
| ~~Close "Installer Manifest Is Stale Relative to Skills" without a generated manifest~~ — decided 2026-12-25: yes | 2026-12-25 backlog review | any time |
| ~~Accept the Blocked By parser gaps instead of a CommonMark fence rule~~ — decided 2026-12-25: yes | 2026-12-25 backlog review | any time |
| ~~Delete the Task Loop step 6 workpad and validation questions~~ — decided 2026-12-25: yes, deleted after the US-067 replays | US-037, US-038 | after US-067 |
| ~~Quick gate target: keep 2m00s, change it, or run the push gate in WSL (US-085 reached 394 s on Git Bash; test-side cuts cannot close the gap without dropping proofs)~~ — decided 2026-12-25 by the human: keep 2m00s on Git Bash, and cut process starts in both the suite and the shipped scripts (no proof dropped) | US-085 | before more quick-gate speed work |
| ~~Push gate: keep 2m00s on Git Bash or run it in WSL~~ — decided 2026-12-26 by the human: WSL push gate, Git Bash quick at phase close (replaces the 2026-12-25 decision) | 2026-12-26 review | Phase 21 |
| ~~PR mode with tracker-key story IDs for protected main branches~~ — decided 2026-12-26 by the human: yes | 2026-12-26 review | Phase 21 |
| ~~Narrow autonomous lane (6c)~~ — decided 2026-12-26 by the human: yes | 2026-12-26 review | Phase 21 |
| ~~Close "Detect Justification Comments in `deviation-scan`"~~ — decided 2026-12-26 by the human: no, keep it parked | 2026-12-26 review | — |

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
- US-012 `harness-check.sh` fails when a shipped file cites a numbered
  decision record (`76d7605..aacbd95`, 2026-12-08).
- 2026-12-08 audit: backlog + Phase 2b (`ab1fcdd`); `harness-git-land`
  dropped from the payload and Growth Rule ladder at six rungs (`26c95be`).
- US-014 git skills branch-agnostic, `🤖` commit line, gated push that
  records the pushed range (`533e6dc..7fb5ffa`, 2026-12-08).
- US-015 secret scan matches case variants (`.ENV`, `X.PEM`) with an
  ASCII-only fold under `LC_ALL=C` (`6b20f5c..9877f88`, 2026-12-10).
- US-018 Linux CI: `.github/workflows/quick.yml` runs `validate.sh quick`
  on `ubuntu-latest` on every push to `main`; repo-local, not shipped
  (`7a30285..90e8614`, 2026-12-10).
