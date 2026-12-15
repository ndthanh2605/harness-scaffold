# Validation

## Proof Strategy

The script is proven by `tests/run.sh` cases on throwaway fixture repos with
a bare `origin`, then by mutations that each must make a case fail. The
skill flow (pull rebase, push `HEAD:<default>`, remove) is proven by one
end-to-end rehearsal in a temp clone (AC5). The docs are proven by
`harness-check.sh` (manifest agreement, no decision citation in shipped
files) inside `validate.sh quick`, then a fresh `harness-supervise`.

## Test Plan

| Layer | Cases |
| --- | --- |
| Unit | `story_worktree_start` (AC1: path, branch, first parent, output lines, idempotent second run) |
| Unit | `story_worktree_start_epic` (AC2: epic branch name) |
| Unit | `story_worktree_start_errors` (AC3: unknown ID, duplicate ID, occupied path) |
| Unit | `story_worktree_remove` (AC4: unlanded commit refused, dirty tree refused, landed removed, nothing to remove → `skip`) |
| Integration | `story_worktree_scan_parallel` (AC2: two worktrees, both `in_progress`, deviation-scan resolves each one's own packet) |
| Unit | `story_worktree_remove_hidden_work` (D3: hidden untracked file, index flags, detached HEAD, moved folder, main working tree) |
| Unit | `story_worktree_landed_is_remote` (D3: local main never counts as landed; a landing by another clone is fetched) |
| Unit | `story_worktree_resume` (mid-rebase, branch without a worktree, renamed packet, two branches) |
| Unit | `story_worktree_packet_lookup` (subfolders are no packets; non-ASCII epic folder) |
| E2E | AC5 rehearsal in a temp clone, recorded in the workpad |
| Platform | All cases run in Git Bash (Windows) locally and on Linux CI |
| Performance | The new cases must keep `validate.sh quick` near its current ~1m24s under the same load; record before/after |
| Logs/Audit | n/a |
| Model/Property | n/a |

## Mutations (AC6)

| ID | Mutation in `scripts/story-worktree.sh` | Expected killer |
| --- | --- | --- |
| M1 | Branch prefix `story/` → `stories/` | `story_worktree_start` |
| M2 | Epic branch drops the epic part | `story_worktree_start_epic` |
| M3 | Base `origin/<default>` → current `HEAD` | `story_worktree_start` (first parent) |
| M4 | Idempotent path: always `worktree add` (no existing-worktree lookup) | `story_worktree_start` (second run) |
| M5 | Containment check before delete removed | `story_worktree_remove` (unlanded refused) |
| M6 | Dirty-tree check removed | `story_worktree_remove` (dirty refused) |
| M7 | `git branch -D` step removed | `story_worktree_remove` (branch gone) |
| M8 | Unknown ID exits 0 | `story_worktree_start_errors` |
| M9 | Duplicate-ID check removed | `story_worktree_start_errors` |
| M10 | Occupied-path check removed | `story_worktree_start_errors` |
| M11 | Run-from-inside check removed (D1) | `story_worktree_remove` |
| M12 | `--no-track` removed | `story_worktree_start` (no upstream) |
| M13 | Epic filter of the packet lookup removed (D1) | `story_worktree_start_epic` |
| M14 | `--untracked-files=all` removed | `story_worktree_remove_hidden_work` |
| M15 | Index-flag check removed | `story_worktree_remove_hidden_work` |
| M16 | HEAD-on-branch check in `remove` removed | `story_worktree_remove_hidden_work` |
| M17 | Missing-folder check replaced by `git worktree prune` | `story_worktree_remove_hidden_work` |
| M18 | Main-working-tree check removed | `story_worktree_remove_hidden_work` |
| M19 | Remote-ref check on `DEVIATION_MAIN` removed | `story_worktree_landed_is_remote` |
| M20 | Local `main` allowed as a fallback with an origin | `story_worktree_landed_is_remote` |
| M21 | `git fetch` removed | `story_worktree_landed_is_remote` |
| M22 | Rebase lookup removed | `story_worktree_resume` |
| M23 | Existing branch not reused | `story_worktree_resume` |
| M24 | Renamed-packet check removed | `story_worktree_resume` |
| M25 | Several-branches check removed | `story_worktree_resume` |
| M26 | Subfolder filter removed | `story_worktree_packet_lookup` |
| M27 | `core.quotePath=false` removed from the packet lookup | `story_worktree_packet_lookup` |

## Fixtures

- `new_repo` fixture plus a bare clone as `origin`, `origin/HEAD` set.
- Packets: `docs/stories/US-101-alpha.md`, `docs/stories/US-102-beta/`
  (high-risk folder), `docs/stories/epics/E07-x/US-007-big.md`, and a
  duplicate `US-103` pair.
- `STORY_WORKTREE_DIR` set inside the case's temp folder.

## Commands

```text
TESTS_ONLY="$(grep -oE '^  story_worktree_[a-z_]+$' tests/run.sh | tr -d '\n')" bash tests/run.sh
bash scripts/validate.sh quick      # with shellcheck on PATH
```

## Acceptance Evidence

- `validate.sh quick` on `74c9c75`: 54 cases, `=== validate:quick passed ===`.
- Mutations M1–M27: 27/27 killed (on the script as shipped in `ec4d7b0`).
- `harness-supervise` on `f55c7f4`: 8 defects; the fixes are in `ec4d7b0`
  and were not supervised a second time (human decision).
- AC5 rehearsal ran on the version before those fixes.
- Linux CI run 49570071505 green on `74c9c75`.

Pushed: 6c3df50..74c9c75 to origin/main on 2026-12-15.
