/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

#ifdef __cplusplus
extern "C" {
#endif

// ---- Global variables (from Dock __DATA) ----
extern id gDockGlobals;
extern BOOL gRightToLeft;
extern BOOL gValidateSpringboardData;
extern BOOL gSpringboardReverseScrollGesture;
extern BOOL gEyeCandyShowBorders;
extern BOOL gShowDeleteBadges;
extern NSUInteger gSpringboardColumns;
extern NSUInteger gSpringboardRows;
extern id gGestures;
extern id gDisplays;
extern id gDockBar;
extern id gNotificationCenterBadges;
extern id gNotificationCenter;
extern id gDragController;
extern id gProcessUIModeManager;
extern id gSpaces;
extern id gExpose;
extern __weak Springboard *gActiveSpringboard;

// ---- Shared Dock / EyeCandy / Launchpad C Helpers ----
BOOL ECDisableActionsBegin(void);
void ECDisableActionsEnd(BOOL changed);

os_log_t LPLogSpringboard(void);
os_log_t LPLogAppManager(void);

BOOL LPIsSpotlightPlusEnabled(void);
void LPInitSpringboardGlobals(void);

// Preferences (reads com.apple.dock / app defaults)
id LPDockPrefObject(NSString *key, Class expectedClass);
BOOL LPDockPrefBool(NSString *key, BOOL defaultValue);
float LPDockPrefFloat(NSString *key, float defaultValue);
int LPDockPrefInt(NSString *key, int defaultValue);

// SQLite helpers (from LPStorage)
int LPBindNSString(sqlite3_stmt *stmt, int index, NSString *str);
int LPBindObject(sqlite3_stmt *stmt, int index, id obj);

// Misc utilities
NSString *LPCreateUUIDString(void);
NSString *LPInternString(NSString *str);
id LPDictObjectOfClass(NSDictionary *dict, id key, Class cls);
NSString *LPXPCStringForKey(xpc_object_t dict, const char *key);
BOOL LPPathIsFinderAlias(const char *path);
float LPDisplayScaleFactor(CGDirectDisplayID display);
double ECGetAnimationDuration(void);
void ECSetAnimationDuration(double duration);

// Resource & localization helpers (loads from main bundle Resources copied from Dock.app)
NSString *ECLocalizedString(NSString *key);
NSString *ECAccessibilityString(NSString *key);
CGImageRef ECLoadBundleImage(NSString *name, float scaleFactor) CF_RETURNS_RETAINED;
CGImageRef ECLoadBundleImageNamed(NSString *name) CF_RETURNS_RETAINED;

// CoreAnimation private API declarations (available at runtime in QuartzCore)
@interface CAFilter : NSObject
+ (instancetype)filterWithType:(NSString *)type;
- (void)setValue:(id)value forKey:(NSString *)key;
@end

extern NSString * const kCAFilterGaussianBlur;
extern NSString * const kCAFilterColorSaturate;
extern NSString * const kCAFilterColorMatrix;
extern NSString * const kCAFilterColorAdd;
extern NSString * const kCAFilterPlusL;
extern NSString * const kCAFilterPlusD;
extern NSString * const kCAFilterMultiplyColor;
extern NSString * const kCAFilterVibrantDark;
extern NSString * const kCAFilterVibrantLight;

// Notification names used across LP / Springboard
extern NSString * const LPAppDockPluginChangedNotification;
extern NSString * const LPAppManagerAppAddedNotification;
extern NSString * const LPAppManagerAppRemovedNotification;
extern NSString * const LPAppManagerAppStorePurchaseStartedNotification;
extern NSString * const LPAppManagerAppStorePurchaseDoneNotification;
extern NSString * const LPAppManagerAppStoreLoginRequestedNotification;
extern NSString * const LPAppManagerInvalidatedNotification;

// Categories extracted from Dock
@interface CALayer (ECModalEventDelegate)
@property (nonatomic, assign) id eventDelegate;
- (id)imageFromLayerWithScaleFactor:(double)scaleFactor;
- (void)setMaterialControl:(NSUInteger)control appearance:(NSUInteger)appearance;
- (void)setMaterialBorderControl:(NSUInteger)control appearance:(NSUInteger)appearance;
- (void)setImageMaterialControl:(NSUInteger)control appearance:(NSUInteger)appearance;
@end

@interface CATextLayer (ECMaterial)
- (void)setMaterialControl:(NSUInteger)control appearance:(NSUInteger)appearance;
@end

@interface NSMutableArray (LPLayoutArrayExtension)
- (void)insertObject:(id)obj afterObjectIdenticalTo:(id)existing;
@end

@interface NSArray (ECDirectoryArrayExtensions)
- (NSIndexSet *)indexesOfArray:(NSArray *)other;
@end

// Standalone Host bridge hooks (implemented in Host/)
@interface LPStandaloneDockGlobals : NSObject
@property (nonatomic, assign) BOOL inAcceleratedTwoUp;
@property (nonatomic, assign) BOOL reorderingTilesInFullscreen;
@property (nonatomic, assign) BOOL fullScreen;
@property (nonatomic, assign) BOOL slowMotionAllowed;
@property (nonatomic, assign) BOOL springboardIsCapturingEvents;
@property (nonatomic, assign) BOOL springboardHackToIgnoreNextKeyUp;
@property (nonatomic, assign) BOOL exposeIsCapturingEvents;
@property (nonatomic, assign) BOOL systemGesturesEnabled;
@property (nonatomic, assign) BOOL useWallpaperTinting;
@property (nonatomic, assign) uint32_t dockConnection;
+ (instancetype)shared;
@end

@interface LPStandaloneGestures : NSObject
- (void)addHandler:(id)handler forGesture:(NSInteger)gesture;
- (void)removeHandler:(id)handler forGesture:(NSInteger)gesture;
- (BOOL)isFluidGesturing;
@end

@interface LPStandaloneSpaces : NSObject
- (BOOL)anySwitchingOccurring;
@end

@interface LPStandaloneProcessUIModeManager : NSObject
- (BOOL)processSwitchEnabled;
@end

@interface LPStandaloneDisplay : NSObject
- (unsigned int)identifier;
- (CGRect)notchBounds;
@end

@interface LPStandaloneDockVisibilityController : NSObject
- (void)setOverrideShowType:(NSInteger)type;
- (void)removeOverrideShowType:(NSInteger)type;
- (void)forceDockHiddenWithReason:(NSString *)reason;
- (void)removeForceDockHiddenWithReason:(NSString *)reason;
@end

@interface LPStandaloneDockBar : NSObject
+ (instancetype)shared;
- (float)tileSize;
- (float)distanceTop;
- (float)distanceBottom;
- (long long)barOrientation; // 0 = bottom, 1 = left, 2 = right
- (CGRect)inBarRect;
- (id)window;
- (LPStandaloneDisplay *)display;
- (LPStandaloneDockVisibilityController *)visibilityController;
@end

#ifdef __cplusplus
}
#endif
