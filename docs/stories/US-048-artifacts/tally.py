#!/usr/bin/env python3
"""Summarize one `claude -p --output-format stream-json --verbose` run (US-048).

Usage: tally.py <run.jsonl> [...]   prints one JSON summary per file, one per line.

Counted from the stream, not estimated:
  reads        Read tool calls
  read_lines   lines returned by those calls (numbered lines in the tool result)
  searches     Grep calls plus Bash calls whose command runs grep or rg
  globs        Glob calls
  enriched     PostToolUse notices "scout-enrich automatically added N ..."
  tokens_in    input + cache creation + cache read tokens (final usage)
  tokens_out   output tokens
  cost_usd     total_cost_usd of the result event
  answer       the final result text
"""
import json
import re
import sys

NUMBERED = re.compile(r"^\s*\d+[\t\u2192]")
SEARCH_CMD = re.compile(r"(^|[\s|;&(])(grep|rg|egrep)(\s|$)")


def text_of(content):
    if isinstance(content, str):
        return content
    if isinstance(content, list):
        return "\n".join(c.get("text", "") for c in content if isinstance(c, dict))
    return ""


def tally(path):
    s = {"run": path.replace("\\", "/").rsplit("/", 1)[-1].removesuffix(".jsonl"),
         "reads": 0, "read_lines": 0, "searches": 0, "globs": 0, "enriched": 0,
         "other_tools": [], "tokens_in": 0, "tokens_out": 0, "cost_usd": 0.0,
         "turns": 0, "answer": ""}
    read_ids = set()
    with open(path, encoding="utf8") as fh:
        for line in fh:
            line = line.strip()
            if not line:
                continue
            e = json.loads(line)
            t = e.get("type")
            if t == "assistant":
                for c in e["message"].get("content", []):
                    if c.get("type") != "tool_use":
                        continue
                    name, inp = c.get("name"), c.get("input") or {}
                    if name == "Read":
                        s["reads"] += 1
                        read_ids.add(c["id"])
                    elif name == "Grep":
                        s["searches"] += 1
                    elif name == "Glob":
                        s["globs"] += 1
                    elif name == "Bash" and SEARCH_CMD.search(inp.get("command", "")):
                        s["searches"] += 1
                    else:
                        s["other_tools"].append(name)
            elif t == "user":
                for c in e["message"].get("content", []):
                    if isinstance(c, dict) and c.get("type") == "tool_result" and c.get("tool_use_id") in read_ids:
                        s["read_lines"] += sum(1 for ln in text_of(c.get("content")).splitlines() if NUMBERED.match(ln))
            elif t == "system" and "scout-enrich automatically added" in str(e.get("content", "")):
                s["enriched"] += 1
            elif t == "result":
                u = e.get("usage", {})
                s["tokens_in"] = u.get("input_tokens", 0) + u.get("cache_creation_input_tokens", 0) + u.get("cache_read_input_tokens", 0)
                s["tokens_out"] = u.get("output_tokens", 0)
                s["cost_usd"] = round(e.get("total_cost_usd", 0.0), 4)
                s["turns"] = e.get("num_turns", 0)
                s["answer"] = e.get("result", "")
    return s


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    for p in sys.argv[1:]:
        print(json.dumps(tally(p), ensure_ascii=False))
