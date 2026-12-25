#!/usr/bin/env python3
"""
Parse `otool -arch x86_64 -ov` output from Dock_x86_64 into structured JSON
and Objective-C header files (.h) with exact ivars, offsets, properties,
protocols, class methods, instance methods, and IMP addresses.
"""
import json
import os
import re
import subprocess
import sys

BINARY = sys.argv[1]
OUT_DIR = sys.argv[2]
os.makedirs(OUT_DIR, exist_ok=True)

out = subprocess.check_output(["otool", "-arch", "x86_64", "-ov", BINARY], text=True)

# Parse classes, protocols, categories
classes = {}
categories = []

lines = out.splitlines()
i = 0
n = len(lines)

def decode_type(enc):
    """Best-effort ObjC type encoding decoder for human-readable headers."""
    if not enc:
        return "void"
    s = enc.strip()
    # Strip qualifiers
    quals = ""
    while s and s[0] in "rnNoORV":
        qmap = {'r': 'const ', 'n': 'in ', 'N': 'inout ', 'o': 'out ', 'O': 'bycopy ', 'R': 'byref ', 'V': 'oneway '}
        quals += qmap.get(s[0], '')
        s = s[1:]
    if not s:
        return quals + "void"
    prim = {
        'v': 'void', 'c': 'char', 'C': 'unsigned char', 's': 'short', 'S': 'unsigned short',
        'i': 'int', 'I': 'unsigned int', 'l': 'long', 'L': 'unsigned long',
        'q': 'long long', 'Q': 'unsigned long long', 'f': 'float', 'd': 'double',
        'B': 'BOOL', '*': 'char *', '#': 'Class', ':': 'SEL', '?': 'void *',
    }
    if s[0] in prim:
        return quals + prim[s[0]]
    if s[0] == '@':
        if len(s) > 1 and s[1] == '?':
            return quals + "id /* block */"
        m = re.match(r'^@"([^"]+)"', s)
        if m:
            t = m.group(1)
            if t.startswith("<") and t.endswith(">"):
                return quals + f"id{t}"
            if "<" in t:
                base, proto = t.split("<", 1)
                return quals + f"{base}<{proto} *"
            return quals + f"{t} *"
        return quals + "id"
    if s[0] == '^':
        inner = decode_type(s[1:])
        if inner.endswith("*"):
            return quals + inner + "*"
        return quals + inner + " *"
    if s[0] == '{':
        m = re.match(r'^\{([^=}]*)', s)
        name = m.group(1) if m else "struct"
        known = {
            'CGPoint': 'CGPoint', 'CGSize': 'CGSize', 'CGRect': 'CGRect',
            'CGAffineTransform': 'CGAffineTransform', 'CATransform3D': 'CATransform3D',
            '_NSRange': 'NSRange', 'NSEdgeInsets': 'NSEdgeInsets',
            'ProcessSerialNumber': 'ProcessSerialNumber',
            '__CFString': 'struct __CFString', '__CFArray': 'struct __CFArray',
            '__CFDictionary': 'struct __CFDictionary',
            'CGImage': 'struct CGImage', 'CGColor': 'struct CGColor',
            'CGContext': 'struct CGContext', 'CGPath': 'struct CGPath',
            '__GSEvent': 'struct __GSEvent', '__CTFont': 'struct __CTFont',
            'sqlite3': 'struct sqlite3', 'sqlite3_stmt': 'struct sqlite3_stmt',
        }
        return quals + known.get(name, f"struct {name}" if name else "struct unknown")
    if s[0] == '[':
        m = re.match(r'^\[(\d+)(.*)\]$', s)
        if m:
            return quals + f"{decode_type(m.group(2))}[{m.group(1)}]"
    return quals + f"/* {enc} */ id"

def split_method_types(enc):
    """Split an ObjC method type encoding like 'v32@0:8@16d24' into list of raw type strings."""
    types = []
    idx = 0
    L = len(enc)
    while idx < L:
        # skip digits (frame size / offsets)
        while idx < L and enc[idx].isdigit():
            idx += 1
        if idx >= L:
            break
        start = idx
        # consume qualifiers
        while idx < L and enc[idx] in "rnNoORV":
            idx += 1
        if idx >= L:
            break
        c = enc[idx]
        if c == '@':
            idx += 1
            if idx < L and enc[idx] == '?':
                idx += 1
                # Optional block signature <...>
                if idx < L and enc[idx] == '<':
                    depth = 1
                    idx += 1
                    while idx < L and depth > 0:
                        if enc[idx] == '<': depth += 1
                        elif enc[idx] == '>': depth -= 1
                        idx += 1
            elif idx < L and enc[idx] == '"':
                idx += 1
                while idx < L and enc[idx] != '"':
                    idx += 1
                idx += 1
        elif c in '{([':
            close = {'{': '}', '(': ')', '[': ']'}[c]
            depth = 1
            idx += 1
            while idx < L and depth > 0:
                if enc[idx] == c: depth += 1
                elif enc[idx] == close: depth -= 1
                idx += 1
        elif c == '^':
            idx += 1
            # consume target
            while idx < L and enc[idx] == '^':
                idx += 1
            if idx < L and enc[idx] in '{([':
                cc = enc[idx]
                close = {'{': '}', '(': ')', '[': ']'}[cc]
                depth = 1
                idx += 1
                while idx < L and depth > 0:
                    if enc[idx] == cc: depth += 1
                    elif enc[idx] == close: depth -= 1
                    idx += 1
            elif idx < L:
                idx += 1
        else:
            idx += 1
        types.append(enc[start:idx])
    return types

def format_method(is_class, name, types_enc):
    prefix = "+" if is_class else "-"
    parts = split_method_types(types_enc)
    ret = decode_type(parts[0]) if parts else "void"
    args = parts[3:] if len(parts) > 3 else []
    if ":" not in name:
        return f"{prefix} ({ret}){name};"
    sels = name.split(":")[:-1]
    out_parts = []
    for idx, sel in enumerate(sels):
        atype = decode_type(args[idx]) if idx < len(args) else "id"
        out_parts.append(f"{sel}:({atype})arg{idx+1}")
    return f"{prefix} ({ret})" + " ".join(out_parts) + ";"

section = None
cur_cls = None
in_meta = False
cur_list = None # 'methods', 'ivars', 'props', 'protos'
cur_item = None

while i < n:
    line = lines[i]
    i += 1
    if line.startswith("Contents of ("):
        section = line
        cur_cls = None
        continue
    if "__objc_classlist" in (section or ""):
        if re.match(r"^[0-9a-f]{16}\s+0x[0-9a-f]+", line):
            cur_cls = {
                "addr": line.split()[1],
                "name": None,
                "superclass": None,
                "instanceSize": 0,
                "instanceStart": 0,
                "ivars": [],
                "instanceMethods": [],
                "classMethods": [],
                "properties": [],
                "protocols": [],
            }
            in_meta = False
            cur_list = None
            continue
        if cur_cls is None:
            continue
        stripped = line.strip()
        if stripped == "Meta Class":
            in_meta = True
            cur_list = None
            continue
        if not in_meta:
            m = re.match(r"^\s+superclass\s+0x[0-9a-f]+\s+(\S+)", line)
            if m and cur_cls["superclass"] is None:
                sup = m.group(1)
                if sup.startswith("_OBJC_CLASS_$_"):
                    sup = sup[len("_OBJC_CLASS_$_"):]
                cur_cls["superclass"] = sup
                continue
            m = re.match(r"^\s+superclass\s+(0x[0-9a-f]+)\s*$", line)
            if m and cur_cls["superclass"] is None:
                cur_cls["superclass"] = m.group(1)
                continue
            m = re.match(r"^\s+instanceSize\s+(\d+)", line)
            if m and cur_list is None:
                cur_cls["instanceSize"] = int(m.group(1))
                continue
            m = re.match(r"^\s+instanceStart\s+(\d+)", line)
            if m and cur_list is None:
                cur_cls["instanceStart"] = int(m.group(1))
                continue
            m = re.match(r"^\s{8}name\s+0x[0-9a-f]+\s+(\S+)", line)
            if m and cur_cls["name"] is None:
                cur_cls["name"] = m.group(1)
                classes[cur_cls["name"]] = cur_cls
                continue
        if stripped.startswith("baseMethods"):
            cur_list = "classMethods" if in_meta else "instanceMethods"
            cur_item = None
            continue
        if stripped.startswith("baseProtocols"):
            cur_list = "protocols" if not in_meta else None
            cur_item = None
            continue
        if stripped.startswith("ivars"):
            cur_list = "ivars" if not in_meta else None
            cur_item = None
            continue
        if stripped.startswith("baseProperties"):
            cur_list = "properties" if not in_meta else None
            cur_item = None
            continue
        if stripped.startswith("weakIvarLayout") or stripped.startswith("ivarLayout"):
            cur_list = None
            continue
        if cur_list in ("instanceMethods", "classMethods"):
            m = re.match(r"^\s+name\s+0x[0-9a-f]+\s+(\S+)", line)
            if m:
                cur_item = {"name": m.group(1), "types": "", "imp": ""}
                cur_cls[cur_list].append(cur_item)
                continue
            m = re.match(r"^\s+types\s+0x[0-9a-f]+\s+(.*)", line)
            if m and cur_item is not None:
                cur_item["types"] = m.group(1).strip()
                continue
            m = re.match(r"^\s+imp\s+(0x[0-9a-f]+)", line)
            if m and cur_item is not None:
                cur_item["imp"] = m.group(1)
                continue
        elif cur_list == "ivars":
            m = re.match(r"^\s+offset\s+0x[0-9a-f]+\s+(\d+)", line)
            if m:
                cur_item = {"offset": int(m.group(1)), "name": "", "type": "", "size": 0}
                cur_cls["ivars"].append(cur_item)
                continue
            m = re.match(r"^\s+name\s+0x[0-9a-f]+\s+(\S+)", line)
            if m and cur_item is not None:
                cur_item["name"] = m.group(1)
                continue
            m = re.match(r"^\s+type\s+0x[0-9a-f]+\s+(.*)", line)
            if m and cur_item is not None:
                cur_item["type"] = m.group(1).strip()
                continue
            m = re.match(r"^\s+size\s+(\d+)", line)
            if m and cur_item is not None:
                cur_item["size"] = int(m.group(1))
                continue
        elif cur_list == "properties":
            m = re.match(r"^\s+name\s+0x[0-9a-f]+\s+(\S+)", line)
            if m:
                cur_item = {"name": m.group(1), "attributes": ""}
                cur_cls["properties"].append(cur_item)
                continue
            m = re.match(r"^\s+attributes\s+0x[0-9a-f]+\s+(.*)", line)
            if m and cur_item is not None:
                cur_item["attributes"] = m.group(1).strip()
                continue
        elif cur_list == "protocols":
            m = re.match(r"^\s+name\s+0x[0-9a-f]+\s+(\S+)", line)
            if m:
                cur_cls["protocols"].append(m.group(1))
                continue

# Resolve internal superclass addresses to class names
addr_to_name = {c["addr"]: name for name, c in classes.items()}
for name, c in classes.items():
    if c["superclass"] in addr_to_name:
        c["superclass"] = addr_to_name[c["superclass"]]

with open(os.path.join(OUT_DIR, "classes.json"), "w") as f:
    json.dump(classes, f, indent=2)

# Generate readable .h files for each class
hdr_dir = os.path.join(OUT_DIR, "headers")
os.makedirs(hdr_dir, exist_ok=True)
for name, c in sorted(classes.items()):
    safe = name.replace("/", "_")
    lines_h = []
    sup = c["superclass"] or "NSObject"
    protos = f" <{', '.join(c['protocols'])}>" if c["protocols"] else ""
    lines_h.append(f"// Class: {name} (instanceStart={c['instanceStart']}, instanceSize={c['instanceSize']})")
    lines_h.append(f"@interface {name} : {sup}{protos}")
    if c["ivars"]:
        lines_h.append("{")
        for iv in c["ivars"]:
            t = decode_type(iv["type"])
            lines_h.append(f"    {t} {iv['name']}; // +0x{iv['offset']:x} (size {iv['size']}, enc: {iv['type']})")
        lines_h.append("}")
    for p in c["properties"]:
        lines_h.append(f"// @property {p['name']} ({p['attributes']})")
    for m in c["classMethods"]:
        lines_h.append(f"{format_method(True, m['name'], m['types'])} // {m['imp']}")
    for m in c["instanceMethods"]:
        lines_h.append(f"{format_method(False, m['name'], m['types'])} // {m['imp']}")
    lines_h.append("@end\n")
    with open(os.path.join(hdr_dir, f"{safe}.h"), "w") as f:
        f.write("\n".join(lines_h))

# Print summary of Launchpad-relevant classes
lp_prefixes = ("LP", "ECSB", "SB", "Springboard", "EC")
lp_classes = [name for name in sorted(classes) if name.startswith(lp_prefixes) or name.startswith("_LP") or name.startswith("_EC")]
total_methods = sum(len(classes[n]["classMethods"]) + len(classes[n]["instanceMethods"]) for n in lp_classes)
print(f"Parsed {len(classes)} total ObjC classes.")
print(f"LP/ECSB/EC/Springboard classes: {len(lp_classes)}, total methods: {total_methods}")
for n in lp_classes:
    c = classes[n]
    nm = len(c["classMethods"]) + len(c["instanceMethods"])
    print(f"  {n:40s} : {str(c['superclass']):25s} ivars={len(c['ivars']):2d} methods={nm:3d}")
