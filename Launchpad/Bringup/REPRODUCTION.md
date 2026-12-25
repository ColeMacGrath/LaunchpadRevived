# Launchpad Static Decompilation & Bringup Guide

This directory contains every script, metadata dump, pre-lifted Ghidra dossier, subagent prompt/note, and reproduction step used to extract Apple's real macOS Launchpad implementation from `Launchpad/Bringup/originals/Dock.app/Contents/MacOS/Dock` (macOS 26.0 beta 3) and rebuild it as a standalone macOS `.app` (`com.mac.launchpad`) in `Launchpad/Launchpad.xcodeproj` without disabling SIP or replacing the system Dock.

---

## 1. Prerequisites
- **Ghidra 12.1.2** installed at `/Applications/ghidra_12.1.2_PUBLIC`
- **OpenJDK 21** (e.g. Homebrew `/opt/homebrew/opt/openjdk@21`)
- **Xcode** (tested on Xcode 27.3 / macOS 27.3.1 arm64)
- **Python 3** (standard library only; no third-party pip packages required)
- Source binary: `originals/Dock.app/Contents/MacOS/Dock` (universal `x86_64` + `arm64e`)
- App shell metadata: `originals/Launchpad.app` (`Info.plist`, `InfoPlist.loctable`) + `originals/AppIcon.icns`

### Obtaining `Dock.app` and `Launchpad.app`
You can download and extract `Dock.app` from macOS 26.0 beta 4 ([ipsw](https://updates.cdn-apple.com/2025SummerSeed/fullrestores/082-89871/D95E6C0D-147C-4F0D-878B-A4534D9B4763/UniversalMac_26.0_25A5316i_Restore.ipsw), [decryption key](https://theapplewiki.com/wiki/Keys:CheerSeed_25A5316i_(Mac15,12))) and `Launchpad.app` from macOS 26.0 beta 3 ([ipsw](https://updates.cdn-apple.com/2025SummerSeed/fullrestores/082-72248/F32F08F8-FC66-4D24-847B-F03C6CF7C410/UniversalMac_26.0_25A5306g_Restore.ipsw), [decryption key](https://theapplewiki.com/wiki/Keys:CheerSeed_25A5306g_(iMac21,2))) yourself:

```bash
aea decrypt -i ~/Downloads/UniversalMac_26.0_25A5316i_Restore/044-44752-107.dmg.aea -o ~/Downloads/UniversalMac_26.0_25A5316i_Restore/044-44752-107.dmg -key-value 'base64:6AgFrh6bxZ4tKfIKnDwvT1aXLbgRivDiLDmw/AF9vfU='
aea decrypt -i ~/Downloads/UniversalMac_26.0_25A5306g_Restore/044-44752-094.dmg.aea -o ~/Downloads/UniversalMac_26.0_25A5306g_Restore/044-44752-094.dmg -key-value 'base64:SwvusTPGzVJX9bJa6t5EWTpmLHFnAfC8Zft3VUpPKGY='
```

You can compare the shasum of your own extraction with what's in `Launchpad/Bringup/originals/`, which matches, or place your own `.app` bundles there.

---

## 2. Step-by-Step Static Decompilation Pipeline

### Step 2.1: Thin the `x86_64` slice
`x86_64` is preferred for Ghidra decompilation because it has no ARM64e Pointer Authentication (`PAC`/`AUT`/`BLRAA`) instructions, no `__objc_stubs` relative trampolines, and direct ObjC method pointers while having identical ObjC class/method/ivar counts (27,737 name entries) to `arm64e`. The reconstructed Objective-C source compiles cleanly as universal `arm64` + `x86_64`.

```bash
WORK=/tmp/launchpad_bringup
mkdir -p "$WORK/ghidra_proj"
lipo -thin x86_64 Launchpad/Bringup/originals/Dock.app/Contents/MacOS/Dock -output "$WORK/Dock_x86_64"
```

### Step 2.2: Run Ghidra 12.1.2 Headless Analysis
> **Note**: Ghidra's `ProjectLocator` rejects any project path containing a dot-prefixed directory (like `.gemini`), so keep the temporary Ghidra project in `/tmp/ghidra_dock_proj`.

```bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@21
export PATH="$JAVA_HOME/bin:$PATH"

# Full auto-analysis (~2.5 minutes on Apple Silicon; fixes up all 53,916 DYLD_CHAINED_PTR_64_OFFSET pointers)
/Applications/ghidra_12.1.2_PUBLIC/support/analyzeHeadless \
    /tmp/ghidra_dock_proj DockProject \
    -import "$WORK/Dock_x86_64" \
    -overwrite -max-cpu 8
```

### Step 2.3: Parallel Decompile ALL 20,471 Functions in `Dock`
Uses `scripts/ExportDock.java` (`ghidra.app.decompiler.parallel.ParallelDecompiler`, ~1m45s across 8 cores) to export every non-thunk function, `index.jsonl` (callees + dataRefs), `cfstrings.tsv`, `strings.tsv`, and `symbols.tsv`.

```bash
/Applications/ghidra_12.1.2_PUBLIC/support/analyzeHeadless \
    /tmp/ghidra_dock_proj DockProject \
    -process Dock_x86_64 -noanalysis \
    -scriptPath "$(pwd)/Launchpad/Bringup/scripts" \
    -postScript ExportDock.java "$WORK/decompiled" \
    -max-cpu 8
```

### Step 2.4: Parse 100% Decoded Mach-O ObjC Metadata (Chained Fixups)
> **Important catch**: Apple's `otool -ov` on macOS 27 fails to decode some `DYLD_CHAINED_PTR_64_OFFSET` pointers in `__DATA` ivar tables, printing `0x0` / bogus external symbol names. `scripts/dump_macho_objc.py` reads the Mach-O binary directly and decodes chained rebase pointers (`(val & 0xFFFFFFFFF) + 0x100000000`), recovering 100% of all 397 classes, ivar names, offsets, type encodings, properties, protocols, methods, and 5 categories.

```bash
python3 Launchpad/Bringup/scripts/dump_macho_objc.py "$WORK/Dock_x86_64" "$WORK/objc_clean"
```
Output is saved in `metadata/classes.json` and `metadata/categories.json`.

### Step 2.5: Extract Launchpad Dependency Closure & Pre-Lift Dossiers
```bash
python3 Launchpad/Bringup/scripts/extract_launchpad_graph.py "$WORK"
python3 Launchpad/Bringup/scripts/generate_project_scaffold.py "$WORK" /tmp/scaffold_out
```
This produces the exact closed set of **97 Launchpad classes** (`LP*`/`_LP*`, `ECSB*`, `SB*`/`Springboard*`, and required `EC*`/`_EC*`/`WA*` classes) in `prelifted/*.txt` with:
- All CFStrings (`&cf_*`) replaced inline with `@"..."`
- All `__TEXT.__const` IEEE-754 float/double literals annotated inline (`/* d=0.35 */`)
- All ivar offset accesses (`param_1 + 0xNN`) annotated with superclass-resolved ivar names
- All Dock global addresses (`DAT_10048b...`) renamed to clean C symbols
- Every nested ObjC block (`FUN_100...`) referenced inside a class automatically appended below the class

---

## 3. Recovered Dock Global & Helper Maps

### Dock `__DATA` Globals Referenced by Launchpad
| Address | Symbol | Type / Meaning |
|---|---|---|
| `0x10048b358` | `gDockGlobals` | `DockGlobals *` |
| `0x10048b348` | `gRightToLeft` | `BOOL` |
| `0x10048b34a` | `gValidateSpringboardData` | `BOOL` |
| `0x10048b34b` | `gSpringboardReverseScrollGesture` | `BOOL` (pref `springboard-reverse-scroll-gesture`, default `YES`) |
| `0x10048b34c` | `gEyeCandyShowBorders` | `BOOL` (pref `eyecandy-show-borders`, default `NO`) |
| `0x10048b34d` | `gShowDeleteBadges` | `BOOL` (default `YES`) |
| `0x10048ba60` | `gSpringboardColumns` | `NSUInteger` (pref `springboard-columns`, default `7`, clamped `2..100`) |
| `0x10048ba68` | `gSpringboardRows` | `NSUInteger` (pref `springboard-rows`, default `5`, clamped `2..100`) |
| `0x10048b278` | `gGestures` | `DOCKGestures *` |
| `0x10048b280` | `gDisplays` | `Displays *` |
| `0x10048b290` | `gDockBar` | `DockBar *` (provides `tileSize`, `distanceTop`, `distanceBottom`, `barOrientation`, `display.notchBounds`, `visibilityController`) |
| `0x10048b298` | `gNotificationCenterBadges` | `DockNotificationCenterBadgeConnection *` |
| `0x10048b2a0` | `gNotificationCenter` | `DockNotificationCenterConnection *` |
| `0x10048b2b8` | `gDragController` | `DragController *` |
| `0x10048b2d0` | `gProcessUIModeManager` | `ProcessUIModeManager *` |
| `0x10048b2d8` | `gSpaces` | `Spaces *` |
| `0x10048b2e8` | `gExpose` | `WVExpose *` |
| `0x10048b310` | `gActiveSpringboard` | `__weak Springboard *` |

### Key Shared C Helpers
- `FUN_100006c1d` -> `ECDisableActionsBegin()`
- `FUN_100118eeb` -> `LPLogSpringboard()` (`os_log_t`)
- `FUN_100008a10` -> Dock resource `NSBundle` (`[NSBundle mainBundle]` in standalone app)
- `FUN_1002d1ab5` -> `LPIsSpotlightPlusEnabled()` (forced `NO` in standalone so real Launchpad always runs)
- `FUN_1000db118` / `FUN_1000db7b9` -> `LPBindNSString` / `LPBindObject` (SQLite parameter binding)
- `FUN_100013886` -> `LPCreateUUIDString()`
- `FUN_1000062db` / `FUN_100006333` / `FUN_100006392` / `FUN_1000060ec` -> `com.apple.dock` preference readers
- `FUN_100118f39` -> `LPPathIsFinderAlias()` (`getxattr` `"com.apple.FinderInfo"` FourCCs `'fapa'`, `'adrp'`, `'addp'`, `'acdp'`)
- `FUN_1000e8f39` -> `LPInternString()` (thread-safe `NSMutableSet` string interning)
- `FUN_10014c616` + `FUN_10007c70a` -> `_ECMaterialColor(control, appearance, &filter)`:
  - `appearance == 1` (`plusD`): `{0.2980392, 0.5019608, 0.7764706, 0.9098039}` sRGB, alpha `1.0`
  - `appearance != 1` (`plusL`): `{0.8980392, 0.4862745, 0.2549020, 0.1372549}` sRGB, alpha `1.0`

---

## 4. Critical Decoupling & ABI Notes
1. **ARM64 Struct-Return ABI (`_LSGetVersionFromString`)**:
   On `x86_64`, returning 32-byte `LSVersionNumber` passes the hidden `sret` pointer in `RDI` (looking like `void fn(LSVersionNumber *out, CFStringRef str)` in Ghidra). On `arm64`, `sret` is passed in **`X8`**, so the function pointer MUST be typed `LPVersionNumber (*)(CFStringRef)`. Calling it with a `void (*)(LPVersionNumber *, CFStringRef)` prototype causes `SIGBUS` on Apple Silicon!
2. **Dock On Top + Menu Bar Hidden + Live Dock & Notch Sizing**:
   - `WALayerKitWindow` sets its main fullscreen `NSWindow` to `kCGDockWindowLevel - 1` (`19`), strictly **below** macOS Dock (`20`) so the real Dock stays visible and interactive on top of Launchpad, and above all normal/floating app windows.
   - To hide the Menu Bar (`24`) without hiding the Dock (`NSApplicationPresentationHideMenuBar` alone throws an `NSInvalidArgumentException` without `HideDock`), `WALayerKitWindow` uses `NSApplicationPresentationAutoHideMenuBar` + `[NSMenu setMenuBarVisible:NO]` paired with a synchronized `menuBarHeight`-tall top cover window at `kCGMainMenuWindowLevel + 1` showing the matching top slice of the blurred wallpaper.
   - `LPStandaloneDockBar` (assigned to `gDockBar`) reports the real live Dock orientation (`com.apple.dock` `orientation`), live thickness (`NSScreen.frame` vs `visibleFrame`), and MacBook notch height (`NSScreen.safeAreaInsets.top`) via `display.notchBounds`, so `Springboard::layout`, `ECSBLayer::layout`, and `ECSBPager::showGroupForItemLayer:` accommodate the Dock and notch with Apple's exact original formulas.
   - `LPStandaloneAppDelegate._screenParamsChanged:` compares actual `CGDisplayBounds` and display ID before forwarding `displayChanged` so toggling Menu Bar / Dock presentation options does not falsely dismiss Launchpad or close an open folder.
3. **Standalone SQLite Database**:
   Stored independently at `~/Library/Application Support/LaunchpadRevived/db` (never touching Apple Dock's protected database).
4. **CoreImage Wallpaper Blur**:
   `Springboard.m` pre-filters the live desktop wallpaper via hardware-accelerated `CIContext` with Dock's exact chain (`CIGaussianBlur(30)` + `CIColorControls(saturation=1.8)` + `CIColorMatrix(RGB*0.55 + 0.05292)`) and caches by `(wallpaperURL, displaySize)`.
5. **5-Finger Pinch, Hot Corners, F4 Key**:
   `LPSystemTriggers.m` dynamically loads `MultitouchSupport.framework` (`MTDeviceCreateList`, `MTRegisterContactFrameCallback`) and drives `LPSpringboard`'s exact `fluidGestureStart:` / `fluidGestureProgress:` / `fluidGestureEnd:` (`gesture=6` show, `gesture=5` hide), monitors global mouse for macOS `wvous-*-corner == 11` + custom corners, and monitors keycode `131` (Launchpad key).
6. **In-Process `ECTextInputLayer` & `ECAlertPanel`**:
   Preserves exact Dock layer geometry/assets (`ectl_search_*`) while rendering text editing and delete confirmation alerts in-process (no dependency on Dock's private out-of-process `DockHelper` XPC service).
7. **Xcode Resource Gotchas**:
   - Set `COMBINE_HIDPI_IMAGES = NO` so Xcode does not merge `.png` + `@2x.png` into `.tiff` (which `ECMultiScaleImageCache` expects as PNGs).
   - Convert Dock's binary plist `.strings` files to UTF-8 text so Xcode's `CopyStringsFile` succeeds.
   - Copy `InfoPlist.loctable` (and generate matching `InfoPlist.strings`) from `Launchpad/Bringup/originals/Launchpad.app` (NOT `Dock.app`) with `LSHasLocalizedDisplayName = YES` so the app is visibly named **"Launchpad"** (localized) in every locale.

---

## 5. Building & Automated Testing

### Build via Xcode CLI (or open `Launchpad/Launchpad.xcodeproj` in Xcode and press Cmd+R)
```bash
cd Launchpad
xcodebuild -project Launchpad.xcodeproj -target Launchpad -configuration Release build
```
The project is configured with `PRODUCT_BUNDLE_IDENTIFIER = com.mac.launchpad`, `CODE_SIGN_IDENTITY = "-"`, `CODE_SIGN_STYLE = Manual`, `ENABLE_APP_SANDBOX = NO` (ad-hoc signed universal `arm64` + `x86_64`).

### Run Automated 10-Point Live Interaction Suite
```bash
/path/to/Launchpad.app/Contents/MacOS/Launchpad --test-interactions
```

### Render Visual Verification Snapshots
```bash
/path/to/Launchpad.app/Contents/MacOS/Launchpad --verify-dump /tmp/lp_snapshots
```
