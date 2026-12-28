# US-109 Commit lint holds a story branch's commits to its story scope

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

None

## Product Contract

`scripts/commit-lint.sh` fails (exit 1, the fix printed) a commit message made on a story branch, `story/<ID>-<slug>` or `story/<epic>-<ID>-<slug>`, when the subject's scope does not name that branch's story ID. `.harness/deviation-scan` Check 3 and its commit check read only commits whose scope names a story, so an unscoped commit on a story branch slipped past them. The scope names the story as `<ID>` on a branch with no epic and as `<epic>-<ID>` on an epic branch (a bare ID there can match a packet in another epic, and deviation-scan then checks none), alone or in a comma list, in any letter case, spaces and tabs around items ignored (as deviation-scan reads it). The branch's ID ends where its shape ends (`story/US-901x-demo` is US-901), as deviation-scan reads it. A breaking-change `!` before the colon (`feat(US-901)!: ...`, `feat!: ...`) is accepted. Off a story branch (any other branch, a detached HEAD, no repository, no git) the rule does not apply. Commits that touch only records (packet, workpad, matrix) get no exemption: they still carry the story ID.

## Relevant Product Docs

- `scripts/README.md` (commit-lint entry)
- `.claude/skills/harness-git-commit/SKILL.md` (step 5)

## Acceptance Criteria

- On `story/US-901-demo`, `docs: tidy` and `feat(US-902): y` fail with exit 1 and the message `subject scope does not name story US-901 of branch 'story/US-901-demo'`; `feat(US-9010): y` fails (a longer ID is another story).
- On that branch `feat(US-901)`, `fix(US-900,US-901)`, `docs(US-900, US-901)` and `test(us-901)` pass.
- On `story/E07-US-901-demo`, `E07-US-901` (any case) passes, while a bare `US-901` and `E08-US-901` fail and the message tells the writer to use `type(E07-US-901): summary`; on the same fixture deviation-scan reports the bare-ID commit as matching several packets (case `commit_lint_epic_scope_scan`); tracker keys (`story/MY_PROJ-12-demo`) and an epic-free `E12-34` branch are read with the shapes of `scripts/list-packets.sh`.
- On `main`, `story/notes` (no ID), `feature/US-901-demo`, a detached HEAD and with no git on PATH, an unscoped subject passes; on `story/US-901x-demo` it fails; `docs(US-900,<tab>US-901 )`, `feat(US-901)!:` and `feat!:` pass; the existing `commit_lint_*` cases still pass.

## Design Notes

- Domain rules: the branch is `git symbolic-ref --short -q HEAD` in the current folder; its ID and epic are parsed with lp_id_shape and lp_epic_shape of `scripts/list-packets.sh`, written letter for letter as the other branch parsers do (`story_id_shape_one` checks the copy).

## Invariants & Flex

- `[INVARIANT]` commit-lint's interface (`--message-file <f>`) and exit codes (0 pass, 1 rule fails with its fix, 2 usage).
- `[FLEX]` The message wording and case names.

## Declared Files

```files
scripts/commit-lint.sh
scripts/README.md
.claude/skills/harness-git-commit/SKILL.md
tests/run.sh
docs/TEST_MATRIX.md
docs/stories/US-109-commit-lint-story-scope.md
docs/stories/US-109-commit-lint-story-scope.workpad.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | n/a |
| Integration | `TESTS_ONLY="commit_lint_story_scope commit_lint_story_scope_off_branch commit_lint_breaking_marker commit_lint_epic_scope_scan commit_lint_valid commit_lint_type commit_lint_length commit_lint_why commit_lint_usage story_id_shape_one deviation_scan_declared_files deviation_scan_without_git" bash tests/run.sh`, red before the change; `TESTS_TRACE=1` on the same cases; `shellcheck scripts/commit-lint.sh tests/run.sh` |
| E2E | n/a |
| Platform | n/a |
| Release | n/a |

## Stop Conditions

Extra stop conditions: none. (The usual ones are in `docs/HARNESS.md` →
`### Plan Deviation Protocol`.)

## Harness Delta

commit-lint now enforces the story scope that deviation-scan relies on.

## Evidence

- Implementation commit `d9e943b` (landed on main); supervise fix commit `f3d034a` on `story/US-109-commit-lint-story-scope`.
- Red before: `commit_lint_story_scope` failed on the unchanged script (`expected exit 1, got 0; output: ok: commit-lint: message passes.`).
- Green after: `TESTS_ONLY="commit_lint_story_scope commit_lint_story_scope_off_branch commit_lint_valid commit_lint_type commit_lint_length commit_lint_why commit_lint_usage story_id_shape_one" bash tests/run.sh` — all 8 passed; `TESTS_TRACE=1` on them leaves no `scripts/commit-lint.sh` message untraced; `shellcheck scripts/commit-lint.sh tests/run.sh` clean; `bash scripts/harness-check.sh` passed.
- Supervise fix: each new check red before `f3d034a` (workpad `## Supervise fix`); after it `TESTS_ONLY="commit_lint_story_scope commit_lint_story_scope_off_branch commit_lint_breaking_marker commit_lint_epic_scope_scan commit_lint_valid commit_lint_type commit_lint_length commit_lint_why commit_lint_usage story_id_shape_one deviation_scan_declared_files deviation_scan_without_git" bash tests/run.sh` — all 12 passed; `TESTS_TRACE=1` leaves no `scripts/commit-lint.sh` message untraced; shellcheck clean.
- Dogfood: on this branch the new rule refused `docs: probe` before the commit and passed `feat(US-109): ...`.
- Not run (by the orchestrator's instruction): the full suite, `validate.sh`, `wsl-gate.sh`; the orchestrator runs one final gate.
- Pushed: 357bd75..027b2e0 and, after the supervise fix, 83042e1..5644693 to origin/main on 2026-12-28 (83042e1 is another session's workpad-template commit). Final gate on 5644693: Git Bash quick 207 passed, 5 n/a, shellcheck clean; WSL quick 200 passed, 12 n/a; Linux CI run 52208346486 green (210 passed, 2 n/a).

