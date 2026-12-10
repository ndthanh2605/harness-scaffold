# US-018 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-018-linux-ci-quick-gate.md. -->

**Environment:** `windows-git-bash:F:/Projects/harness-scaffold@7a30285`

## Plan

- [x] 1. Write `.github/workflows/quick.yml` (AC1).
- [x] 2. Prove the workflow is not shipped: grep the installer, fresh install
      into a temp dir (AC4).
- [x] 3. `bash scripts/validate.sh quick` green locally (AC5).
- [x] 4. Commit (`harness-git-commit`), then push to `main`
      (`harness-git-push`). Ask the human first: the push starts GitHub
      Actions on the public repo.
- [x] 5. Read the first `main` run: green, `ok: shellcheck`, full case count
      (AC2). A red run on a gate that is green locally is a Stop Condition.
- [x] 6. Negative proof (AC3): throwaway branch with one injected defect,
      `gh workflow run quick.yml --ref <branch>`, run is red at that gate;
      delete the branch locally and on origin.
- [x] 7. Update TEST_MATRIX row, backlog Status, ROADMAP tick, ledger row
      `platform-masked-defect`; story Evidence.
- [x] 8. `harness-supervise`, then `human_review`.

## Acceptance Criteria

- [x] AC1 Workflow on push to `main` + `workflow_dispatch`, `ubuntu-latest`,
      only gate step `bash scripts/validate.sh quick`, read-only permissions.
      (Static: YAML parses; runtime confirmation comes with AC2.)
- [x] AC2 First `main` run green, `ok: shellcheck`, case count matches local.
- [x] AC3 Dispatched run on a throwaway branch with an injected defect is red.
- [x] AC4 Not shipped: installer has no `.github/` reference; fresh install
      has no `.github/`.
- [x] AC5 Local `validate.sh quick` green, no case dropped.

## Validation

- [ ] `bash scripts/validate.sh quick` — local rung green (AC5).
- [ ] `gh run list --workflow quick.yml` / `gh run view <id> --log` — Linux
      run results (AC2, AC3).

## Deviations

None.

## Notes

- 2026-12-10: Story created after intake (normal lane, 2 flags:
  cross-platform, external systems; no hard gate). Human approved creation.
- 2026-12-10: Synced main with origin/main. Result: clean. HEAD: 7a30285
- 2026-12-10: todo → in_progress.
- 2026-12-10: Local baseline: `validate.sh quick` green, 25/25 cases,
  shellcheck 0.12.0. `gh` is logged in, so AC2/AC3 runs can be read from
  the CLI.
- 2026-12-10: Wrote `.github/workflows/quick.yml`: push to `main` +
  `workflow_dispatch`, `ubuntu-latest`, `permissions: contents: read`,
  concurrency per ref, 10-minute timeout. Steps: checkout@v4, an
  informational "Tool versions" step (bash/shellcheck/git, so a
  version-specific shellcheck finding can be traced), then the only gate,
  `bash scripts/validate.sh quick`. `python yaml.safe_load` parses it
  (triggers `push`, `workflow_dispatch`). `actionlint` is not installed;
  the first real run is the runtime check (AC2).
- 2026-12-10: AC4 proof. `grep -nE '(^|[^.a-z])\.github/'
  scripts/install-harness.sh` → no match (the only `.github` substrings are
  the `raw.githubusercontent.com` URL). Fresh install from this working tree
  (which contains `.github/`) into `mktemp -d`/proj: rc 0, top level
  `.claude .git .harness CLAUDE.md docs scripts`, no `.github`, no `*.yml`.
  The installer ran in local mode (`install-harness.sh:407-409`: a file run
  next to `CLAUDE.md` + `docs/HARNESS.md` uses `SOURCE_ROOT`), so this
  proves the working tree's manifest, not the remote's.
- 2026-12-10: AC5. `bash scripts/validate.sh quick` green, 25/25 cases;
  deviation-scan clean.
- 2026-12-10: Human approved commit + push. Commit `90e8614` (commit-lint
  rejected type `ci`, so `feat`). Push gate green; secret-scan 3 paths
  clean; pushed `7a30285..90e8614` to origin/main.
- 2026-12-10: AC2. Run 48479569497 on `90e8614` succeeded. Runner: bash
  5.3.9, shellcheck 0.11.0 (0 findings; see the correction note below
  about the local version),
  `ok: shellcheck: shell gates clean`, `tests/run.sh: all 25 case(s)
  passed.` No platform-masked defect surfaced on the current tree.
- 2026-12-10: AC3 (human approved). Built the probe in a temp `git
  worktree` so main's uncommitted workpad/story edits stayed out of it.
  Branch `ci-probe/us-018`, commit `eb10c80` adds `ls $1 ... || true`
  after line 16 of `.harness/e2e.example`. Pushed, dispatched run
  48481669276: `failure`, SC2086 at line 17, `quick: FAIL — shellcheck
  ...`, exit 1. Cleanup: worktree removed, branch deleted on origin
  (`ls-remote` shows 0 `ci-probe` heads) and locally, `git branch -a
  --contains eb10c80` empty, `origin/main` still `90e8614`.
- 2026-12-10: Correction. `shellcheck` is not installed in this session's
  environment (Bash rc 127; not on the PowerShell `PATH` either), so the
  local `validate.sh quick` runs above printed `skip: shellcheck not
  installed` and linted nothing. The "local 0.12.0" figure in earlier notes
  comes from US-016's run, not from this session. AC5 still holds as
  written (rung green, 25/25, no case dropped), but in this session the
  only shellcheck coverage was CI (AC2, AC3). That is the gap this story
  closes: the lint now runs on every push regardless of the local machine.
- 2026-12-10: Docs commit `0a00ac2` (matrix row, backlog, ledger, roadmap,
  Evidence, Harness Delta).
- 2026-12-10: `harness-supervise` (fresh agent, no shared context, read-only)
  on `7a30285..0a00ac2`. Verified: all 7 touched files declared; Deviations
  "None."; AC1 workflow read directly, no disable/`continue-on-error` in
  scope; AC5 local quick rc 0, 18 packets, 25/25 (`skip: shellcheck`); AC2
  run 48479569497 `success`, push, `90e8614`, shellcheck 0.11.0 ran, 25/25;
  AC3 run 48481669276 `failure`, dispatch, `eb10c80`, SC2086 line 17,
  `quick: FAIL`, exit 1; probe branch gone from origin, no ref contains
  `eb10c80` (object unreachable, gc removes it); AC4 grep rc 1 and fresh
  install (Created: 47) has no `.github`/`*.yml`; Evidence matches reruns.
  Needs human decision:
  1. Accept CI (GitHub Actions on the public repo) as an architecture /
     external-system change; the story was approved, this confirms it.
  2. Ledger `platform-masked-defect` → `promoted-L0` at count 2 (Rule of
     Three normally needs 3), and whether a post-push CI gate is "L0".
  3. Backlog item set `implemented` and ROADMAP ticked before the human
     gate; accept or revert.
  4. shellcheck absent locally, so the lint now runs only in CI after the
     push; accept, install locally, or file a backlog item.
- 2026-12-10: in_progress → human_review.
- 2026-12-10: Human approved US-018 and the four supervise items (shellcheck: option a, accept CI-only lint). human_review → done.
