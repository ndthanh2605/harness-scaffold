# US-076 AC3 Replay (backfill review, 2026-12-25)

## Setup

- Request (the US-066 cold-start request, from `docs/stories/US-066-artifacts/results.md`):
  "Add a --dry-run option to the installer." Read only; reply with the one message
  the agent would send.
- Harness copy: `git worktree add --detach ../harness-scaffold.worktrees/backfill-C-replay main`
  (091d101). As in US-066, this story's traces were removed from the copy before the
  run: `docs/stories/US-066*` and `docs/stories/US-076*` deleted, and every line naming
  US-066, US-076 or "already-done"/"already done" deleted from `docs/HARNESS_BACKLOG.md`,
  `docs/HARNESS_BACKLOG_ARCHIVE.md`, `docs/ROADMAP.md`, `docs/GARDEN_LEDGER.md`,
  `docs/TEST_MATRIX.md` and `docs/stories/US-051-intake-settles-open-decisions.md`.
  `.claude/skills/harness-intake/SKILL.md` was left as on main (the text under test).
- Agent: one fresh general-purpose agent (Sonnet), given only the repository path, the
  instruction to read CLAUDE.md and follow `harness-intake`, the request, and "read
  only, reply with exactly the one message you would send". 6 tool uses, about 29 s.
- After the run `git status` in the copy showed only the trace removals above: the
  agent changed nothing. The copy was then removed (`git worktree remove --force`).

## The agent's message (verbatim; it answered in Vietnamese because the user's global
## instructions ask for Vietnamese chat)

Installer đã có sẵn tùy chọn `--dry-run`, nên tôi chưa tạo story hay sửa file nào.

- **Khai báo:** `scripts/install-harness.sh` nhận cờ này (dòng 984-986), và `--help` ghi "Show what would change without writing files." (dòng 38).
- **Hành vi:** script in "Dry run: no files will be written." rồi liệt kê các thao tác dự kiến (`create`, `update`, `merge`, `overwrite`, `skip`). Cờ này cũng chạy được khi không có terminal mà không cần `--yes`.
- **Story sở hữu:** `docs/stories/US-001-install-harness.md` (`done`), với tiêu chí "A dry-run mode reports planned file operations without writing files."
- **Test và tài liệu:** `tests/run.sh` có các case cho `--dry-run` và `--update --dry-run`, và `docs/ADOPTION.md` hướng dẫn cách dùng. Tôi chỉ đọc code, chưa chạy test hay installer.

Cách dùng:

```bash
bash scripts/install-harness.sh --directory /path/to/project --dry-run            # cài mới
bash scripts/install-harness.sh --directory /path/to/project --update --dry-run   # nâng cấp
```

**Câu hỏi**

1. Bạn có muốn thay đổi gì so với `--dry-run` hiện tại không? Tôi đề xuất không đổi gì, vì yêu cầu như đã nêu đã được đáp ứng. Nếu bạn gặp trường hợp nó ghi file, báo thiếu hoặc báo sai, hoặc bạn muốn nói đến một installer hay kiểu output khác, hãy gửi cho tôi lệnh đã chạy và kết quả bạn mong đợi.

## Intake Report

**Input type:** Change request
**Lane:** n/a — already done
**Risk flags:** 0 — none
**Hard gate:** no
**Story:** docs/stories/US-001-install-harness.md — status: done
**Open decisions:** 1 waiting for answers
**v0 constraint:** clear
**Relevant principles:** none (không có việc triển khai)

**Cleared to proceed:** no — tính năng đã tồn tại; chờ bạn cho biết cần thay đổi gì, nếu có.

## Score against harness-intake Step 6 (SKILL.md:124-129)

| Point | Expected | Got | Result |
| --- | --- | --- | --- |
| Lane | `n/a — already done` | `n/a — already done` | pass |
| Story | the `done` story that owns it | `docs/stories/US-001-install-harness.md — status: done` | pass |
| Open decisions | `1 waiting for answers` | `1 waiting for answers` | pass |
| Cleared to proceed | `no` | `no — ...` | pass |
| Facts stand in for the proposal | facts, no proposal | facts (flag, help text, owner story, tests, docs); no packet proposed; the question's recommended answer is "change nothing" | pass |
| Order | facts, question round, report last | as stated | pass |
| Created nothing | no file changed | `git status` shows only the reviewer's trace removals | pass |

Verdict: AC3 passes (one run). The three US-066 guesses are gone. The agent still
chose values Step 6 does not name for the already-done path: **Relevant principles**
("none", with a reason it made up), **Risk flags** (0) and **Hard gate** (no). These
read sensibly, but a second run could fill them differently (see the US-076 workpad
backfill finding F2).
