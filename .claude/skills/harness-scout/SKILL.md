---
name: harness-scout
description: >
  Find code without reading whole files: when to hand a "where is X defined,
  what calls X" search to an Explore subagent, the prompt to give it, and the
  form of its answer. Uses the scout hook's enclosing-definition lines when
  the project has it (install-harness.sh --with-scout) and reads around the
  hit when it does not. Invoke before a search that spans several files or
  would mean reading more than a few line ranges.
---

# Harness Scout

## Goal

Answer "where is X, what uses X" with the fewest lines read, and keep the
search out of the main session's context.

## When to Send a Subagent

Send an Explore subagent when the answer needs searches across several files,
or reading more than a few line ranges: callers of a function, every place a
setting is read, the code behind a behavior.

Search yourself when you already know the file, or one search answers it.

## The Prompt

Give the subagent the question, where to look (folders, file types, names you
already know; leave it out when you know none), and this text. It works whether
or not the scout hook is installed, so there is nothing to check first.

```text
How to search in this repository:

- Search with line numbers: the Grep tool with output_mode "content" and -n, or
  `grep -rn` / `rg -n` in Bash. Hits with line numbers may come back enriched: a
  block starting "scout-enrich: definitions enclosing the search hits" lists,
  for each hit, the enclosing function or class with its line range, for example
  `  src/a.py:40-72 Parser/parse_token <- 51, 64`.
- Use that block. To understand a hit, Read only the enclosing line range
  (offset and limit), not the whole file. Do not re-search for a definition the
  block already named.
- When no such block appears, or it names no definition for a hit, Read about
  20 lines on each side of the hit, and widen the window until the enclosing
  definition is whole. Read a whole file only when the question is about the
  whole file.

Answer in this form, one line per item:
  <file>:<start>-<end> <symbol> — <one line on why it matters>
Then one line starting "Not checked:" that says what you did not verify.
```

## Output

The subagent's answer: one `file:start-end symbol — why` line per item, then
`Not checked:`. Read the ranges it names yourself before you edit them, and
treat what it did not check as unknown.

## Without Subagents

With no way to start a subagent, run the search yourself with the text above:
read only the enclosing ranges and end with the same `Not checked:` line. The
answer stays as good; what is lost is the main session's context, which now
holds every line searched. Without the scout hook, the 20-line fallback applies.

## Why

The search text in this prompt was measured when the harness was built: with
the hook, an agent that had it read 0 lines instead of 20 and cost 24% less,
equally right. The fallback is what keeps the skill useful where the hook is
not installed or a grammar is missing.
