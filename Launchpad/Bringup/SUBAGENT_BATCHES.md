# Subagent Reconstruction Batches & Prompt Templates

All 95 decompiled Launchpad classes were reconstructed in parallel across 9 specialized subagent batches (plus the standalone Host layer in the coordinator), each reading pre-lifted Ghidra dossiers from `Bringup/prelifted/<Class>.txt` and verifying zero compiler errors with `clang -fobjc-arc -fsyntax-only`.

## Common Rules Sent to Every Subagent
1. Extract and faithfully reconstruct EVERY SINGLE METHOD from the pre-lifted Ghidra decompiled files — do NOT approximate, omit methods, or invent simplified replacements.
2. Preserve exact SQL queries, schemas, triggers, migrations, constants, CoreAnimation filters/curves, timers, notifications, and edge cases (cross-checking `Dock_x86_64` raw bytes / `decompiled/funcs/<hex>.c` for any non-inlined nested block or constant).
3. Do NOT edit shared headers or `DockHelpers.h/.m` during parallel execution; define file-local helpers as `static`.
4. Resolve private Apple SPIs (`_LSBinding*`, `_LSGetVersionFromString`, `ISCreateCGImageFromBindingWithSizeScaleAndOptions`, `CARender*`, `CGS*`, `DMFApplicationPolicyMonitor`, `DiskArbitration`, `CAFilter`, `CABackdropLayer`) dynamically via `dlsym`/`dlopen`/`NSClassFromString` with public fallbacks so linking requires only public macOS frameworks.
5. Compile-check every `.m` file with `clang -fobjc-arc -fsyntax-only -Wall` until exit code 0 with zero errors.

---

## Batch Roster & Key Findings

### Batch 1 — LP Storage & Core Model (10 classes)
- **Classes**: `LPDatabaseException`, `LPCompletionBlock`, `LPStorageTransaction`, `LPStorageStatementCache`, `LPStorage`, `LPItem`, `LPPlaceholder`, `LPGroup`, `LPPage`, `LPRoot`
- **Notes**: Exact verbatim SQLite schema/triggers/indices and v4->v13 migrations; `LPAppStorageDatabaseResetdNotification` exact spelling preserved; `LPItemContainer` and `LPItemProgress` protocol conformances attached via categories on `LPGroup`.

### Batch 2 — LP AppManager & Scanner (9 classes)
- **Classes**: `LPAppNSCacheDelegate`, `LPRunnable`, `LPApp`, `LPDownloadingApp`, `LPAppTreeNode`, `LPAppTreeApp`, `LPAppTree`, `LPAppSource`, `LPAppManager`
- **Notes**: 6 macOS app source locations (`read only system`, `system`, `cryptexes`, `user`, `shared user`, `internal`); `FSEventStream` debounced watchers; 5 Apple legacy path migrations (`iCal`->`Calendar`, etc.); exact 9-entry `DASProductStatus` table `{7,1,2,4,6,5,7,3,8}`; `LSVersionNumber` SPI (fixed `_LSGetVersionFromString` to arm64 struct-by-value return); exact Dock notification names (`kLPAppManagerRunnableAdded`, `kLPAppManagerRunnableDeleted`, etc.).

### Batch 3 — LP Layout & Connection (9 classes)
- **Classes**: `_LPLayoutRule`, `_LPLayoutMatchRule`, `_LPLayoutPrefixRule`, `_LPLayoutContainsRule`, `_LPGroupPromise`, `LPLayoutExcludeList`, `LPLayoutIncludeAsGameList`, `LPLayout`, `LPSpringboardConnection`
- **Notes**: Exact `LaunchPadLayout.plist` rule evaluation, curation, `CFStringCompareWithOptions` flags `0x61`, page/group overflow merging; caught that `FUN_100008a10` returns the resource `NSBundle`; `LPLayoutItem` protocol conformance attached to `LPRunnable` and `LPDownloadingApp`.

### Batch 4 — EC Events & Caches (14 classes)
- **Classes**: `ECEvent`, `ECEventObserver`, `ECDragManagerEvent`, `ECModalEventCapture`, `ECModalEventCaptureDelegate`, `ECModalEventController`, `ECModalEventControllerHandler`, `ECMultiScaleImageCache`, `ECSizedIconImageCache`, `ECSizedIconImageCacheEntry`, `ECSizedIconImageCacheRenderObject`, `ECScreenTimeController`, `ECLimitQueue`, `ECAXObserverStoreWrapper`
- **Notes**: Exact `ECEvent` gesture/momentum/behavior lookup tables (`{1,2,0,4,0,0,0,8}`, `{4,0,1,2}`, `{2,0,2,2,3,2,2,4,4,5}`) and fixed-point scroll delta (`1.52587890625e-05`); 3.0pt mouse hysteresis; Extended Display P3 icon rendering with `CGImageRef` fallback; dynamic `DeviceManagement.framework` ScreenTime loading.

### Batch 5 — EC Pager & UI Layers (16 classes)
- **Classes**: `ECPage`, `ECPager`, `ECPagerLayer`, `ECPagerControlLayer`, `ECPagerIndicatorLayer`, `ECGridLayer`, `ECImageGridLayer`, `ECFlagLayer`, `ECProgressLayer`, `ECTextLayer`, `ECShadowTextLayer`, `ECTextInputLayer`, `ECStatusLabelDescription`, `ECStatusLabelLayer`, `ECAlertPanel`, `_ECAlertPanelBackgroundLayer`
- **Notes**: Exact page-turn cubic bezier `(0, 0, 0.35841, 1.0019)`; exact badge red sRGB `(1.0, 0.2314, 0.1882, 0.92)` with `-1pt` optical offset for `"1"`; in-process `ECTextInputLayer` keyboard editor + `ECAlertPanel` dark vibrancy card decoupled from DockHelper XPC.

### Batch 6 — ECSB Items & ItemLayers (15 classes)
- **Classes**: `ECSBEnvironment`, `ECSBItem`, `ECSBContainerItem`, `ECSBSpringboardItem`, `ECSBPageItem`, `ECSBGroupItem`, `ECSBPlaceholderItem`, `ECSBPlaceholderPageItem`, `ECSBPlaceholderGroupItem`, `ECSBOverflowItem`, `ECSBLabelLayer`, `ECSBProgressLabelLayer`, `ECSBItemLayer`, `ECSBGroupItemLayer`, `ECSBPlaceholderItemLayer`
- **Notes**: Exact jiggle keyframes (`±0.03525565085` rad, `0.25s`, `frameInterval=0.05`); `CTFontDescriptorCreateForUIType` with `kNumberSpacingType=6` monospaced numbers; 3×3 `ECImageGridLayer` folder thumbnail; `ecsb_closebox` / `ecsb_closebox_pressed`; `kCAFilterColorMonochrome` progress filter.

### Batch 7 — ECSB Pager, Group & Springboard (9 classes)
- **Classes**: `ECSBGridLayer`, `ECSBLayer`, `ECSBGroupLayer`, `ECSBPage`, `ECSBGroupPage`, `ECSBPager`, `ECSBGroupPager`, `ECSBGroup`, `ECSBSpringboard`
- **Notes**: Exact `ECSBGroupLayer` 36pt continuous-corner `CABackdropLayer` + Gaussian blur 30 + saturate 1.8 + 3×3 Lanczos mini-grid zoom animation; `ECSBLayer` notch offset (`gDockBar.display.notchBounds`) and 250×25 search bar layout; 150ms debounced KVO search timer; `ECSBPager` overflow cascading.

### Batch 8 — ECSB Event & Drag State Machine (8 classes)
- **Classes**: `ECSBEventHandler`, `ECSBDragState`, `ECSBBeginningDragState`, `ECSBMoveItemDragState`, `ECSBOpenGroupDragState`, `ECSBCloseGroupDragState`, `ECSBChangePageDragState`, `ECSBDragCapture`
- **Notes**: Complete 5-state drag-and-drop machine; 1.0s long-press jiggle timer; 700ms/750ms edge page-flip timers; 0.75 velocity gating; folder create/open/dissolve animations; spring-loaded flash animation (`0.11s`/`0.55s`, repeat 2).

### Batch 9 — Top-Level Springboard & LPSpringboard (5 classes)
- **Classes**: `SBGamePage`, `SBSearchPage`, `SpringboardDragCacheItem`, `Springboard`, `LPSpringboard`
- **Notes**: Exact enter/exit animations (`1.05` enter scale, `0.95` background scale); camelCase/acronym localized word search scorer; 60Hz fluid pinch spring physics (`vel = 2*(target - vis) + vel*0.695`, rebound `0.8`/`0.85`); standalone CoreImage blurred wallpaper + `NSWorkspace` app launch + `NSFileManager trashItemAtURL:` uninstall.

### Coordinator — Standalone macOS Host Layer
- **Files**: `WAWindow.m`, `WALayerKitWindow.m`, `LPSystemTriggers.h/.m`, `LPStandaloneAppDelegate.h/.m`, `main.m`, `DockHelpers.h/.m`
- **Notes**: Borderless all-Spaces `NSWindow` at `kCGDockWindowLevel - 1` (`19`) so Dock sits on top; synchronized menu bar cover strip at `kCGMainMenuWindowLevel + 1` + `AutoHideMenuBar` so menu bar is never visible; `LPStandaloneDockBar` + `LPStandaloneDisplay` for real Dock size & MacBook notch accommodation; `MultitouchSupport.framework` 4/5-finger fluid pinch driver; Hot Corners (`wvous-*-corner == 11` + custom); F4/Launchpad key capture; `flock` single-instance lock.
