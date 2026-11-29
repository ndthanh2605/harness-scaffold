# US-009 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-009.md. -->

**Environment:** `win32:F:\Projects\harness-scaffold@88f9c9a`

## Plan

- [x] 1. Scaffold packet + workpad, set `in_progress`
- [x] 2. Sync check against `origin/main`
- [x] 3. AC1 — `run_hook` skip sentinel must not mask a non-zero exit
- [x] 4. AC2 — epic-directory normal packet discovery in `harness-check.sh`
  - [x] 4.1 Update `docs/stories/README.md` with the two-location rule
- [x] 5. AC3 — remove decision-record citations from shipped files
- [x] 6. AC4 — `## Reference Sources` in `README.md`
- [x] 7. AC5 — optional subagent-workflow section in `docs/ADOPTION.md` + README link
- [x] 8. Run all fixtures; record outputs and exit codes here
- [x] 9. Add `docs/TEST_MATRIX.md` row; `bash scripts/validate.sh quick` green
- [x] 10. Fresh `harness-supervise` run; apply its findings, re-verify
- [x] 11. Hand off at `human_review` (deviation D1 needs ratification)

## Acceptance Criteria

- [x] AC1 — skip + exit 42 → `validate.sh e2e` exit 1 with `hook exit 42`; skip + exit 0 → exit 0
- [x] AC2 — root-only 1 packet; broken epic packet exit 1; fixed → 3 packets; workpad/artifacts silent
- [x] AC3 — zero shipped file (manifest + `CLAUDE.md`) carries a decision path or bare `Decision <NNNN>` name
- [x] AC4 — `## Reference Sources` immediately before `## Product Sources`; four public links HTTP 200; internal precedent named without URL
- [x] AC5 — `## Optional: Choosing a Subagent Workflow` before `## Shared Checkpoints`, README link present
- [x] `bash scripts/validate.sh quick` green after all edits

## Validation

- [x] `skip-vs-exit-code fixture` — AC1
- [x] `epic-discovery fixture` — AC2
- [x] `installer fixture` — AC3/AC4/AC5
- [x] `bash scripts/validate.sh quick` — whole-repo self-check

## Deviations

### D1 — Shipped files outside the plan's named five (status: ratified)

- Planned: the plan named five shipped files for citation cleanup
  (`harness-supervise`, `principle-enforcement-tiers`, `harness-git-push`,
  `harness-git-land`, `harness-intake/references/pstack-routing.md`), and a
  `## Declared Files` list without `CLAUDE.md` or `docs/HARNESS.md`.
- Actual / proposed: also edited `.claude/skills/harness-intake/SKILL.md`,
  `CLAUDE.md` (managed-block comment `docs/decisions/0007`, and the
  `harness-git-land` bullet's bare `Decision 0009`), and `docs/HARNESS.md`
  (two bare `Decision 0009` mentions in the State Machine table, plus the
  `skip` opt-out sentence the AC1 change made under-specified).
- Crosses invariant: the plan's file scope and AC3/AC4 wording, both restated
  in the packet so the contract and the code agree. AC proof methods unchanged;
  no `[INVARIANT]` on tiers, gates, or CLI surface was touched.
- Why: a path-only reading of AC3 was false — `harness-intake/SKILL.md`,
  `CLAUDE.md`, and `docs/HARNESS.md` all shipped bare `Decision <NNNN>` names
  that a consumer cannot resolve, so fixing only the five named files would
  have shipped the same defect. `docs/HARNESS.md` also documented the `skip`
  opt-out in the form AC1 just made wrong.
- Resolution: **ratified by the human on 2026-11-29** at the `human_review`
  gate — the widened scope stands (shipped bare `Decision <NNNN>` names are
  the same defect as shipped paths, and `docs/HARNESS.md` must describe the
  `skip` contract the AC1 change actually implements).

### D2 — Executable bits restored, then folded into the main commit (status: ratified)

- Planned: one implementation commit for the story.
- Actual / proposed: `819ef54` carried an unintended `100755 → 100644` mode
  change on `scripts/validate.sh` and `scripts/harness-check.sh` (this
  checkout reports `core.filemode=false`, so the worktree mode is not tracked
  and an editor rewrite re-applies `100644`). A follow-up commit restored both
  modes as its only change, and the later rewrite of `harness-check.sh`
  re-introduced `100644` on that file within the same commit as its content.
- Crosses invariant: none in the product; it corrects a packaging mistake that
  would have broken direct `./scripts/validate.sh` invocation downstream.
- Why: without the mode, an executable-bit-respecting install would ship
  non-executable scripts.
- Resolution: **ratified by the human on 2026-11-29** — the mode-only commit
  was squashed into the main implementation commit before push, so the story's
  history is `d2f9157` (all content plus `100755` intact from the start), then
  `cfe0846`, `605cb93`, `88f9c9a`. Verified the rebase was content-neutral: the
  post-squash tree hash equals the pre-squash tree hash
  (`5a78e5555875f929cae9d33a55f21bef13b6d8c8`), and no commit in the range now
  carries a mode change.

## Notes

- 2026-11-28: `git fetch origin` → nothing new; `git log HEAD..origin/main`
  empty. Session start HEAD `3eb597b56231573d8382e6dc4f85debc2558ce50`.
- 2026-11-28: Checkout had CRLF worktree files while the index is LF
  (`core.autocrlf=true` on this Windows host), so `scripts/*.sh` failed with
  `set: pipefail` / `$'\r': command not found`. Normalized the worktree with
  `tr -d '\r'`, set repo-local `core.autocrlf=false`
  (`git config core.autocrlf false`), and ran `git add --renormalize .`
  (empirically a no-op: `git diff --cached --stat` empty). Working tree clean
  before any content edit — environment fix, not a product change.
- 2026-11-28: Installer fixtures must be given a POSIX path; passing the
  `mktemp -d` output back through `cygpath -u` works. A raw `C:\Users\...`
  argument is treated as relative and fails with `Parent directory does not
  exist`. Pre-existing installer behavior, unrelated to this story.
- 2026-11-28: Fresh `harness-supervise` run (no shared context) reproduced
  every fixture and every pre-fix baseline, confirmed `Declared Files` matched
  all 16 touched paths, and found no L3 touch. Its findings are all applied:
  the Harness² row now uses the pinned README's actual grouping instead of an
  invented "preparation vs. execution" framing; the unverifiable pstack
  "0.15.48" parenthetical is dropped; AC3/AC4 wording now admits bare decision
  names and an internal precedent without a URL; the ADOPTION section states
  the plan-review / test-evidence / final-review / L3-approver distinction;
  and the decision-record sweep was extended to bare names, which caught three
  more shipped occurrences (`CLAUDE.md`, two `docs/HARNESS.md` State Machine
  rows) and one in `scripts/harness-check.sh`'s own comment.
- 2026-11-28: The "shipped files can cite records the installer omits" class
  is recorded as a proposed item in `docs/HARNESS_BACKLOG.md` with a mechanical
  check proposal, rather than silently fixed-and-forgotten; the check itself is
  out of scope for this story.

## Evidence

### AC1 — skip sentinel honors the hook exit code

```
$ v=$(mktemp -d); mkdir -p "$v/scripts" "$v/.harness"; cp scripts/validate.sh "$v/scripts/"
$ for hook_rc in 42 0; do printf '#!/usr/bin/env bash\nprintf "skip\\n"\nexit %s\n' "$hook_rc" > "$v/.harness/e2e"; chmod +x "$v/.harness/e2e"; ... done
hook_rc=42 validate_rc=1
    === .harness/e2e ===
    skip
    Error: rung 'e2e' failed (hook exit 42)
hook_rc=0 validate_rc=0
    === .harness/e2e ===
    skip: rung 'e2e' opted out by its hook

    === validate:e2e passed ===
```

Pre-fix baseline (`git show 3eb597b:scripts/validate.sh` on the same fixture):
both cases printed `=== validate:e2e passed ===` and returned `0` — the false
green is real, not inferred. Absent-hook path unchanged: `validate.sh release`
→ `Error: rung 'release' is not configured ...`, rc 1. `quick` obeys the same
rule: skip+42 → rc 1 (`Error: rung 'quick' failed`), skip+0 → rc 0.

### AC2 — epic-directory packets are discovered

```
root_only_rc=0
ok: harness-check passed — 1 story packet(s) validated, no violations.
broken_epic_rc=1
FAIL: docs/stories/epics/E01-fixture/US-002-proof.md: missing '## Status'
FAIL: docs/stories/epics/E01-fixture/US-002-proof.md: '## Status' has no value
harness-check FAILED with 2 violation(s).
fixed_rc=0
ok: harness-check passed — 3 story packet(s) validated, no violations.
```

No finding for `E01-fixture/US-002-proof.workpad.md` or
`E01-fixture/artifacts/US-002-findings.md`. Pre-fix baseline
(`git show 3eb597b:scripts/harness-check.sh` on the broken-epic tree) reported
`1 story packet(s)` and exit 0, silently missing the broken packet.

### AC3/AC4/AC5 — installed payload self-sufficient

```
$ target=$(mktemp -d); u=$(cygpath -u "$target")
$ ( bash scripts/install-harness.sh --directory "$u" --merge --yes &&
    bash "$u/scripts/validate.sh" quick &&
    test ! -e "$u/docs/decisions/0008-tiered-enforcement.md" &&
    test ! -e "$u/README.md" &&
    test ! -e "$u/docs/ADOPTION.md" &&
    ! grep -rqE "docs/decisions/[0-9]|Decision [0-9]{4}" "$u" &&
    grep -q '^\*\*Enforcement\.\*\*' "$u/docs/HARNESS.md" &&
    grep -q '^### State Machine' "$u/docs/HARNESS.md" &&
    grep -q '^## Growth Rule' "$u/docs/HARNESS.md" ) && \
  bash scripts/validate.sh quick
=== validate:quick passed ===        # inside the fresh install, rc 0
INSTALL_FIXTURE_OK
=== validate:quick passed ===        # on the scaffold, rc 0
```

Shipped-file audit (every manifest path + the separately merged `CLAUDE.md`):
`grep -cE "docs/decisions/[0-9]|Decision [0-9]{4}|ADR-0[0-9]{3}|ADR 0[0-9]{3}"`
returns 0 for all. Baseline at `3eb597b`: six files carried a decision path and
a bare-name grep added a seventh (`harness-intake/SKILL.md`).

Pinned links in `README.md` `## Reference Sources` (HTTP status, redirects
followed): repository-harness `485fd40` 200; Harness² README `6868817` 200;
Harness² `library.py` same SHA; pstack `9e278fe` 200; Symphony SPEC `be10a1b`
200.

### Whole-repo check

```
$ bash scripts/validate.sh quick
=== harness-check (base) ===
ok: harness-check passed — 9 story packet(s) validated, no violations.
note: no .harness/quick hook — quick = harness-check only (harness-only repo).
=== validate:quick passed ===
exit 0
```

### Push (2026-11-29)

Story work was pushed fast-forward onto `main` starting at `d2f9157` (previous
tip `3eb597b`). The three close-out docs commits were then squashed into one
and force-pushed with `--force-with-lease`, which rewrote only that tail: the
squash itself was content-neutral, and the only later edit was this evidence
section, so `git diff --stat pre-squash-us009 HEAD` shows nothing but this
workpad.

```
$ git rev-list --left-right --count origin/main...HEAD
0	0
```

Pre-push security scan over `origin/main..HEAD` returned no matches on the
first push; the sync check (`git log HEAD..origin/main`) was empty both times.
The pre-squash tip is kept locally as tag `pre-squash-us009` for recovery.

## Confusions
