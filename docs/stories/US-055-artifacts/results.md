# US-055 AC4: the harness-scout prompt without the scout hook

2026-12-24, Windows (Git Bash), Claude Code, `claude-sonnet-5-6` via `--model sonnet`.

**Target.** A fresh clone of DienChan `master` `bbd8b41` in the session scratchpad
(`core.autocrlf=false`, `origin` removed), installed with this branch's
`install-harness.sh --update --yes`, without `--with-scout`. The clone has no
`.claude/settings.json`, so no hook ran; `run.sh` refuses a target whose settings
name `scout-hook`. `scripts/` has no commit since before the US-048 key was written,
and the two definitions sit on the key's lines, so the US-048 key holds.

**Runs.** `run.sh` (this folder): the US-048 prompt for Q2 and Q4, followed by the
fenced prompt of the shipped `.claude/skills/harness-scout/SKILL.md`; the same flags
as US-048; counted by `US-048-artifacts/tally.py`. Summaries without the answer text
are in `runs/` (DienChan is private, this repository is public).

| Run | Result | Callers | Reads | Lines read | Searches | Enriched | Turns | Cost (USD) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Q2-nohook | right | 7/7 | 5 | 112 | 3 | 0 | 10 | 0.1595 |
| Q4-nohook | right | 6/6 | 6 | 121 | 5 | 0 | 12 | 0.1239 |

Every read was a window of 12 to 42 lines around a hit (`read_windows` in each
summary); none read a whole file, though the files read run past 1000 lines. Both
answers used the skill's form: `file:start-end symbol — why` lines and a
`Not checked:` line.

**Reading.** The fallback does what AC2 asks: without enrichment the agent reads
windows around hits and is still right, so the skill ships in the main manifest. It
reads more than with the hook (US-048: 20 lines over 8 runs without the text, 0 with
it), which is the hook's value, not the skill's. Two runs show the fallback works; they
do not measure it against no skill.
