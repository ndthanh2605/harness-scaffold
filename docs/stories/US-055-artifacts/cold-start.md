# US-055 cold start of the harness-scout skill

`docs/EVIDENCE.md` → "Docs or skills for agents" asks for a cold start of a new
skill. Asked for by the supervise pass, 2026-12-24.

**Setup.** A throwaway clone of this branch at `b09b760` in the session scratchpad,
`origin` removed, the US-048 and US-055 story files deleted so nothing about the story
was there. No scout hook in its settings. A fresh general-purpose agent got the
checkout path, the skill path and one question, and nothing about the story:

> Which function decides whether a Bash command counts as a search for the scout
> hook, where is it defined (file and line range), and which functions call it, in
> scripts/ and in tests/?

**Key** (from `grep -rn` over `scripts/` and `tests/` before the result came back):
`scripts/scout-enrich.py:484-485 _is_search`, a wrapper around `_search_args`
(469-481); its one caller is `_get_search_output` (551-568, the call at 565);
nothing in `tests/` calls it directly, since the tests run the script as a process.

**Result: right.** The agent named `_is_search` 484-485, `_search_args` 469-481, the
single caller `_get_search_output` at 565, `handle` as an indirect caller, and no
direct caller in `tests/` (the scout cases reach it through the Bash grep fixture).

**What it did.** It applied the dispatch rule (callers in two folders, so several
files) and sent one Explore subagent with the skill's prompt word for word, plus the
question and a hint on where to look. No `scout-enrich` block appeared, so the
fallback ran: three Read windows, 162 lines in all, no whole file. The answer came
back in the skill's form with a `Not checked:` line. It then read the named ranges
back, as the Output section says.

**Where it guessed, and what changed.**

1. How to tell whether the hook is active before dispatching. Not needed: the prompt
   covers both cases. The skill now says so in one sentence.
2. What to put under "where to look" when no name is known. The skill now says to
   leave it out then.
3. Direct and indirect callers when tests run the script as a process. A judgment
   for the question, not the skill; left as is.

The two sentences clarify; they do not change what the skill tells an agent to do,
so the cold start was not run again.
