#!/usr/bin/env python3
"""
Generate LuaCATS (.d.lua) type definitions from Factorio's official API JSON docs.
Usage:
  python generate_factorio_types.py [--output-dir DIR] [--offline RUNTIME_JSON PROTOTYPE_JSON]
  python generate_factorio_types.py --runtime-url URL --prototype-url URL --output-dir DIR
"""

import argparse
import json
import os
import re
import sys
from pathlib import Path
from urllib.request import Request, urlopen
from urllib.error import URLError, HTTPError

RUNTIME_API_URL = "https://lua-api.factorio.com/latest/runtime-api.json"
PROTOTYPE_API_URL = "https://lua-api.factorio.com/latest/prototype-api.json"

# Max bytes per file so editors/LuaLS don't skip (e.g. 500 KB limit)
MAX_FILE_BYTES = 450_000

# Primitives that map to LuaCATS types
NUMERIC_TYPES = {"double", "float", "int8", "int16", "int32", "int64", "uint8", "uint16", "uint32", "uint64"}
PRIMITIVE_MAP = {
    "string": "string",
    "boolean": "boolean",
    "number": "number",
}
for t in NUMERIC_TYPES:
    PRIMITIVE_MAP[t] = "number"


def fetch_json(url: str) -> dict:
    req = Request(url, headers={"User-Agent": "factorio-types-generator/1.0"})
    try:
        with urlopen(req, timeout=30) as r:
            return json.loads(r.read().decode())
    except (URLError, HTTPError) as e:
        print(f"Error fetching {url}: {e}", file=sys.stderr)
        sys.exit(1)
    except json.JSONDecodeError as e:
        print(f"Invalid JSON from {url}: {e}", file=sys.stderr)
        sys.exit(1)


def load_json(path: str) -> dict:
    p = Path(path)
    if not p.exists():
        print(f"File not found: {path}", file=sys.stderr)
        sys.exit(1)
    with open(p, "r", encoding="utf-8") as f:
        try:
            return json.load(f)
        except json.JSONDecodeError as e:
            print(f"Invalid JSON in {path}: {e}", file=sys.stderr)
            sys.exit(1)


def sanitize_comment(text: str) -> str:
    """One line safe for --- comment; escape newlines."""
    if not text:
        return ""
    s = text.replace("\n", " ").strip()
    s = re.sub(r"\s+", " ", s)
    return s[:200] + ("..." if len(s) > 200 else "")


def _valid_lua_identifier(s: str) -> bool:
    """True if s is a valid Lua identifier (letters, digits, underscore; no hyphens)."""
    return bool(s and re.match(r"^[a-zA-Z_][a-zA-Z0-9_]*$", s))


def _lua_key(s: str) -> str:
    """Format a table key: .key if valid identifier, else ["key"] so hyphens etc. work."""
    if _valid_lua_identifier(s):
        return f".{s}"
    escaped = s.replace("\\", "\\\\").replace('"', '\\"')
    return f'["{escaped}"]'


def _is_block_start(line: str) -> bool:
    """True if this line starts a new definition block (class, alias, global, defines, function)."""
    s = line.strip()
    if not s:
        return False
    if s.startswith("---@class ") or s.startswith("---@alias ") or s.startswith("---@type "):
        return True
    if s.startswith("defines."):
        return True
    if s.startswith("function ") and "(" in s:
        return True
    if re.match(r"^\w+\s*=\s*nil\s*$", s):
        return True
    return False


def split_into_blocks(lines: list[str]) -> list[list[str]]:
    """Split a list of lines into blocks; each block is one definition (class/alias/global/defines/function)."""
    blocks: list[list[str]] = []
    i = 0
    while i < len(lines):
        line = lines[i]
        if not _is_block_start(line):
            i += 1
            continue
        start = i
        i += 1
        while i < len(lines) and not _is_block_start(lines[i]):
            i += 1
        blocks.append(lines[start:i])
    return blocks


def pack_blocks_into_files(
    lines: list[str], max_bytes: int, header: list[str]
) -> list[tuple[list[str], str]]:
    """
    Split lines into one or more file contents, each under max_bytes, splitting only at block boundaries.
    Returns list of (file_lines, suffix) where suffix is "" for single file or "_01", "_02", ... for multiple.
    Each file gets header + a chunk of content.
    """
    blocks = split_into_blocks(lines)
    if not blocks:
        return [(header + [""], "")]

    def block_size(b: list[str]) -> int:
        return len(("\n".join(b) + "\n").encode("utf-8"))

    header_size = len(("\n".join(header) + "\n").encode("utf-8"))
    max_content = max(0, max_bytes - header_size)

    result: list[list[str]] = []
    current: list[str] = []
    current_size = 0

    for b in blocks:
        b_sz = block_size(b)
        if b_sz > max_content and current:
            result.append(header + [""] + current)
            current = []
            current_size = 0
        if b_sz > max_content:
            result.append(header + [""] + b)
            continue
        if current_size + b_sz > max_content and current:
            result.append(header + [""] + current)
            current = []
            current_size = 0
        current.extend(b)
        current.append("")
        current_size += b_sz + 1

    if current:
        result.append(header + [""] + current)

    # Suffix: "" for single file, _01 _02 ... for multiple
    if len(result) == 1:
        return [(result[0], "")]
    return [(result[i], f"_{i + 1:02d}") for i in range(len(result))]


def type_to_luacats(spec, optional_suffix: bool = False) -> str:
    """
    Convert Factorio API type (string or dict with complex_type) to LuaCATS type string.
    """
    if spec is None:
        return "any"
    if isinstance(spec, str):
        base = PRIMITIVE_MAP.get(spec, spec)
        return f"{base}?" if optional_suffix else base
    if not isinstance(spec, dict):
        return "any"
    ct = spec.get("complex_type")
    if not ct:
        return "any"
    if ct == "array":
        v = spec.get("value")
        elem = type_to_luacats(v) if v is not None else "any"
        return f"table<number, {elem}>"
    if ct == "union":
        opts = spec.get("options") or []
        parts = [type_to_luacats(o) for o in opts]
        result = "|".join(parts) if parts else "any"
        return f"({result})?" if optional_suffix else result
    if ct == "literal":
        val = spec.get("value")
        if isinstance(val, str):
            return f'"{val}"'
        if isinstance(val, bool):
            return "true" if val else "false"
        if isinstance(val, (int, float)):
            return str(val)
        return "any"
    if ct == "tuple":
        vals = spec.get("values") or []
        parts = [type_to_luacats(v) for v in vals]
        return "(" + ", ".join(parts) + ")" if parts else "table"
    if ct == "function":
        params = spec.get("parameters") or []
        param_strs = [type_to_luacats(p) for p in params]
        sig = "fun(" + ", ".join(param_strs) + ")"
        return f"{sig}?" if optional_suffix else sig
    if ct in ("dictionary", "LuaCustomTable"):
        k = type_to_luacats(spec.get("key")) if spec.get("key") else "any"
        v = type_to_luacats(spec.get("value")) if spec.get("value") else "any"
        return f"table<{k}, {v}>"
    if ct == "table":
        return "table"
    if ct == "LuaStruct":
        return "table"
    if ct == "LuaLazyLoadedValue":
        v = spec.get("value")
        return type_to_luacats(v) if v is not None else "any"
    if ct == "type":
        v = spec.get("value")
        return type_to_luacats(v) if v is not None else "any"
    print(f"Unhandled complex_type: {ct}", file=sys.stderr)
    return "any"


def type_to_luacats_opt(spec, is_optional: bool) -> str:
    return type_to_luacats(spec, optional_suffix=bool(is_optional))


def emit_concepts(api: dict, out: list) -> None:
    concepts = api.get("concepts") or []
    for c in sorted(concepts, key=lambda x: x.get("name", "")):
        name = c.get("name") or "Unknown"
        typ = c.get("type")
        desc = sanitize_comment(c.get("description") or "")
        if typ == "builtin":
            out.append(f"---@alias {name} any")
            if desc:
                out.append(f"--- {desc}")
            out.append("")
            continue
        if isinstance(typ, dict) and typ.get("complex_type") == "LuaStruct":
            attrs = typ.get("attributes") or []
            out.append(f"---@class {name}")
            if desc:
                out.append(f"--- {desc}")
            for a in sorted(attrs, key=lambda x: x.get("order", 0)):
                aname = a.get("name") or "?"
                rtype = a.get("read_type")
                opt = a.get("optional", False)
                atype = type_to_luacats_opt(rtype, opt)
                adesc = sanitize_comment(a.get("description") or "")
                out.append(f"---@field {aname} {atype} {adesc}")
            out.append("")
            continue
        if isinstance(typ, dict) and typ.get("complex_type") == "table":
            params = typ.get("parameters") or []
            out.append(f"---@class {name}")
            if desc:
                out.append(f"--- {desc}")
            for p in sorted(params, key=lambda x: x.get("order", 0)):
                pname = p.get("name") or "?"
                ptype = p.get("type")
                opt = p.get("optional", False)
                atype = type_to_luacats_opt(ptype, opt)
                pdesc = sanitize_comment(p.get("description") or "")
                out.append(f"---@field {pname} {atype} {pdesc}")
            out.append("")
            continue
        if isinstance(typ, str) and typ != "builtin":
            out.append(f"---@alias {name} {typ}")
            if desc:
                out.append(f"--- {desc}")
            out.append("")
            continue
        out.append(f"---@class {name}")
        if desc:
            out.append(f"--- {desc}")
        out.append("")


def emit_classes(api: dict, out: list) -> None:
    classes = api.get("classes") or []
    for cls in sorted(classes, key=lambda x: x.get("name", "")):
        name = cls.get("name") or "Unknown"
        parent = cls.get("parent")
        desc = sanitize_comment(cls.get("description") or "")
        line = f"---@class {name}"
        if parent:
            line += f" : {parent}"
        out.append(line)
        if desc:
            out.append(f"--- {desc}")
        for a in sorted(cls.get("attributes") or [], key=lambda x: x.get("order", 0)):
            aname = a.get("name") or "?"
            rtype = a.get("read_type")
            opt = a.get("optional", False)
            atype = type_to_luacats_opt(rtype, opt)
            adesc = sanitize_comment(a.get("description") or "")
            out.append(f"---@field {aname} {atype} {adesc}")
        for m in sorted(cls.get("methods") or [], key=lambda x: x.get("order", 0)):
            mname = m.get("name") or "?"
            params = m.get("parameters") or []
            fmt = m.get("format") or {}
            takes_table = fmt.get("takes_table", False)
            ret_vals = m.get("return_values") or []
            ret_type = "any"
            if ret_vals:
                first = ret_vals[0]
                rt = first.get("type")
                ret_type = type_to_luacats(rt)
            if takes_table and params:
                p = params[0]
                ptype = p.get("type")
                if isinstance(ptype, dict) and ptype.get("complex_type") == "table":
                    param_type = "table"
                else:
                    param_type = type_to_luacats(ptype)
                sig = f"fun(self, params: {param_type}): {ret_type}"
            else:
                param_parts = ["self"] + [type_to_luacats(p.get("type")) for p in params]
                sig = f"fun({', '.join(param_parts)}): {ret_type}"
            mdesc = sanitize_comment(m.get("description") or "")
            out.append(f"---@field {mname} {sig} {mdesc}")
        out.append("")


def emit_global_objects(api: dict, out: list) -> None:
    objs = api.get("global_objects") or []
    for p in objs:
        name = p.get("name")
        typ = p.get("type")
        if not name:
            continue
        tstr = type_to_luacats(typ)
        desc = sanitize_comment(p.get("description") or "")
        out.append(f"---@type {tstr}")
        if desc:
            out.append(f"--- {desc}")
        out.append(f"{name} = nil")
        out.append("")


def emit_global_functions(api: dict, out: list) -> None:
    funcs = api.get("global_functions") or []
    for m in funcs:
        name = m.get("name")
        if not name:
            continue
        params = m.get("parameters") or []
        ret_vals = m.get("return_values") or []
        ret_type = "any"
        if ret_vals:
            ret_type = type_to_luacats(ret_vals[0].get("type"))
        param_strs = [type_to_luacats(p.get("type")) for p in params]
        sig = f"fun({', '.join(param_strs)}): {ret_type}"
        for p in params:
            pname = p.get("name")
            if pname:
                ptype = type_to_luacats(p.get("type"))
                out.append(f"---@param {pname} {ptype}")
        out.append(f"---@return {ret_type}")
        out.append(f"function {name}() end")
        out.append("")


def emit_defines(api: dict, out: list) -> None:
    defines = api.get("defines") or []
    if not defines:
        out.append("---@class defines_table")
        out.append("defines = {}")
        out.append("")
        return

    out.append("---@class defines_table")
    out.append("--- (Factorio defines; fields populated below)")
    out.append("defines = {}")
    out.append("")

    def path_expr(segments: list[str]) -> str:
        """Build defines.path expression from segments, using bracket notation for invalid identifiers."""
        return "defines" + "".join(_lua_key(seg) for seg in segments)

    def emit_define(d: dict, prefix_segments: list[str]) -> None:
        name = d.get("name") or "?"
        segments = prefix_segments + [name]
        values = d.get("values") or []
        subkeys = d.get("subkeys") or []
        # Emit this table first so parent exists before children
        if values or subkeys:
            out.append(f"{path_expr(segments)} = {{}}")
        if values:
            out.append(f"---@class {name}_def")
            for v in sorted(values, key=lambda x: x.get("order", 0)):
                vname = v.get("name") or "?"
                vdesc = sanitize_comment(v.get("description") or "")
                out.append(f"---@field {vname} integer {vdesc}")
            for v in sorted(values, key=lambda x: x.get("order", 0)):
                vname = v.get("name") or "?"
                out.append(f"{path_expr(segments)}{_lua_key(vname)} = 0")
            out.append("")
        for sk in subkeys:
            emit_define(sk, segments)
        if values or subkeys:
            out.append("")

    for d in sorted(defines, key=lambda x: x.get("name", "")):
        emit_define(d, [])


def emit_prototype_types(api: dict, out: list) -> None:
    types_list = api.get("types") or []
    for t in sorted(types_list, key=lambda x: x.get("name", "")):
        name = t.get("name") or "Unknown"
        typ = t.get("type")
        desc = sanitize_comment(t.get("description") or "")
        parent = t.get("parent")
        if typ == "builtin":
            out.append(f"---@alias {name} any")
            if desc:
                out.append(f"--- {desc}")
            out.append("")
            continue
        if isinstance(typ, dict):
            ct = typ.get("complex_type")
            if ct == "table" or (ct is None and "parameters" in typ):
                params = typ.get("parameters") or typ.get("properties") or []
                out.append(f"---@class {name}" + (f" : {parent}" if parent else ""))
                if desc:
                    out.append(f"--- {desc}")
                for p in sorted(params, key=lambda x: x.get("order", 0)):
                    pname = p.get("name") or "?"
                    ptype = p.get("type")
                    opt = p.get("optional", False)
                    atype = type_to_luacats_opt(ptype, opt)
                    pdesc = sanitize_comment(p.get("description") or "")
                    out.append(f"---@field {pname} {atype} {pdesc}")
                out.append("")
                continue
        if isinstance(typ, str):
            out.append(f"---@alias {name} {typ}")
            if desc:
                out.append(f"--- {desc}")
            out.append("")
            continue
        props = t.get("properties") or []
        out.append(f"---@class {name}" + (f" : {parent}" if parent else ""))
        if desc:
            out.append(f"--- {desc}")
        for p in sorted(props, key=lambda x: x.get("order", 0)):
            pname = p.get("name") or "?"
            ptype = p.get("type")
            opt = p.get("optional", False)
            atype = type_to_luacats_opt(ptype, opt)
            pdesc = sanitize_comment(p.get("description") or "")
            out.append(f"---@field {pname} {atype} {pdesc}")
        out.append("")


def emit_prototypes(api: dict, out: list) -> None:
    prototypes = api.get("prototypes") or []
    for p in sorted(prototypes, key=lambda x: x.get("name", "")):
        name = p.get("name") or "Unknown"
        parent = p.get("parent")
        desc = sanitize_comment(p.get("description") or "")
        line = f"---@class {name}"
        if parent:
            line += f" : {parent}"
        out.append(line)
        if desc:
            out.append(f"--- {desc}")
        for prop in sorted(p.get("properties") or [], key=lambda x: x.get("order", 0)):
            pname = prop.get("name") or "?"
            ptype = prop.get("type")
            opt = prop.get("optional", False)
            atype = type_to_luacats_opt(ptype, opt)
            pdesc = sanitize_comment(prop.get("description") or "")
            out.append(f"---@field {pname} {atype} {pdesc}")
        out.append("")


def _write_section(
    output_dir: Path,
    base_name: str,
    lines: list[str],
    max_bytes: int,
    comment: str,
) -> None:
    """Write one or more files for a section; sub-split by size at block boundaries if over max_bytes."""
    header = ["---@meta", "", f"--- {comment}", ""]
    content_bytes = len(("\n".join(lines) + "\n").encode("utf-8"))
    if content_bytes <= max_bytes and lines:
        path = output_dir / f"{base_name}.d.lua"
        path.write_text("\n".join(header + [""] + lines) + "\n", encoding="utf-8")
        print(f"Wrote {path}")
        return
    if not lines:
        path = output_dir / f"{base_name}.d.lua"
        path.write_text("\n".join(header) + "\n", encoding="utf-8")
        print(f"Wrote {path}")
        return
    for file_lines, suffix in pack_blocks_into_files(lines, max_bytes, header):
        part_comment = f" (part {suffix.strip('_')})" if suffix else ""
        file_lines[2] = f"--- {comment}{part_comment}"
        path = output_dir / f"{base_name}{suffix}.d.lua"
        path.write_text("\n".join(file_lines) + "\n", encoding="utf-8")
        print(f"Wrote {path}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate Factorio Lua type definitions from official API JSON")
    parser.add_argument("--runtime-url", default=RUNTIME_API_URL, help="URL for runtime-api.json")
    parser.add_argument("--prototype-url", default=PROTOTYPE_API_URL, help="URL for prototype-api.json")
    parser.add_argument("--output-dir", default=None, help="Output directory for .d.lua files (default: factorio_mod/factorio_types)")
    parser.add_argument("--offline", nargs=2, metavar=("RUNTIME_JSON", "PROTOTYPE_JSON"), help="Use local JSON files instead of fetching")
    parser.add_argument("--max-file-size", type=int, default=MAX_FILE_BYTES, help=f"Max bytes per file (default: {MAX_FILE_BYTES})")
    args = parser.parse_args()

    if args.output_dir:
        output_dir = Path(args.output_dir)
    else:
        repo_root = Path(__file__).resolve().parent.parent
        output_dir = repo_root / "factorio_mod" / "factorio_types"

    output_dir.mkdir(parents=True, exist_ok=True)
    max_bytes = args.max_file_size

    if args.offline:
        runtime_path, prototype_path = args.offline
        print(f"Loading runtime API from {runtime_path}...")
        runtime_api = load_json(runtime_path)
        print(f"Loading prototype API from {prototype_path}...")
        prototype_api = load_json(prototype_path)
    else:
        print(f"Fetching {args.runtime_url}...")
        runtime_api = fetch_json(args.runtime_url)
        print(f"Fetching {args.prototype_url}...")
        prototype_api = fetch_json(args.prototype_url)

    # Runtime: emit by section
    concepts_lines: list[str] = []
    classes_lines: list[str] = []
    globals_lines: list[str] = []
    defines_lines: list[str] = []
    emit_concepts(runtime_api, concepts_lines)
    emit_classes(runtime_api, classes_lines)
    emit_global_objects(runtime_api, globals_lines)
    emit_global_functions(runtime_api, globals_lines)
    emit_defines(runtime_api, defines_lines)

    _write_section(
        output_dir,
        "factorio_runtime_concepts",
        concepts_lines,
        max_bytes,
        "Factorio Runtime API: concepts (generated from runtime-api.json).",
    )
    _write_section(
        output_dir,
        "factorio_runtime_classes",
        classes_lines,
        max_bytes,
        "Factorio Runtime API: classes (generated from runtime-api.json).",
    )
    _write_section(
        output_dir,
        "factorio_runtime_globals",
        globals_lines,
        max_bytes,
        "Factorio Runtime API: global objects and functions (generated from runtime-api.json).",
    )
    _write_section(
        output_dir,
        "factorio_runtime_defines",
        defines_lines,
        max_bytes,
        "Factorio Runtime API: defines (generated from runtime-api.json).",
    )

    # Prototype: emit by section
    types_lines: list[str] = []
    prototypes_lines: list[str] = []
    emit_prototype_types(prototype_api, types_lines)
    emit_prototypes(prototype_api, prototypes_lines)

    _write_section(
        output_dir,
        "factorio_prototype_types",
        types_lines,
        max_bytes,
        "Factorio Prototype API: types (generated from prototype-api.json).",
    )
    _write_section(
        output_dir,
        "factorio_prototype_prototypes",
        prototypes_lines,
        max_bytes,
        "Factorio Prototype API: prototypes (generated from prototype-api.json).",
    )

    # Remove old monolithic files if present
    for old in ("factorio_runtime.d.lua", "factorio_prototype.d.lua"):
        path = output_dir / old
        if path.exists():
            path.unlink()
            print(f"Removed {path}")

    print(f"Generated Lua type definition files in '{output_dir}'.")


if __name__ == "__main__":
    main()
