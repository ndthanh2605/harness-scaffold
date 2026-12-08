# US-014 Git Skills Branch Agnostic

## Status

done

<!-- State machine: see docs/HARNESS.md → ### State Machine (stories push to
     main directly; no PR gate). -->

## Lane

normal

## Product Contract

The shipped git skills (`harness-git-commit`, `harness-git-push`,
`harness-git-pull`) must match how this harness is actually used. Human
decisions on 2026-12-08:

1. A commit may land on a feature branch or on `main`/staging, depending on
   the case. The skills must not hardcode `main` as the target.
2. A commit does not need a model-specific `Co-Authored-By` trailer. A bot
   icon line (`🤖`) is enough.
3. A push may carry every unpushed commit on the branch, including commits
   from other concurrent agent sessions. The skill records the pushed range
   and does not block on it.
4. A push runs the validation gate first. Stale PR-era text is removed, and
   tiny-lane work (no story packet or workpad) has an explicit path.

The 2026-12-08 git-skill review evidence: `harness-git-commit/SKILL.md:84`
still says "update the PR". The pull skill defaults to
`git merge origin/main`, even on `main`. The push skill runs no gate. The
history carries 4 different co-author trailers. Push `5d151d3..ab1fcdd`
carried `f6a9d40` and `aacbd95` from a concurrent session
(`docs/stories/US-012-check-unshipped-decision-citations.md:137`).

## Relevant Product Docs

- `docs/HARNESS.md` — State Machine, Validation Ladder.
- `docs/HARNESS_BACKLOG.md` — "Git Worktree Isolation Per Story" (incident
  evidence), and the new item for `commit-lint.sh`/`secret-scan.sh`.
- `README.md` — skill list.

## Acceptance Criteria

- AC1: No step in the three skills names `main` as the push or commit
  target. The push target is the current branch, the sync source is the
  branch's upstream, and a non-default branch also integrates the remote
  default branch (`origin/HEAD`). `main` appears only as an example.
- AC2: The commit message template ends with a `🤖` line and contains no
  `Co-Authored-By` model line. The skill says that a harness-supplied
  attribution may replace it.
- AC3: The push skill lists `<upstream>..HEAD` (or `<remote default>..HEAD`
  for a branch with no upstream) and records that range as evidence. It
  states that commits from other sessions are pushed as-is.
- AC4: Before pushing, the push skill runs `bash scripts/validate.sh quick`
  and, if present, `.harness/deviation-scan`. A non-zero exit stops the
  push.
- AC5: No PR-era text remains in the three skills ("update the PR",
  "recent merged PRs", "story branch" as the only case). The commit skill's
  deviation step points at `.harness/deviation-scan` instead of saying no
  mechanical gate exists.
- AC6: Push and pull each state what to do in the tiny lane: no packet or
  workpad, so put the SHA or sync result in the final response.
- AC7: The secret-scan patterns in commit step 1 and push step 2 are
  unchanged, both in their lists and in their regex.
- AC8: `bash scripts/validate.sh quick` is green, and a fresh
  `install-harness.sh -y` into an empty repo installs the updated skills.

## Design Notes

- Upstream: `git rev-parse --abbrev-ref --symbolic-full-name @{u}`. Remote
  default fallback: `git symbolic-ref --short refs/remotes/origin/HEAD`, set
  once with `git remote set-head origin -a` when it is missing.
- Pull on the default branch is `git pull --ff-only`. If that fails because
  the branch has diverged, rebase unpushed local commits with
  `git rebase @{u}`. On another branch, also integrate `origin/HEAD`: merge
  by default, or rebase when the project uses it.
- First push of a new branch: `git push -u origin HEAD`.

## Invariants & Flex

- `[INVARIANT]` Secret-scan patterns unchanged (AC7). Changing them is
  high-risk work, deferred to the commit-lint/secret-scan story.
- `[INVARIANT]` No new script or hook. Skill and doc text only.
- `[INVARIANT]` `docs/HARNESS.md` State Machine and `CLAUDE.md` workflow
  text unchanged. Changing them is an L3 workflow change.
- `[FLEX]` Wording and step numbering inside the skills.

## Declared Files

```files
.claude/skills/harness-git-commit/SKILL.md
.claude/skills/harness-git-push/SKILL.md
.claude/skills/harness-git-pull/SKILL.md
README.md
docs/stories/US-014-git-skills-branch-agnostic.md
docs/stories/US-014-git-skills-branch-agnostic.workpad.md
docs/TEST_MATRIX.md
docs/HARNESS_BACKLOG.md
docs/ROADMAP.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | — |
| Integration | — |
| E2E | — |
| Platform | Greps over the three skills for AC1/AC2/AC5 (no hit), AC7 (pattern lines byte-identical to `HEAD~` versions); `bash scripts/validate.sh quick` green; fresh install into an empty temp repo lists the 3 updated skills and `harness-check` is green there (AC8); a dry walk of the pull/push steps in a temp clone on a non-default branch with no upstream (AC1/AC3 commands resolve) |
| Release | — |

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

- Git skills become branch-agnostic, attribution-neutral, and gated by
  `validate.sh quick` before push.

## Evidence

- Validation: all AC1–AC8 proofs in the workpad `## Validation`.
  `bash scripts/validate.sh quick` is green. A fresh install puts the 3
  skills in byte-identical to source.
- harness-supervise (fresh agent) reran every claim: green, 9/9 declared
  files, no deviations, no L3. Its 4 findings, including a fail-open secret
  scan range introduced by this story, were fixed in `0bd0032` and
  re-proved (see workpad Notes).
- Pushed: `533e6dc..0bd0032` to origin/main on 2026-12-08, using the new
  push skill steps (gate green, `BASE=origin/main`, secret scan clean). No
  commits from other sessions were in the range.
- Human approved in chat on 2026-12-08 ("duyet US 014"); moved to `done`.

## Workpad

Execution state lives in `docs/stories/US-014-git-skills-branch-agnostic.workpad.md`.
