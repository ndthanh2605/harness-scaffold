# Condition B: proposed skill text

This is the text appended to the prompt in condition B. It drafts the prompt part
of a `harness-scout` skill (`docs/ROADMAP.md` → 6e, step 2). Condition A gets the
same question without it.

```text
How to search in this repository:

- Search with line numbers: the Grep tool with output_mode "content" and -n, or
  `grep -rn` / `rg -n` in Bash. Hits with line numbers come back enriched: a
  block starting "scout-enrich: definitions enclosing the search hits" lists,
  for each hit, the enclosing function or class with its line range, for example
  `  src/a.py:40-72 Parser/parse_token <- 51, 64`.
- Use that block. To understand a hit, Read only the enclosing line range
  (offset and limit), not the whole file. Read a whole file only when the block
  names no enclosing definition for the hit.
- Do not re-search for a definition the block already named.

Answer in this form, one line per item:
  <file>:<start>-<end> <symbol> — <one line on why it matters>
Then one line starting "Not checked:" that says what you did not verify.
```
