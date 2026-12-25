// Headless script to decompile ALL functions in Dock_x86_64 in parallel
// and dump full symbol/string/CFString/callgraph metadata for extraction.
//@category Export

import java.io.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicInteger;

import ghidra.app.decompiler.*;
import ghidra.app.decompiler.parallel.*;
import ghidra.app.script.GhidraScript;
import ghidra.program.model.address.Address;
import ghidra.program.model.data.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.mem.*;
import ghidra.program.model.symbol.*;
import ghidra.util.task.TaskMonitor;

public class ExportDock extends GhidraScript {

    private static class DecompOut {
        String addr;
        String name;
        String ns;
        String sig;
        String code;
        List<String> callees;
        List<String> dataRefs;
    }

    private static String escapeJson(String s) {
        if (s == null) return "null";
        StringBuilder sb = new StringBuilder("\"");
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            switch (c) {
                case '"': sb.append("\\\""); break;
                case '\\': sb.append("\\\\"); break;
                case '\b': sb.append("\\b"); break;
                case '\f': sb.append("\\f"); break;
                case '\n': sb.append("\\n"); break;
                case '\r': sb.append("\\r"); break;
                case '\t': sb.append("\\t"); break;
                default:
                    if (c < 0x20) sb.append(String.format("\\u%04x", (int) c));
                    else sb.append(c);
            }
        }
        sb.append("\"");
        return sb.toString();
    }

    @Override
    protected void run() throws Exception {
        String[] args = getScriptArgs();
        String outDirPath = args.length > 0 ? args[0] : "/tmp/dock_decompiled";
        File outDir = new File(outDirPath);
        File funcsDir = new File(outDir, "funcs");
        funcsDir.mkdirs();

        println("ExportDock: exporting to " + outDirPath);

        // 1. Export CFStrings and CStrings and external symbols
        Memory mem = currentProgram.getMemory();
        Listing listing = currentProgram.getListing();
        SymbolTable symTable = currentProgram.getSymbolTable();

        // Dump __cfstring section entries -> resolved string
        MemoryBlock cfBlock = mem.getBlock("__cfstring");
        try (PrintWriter pw = new PrintWriter(new OutputStreamWriter(
                new FileOutputStream(new File(outDir, "cfstrings.tsv")), StandardCharsets.UTF_8))) {
            if (cfBlock != null) {
                Address cur = cfBlock.getStart();
                Address end = cfBlock.getEnd();
                while (cur.compareTo(end) < 0) {
                    try {
                        long flags = mem.getLong(cur.add(8));
                        long strPtr = mem.getLong(cur.add(16));
                        long len = mem.getLong(cur.add(24));
                        Address strAddr = currentProgram.getAddressFactory().getDefaultAddressSpace().getAddress(strPtr);
                        String val = "";
                        if (strAddr != null && mem.contains(strAddr) && len >= 0 && len < 65536) {
                            if ((flags & 0x10) != 0) {
                                // UTF-16
                                byte[] buf = new byte[(int)(len * 2)];
                                mem.getBytes(strAddr, buf);
                                val = new String(buf, StandardCharsets.UTF_16LE);
                            } else {
                                byte[] buf = new byte[(int)len];
                                mem.getBytes(strAddr, buf);
                                val = new String(buf, StandardCharsets.UTF_8);
                            }
                        }
                        val = val.replace("\t", "\\t").replace("\n", "\\n").replace("\r", "\\r");
                        pw.println("0x" + cur.toString() + "\t" + val);
                    } catch (Exception e) {
                        // ignore bad entry
                    }
                    cur = cur.add(32);
                }
            }
        }

        // Dump all defined strings
        try (PrintWriter pw = new PrintWriter(new OutputStreamWriter(
                new FileOutputStream(new File(outDir, "strings.tsv")), StandardCharsets.UTF_8))) {
            DataIterator dit = listing.getDefinedData(true);
            while (dit.hasNext()) {
                Data d = dit.next();
                if (d.hasStringValue()) {
                    Object v = d.getValue();
                    if (v != null) {
                        String s = v.toString().replace("\t", "\\t").replace("\n", "\\n").replace("\r", "\\r");
                        pw.println("0x" + d.getAddress().toString() + "\t" + s);
                    }
                }
            }
        }

        // Dump all symbols
        try (PrintWriter pw = new PrintWriter(new OutputStreamWriter(
                new FileOutputStream(new File(outDir, "symbols.tsv")), StandardCharsets.UTF_8))) {
            SymbolIterator sit = symTable.getAllSymbols(true);
            while (sit.hasNext()) {
                Symbol sym = sit.next();
                pw.println("0x" + sym.getAddress().toString() + "\t" +
                    sym.getParentNamespace().getName(true) + "\t" +
                    sym.getName() + "\t" + sym.getSymbolType());
            }
        }

        // 2. Collect all non-external, non-thunk functions
        List<Function> allFuncs = new ArrayList<>();
        FunctionIterator fit = currentProgram.getFunctionManager().getFunctionsNoStubs(true);
        while (fit.hasNext()) {
            Function f = fit.next();
            if (!f.isExternal() && !f.isThunk()) {
                allFuncs.add(f);
            }
        }
        println("ExportDock: total non-thunk functions to decompile = " + allFuncs.size());

        // 3. Parallel decompilation
        AtomicInteger counter = new AtomicInteger(0);
        int total = allFuncs.size();
        Map<String, DecompOut> resultsMap = new ConcurrentHashMap<>();

        DecompileConfigurer configurer = decompiler -> {
            decompiler.toggleCCode(true);
            decompiler.toggleSyntaxTree(false);
            decompiler.setSimplificationStyle("decompile");
            DecompileOptions opts = new DecompileOptions();
            opts.grabFromProgram(currentProgram);
            decompiler.setOptions(opts);
        };

        DecompilerCallback<DecompOut> callback = new DecompilerCallback<>(currentProgram, configurer) {
            @Override
            public DecompOut process(DecompileResults res, TaskMonitor tMonitor) throws Exception {
                Function f = res.getFunction();
                DecompOut out = new DecompOut();
                out.addr = "0x" + f.getEntryPoint().toString();
                out.name = f.getName();
                out.ns = f.getParentNamespace().getName(true);
                out.sig = f.getSignature().getPrototypeString();
                DecompiledFunction df = res.getDecompiledFunction();
                out.code = (df != null && df.getC() != null) ? df.getC() : ("// DECOMPILATION FAILED: " + res.getErrorMessage());

                // Collect callees and data references
                Set<String> callees = new LinkedHashSet<>();
                Set<String> dataRefs = new LinkedHashSet<>();
                ReferenceManager rm = currentProgram.getReferenceManager();
                InstructionIterator iit = currentProgram.getListing().getInstructions(f.getBody(), true);
                while (iit.hasNext()) {
                    Instruction ins = iit.next();
                    for (Reference ref : rm.getReferencesFrom(ins.getAddress())) {
                        Address to = ref.getToAddress();
                        if (ref.getReferenceType().isCall()) {
                            Function target = currentProgram.getFunctionManager().getFunctionAt(to);
                            if (target != null) {
                                callees.add("0x" + to.toString() + ":" + target.getParentNamespace().getName(true) + "::" + target.getName());
                            } else {
                                callees.add("0x" + to.toString());
                            }
                        } else if (ref.getReferenceType().isData()) {
                            Symbol s = currentProgram.getSymbolTable().getPrimarySymbol(to);
                            if (s != null) {
                                dataRefs.add("0x" + to.toString() + ":" + s.getName());
                            }
                        }
                    }
                }
                out.callees = new ArrayList<>(callees);
                out.dataRefs = new ArrayList<>(dataRefs);

                int c = counter.incrementAndGet();
                if (c % 500 == 0 || c == total) {
                    println("Decompiled " + c + " / " + total);
                }
                return out;
            }
        };

        ParallelDecompiler.decompileFunctions(callback, currentProgram, allFuncs.iterator(), item -> {
            if (item != null) {
                resultsMap.put(item.addr, item);
            }
        }, monitor);
        callback.dispose();

        // 4. Write per-function files and index.jsonl
        List<String> sortedAddrs = new ArrayList<>(resultsMap.keySet());
        Collections.sort(sortedAddrs);

        try (PrintWriter idxPw = new PrintWriter(new OutputStreamWriter(
                new FileOutputStream(new File(outDir, "index.jsonl")), StandardCharsets.UTF_8))) {
            for (String addr : sortedAddrs) {
                DecompOut d = resultsMap.get(addr);
                String fname = addr.substring(2) + ".c";
                try (PrintWriter fw = new PrintWriter(new OutputStreamWriter(
                        new FileOutputStream(new File(funcsDir, fname)), StandardCharsets.UTF_8))) {
                    fw.println("// Address: " + d.addr);
                    fw.println("// Namespace: " + d.ns);
                    fw.println("// Name: " + d.name);
                    fw.println("// Signature: " + d.sig);
                    fw.println();
                    fw.println(d.code);
                }
                StringBuilder sb = new StringBuilder();
                sb.append("{\"addr\":").append(escapeJson(d.addr));
                sb.append(",\"ns\":").append(escapeJson(d.ns));
                sb.append(",\"name\":").append(escapeJson(d.name));
                sb.append(",\"sig\":").append(escapeJson(d.sig));
                sb.append(",\"file\":").append(escapeJson("funcs/" + fname));
                sb.append(",\"callees\":[");
                for (int i = 0; i < d.callees.size(); i++) {
                    if (i > 0) sb.append(",");
                    sb.append(escapeJson(d.callees.get(i)));
                }
                sb.append("],\"dataRefs\":[");
                for (int i = 0; i < d.dataRefs.size(); i++) {
                    if (i > 0) sb.append(",");
                    sb.append(escapeJson(d.dataRefs.get(i)));
                }
                sb.append("]}");
                idxPw.println(sb.toString());
            }
        }
        println("ExportDock: DONE! Exported " + sortedAddrs.size() + " functions.");
    }
}
