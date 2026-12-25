#!/usr/bin/env python3
"""Sync renamed Objective-C method parameter names from .m implementations
into their matching .h interface declarations under Launchpad/Launchpad/src/."""
from pathlib import Path
import re
import sys

SRC_DIR = Path(__file__).resolve().parents[2] / "Launchpad" / "src"
GENERIC_ARG_RE = re.compile(r"^arg\d+$")


def extract_methods(text: str, is_impl: bool):
    """Return list of (sign, selector, parts) where each part is
    (sel_part, type_str, param_name, abs_start, abs_end)."""
    methods = []
    term = "{" if is_impl else ";"
    forbid = ";" if is_impl else "{"
    for m in re.finditer(r"(?m)^([+-])\s*\(", text):
        sign = m.group(1)
        i = m.end() - 1
        depth = 0
        while i < len(text):
            if text[i] == "(":
                depth += 1
            elif text[i] == ")":
                depth -= 1
                if depth == 0:
                    i += 1
                    break
            i += 1
        else:
            continue

        sig_start = i
        pdepth = 0
        while i < len(text):
            ch = text[i]
            if ch == "(":
                pdepth += 1
            elif ch == ")":
                pdepth -= 1
            elif pdepth == 0 and ch == term:
                break
            elif pdepth == 0 and ch == forbid:
                i = -1
                break
            i += 1
        if i < 0 or i >= len(text):
            continue

        sig = text[sig_start:i]
        if "//" in sig or "/*" in sig or "#" in sig:
            continue

        parts = []
        j = 0
        ok = True
        while j < len(sig):
            while j < len(sig) and sig[j].isspace():
                j += 1
            if j >= len(sig):
                break
            sm = re.match(r"([A-Za-z_][A-Za-z0-9_]*)?\s*:", sig[j:])
            if not sm:
                if not parts and re.match(r"^[A-Za-z_][A-Za-z0-9_]*\s*$", sig[j:]):
                    break
                ok = False
                break
            sel_part = (sm.group(1) or "") + ":"
            j += sm.end()
            while j < len(sig) and sig[j].isspace():
                j += 1
            if j >= len(sig) or sig[j] != "(":
                ok = False
                break
            t_start = j
            d = 0
            while j < len(sig):
                if sig[j] == "(":
                    d += 1
                elif sig[j] == ")":
                    d -= 1
                    if d == 0:
                        j += 1
                        break
                j += 1
            type_str = sig[t_start:j]
            while j < len(sig) and sig[j].isspace():
                j += 1
            pm = re.match(r"([A-Za-z_][A-Za-z0-9_]*)", sig[j:])
            if not pm:
                ok = False
                break
            pname = pm.group(1)
            abs_start = sig_start + j
            abs_end = abs_start + len(pname)
            parts.append((sel_part, type_str, pname, abs_start, abs_end))
            j += pm.end()

        if ok and parts:
            sel = "".join(p[0] for p in parts)
            methods.append((sign, sel, parts))
    return methods


def sync_headers(src_dir: Path) -> None:
    updated_files = 0
    updated_methods = 0
    updated_params = 0

    for h_path in sorted(src_dir.glob("*.h")):
        m_path = h_path.with_suffix(".m")
        if not m_path.exists():
            continue
        h_text = h_path.read_text(encoding="utf-8")
        m_text = m_path.read_text(encoding="utf-8")

        m_map = {}
        for sign, sel, parts in extract_methods(m_text, is_impl=True):
            m_map[(sign, sel)] = [p[2] for p in parts]

        replacements = []
        file_methods = 0
        for sign, sel, parts in extract_methods(h_text, is_impl=False):
            m_names = m_map.get((sign, sel))
            if not m_names or len(m_names) != len(parts):
                continue
            method_changed = False
            for (_, _, h_name, abs_start, abs_end), m_name in zip(parts, m_names):
                if h_name == m_name:
                    continue
                # Never downgrade a descriptive header param name back to generic argN
                if GENERIC_ARG_RE.match(m_name) and not GENERIC_ARG_RE.match(h_name):
                    continue
                replacements.append((abs_start, abs_end, m_name))
                method_changed = True
                updated_params += 1
            if method_changed:
                file_methods += 1
                updated_methods += 1

        if replacements:
            replacements.sort(key=lambda r: r[0], reverse=True)
            new_text = h_text
            for s, e, rep in replacements:
                new_text = new_text[:s] + rep + new_text[e:]
            h_path.write_text(new_text, encoding="utf-8")
            updated_files += 1

    print(f"Synced {updated_params} parameter names across {updated_methods} methods in {updated_files} headers.")


if __name__ == "__main__":
    target = Path(sys.argv[1]) if len(sys.argv) > 1 else SRC_DIR
    sync_headers(target)
