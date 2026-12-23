# Results

Runs on 2026-12-23, Claude Code 2.1.357, model `claude-sonnet-5-6`, Windows (Git Bash),
in a clone of DienChan installed with `--with-scout` (`scout-enrich.py --status`:
active). Order: Q1-A-1 alone first, then the other 15 interleaved A/B. Per-run
summaries are in `runs/`. The answers themselves are not committed: DienChan is a
private repository and this one is public. Grades were made from them against
`questions.md`.

## Per run

| Run | Result | Reads | Lines read | Searches | Enriched | Turns | Tokens in | Tokens out | Cost USD |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Q1-A-1 | right | 0 | 0 | 3 | 3 | 4 | 44476 | 967 | 0.0631 |
| Q1-A-2 | right | 1 | 20 | 2 | 2 | 4 | 42743 | 1020 | 0.0197 |
| Q1-B-1 | right | 0 | 0 | 1 | 1 | 2 | 27485 | 663 | 0.0378 |
| Q1-B-2 | right | 0 | 0 | 1 | 1 | 2 | 27485 | 691 | 0.0097 |
| Q2-A-1 | right | 0 | 0 | 1 | 1 | 2 | 26069 | 858 | 0.0352 |
| Q2-A-2 | right | 0 | 0 | 1 | 1 | 2 | 26091 | 922 | 0.0175 |
| Q2-B-1 | right | 0 | 0 | 1 | 1 | 2 | 26691 | 938 | 0.0374 |
| Q2-B-2 | right | 0 | 0 | 1 | 1 | 2 | 26691 | 791 | 0.0106 |
| Q3-A-1 | right | 0 | 0 | 1 | 1 | 3 | 29976 | 847 | 0.0508 |
| Q3-A-2 | right | 0 | 0 | 2 | 2 | 3 | 47035 | 1096 | 0.0367 |
| Q3-B-1 | right | 0 | 0 | 1 | 1 | 2 | 26480 | 878 | 0.0359 |
| Q3-B-2 | right | 0 | 0 | 1 | 1 | 2 | 26480 | 833 | 0.0110 |
| Q4-A-1 | right | 0 | 0 | 1 | 1 | 2 | 25842 | 901 | 0.0348 |
| Q4-A-2 | right | 0 | 0 | 1 | 1 | 2 | 25842 | 943 | 0.0120 |
| Q4-B-1 | right | 0 | 0 | 2 | 2 | 3 | 41146 | 1177 | 0.0436 |
| Q4-B-2 | right | 0 | 0 | 2 | 2 | 3 | 40820 | 1382 | 0.0199 |

Q3-A-1's fourth tool call was `ls -a; ls scripts; test -d .gitnexus`, refused by the
tool allowance (a user-level instruction about GitNexus, loaded in both conditions).

## Totals

| | A (hook only) | B (hook + skill text) | B vs A |
| --- | --- | --- | --- |
| Right | 8 / 8 | 8 / 8 | same |
| Read calls | 1 | 0 | −1 |
| Lines read | 20 | 0 | −100% |
| Searches | 12 | 10 | −17% |
| Turns | 22 | 18 | −18% |
| Tokens in | 268074 | 243278 | −9% |
| Tokens out | 7554 | 7353 | −3% |
| Cost USD | 0.2698 | 0.2059 | −24% |
| Cost USD, repeat 2 only (warm cache) | 0.0859 | 0.0512 | −40% |

Whole measurement, with the two pilots: about 0.68 USD.

## Verdict

By the rule in `questions.md`: B is right as often as A (8 of 8 each), and reads 100%
fewer lines (20 → 0). Condition 2 holds through its first branch, so **B helps**. Cost
alone (−24%) falls just short of the 25% branch.

What the numbers also say, and the rule did not foresee:

- **The hook alone already does the work.** Without any skill text, all 8 A runs were
  right, 7 of 8 read no file at all, and every search was enriched: the agent chose
  Grep in content mode (which numbers lines) by itself and used the block.
- **The gain is small in absolute terms.** 20 lines and one Read over 8 runs, about
  0.008 USD per question. The 100% is a ratio over a near-zero base.
- The text did shorten the work a little: fewer searches and turns, and a fixed answer
  form (`file:start-end symbol`, "Not checked:") that is easier to use than free text.
- Q1-A-1 ran first and alone, so its cache was the coldest of all runs; that inflates
  A's total cost. On repeat 2, where both conditions were warm, B still cost 40% less.

Limits: one repository, Python only, four questions of the "where is X, who calls X"
kind, one model. The questions turned out easy for an agent that searches with line
numbers; harder questions (tracing a flow across files, an unindexed language) were not
measured.
