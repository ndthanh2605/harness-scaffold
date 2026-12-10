# US-018 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-018-linux-ci-quick-gate.md. -->

**Environment:** `windows-git-bash:F:/Projects/harness-scaffold@7a30285`

## Plan

- [x] 1. Write `.github/workflows/quick.yml` (AC1).
- [x] 2. Prove the workflow is not shipped: grep the installer, fresh install
      into a temp dir (AC4).
- [x] 3. `bash scripts/validate.sh quick` green locally (AC5).
- [ ] 4. Commit (`harness-git-commit`), then push to `main`
      (`harness-git-push`). Ask the human first: the push starts GitHub
      Actions on the public repo.
- [ ] 5. Read the first `main` run: green, `ok: shellcheck`, full case count
      (AC2). A red run on a gate that is green locally is a Stop Condition.
- [ ] 6. Negative proof (AC3): throwaway branch with one injected defect,
      `gh workflow run quick.yml --ref <branch>`, run is red at that gate;
      delete the branch locally and on origin.
- [ ] 7. Update TEST_MATRIX row, backlog Status, ROADMAP tick, ledger row
      `platform-masked-defect`; story Evidence.
- [ ] 8. `harness-supervise`, then `human_review`.

## Acceptance Criteria

- [x] AC1 Workflow on push to `main` + `workflow_dispatch`, `ubuntu-latest`,
      only gate step `bash scripts/validate.sh quick`, read-only permissions.
      (Static: YAML parses; runtime confirmation comes with AC2.)
- [ ] AC2 First `main` run green, `ok: shellcheck`, case count matches local.
- [ ] AC3 Dispatched run on a throwaway branch with an injected defect is red.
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
