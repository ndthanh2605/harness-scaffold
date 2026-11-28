# US-009 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-009.md. -->

**Environment:** `win32:H:\f\Projects\harness-scaffold@3eb597b`

## Plan

- [x] 1. Scaffold packet + workpad, set `in_progress`
- [x] 2. Sync check against `origin/main`
- [x] 3. AC1 — `run_hook` skip sentinel must not mask a non-zero exit
- [x] 4. AC2 — epic-directory normal packet discovery in `harness-check.sh`
  - [x] 4.1 Update `docs/stories/README.md` with the two-location rule
- [x] 5. AC3 — replace unshipped ADR citations in the shipped files
- [x] 6. AC4 — `## Reference Sources` in `README.md`
- [x] 7. AC5 — optional subagent-workflow section in `docs/ADOPTION.md` + README link
- [x] 8. Run all fixtures; record outputs and exit codes here
- [x] 9. Add `docs/TEST_MATRIX.md` row; `bash scripts/validate.sh quick` green
- [ ] 10. Hand off at `human_review` with a fresh `harness-supervise` report

## Acceptance Criteria

- [x] AC1 — skip + exit 42 → `validate.sh e2e` exit 1 with `hook exit 42`; skip + exit 0 → exit 0
- [x] AC2 — root-only 1 packet; broken epic packet exit 1; fixed → 3 packets; workpad/artifacts silent
- [x] AC3 — zero shipped file references `docs/decisions/<NNNN>-*`
- [x] AC4 — `## Reference Sources` sits immediately before `## Product Sources`, 4 public links HTTP 200
- [x] AC5 — `## Optional: Choosing a Subagent Workflow` before `## Shared Checkpoints`, README link present
- [x] `bash scripts/validate.sh quick` green after all edits

## Validation

- [x] `skip-vs-exit-code fixture` — AC1
- [x] `epic-discovery fixture` — AC2
- [x] `installer fixture` — AC3/AC4/AC5
- [x] `bash scripts/validate.sh quick` — whole-repo self-check

## Deviations

### D1 — Three shipped files outside the plan's five (status: open)

- Planned: the plan named five shipped files for citation cleanup
  (`harness-supervise`, `principle-enforcement-tiers`, `harness-git-push`,
  `harness-git-land`, `harness-intake/references/pstack-routing.md`), and
  `## Declared Files` as the plan scoped it did not include `CLAUDE.md` or
  `docs/HARNESS.md`.
- Actual / proposed: also edited `.claude/skills/harness-intake/SKILL.md:151`
  (`Decision 0009:` → `docs/HARNESS.md` → `### State Machine`), `CLAUDE.md`'s
  managed-block comment (`docs/decisions/0007` attribution removed), and
  `docs/HARNESS.md`'s `skip` opt-out sentence (now states it requires exit 0).
- Crosses invariant: `[INVARIANT]` AC proof methods — unchanged; the crossed
  item is the plan's file scope, not an AC method. Touched files are declared
  in the packet's `## Declared Files`.
- Why: AC3 as written ("no shipped file cites a numbered decision record as a
  required read") is false while `harness-intake/SKILL.md` and `CLAUDE.md` keep
  their citations — both are shipped, so leaving them would ship the exact
  defect the story fixes. `docs/HARNESS.md` states the `skip` contract the AC1
  edit changed; leaving the old one-line form would document the buggy
  behavior.
- Resolution: **needs ratification at the `human_review` gate.** Revert is
  three small edits if declined.

## Notes

- 2026-11-28: `git fetch origin` → nothing new; `git log HEAD..origin/main`
  empty. Session HEAD `3eb597b56231573d8382e6dc4f85debc2558ce50`.
- 2026-11-28: Checkout had CRLF worktree files while the index is LF
  (`core.autocrlf=true` on this Windows host), so `scripts/*.sh` failed with
  `set: pipefail` / `$'\r': command not found`. Normalized the worktree with
  `tr -d '\r'`, set repo-local `core.autocrlf=false`
  (`git config core.autocrlf false`), and ran `git add --renormalize .`
  (empirically a no-op: `git diff --cached --stat` empty). Working tree clean
  before any content edit — environment fix, not a product change.
- 2026-11-28: Installer fixtures must be given a POSIX path; passing the
  `mktemp -d` output back through `cygpath -u` works. A raw
  `C:\Users\...` argument is treated as relative (`F:\Projects\.../C:\Users\...`)
  and fails with `Parent directory does not exist`. Pre-existing installer
  behavior, unrelated to this story, not changed.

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

Pre-fix baseline on the same fixture: both cases printed
`=== validate:e2e passed ===` and returned `0` (the false green). Absent-hook
path unchanged: `validate.sh release` → `Error: rung 'release' is not
configured ...`, rc 1. `quick` rung keeps the same rule: skip+42 → rc 1
(`Error: rung 'quick' failed`), skip+0 → rc 0.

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
`E01-fixture/artifacts/US-002-findings.md`. Third run counts root packet +
epic packet + high-risk `execplan.md`.

### AC3/AC4/AC5 — installed payload self-sufficient

```
$ target=$(mktemp -d); u=$(cygpath -u "$target")
$ ( bash scripts/install-harness.sh --directory "$u" --merge --yes &&
    bash "$u/scripts/validate.sh" quick &&
    test ! -e "$u/docs/decisions/0008-tiered-enforcement.md" &&
    test ! -e "$u/README.md" &&
    test ! -e "$u/docs/ADOPTION.md" ) && bash scripts/validate.sh quick
=== harness-check (base) ===
ok: harness-check passed — 0 story packet(s) validated, no violations.
=== validate:quick passed ===        # inside the fresh install, rc 0
INSTALL_PAYLOAD_FIXTURE_OK
=== harness-check (base) ===
ok: harness-check passed — 9 story packet(s) validated, no violations.
=== validate:quick passed ===        # on the scaffold, rc 0
```

Anchors present in the installed `docs/HARNESS.md`: `### State Machine` (L158),
`**Enforcement.**` (L247), `- **L2` (L268), `- **L3` (L278), `## Growth Rule`
(L309). Installed citations resolve:
`harness-supervise` → `docs/HARNESS.md` → `**Enforcement.**`;
`principle-enforcement-tiers` → same;
`harness-git-push` / `harness-git-land` → `### State Machine`;
`harness-intake/references/pstack-routing.md` → `**Enforcement.**` and
"see Growth Rule in docs/HARNESS.md".

Shipped-file audit (manifest paths + `CLAUDE.md`):
`grep -Hn "docs/decisions/[0-9]" <every shipped file>` → no matches.

Pinned links in `README.md` `## Reference Sources` (HTTP status, followed
redirects): repository-harness `485fd40` 200; Harness² README `6868817` 200;
pstack `9e278fe` 200; Symphony SPEC `be10a1b` 200.

### Whole-repo check

```
$ bash scripts/validate.sh quick
=== harness-check (base) ===
ok: harness-check passed — 9 story packet(s) validated, no violations.
note: no .harness/quick hook — quick = harness-check only (harness-only repo).
=== validate:quick passed ===
exit 0
```
