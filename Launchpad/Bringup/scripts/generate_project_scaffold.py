#!/usr/bin/env python3
"""
Generate the standalone Launchpad project scaffold:
1. Clean, compilable Objective-C .h headers for all 98 extracted classes + protocols + categories
2. Umbrella header LaunchpadMaster.h
3. High-precision pre-lifted dossiers (scratch/prelifted/<Class>.txt) with:
   - CFStrings and CStrings resolved inline
   - IEEE-754 float/double constants resolved inline
   - Dock globals renamed to clean C symbols
   - Inline block bodies (FUN_100...) automatically appended right beneath each method
"""
import json
import os
import re
import struct
import sys

SCRATCH = sys.argv[1]
REPO = sys.argv[2]
STANDALONE = os.path.join(REPO, "standalone")
HDR_OUT = os.path.join(STANDALONE, "src", "Headers")
PRELIFT_OUT = os.path.join(SCRATCH, "prelifted")
os.makedirs(HDR_OUT, exist_ok=True)
os.makedirs(PRELIFT_OUT, exist_ok=True)

BINARY = os.path.join(SCRATCH, "Dock_x86_64")
DECOMP = os.path.join(SCRATCH, "decompiled")
OBJC = os.path.join(SCRATCH, "objc_clean")
ANNOT = os.path.join(SCRATCH, "annotated")

with open(BINARY, "rb") as f:
    BIN_DATA = f.read()

# Parse segments
_, _, _, _, ncmds, _, _, _ = struct.unpack_from("<IIIIIIII", BIN_DATA, 0)
segments = []
off = 32
for _ in range(ncmds):
    cmd, cmdsize = struct.unpack_from("<II", BIN_DATA, off)
    if cmd == 0x19:
        segname, vmaddr, vmsize, fileoff, filesize, _, _, _, _ = struct.unpack_from("<16sQQQQIIII", BIN_DATA, off + 8)
        segments.append((segname.split(b"\x00", 1)[0].decode("ascii", "replace"), vmaddr, vmsize, fileoff, filesize))
    off += cmdsize

def vm_to_file(vm):
    for _, vmaddr, _, fileoff, filesize in segments:
        if vmaddr <= vm < vmaddr + filesize:
            return fileoff + (vm - vmaddr)
    return None

def read_double(vm):
    fo = vm_to_file(vm)
    if fo is None or fo + 8 > len(BIN_DATA): return None
    return struct.unpack_from("<d", BIN_DATA, fo)[0]

def read_float(vm):
    fo = vm_to_file(vm)
    if fo is None or fo + 4 > len(BIN_DATA): return None
    return struct.unpack_from("<f", BIN_DATA, fo)[0]

with open(os.path.join(OBJC, "classes.json")) as f:
    ALL_CLASSES = json.load(f)
with open(os.path.join(OBJC, "categories.json")) as f:
    CATEGORIES = json.load(f)

CFSTRINGS = {}
with open(os.path.join(DECOMP, "cfstrings.tsv")) as f:
    for line in f:
        p = line.rstrip("\n").split("\t", 1)
        if len(p) == 2:
            CFSTRINGS[p[0].lower()] = p[1]

# Also map Ghidra cf_<name> symbols -> exact CFString value!
CF_SYM_MAP = {}
with open(os.path.join(DECOMP, "symbols.tsv")) as f:
    for line in f:
        parts = line.rstrip("\n").split("\t")
        if len(parts) >= 3:
            addr, ns, name = parts[0].lower(), parts[1], parts[2]
            if addr in CFSTRINGS and name.startswith("cf_"):
                CF_SYM_MAP[name] = CFSTRINGS[addr]

FUNCS = {}
with open(os.path.join(DECOMP, "index.jsonl")) as f:
    for line in f:
        r = json.loads(line)
        FUNCS[r["addr"].lower()] = r

# Exact 98 needed classes
seeds = [c for c in ALL_CLASSES if c.startswith(("LP", "_LP", "ECSB", "SB", "Springboard"))]
queue = list(seeds)
NEEDED = set(seeds)
pat_cls = re.compile(r"objc::class_t::([A-Za-z0-9_]+)|_OBJC_CLASS_\$_([A-Za-z0-9_]+)")
while queue:
    c = queue.pop(0)
    sup = ALL_CLASSES.get(c, {}).get("superclass")
    if sup in ALL_CLASSES and sup not in NEEDED:
        NEEDED.add(sup); queue.append(sup)
    p = os.path.join(ANNOT, "classes", f"{c}.c")
    if not os.path.exists(p): continue
    for m in pat_cls.finditer(open(p).read()):
        ref = m.group(1) or m.group(2)
        if ref in ALL_CLASSES and ref not in NEEDED:
            NEEDED.add(ref); queue.append(ref)

# Remove DockExtraManager if we stub it in Host
NEEDED.discard("DockExtraManager")

def split_method_types(enc):
    types = []
    idx = 0
    L = len(enc)
    while idx < L:
        while idx < L and enc[idx].isdigit():
            idx += 1
        if idx >= L: break
        start = idx
        while idx < L and enc[idx] in "rnNoORVA":
            idx += 1
        if idx >= L: break
        c = enc[idx]
        if c == '@':
            idx += 1
            if idx < L and enc[idx] == '?':
                idx += 1
                if idx < L and enc[idx] == '<':
                    depth = 1; idx += 1
                    while idx < L and depth > 0:
                        if enc[idx] == '<': depth += 1
                        elif enc[idx] == '>': depth -= 1
                        idx += 1
            elif idx < L and enc[idx] == '"':
                idx += 1
                while idx < L and enc[idx] != '"': idx += 1
                idx += 1
        elif c in '{([':
            close = {'{': '}', '(': ')', '[': ']'}[c]
            depth = 1; idx += 1
            while idx < L and depth > 0:
                if enc[idx] == c: depth += 1
                elif enc[idx] == close: depth -= 1
                idx += 1
        elif c == '^':
            idx += 1
            while idx < L and enc[idx] == '^': idx += 1
            if idx < L and enc[idx] in '{([':
                cc = enc[idx]
                close = {'{': '}', '(': ')', '[': ']'}[cc]
                depth = 1; idx += 1
                while idx < L and depth > 0:
                    if enc[idx] == cc: depth += 1
                    elif enc[idx] == close: depth -= 1
                    idx += 1
            elif idx < L: idx += 1
        else:
            idx += 1
        types.append(enc[start:idx])
    return types

def clean_objc_type(enc, is_ivar=False):
    """Produce strictly valid Objective-C type for headers."""
    if not enc:
        return "id"
    s = enc.strip()
    while s and s[0] in "rnNoORVA":
        if s[0] == 'A':
            s = s[1:]
            continue
        s = s[1:]
    if not s:
        return "void"
    prim = {
        'v': 'void', 'c': 'char', 'C': 'unsigned char', 's': 'short', 'S': 'unsigned short',
        'i': 'int', 'I': 'unsigned int', 'l': 'long', 'L': 'unsigned long',
        'q': 'long long', 'Q': 'unsigned long long', 'f': 'float', 'd': 'double',
        'B': 'BOOL', '*': 'char *', '#': 'Class', ':': 'SEL', '?': 'void *',
    }
    if s[0] in prim:
        return prim[s[0]]
    if s[0] == 'b':
        return "unsigned int"
    if s[0] == '@':
        if len(s) > 1 and s[1] == '?':
            return "id"
        m = re.match(r'^@"([^"]+)"', s)
        if m:
            t = m.group(1)
            if t.startswith("<") and t.endswith(">"):
                return "id"
            if "<" in t:
                base = t.split("<", 1)[0]
                if base == "NSObject":
                    if "OS_dispatch_queue" in t: return "dispatch_queue_t"
                    if "OS_dispatch_source" in t: return "dispatch_source_t"
                    if "OS_xpc_object" in t: return "xpc_object_t"
                    if "OS_dispatch_group" in t: return "dispatch_group_t"
                    if "OS_dispatch_semaphore" in t: return "dispatch_semaphore_t"
                    return "id"
                return f"{base} *"
            # Known missing private classes -> id
            if t in ("UNUninstallClient", "STManagementState", "DMFApplicationPolicyMonitor",
                     "ISIcon", "ISImageDescriptor", "ISImage", "Environment", "DockExtra",
                     "DOCKGestureEvent", "CUIThemeFacet"):
                return "id"
            return f"{t} *"
        return "id"
    if s[0] == '^':
        inner = s[1:]
        if inner.startswith("{sqlite3="): return "sqlite3 *"
        if inner.startswith("{sqlite3_stmt="): return "sqlite3_stmt *"
        if inner.startswith("{CGImage="): return "CGImageRef"
        if inner.startswith("{CGColor="): return "CGColorRef"
        if inner.startswith("{CGColorSpace="): return "CGColorSpaceRef"
        if inner.startswith("{CGContext="): return "CGContextRef"
        if inner.startswith("{CGPath="): return "CGPathRef"
        if inner.startswith("{__CFURL="): return "CFURLRef"
        if inner.startswith("{__CFString="): return "CFStringRef"
        if inner.startswith("{__CFArray="): return "CFArrayRef"
        if inner.startswith("{__CFDictionary="): return "CFDictionaryRef"
        if inner.startswith("{__CFRunLoop"): return "CFRunLoopSourceRef"
        if inner.startswith("{__CTFont="): return "CTFontRef"
        if inner.startswith("{__CTLine="): return "CTLineRef"
        if inner.startswith("{__CTFramesetter="): return "CTFramesetterRef"
        if inner.startswith("{__FSEventStream="): return "FSEventStreamRef"
        if inner.startswith("{__LSASN="): return "CFTypeRef"
        if inner.startswith("{AuthorizationOpaqueRef="): return "AuthorizationRef"
        if inner.startswith("{OpaqueCoreDrag="): return "void *"
        if inner.startswith("{_SLSTransaction="): return "void *"
        if inner.startswith("{CGSRegionObject="): return "void *"
        if inner.startswith("{CGRect="): return "CGRect *"
        if inner.startswith("{CGPoint="): return "CGPoint *"
        if inner.startswith("{CGSize="): return "CGSize *"
        if inner.startswith("{_NSRange="): return "NSRange *"
        if inner == "@": return "id __autoreleasing *"
        if inner in prim:
            if inner == 'v': return "void *"
            return prim[inner] + " *"
        return "void *"
    if s[0] == '{':
        m = re.match(r'^\{([^=}]*)', s)
        name = m.group(1) if m else ""
        known = {
            'CGPoint': 'CGPoint', 'CGSize': 'CGSize', 'CGRect': 'CGRect',
            'CGAffineTransform': 'CGAffineTransform', 'CATransform3D': 'CATransform3D',
            '_NSRange': 'NSRange', 'NSEdgeInsets': 'NSEdgeInsets',
            'ProcessSerialNumber': 'ProcessSerialNumber',
            'CPSProcessSerNum': 'LPProcessSerialNumber',
            'LSVersionNumber': 'LPVersionNumber',
            'FSRef': 'LPFSRef',
            'os_unfair_lock_s': 'os_unfair_lock',
            '_opaque_pthread_mutex_t': 'pthread_mutex_t',
            'dispatch_once_t': 'dispatch_once_t',
            'timespec': 'struct timespec',
            'EdgeInsets': 'NSEdgeInsets',
        }
        return known.get(name, "void *")
    if s[0] == '[':
        return "void *"
    return "id"

def format_header_method(is_cls, m):
    name = m["name"]
    if name in (".cxx_destruct", ".cxx_construct"):
        return None
    parts = split_method_types(m["types"])
    ret = clean_objc_type(parts[0]) if parts else "void"
    args = parts[3:] if len(parts) > 3 else []
    prefix = "+" if is_cls else "-"
    if ":" not in name:
        return f"{prefix} ({ret}){name};"
    sels = name.split(":")[:-1]
    out = []
    for i, sel in enumerate(sels):
        atype = clean_objc_type(args[i]) if i < len(args) else "id"
        # Fix out-error / out-object pointer params
        if atype == "id __autoreleasing *" and not name.endswith("Error:"):
            atype = "id *"
        out.append(f"{sel}:({atype})arg{i+1}")
    return f"{prefix} ({ret})" + " ".join(out) + ";"

# Generate master forward declarations header
fwd_lines = [
    "#pragma once",
    "#import <Foundation/Foundation.h>",
    "#import <AppKit/AppKit.h>",
    "#import <QuartzCore/QuartzCore.h>",
    "#import <CoreGraphics/CoreGraphics.h>",
    "#import <CoreText/CoreText.h>",
    "#import <CoreServices/CoreServices.h>",
    "#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>",
    "#import <Security/Security.h>",
    "#import <sqlite3.h>",
    "#import <xpc/xpc.h>",
    "#import <os/log.h>",
    "#import <os/lock.h>",
    "#import <pthread.h>",
    "#import <uuid/uuid.h>",
    "",
    "typedef struct { uint32_t hi; uint32_t lo; } LPProcessSerialNumber;",
    "typedef struct { uint8_t _opaque[32]; } LPVersionNumber;",
    "typedef struct { uint8_t hidden[80]; } LPFSRef;",
    "",
]
for c in sorted(NEEDED):
    fwd_lines.append(f"@class {c};")
fwd_lines.append("@class CABackdropLayer;")
fwd_lines.append("@class DockExtraManager;")
fwd_lines.append("@class Environment;")
fwd_lines.append("@class DOCKGestureEvent;")
fwd_lines.append("")
with open(os.path.join(HDR_OUT, "LPForwardDecls.h"), "w") as f:
    f.write("\n".join(fwd_lines))

# Emit clean .h for each of the 97 needed classes
def topo_sort(cls_set):
    visited = set()
    order = []
    def dfs(c):
        if c in visited: return
        visited.add(c)
        sup = ALL_CLASSES.get(c, {}).get("superclass")
        if sup in cls_set:
            dfs(sup)
        order.append(c)
    for c in sorted(cls_set):
        dfs(c)
    return order

ordered_classes = topo_sort(NEEDED)

for cname in ordered_classes:
    c = ALL_CLASSES[cname]
    sup = c["superclass"] or "NSObject"
    lines = [
        "#pragma once",
        '#import "LPForwardDecls.h"',
    ]
    if sup in NEEDED:
        lines.append(f'#import "{sup}.h"')
    lines.append("")
    lines.append(f"@interface {cname} : {sup}")
    if c["ivars"]:
        lines.append("{")
        lines.append("@public")
        for iv in c["ivars"]:
            enc = iv["type"]
            ivname = iv["name"]
            if enc == "b1":
                lines.append(f"    unsigned int {ivname}:1; // +0x{iv['offset']:x}")
            elif enc.startswith("b") and enc[1:].isdigit():
                lines.append(f"    unsigned int {ivname}:{enc[1:]}; // +0x{iv['offset']:x}")
            elif enc.startswith("["):
                m = re.match(r'^\[(\d+)(.*)\]$', enc)
                if m:
                    elem = clean_objc_type(m.group(2))
                    lines.append(f"    {elem} {ivname}[{m.group(1)}]; // +0x{iv['offset']:x}")
                else:
                    lines.append(f"    uint8_t {ivname}[{iv['size']}]; // +0x{iv['offset']:x} ({enc})")
            else:
                t = clean_objc_type(enc, is_ivar=True)
                # Weak ivar check from properties
                is_weak = False
                for p in c["properties"]:
                    if f",V{ivname}" in p["attributes"] and ",W" in p["attributes"]:
                        is_weak = True
                if is_weak and (t.endswith("*") or t == "id"):
                    lines.append(f"    __weak {t} {ivname}; // +0x{iv['offset']:x} ({enc})")
                else:
                    lines.append(f"    {t} {ivname}; // +0x{iv['offset']:x} ({enc})")
        lines.append("}")
    # Emit methods (avoiding duplicates with NSObject standard selectors like hash/superclass/description/debugDescription unless declared)
    seen_m = set()
    for is_cls, mlist in [(True, c["classMethods"]), (False, c["instanceMethods"])]:
        for m in mlist:
            key = (is_cls, m["name"])
            if key in seen_m: continue
            seen_m.add(key)
            decl = format_header_method(is_cls, m)
            if decl:
                lines.append(decl)
    lines.append("@end\n")
    with open(os.path.join(HDR_OUT, f"{cname}.h"), "w") as f:
        f.write("\n".join(lines))

# Emit LaunchpadMaster.h
master = ['#pragma once', '#import "LPForwardDecls.h"', '#import "DockHelpers.h"', '']
for cname in ordered_classes:
    master.append(f'#import "{cname}.h"')
master.append("")
with open(os.path.join(HDR_OUT, "LaunchpadMaster.h"), "w") as f:
    f.write("\n".join(master))

# Pre-lift each class with inline CFStrings, inline float/double literals, renamed globals, and appended block bodies!
GLOBAL_NAMES = {
    "DAT_10048b358": "gDockGlobals",
    "DAT_10048b348": "gRightToLeft",
    "DAT_10048b34a": "gValidateSpringboardData",
    "DAT_10048b34b": "gSpringboardReverseScrollGesture",
    "DAT_10048b34c": "gEyeCandyShowBorders",
    "DAT_10048b34d": "gShowDeleteBadges",
    "DAT_10048ba60": "gSpringboardColumns",
    "DAT_10048ba68": "gSpringboardRows",
    "DAT_10048b278": "gGestures",
    "DAT_10048b280": "gDisplays",
    "DAT_10048b290": "gDockBar",
    "DAT_10048b298": "gNotificationCenterBadges",
    "DAT_10048b2a0": "gNotificationCenter",
    "DAT_10048b2b8": "gDragController",
    "DAT_10048b2d0": "gProcessUIModeManager",
    "DAT_10048b2d8": "gSpaces",
    "DAT_10048b2e8": "gExpose",
    "DAT_10048b310": "gActiveSpringboard",
}
HELPER_NAMES = {
    "FUN_100006c1d": "ECDisableActionsBegin",
    "FUN_100118eeb": "LPLogSpringboard",
    "FUN_100008a10": "LPLogAppManager",
    "FUN_1002d1ab5": "LPIsSpotlightPlusEnabled",
    "FUN_1000db118": "LPBindNSString",
    "FUN_1000db7b9": "LPBindObject",
    "FUN_1000063e9": "LPDisplayScaleFactor",
    "FUN_100013886": "LPCreateUUIDString",
    "FUN_1000062db": "LPDockPrefBool",
    "FUN_100006333": "LPDockPrefFloat",
    "FUN_100006392": "LPDockPrefInt",
    "FUN_1000060ec": "LPDockPrefObject",
    "FUN_1001114c4": "LPXPCStringForKey",
    "FUN_1000e8f39": "LPInternString",
    "FUN_10010fbb6": "LPDictObjectOfClass",
    "FUN_100118f39": "LPPathIsFinderAlias",
    "FUN_1000230d1": "ECGetAnimationDuration",
    "FUN_1000230e1": "ECSetAnimationDuration",
    "FUN_100007acb": "LPInitSpringboardGlobals",
}

PTR_CLS_PAT = re.compile(r"PTR__OBJC_CLASS___([A-Za-z0-9_]+)_[0-9a-fA-F]+")
CF_SYM_PAT = re.compile(r"&(cf_[A-Za-z0-9_]+)")
DAT_CONST_PAT = re.compile(r"\b_?DAT_(1003[0-9a-fA-F]{5})\b")
FUN_REF_PAT = re.compile(r"\bFUN_([0-9a-fA-F]{9})\b")

def clean_code(txt):
    # Replace PTR__OBJC_CLASS___Foo_1003f... -> Foo
    txt = PTR_CLS_PAT.sub(r"\1", txt)
    # Replace &cf_foo -> @"actual string"
    def repl_cf(m):
        name = m.group(1)
        if name in CF_SYM_MAP:
            escaped = CF_SYM_MAP[name].replace("\\", "\\\\").replace('"', '\\"')
            return f'@"{escaped}"'
        return m.group(0)
    txt = CF_SYM_PAT.sub(repl_cf, txt)
    # Replace known globals
    for k, v in GLOBAL_NAMES.items():
        txt = re.sub(r"\b" + k + r"\b", v, txt)
    # Replace known helpers
    for k, v in HELPER_NAMES.items():
        txt = re.sub(r"\b" + k + r"\b", v, txt)
    # Annotate __TEXT.__const float/double constants inline
    def repl_const(m):
        vm = int(m.group(1), 16)
        d = read_double(vm)
        fl = read_float(vm)
        if d is not None and (d == 0.0 or 1e-6 < abs(d) < 1e9):
            return f"{m.group(0)} /* d={d:.6g} */"
        if fl is not None and (1e-5 < abs(fl) < 1e7):
            return f"{m.group(0)} /* f={fl:.6g} */"
        return m.group(0)
    txt = DAT_CONST_PAT.sub(repl_const, txt)
    # Simplify objc_msgSend pointer syntax
    txt = txt.replace("(*(code *)PTR__objc_msgSend_1003f1148)", "objc_msgSend")
    txt = txt.replace("(*(code *)PTR__objc_retain_1003f1190)", "objc_retain")
    txt = txt.replace("(*(code *)PTR__objc_release_1003f1188)", "objc_release")
    return txt

for cname in ordered_classes:
    src_p = os.path.join(ANNOT, "classes", f"{cname}.c")
    if not os.path.exists(src_p): continue
    raw = open(src_p).read()
    lifted = clean_code(raw)
    # Find all remaining FUN_100... referenced in this class (inline blocks + local static helpers)
    referenced_funs = []
    seen_f = set()
    for m in FUN_REF_PAT.finditer(lifted):
        h = m.group(1).lower()
        if h not in seen_f:
            seen_f.add(h)
            referenced_funs.append(h)
    block_appendix = []
    for h in referenced_funs:
        fp = os.path.join(DECOMP, "funcs", f"{h}.c")
        if os.path.exists(fp):
            bcode = clean_code(open(fp).read())
            block_appendix.append(f"\n// === INLINE BLOCK / LOCAL HELPER FUN_{h} ===\n" + bcode)
    out_txt = lifted + ("\n".join(block_appendix))
    with open(os.path.join(PRELIFT_OUT, f"{cname}.txt"), "w") as out_f:
        out_f.write(out_txt)

print(f"Generated {len(ordered_classes)} headers in {HDR_OUT}")
print(f"Generated {len(ordered_classes)} pre-lifted class dossiers (with inlined blocks & constants) in {PRELIFT_OUT}")
