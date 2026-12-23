#!/usr/bin/env python3
"""PostToolUse hook: enrich grep/rg output with enclosing symbol names.

Reads Claude Code hook JSON on stdin, writes hook response JSON on stdout.
When tree-sitter-language-pack is not installed the hook outputs {} and exits.

The pack (2.x) comes without grammars. The hook never downloads them: it uses the
ones already on this machine and outputs {} for a language that is missing. To
get them, once (about 25 MB of native libraries from the pack's GitHub releases):

    python scripts/scout-enrich.py --download-grammars

`--status` prints what this Python has: active, no-pack or no-grammars.

Ported from SWELSP (https://github.com/THU-WingTecher/swelsp) as of commit
7248816, consolidated into one file and changed. SWELSP is under the MIT License,
which asks that this notice stay with the code:

Copyright (c) 2025-2026 swelsp contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
"""
from __future__ import annotations

import os
import sys

# Python looks in the folder of this script first. That is the project's scripts/,
# where a file named like a standard module (json.py) would run instead of it.
_here = {os.path.dirname(f(__file__)) for f in (os.path.abspath, os.path.realpath)}
sys.path[:] = [p for p in sys.path if os.path.abspath(p) not in _here]

import json
import re
import shlex
from dataclasses import dataclass
from functools import lru_cache
from pathlib import Path
from typing import Any

# ── dependency gate ───────────────────────────────────────────────────────

def _noop():
    print("{}")
    sys.exit(0)

if os.environ.get("SCOUT_ENRICH") == "off":
    _noop()

try:
    import tree_sitter as _tree_sitter
    import tree_sitter_language_pack as _tslp
except ImportError:
    if sys.argv[1:] == ["--status"]:
        print("no-pack")
        sys.exit(0)
    if sys.argv[1:] == ["--download-grammars"]:
        sys.exit('scout-enrich: install the pack first: python -m pip install "tree-sitter-language-pack>=2.2,<3"')
    _noop()

# ── structural parser (from SWELSP structural_fallback.py) ────────────────

@dataclass
class StructuralSymbol:
    name: str
    kind: str
    start_line: int
    end_line: int
    parent: str | None = None

    @property
    def name_path(self) -> str:
        return f"{self.parent}/{self.name}" if self.parent else self.name


_EXTENSION_TO_LANGUAGE: dict[str, str] = {
    ".py": "python",
    ".js": "javascript", ".jsx": "javascript", ".mjs": "javascript", ".cjs": "javascript",
    ".ts": "typescript", ".tsx": "tsx",
    ".go": "go",
    ".rs": "rust",
    ".java": "java",
    ".rb": "ruby", ".rake": "ruby",
    ".php": "php",
    ".c": "c", ".h": "c",
    ".cc": "cpp", ".cpp": "cpp", ".cxx": "cpp", ".hpp": "cpp",
    ".cs": "csharp",
    ".kt": "kotlin", ".kts": "kotlin",
}

SRC_EXTS = tuple(_EXTENSION_TO_LANGUAGE.keys())

_GENERIC_NODE_TABLES: dict[str, dict[str, str]] = {
    "python": {
        "class_definition": "Class",
        "function_definition": "Function",
    },
    "javascript": {
        "class_declaration": "Class",
        "function_declaration": "Function",
        "method_definition": "Method",
        "generator_function_declaration": "Function",
        "function_expression": "Function",
        "generator_function": "Function",
    },
    "typescript": {
        "class_declaration": "Class",
        "abstract_class_declaration": "Class",
        "interface_declaration": "Interface",
        "enum_declaration": "Enum",
        "function_declaration": "Function",
        "method_definition": "Method",
        "internal_module": "Module",  # namespace X {}
        "module": "Module",  # module X {}
        "function_expression": "Function",
    },
    "tsx": {
        "class_declaration": "Class",
        "abstract_class_declaration": "Class",
        "internal_module": "Module",
        "module": "Module",
        "interface_declaration": "Interface",
        "enum_declaration": "Enum",
        "function_declaration": "Function",
        "method_definition": "Method",
        "function_expression": "Function",
    },
    "go": {
        "function_declaration": "Function",
        "method_declaration": "Method",
        "type_spec": "Class",
    },
    "rust": {
        "function_item": "Function",
        "struct_item": "Struct",
        "enum_item": "Enum",
        "trait_item": "Interface",
        "impl_item": "Class",
        "mod_item": "Module",
    },
    "php": {
        "class_declaration": "Class",
        "interface_declaration": "Interface",
        "trait_declaration": "Class",
        "function_definition": "Function",
        "method_declaration": "Method",
    },
    "c": {
        "function_definition": "Function",
        "struct_specifier": "Struct",
        "enum_specifier": "Enum",
    },
    "cpp": {
        "function_definition": "Function",
        "class_specifier": "Class",
        "struct_specifier": "Struct",
        "enum_specifier": "Enum",
        "namespace_definition": "Module",
    },
    "csharp": {
        "class_declaration": "Class",
        "interface_declaration": "Interface",
        "struct_declaration": "Struct",
        "enum_declaration": "Enum",
        "method_declaration": "Method",
        "constructor_declaration": "Method",
        "namespace_declaration": "Module",
    },
    "kotlin": {
        "class_declaration": "Class",
        "object_declaration": "Class",
        # Never matches in language pack 2.2.0: its grammar has no such node and
        # parses an interface as class_declaration.
        "interface_declaration": "Interface",
        "function_declaration": "Function",
    },
}

# JavaScript and TypeScript: a function held in a variable or a class field takes the
# name of what holds it, as in `const f = () => {}`.
_FUNCTION_HOLDERS = {"variable_declarator", "field_definition", "public_field_definition"}
_FUNCTION_VALUES = {"arrow_function", "function_expression", "generator_function"}
for _language in ("javascript", "typescript", "tsx"):
    _GENERIC_NODE_TABLES[_language].update(dict.fromkeys(_FUNCTION_HOLDERS, "Function"))

_CONTAINER_KINDS = {"Class", "Struct", "Interface", "Enum", "Module"}

_IDENTIFIER_NODE_TYPES = {"identifier", "type_identifier", "simple_identifier"}

# Java and Ruby need custom walkers (from SWELSP).

_JAVA_TYPE_KINDS = {
    "class_declaration": "Class",
    "interface_declaration": "Interface",
    "enum_declaration": "Enum",
    "record_declaration": "Record",
}
_JAVA_FUNCTION_KINDS = {
    "method_declaration": "Method",
    "constructor_declaration": "Method",
}

_RUBY_TYPE_KINDS = {
    "class": "Class",
    "module": "Module",
    "singleton_class": "Class",
}
_RUBY_FUNCTION_KINDS = {
    "method": "Method",
    "singleton_method": "Method",
}


@lru_cache(maxsize=8)
def _get_parser(language: str) -> Any | None:
    # get_language() would download a missing grammar in the middle of a search.
    try:
        lang = _tslp.Pack.default().language_cache_only(language)
        return _tree_sitter.Parser(lang)
    except Exception as exc:
        print(f"scout-enrich: no {language} grammar on this machine ({exc}); see the top of scout-enrich.py", file=sys.stderr)
        return None


def _node_name(node: Any) -> str | None:
    name_node = node.child_by_field_name("name")
    if name_node is not None:
        return name_node.text.decode("utf-8", errors="replace")
    for child in node.children:
        if child.type in _IDENTIFIER_NODE_TYPES:
            return child.text.decode("utf-8", errors="replace")
    return None


def _generic_node_name(node: Any, language: str) -> str | None:
    if node.type in _FUNCTION_HOLDERS:
        value = node.child_by_field_name("value")
        if value is None or value.type not in _FUNCTION_VALUES:
            return None
        # The JavaScript grammar calls the name of a class field "property".
        holder = node.child_by_field_name("name") or node.child_by_field_name("property")
        return holder.text.decode("utf-8", errors="replace") if holder else None
    name_node = node.child_by_field_name("name")
    if name_node is not None:
        return name_node.text.decode("utf-8", errors="replace")
    if language == "rust" and node.type == "impl_item":
        type_node = node.child_by_field_name("type")
        if type_node is not None:
            return type_node.text.decode("utf-8", errors="replace")
    if language in ("c", "cpp") and node.type == "function_definition":
        decl = node.child_by_field_name("declarator")
        while decl is not None:
            if decl.type in ("identifier", "field_identifier", "qualified_identifier"):
                return decl.text.decode("utf-8", errors="replace")
            nxt = decl.child_by_field_name("declarator")
            if nxt is None:
                for child in decl.children:
                    if child.type in ("identifier", "field_identifier", "qualified_identifier"):
                        return child.text.decode("utf-8", errors="replace")
                return None
            decl = nxt
    for child in node.children:
        if child.type in _IDENTIFIER_NODE_TYPES or child.type == "field_identifier":
            return child.text.decode("utf-8", errors="replace")
    return None


def _make_generic_walker(language: str, table: dict[str, str]):
    def walk(node: Any, symbols: list[StructuralSymbol], parent: str | None = None) -> None:
        kind = table.get(node.type)
        if kind is not None:
            name = _generic_node_name(node, language)
            if name:
                symbol = StructuralSymbol(
                    name=name, kind=kind,
                    start_line=node.start_point[0] + 1,
                    end_line=node.end_point[0] + 1,
                    parent=parent,
                )
                symbols.append(symbol)
                child_parent = symbol.name_path if kind in _CONTAINER_KINDS or kind in ("Function", "Method") else parent
                for child in node.children:
                    walk(child, symbols, child_parent)
                return
        for child in node.children:
            walk(child, symbols, parent)
    return walk


def _walk_java(node: Any, symbols: list[StructuralSymbol], parent: str | None = None) -> None:
    if node.type in _JAVA_TYPE_KINDS:
        name = _node_name(node)
        if not name:
            return
        sym = StructuralSymbol(
            name=name, kind=_JAVA_TYPE_KINDS[node.type],
            start_line=node.start_point[0] + 1,
            end_line=node.end_point[0] + 1,
            parent=parent,
        )
        symbols.append(sym)
        for child in node.children:
            _walk_java(child, symbols, sym.name_path)
        return
    if node.type in _JAVA_FUNCTION_KINDS and parent:
        name = _node_name(node)
        if name:
            symbols.append(StructuralSymbol(
                name=name, kind=_JAVA_FUNCTION_KINDS[node.type],
                start_line=node.start_point[0] + 1,
                end_line=node.end_point[0] + 1,
                parent=parent,
            ))
    for child in node.children:
        _walk_java(child, symbols, parent)


def _ruby_node_name(node: Any) -> str | None:
    for child in node.children:
        if child.type == "constant":
            return child.text.decode("utf-8", errors="replace")
        if child.type in ("identifier", "setter"):
            return child.text.decode("utf-8", errors="replace")
        if child.type == "scope_resolution":
            return child.text.decode("utf-8", errors="replace")
    return None


def _walk_ruby(node: Any, symbols: list[StructuralSymbol], parent: str | None = None) -> None:
    if node.type in _RUBY_TYPE_KINDS:
        name = _ruby_node_name(node)
        if not name:
            for child in node.children:
                _walk_ruby(child, symbols, parent)
            return
        sym = StructuralSymbol(
            name=name, kind=_RUBY_TYPE_KINDS[node.type],
            start_line=node.start_point[0] + 1,
            end_line=node.end_point[0] + 1,
            parent=parent,
        )
        symbols.append(sym)
        for child in node.children:
            _walk_ruby(child, symbols, sym.name_path)
        return
    if node.type in _RUBY_FUNCTION_KINDS:
        name = _ruby_node_name(node)
        if name:
            symbols.append(StructuralSymbol(
                name=name, kind=_RUBY_FUNCTION_KINDS[node.type],
                start_line=node.start_point[0] + 1,
                end_line=node.end_point[0] + 1,
                parent=parent,
            ))
    for child in node.children:
        _walk_ruby(child, symbols, parent)


_WALKERS: dict[str, Any] = {"java": _walk_java, "ruby": _walk_ruby}
_WALKERS.update({lang: _make_generic_walker(lang, table) for lang, table in _GENERIC_NODE_TABLES.items()})


def structural_symbols_for_file(relative_path: str, file_path: Path) -> list[StructuralSymbol]:
    suffix = Path(relative_path).suffix.lower()
    language = _EXTENSION_TO_LANGUAGE.get(suffix)
    if language is None:
        return []
    walker = _WALKERS.get(language)
    if walker is None:
        return []
    parser = _get_parser(language)
    if parser is None:
        return []
    try:
        source = file_path.read_bytes()
    except OSError:
        return []
    tree = parser.parse(source)
    symbols: list[StructuralSymbol] = []
    walker(tree.root_node, symbols)
    return symbols


# ── annotator (from SWELSP hooks/grep.py) ─────────────────────────────────

MAX_NEW_FILES = 10
MAX_SYMBOLS = 30

# The path may start with a Windows drive, whose colon is not the separator.
LINE_RE = re.compile(r"^((?:[A-Za-z]:(?=[\\/]))?\S[^:\n]*?)(:)(\d+)(:)", re.M)


def _native(path: str) -> str:
    """Git Bash writes C:/x as /c/x, which Windows Python cannot open."""
    if os.name == "nt" and re.match(r"/[A-Za-z]/", path):
        return f"{path[1]}:{path[2:]}"
    return path


class Annotator:
    """Map (path, line) to the innermost enclosing symbol, within the budget."""

    def __init__(self, root: Path):
        self.root = root
        self._cache: dict[str, list[StructuralSymbol] | None] = {}
        self._budget = MAX_NEW_FILES

    def rel_for(self, raw_path: str) -> str | None:
        p = _native(raw_path.strip())
        if p.startswith("./"):
            p = p[2:]
        if os.path.isabs(p):
            try:
                p = os.path.relpath(p, self.root)
            except ValueError:  # another drive
                return None
            if p.startswith(".."):
                return None
        if not p.endswith(SRC_EXTS):
            return None
        return p if (self.root / p).is_file() else None

    def symbols(self, rel: str) -> list[StructuralSymbol] | None:
        if rel in self._cache:
            return self._cache[rel]
        if self._budget <= 0:
            return None
        self._budget -= 1
        try:
            syms = structural_symbols_for_file(rel, self.root / rel) or None
        except Exception:
            syms = None
        self._cache[rel] = syms
        return syms

    @staticmethod
    def innermost(syms: list[StructuralSymbol], line_no: int) -> StructuralSymbol | None:
        best: StructuralSymbol | None = None
        for sym in syms:
            if sym.start_line <= line_no <= sym.end_line:
                if best is None or (sym.end_line - sym.start_line) < (best.end_line - best.start_line):
                    best = sym
        return best


# ── symbol context summary (from SWELSP hooks/symbols.py) ─────────────────

_SEARCH_PROGRAMS = {"rg", "grep", "egrep", "fgrep"}
_SEPARATORS = {"|", "||", "&&", ";"}
_FLAG_WITH_VALUE = {"-e", "-f", "--glob", "-g", "--regexp", "--file", "--type", "-t"}


def _search_args(command: str) -> list[str] | None:
    """Arguments of the first grep/rg (or git grep) in a shell command."""
    try:
        tokens = shlex.split(command)
    except ValueError:
        return None
    for index, token in enumerate(tokens):
        name = Path(token).name
        if name in _SEARCH_PROGRAMS or (name == "git" and tokens[index + 1:index + 2] == ["grep"]):
            rest = tokens[index + (2 if name == "git" else 1):]
            cut = next((i for i, t in enumerate(rest) if t in _SEPARATORS), len(rest))
            return rest[:cut]
    return None


def _is_search(command: str) -> bool:
    return _search_args(command) is not None


def _single_file_target(args: list[str], root: Path) -> str | None:
    """The one file a search was scoped to, when output carries no path: prefix."""
    cand: list[str] = []
    skip = False
    for tok in args:
        if skip:
            skip = False
            continue
        if tok in _FLAG_WITH_VALUE:
            skip = True
            continue
        if tok.startswith("-") or tok == "--":
            continue
        cand.append(tok)
    paths = cand[1:] if len(cand) > 1 else []
    if len(paths) != 1:
        return None
    p = _native(paths[0])
    full = p if os.path.isabs(p) else os.path.join(str(root), p)
    return p if os.path.isfile(full) else None


def _search_target(command: str, root: Path) -> str | None:
    args = _search_args(command)
    return _single_file_target(args, root) if args else None


def symbol_context(output: str, root: Path, single_file: str | None = None) -> tuple[str, int]:
    """Model context listing each distinct enclosing definition, and how many."""
    hits = [(m.group(1), int(m.group(3))) for m in LINE_RE.finditer(output)]
    if not hits and single_file:
        hits = [(single_file, int(n)) for n in re.findall(r"^(\d+):", output, re.M)]

    annotator = Annotator(root)
    # The start line is part of the key: overloads share a name but not a range.
    found: dict[tuple[str, str, int], tuple[int, int, list[int]]] = {}

    for raw_path, line_no in hits:
        rel = annotator.rel_for(raw_path)
        syms = annotator.symbols(rel) if rel else None
        if not syms:
            continue
        sym = annotator.innermost(syms, line_no)
        if sym is None:
            continue
        key = (rel, sym.name_path, sym.start_line)
        if key not in found:
            if len(found) == MAX_SYMBOLS:
                continue
            found[key] = (sym.start_line, sym.end_line, [])
        found[key][2].append(line_no)

    if not found:
        return "", 0

    lines = ["scout-enrich: definitions enclosing the search hits (file:start-end symbol <- hit lines)"]
    for (rel, name_path, _), (start, end, hit_lines) in found.items():
        lines.append(f"  {rel}:{start}-{end} {name_path} <- {', '.join(map(str, hit_lines))}")
    return "\n".join(lines), len(found)


# ── hook protocol ─────────────────────────────────────────────────────────

def _get_search_output(tool: str, args: dict, response: Any, root: Path) -> tuple[str, str | None]:
    """Extract text and optional single-file target from a search tool response."""
    if isinstance(response, dict):
        response = next((response[k] for k in ("content", "stdout") if isinstance(response.get(k), str)), "")
    if not isinstance(response, str):
        return "", None

    if tool == "Grep":
        path = args.get("path")
        return response, path if isinstance(path, str) and (root / path).is_file() else None

    command = args.get("command", "")
    if not isinstance(command, str):
        return "", None
    if _is_search(command):
        return response, _search_target(command, root)
    return "", None


def handle(data: dict) -> dict:
    hook = data.get("hook_event_name")
    if hook != "PostToolUse":
        return {}

    tool = data.get("tool_name", "")
    if tool not in ("Grep", "Bash"):
        return {}

    args = data.get("tool_input") or {}
    cwd = data.get("cwd") or os.getcwd()
    root = Path(cwd)

    output, single = _get_search_output(tool, args, data.get("tool_response"), root)
    if not output:
        return {}

    context, count = symbol_context(output, root, single)
    if not count:
        return {}

    result: dict[str, Any] = {
        "hookSpecificOutput": {
            "hookEventName": hook,
            "additionalContext": context,
        },
    }
    result["systemMessage"] = f"scout-enrich automatically added {count} symbol definition{'s' if count != 1 else ''}."
    return result


def main() -> int:
    try:
        # Bytes, not text: Windows would decode the UTF-8 payload in its code page.
        data = json.loads(sys.stdin.buffer.read())
        print(json.dumps(handle(data)))
    except Exception as exc:
        print(f"scout-enrich hook error (native tools unaffected): {exc}", file=sys.stderr)
        print("{}")
    return 0


def status() -> str:
    if not hasattr(_tslp, "Pack"):  # older than 2.0
        return "no-pack"
    try:
        for language in set(_EXTENSION_TO_LANGUAGE.values()):
            _tslp.Pack.default().language_cache_only(language)
    except Exception:
        return "no-grammars"
    return "active"


if __name__ == "__main__":
    if sys.argv[1:] == ["--status"]:
        print(status())
    elif sys.argv[1:] == ["--download-grammars"]:
        _tslp.Pack.default().download(sorted(set(_EXTENSION_TO_LANGUAGE.values())))
        print(status())
    else:
        sys.exit(main())
