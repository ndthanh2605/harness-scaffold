# US-048 artifacts

Does a `harness-scout` skill text help an agent that searches with the scout hook?

| File | What |
| --- | --- |
| `questions.md` | The prompt, the four questions, the answer key, the grading and the verdict rule. Committed before any run. |
| `skill-text.md` | The text condition B appends to the prompt. |
| `run.sh` | Runs the measurement: `bash run.sh <installed clone> <out dir> [Q1-A-1 ...]`. |
| `tally.py` | Counts reads, lines read, searches, enrichments, tokens and cost from one run's stream. |
| `runs/` | One summary line per run (`tally.py` output). The raw streams are not committed: they hold the full session, about 100 KB each. |
| `results.md` | The graded table and the verdict. |

To repeat it: clone the consumer with `git clone -c core.autocrlf=false`, run
`install-harness.sh --update --with-scout --yes` in the clone, check
`python scripts/scout-enrich.py --status` reads `active` there, then `run.sh`.
