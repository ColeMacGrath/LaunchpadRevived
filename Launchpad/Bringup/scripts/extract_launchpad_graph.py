#!/usr/bin/env python3
"""
Post-process Ghidra's full Dock decompilation:
1. Build exact transitive call graph from Launchpad classes (LP*, _LP*, ECSB*, SB*, Springboard*)
2. Resolve all CFStrings, CStrings, ObjC ivar offsets (including superclass chain),
   and IEEE-754 float/double constants from __TEXT.__const.
3. Organize annotated decompiled C into per-class files in scratch/annotated/
   so each class can be reconstructed faithfully into compilable Objective-C.
"""
import json
import os
import re
import struct
import sys
from collections import defaultdict, deque

SCRATCH = sys.argv[1]
BINARY = os.path.join(SCRATCH, "Dock_x86_64")
DECOMP = os.path.join(SCRATCH, "decompiled")
OBJC = os.path.join(SCRATCH, "objc_clean")
OUT = os.path.join(SCRATCH, "annotated")
os.makedirs(OUT, exist_ok=True)

with open(BINARY, "rb") as f:
    BIN_DATA = f.read()

# Parse segments for vm->file lookup
magic, _, _, _, ncmds, _, _, _ = struct.unpack_from("<IIIIIIII", BIN_DATA, 0)
segments = []
off = 32
for _ in range(ncmds):
    cmd, cmdsize = struct.unpack_from("<II", BIN_DATA, off)
    if cmd == 0x19:
        segname, vmaddr, vmsize, fileoff, filesize, _, _, _, _ = struct.unpack_from("<16sQQQQIIII", BIN_DATA, off + 8)
        segname = segname.split(b"\x00", 1)[0].decode("ascii", "replace")
        segments.append((segname, vmaddr, vmsize, fileoff, filesize))
    off += cmdsize

def vm_to_file(vm):
    for _, vmaddr, _, fileoff, filesize in segments:
        if vmaddr <= vm < vmaddr + filesize:
            return fileoff + (vm - vmaddr)
    return None

def read_const_hint(vm):
    fo = vm_to_file(vm)
    if fo is None or fo + 8 > len(BIN_DATA):
        return None
    dval = struct.unpack_from("<d", BIN_DATA, fo)[0]
    fval = struct.unpack_from("<f", BIN_DATA, fo)[0]
    u64 = struct.unpack_from("<Q", BIN_DATA, fo)[0]
    hints = []
    if dval != 0 and (1e-6 < abs(dval) < 1e9):
        hints.append(f"double={dval:.6g}")
    if fval != 0 and (1e-5 < abs(fval) < 1e7):
        hints.append(f"float={fval:.6g}")
    if u64 < 0x100000:
        hints.append(f"u64={u64}")
    return ", ".join(hints) if hints else None

# Load ObjC metadata
with open(os.path.join(OBJC, "classes.json")) as f:
    CLASSES = json.load(f)
with open(os.path.join(OBJC, "categories.json")) as f:
    CATEGORIES = json.load(f)

# Load CFStrings and CStrings
CFSTRINGS = {}
with open(os.path.join(DECOMP, "cfstrings.tsv")) as f:
    for line in f:
        parts = line.rstrip("\n").split("\t", 1)
        if len(parts) == 2:
            CFSTRINGS[parts[0].lower()] = parts[1]

STRINGS = {}
with open(os.path.join(DECOMP, "strings.tsv")) as f:
    for line in f:
        parts = line.rstrip("\n").split("\t", 1)
        if len(parts) == 2:
            STRINGS[parts[0].lower()] = parts[1]

# Load function index
FUNCS = {}
with open(os.path.join(DECOMP, "index.jsonl")) as f:
    for line in f:
        rec = json.loads(line)
        FUNCS[rec["addr"].lower()] = rec

# Map IMP addr -> (className, isClassMethod, selectorName)
IMP_TO_METHOD = {}
for cname, c in CLASSES.items():
    for m in c["classMethods"]:
        IMP_TO_METHOD[m["imp"].lower()] = (cname, "+", m["name"], m["types"])
    for m in c["instanceMethods"]:
        IMP_TO_METHOD[m["imp"].lower()] = (cname, "-", m["name"], m["types"])
for cat in CATEGORIES:
    cname = f"{cat['class']}+({cat['name']})"
    for m in cat["classMethods"]:
        IMP_TO_METHOD[m["imp"].lower()] = (cname, "+", m["name"], m["types"])
    for m in cat["instanceMethods"]:
        IMP_TO_METHOD[m["imp"].lower()] = (cname, "-", m["name"], m["types"])

# Build full inherited ivar offset map per class
def get_ivar_map(cname):
    ivmap = {}
    chain = []
    cur = cname
    seen = set()
    while cur and cur in CLASSES and cur not in seen:
        seen.add(cur)
        chain.append(cur)
        cur = CLASSES[cur].get("superclass")
    for cls in reversed(chain):
        for iv in CLASSES[cls]["ivars"]:
            ivmap[iv["offset"]] = (iv["name"], iv["type"])
    return ivmap

# Seed classes for Launchpad
SEED_PREFIXES = ("LP", "_LP", "ECSB", "SB", "Springboard")
EXTRA_SEEDS = {
    "ECPage", "ECPager", "ECPagerLayer", "ECPagerControlLayer", "ECPagerIndicatorLayer",
    "ECGridLayer", "ECImageGridLayer", "ECScrollableGridLayer", "ECScrollbarLayer",
    "ECTextInputLayer", "ECTextLayer", "ECShadowTextLayer", "_ECVibrantTextLayer",
    "ECProgressLayer", "ECStatusLabelLayer", "ECStatusLabelDescription",
    "ECAlertPanel", "_ECAlertPanelBackgroundLayer", "_ECDividerLineLayer",
    "ECMaterialLayer", "ECFlagLayer", "ECTooltipLayer",
    "ECEvent", "ECEventObserver", "ECDragManagerEvent",
    "ECModalEventCapture", "ECModalEventCaptureDelegate",
    "ECModalEventController", "ECModalEventControllerHandler",
    "ECMultiScaleImage", "ECMultiScaleImageCache",
    "ECSizedIconImageCache", "ECSizedIconImageCacheEntry", "ECSizedIconImageCacheRenderObject",
    "ECScreenTimeController", "ECLimitQueue", "ECAXObserverStoreWrapper",
    "ECCGSConnection", "ECCGSSpace",
    "WALayerKitWindow", "WAWindow", "HotCorners", "DOCKGestures", "DOCKGestureEvent",
    "DOCKGestureDefaultHandler", "Displays", "DisplayDescriptor",
    "IconAppearance", "DockGlobals", "Environment",
}

TARGET_CLASSES = set()
for cname in CLASSES:
    if cname.startswith(SEED_PREFIXES) or cname in EXTRA_SEEDS:
        TARGET_CLASSES.add(cname)

# Also find all non-ObjC helper functions & blocks called by TARGET_CLASSES
seed_addrs = set()
for addr, (cname, _, _, _) in IMP_TO_METHOD.items():
    base_cls = cname.split("+(")[0]
    if base_cls in TARGET_CLASSES or cname.startswith("NS") or cname.startswith("CALayer") or cname.startswith("CATextLayer"):
        seed_addrs.add(addr)

# BFS over non-ObjC callees (blocks, C helpers, C++ helpers)
# Stop when crossing into an ObjC method of a non-target class
visited = set(seed_addrs)
queue = deque(seed_addrs)
helper_funcs = set()
external_dock_classes = defaultdict(int)

while queue:
    cur = queue.popleft()
    rec = FUNCS.get(cur)
    if not rec:
        continue
    # Check both direct callees and function pointers in dataRefs (e.g. blocks!)
    candidates = []
    for c in rec["callees"]:
        caddr = c.split(":", 1)[0].lower()
        candidates.append(caddr)
    for d in rec["dataRefs"]:
        daddr = d.split(":", 1)[0].lower()
        if daddr in FUNCS:
            candidates.append(daddr)
    for nxt in candidates:
        if nxt in visited or nxt not in FUNCS:
            continue
        if nxt in IMP_TO_METHOD:
            nc = IMP_TO_METHOD[nxt][0].split("+(")[0]
            if nc not in TARGET_CLASSES:
                external_dock_classes[nc] += 1
                continue
        else:
            helper_funcs.add(nxt)
        visited.add(nxt)
        queue.append(nxt)

# Annotator for C code
CF_PAT = re.compile(r'&?cf_([A-Za-z0-9_]+)|PTR_([0-9a-fA-F]+)|_?DAT_([0-9a-fA-F]+)')
HEX_DAT_PAT = re.compile(r'\b_?DAT_([0-9a-fA-F]{9,12})\b')
IVAR_PAT = re.compile(r'\bparam_1\s*\+\s*(0x[0-9a-fA-F]+|\d+)\b')

def annotate_code(code, ivmap):
    # Add inline comments for ivar offsets on param_1
    def repl_ivar(m):
        raw = m.group(1)
        off = int(raw, 16) if raw.startswith("0x") else int(raw)
        if off in ivmap:
            return f"{m.group(0)} /* self->{ivmap[off][0]} ({ivmap[off][1]}) */"
        return m.group(0)
    code = IVAR_PAT.sub(repl_ivar, code)

    # Collect referenced DAT_ constants and append hint block
    notes = []
    seen = set()
    for m in HEX_DAT_PAT.finditer(code):
        hx = "0x" + m.group(1).lower()
        if hx in seen:
            continue
        seen.add(hx)
        if hx in CFSTRINGS:
            notes.append(f"//   {m.group(0)} = @\"{CFSTRINGS[hx]}\"")
        elif hx in STRINGS:
            notes.append(f"//   {m.group(0)} = \"{STRINGS[hx]}\"")
        else:
            hint = read_const_hint(int(hx, 16))
            if hint:
                notes.append(f"//   {m.group(0)} = ({hint})")
    if notes:
        code = "// --- Resolved Constants/Strings ---\n" + "\n".join(notes) + "\n// --------------------------------\n" + code
    return code

# Write per-class annotated files
cls_dir = os.path.join(OUT, "classes")
os.makedirs(cls_dir, exist_ok=True)

for cname in sorted(TARGET_CLASSES):
    c = CLASSES[cname]
    ivmap = get_ivar_map(cname)
    parts = [f"// ============================================================================"]
    parts.append(f"// CLASS: {cname} : {c['superclass']} (size={c['instanceSize']})")
    parts.append(f"// ============================================================================")
    if c["ivars"]:
        parts.append("// Ivars:")
        for iv in c["ivars"]:
            parts.append(f"//   +0x{iv['offset']:x}: {iv['name']} ({iv['type']}, size={iv['size']})")
    parts.append("")
    for is_cls, mlist in [(True, c["classMethods"]), (False, c["instanceMethods"])]:
        prefix = "+" if is_cls else "-"
        for m in mlist:
            addr = m["imp"].lower()
            parts.append(f"// --- {prefix}[{cname} {m['name']}]  types={m['types']}  addr={addr} ---")
            rec = FUNCS.get(addr)
            if rec:
                fpath = os.path.join(DECOMP, rec["file"])
                if os.path.exists(fpath):
                    with open(fpath) as ff:
                        code = ff.read()
                    parts.append(annotate_code(code, ivmap))
                else:
                    parts.append("// (file missing)")
            else:
                parts.append("// (not in decompiled index)")
            parts.append("")
    with open(os.path.join(cls_dir, f"{cname}.c"), "w") as out_f:
        out_f.write("\n".join(parts))

# Write categories
cat_parts = []
for cat in CATEGORIES:
    cname = f"{cat['class']}+({cat['name']})"
    for is_cls, mlist in [(True, cat["classMethods"]), (False, cat["instanceMethods"])]:
        prefix = "+" if is_cls else "-"
        for m in mlist:
            addr = m["imp"].lower()
            cat_parts.append(f"// --- {prefix}[{cname} {m['name']}] types={m['types']} addr={addr} ---")
            rec = FUNCS.get(addr)
            if rec:
                with open(os.path.join(DECOMP, rec["file"])) as ff:
                    cat_parts.append(annotate_code(ff.read(), {}))
with open(os.path.join(OUT, "categories.c"), "w") as f:
    f.write("\n".join(cat_parts))

# Write helper functions index + files
hlp_dir = os.path.join(OUT, "helpers")
os.makedirs(hlp_dir, exist_ok=True)
with open(os.path.join(OUT, "helpers_index.txt"), "w") as hf:
    for addr in sorted(helper_funcs):
        rec = FUNCS[addr]
        hf.write(f"{addr}\t{rec['ns']}\t{rec['name']}\t{rec['sig']}\n")
        with open(os.path.join(DECOMP, rec["file"])) as ff:
            code = annotate_code(ff.read(), {})
        with open(os.path.join(hlp_dir, f"{addr[2:]}.c"), "w") as out_f:
            out_f.write(code)

print(f"Annotated {len(TARGET_CLASSES)} classes, {len(CATEGORIES)} categories, {len(helper_funcs)} helper/block functions!")
print("External Dock classes referenced by target classes:")
for ec, cnt in sorted(external_dock_classes.items(), key=lambda x: -x[1])[:30]:
    print(f"  {ec:40s} ({cnt} refs)")
