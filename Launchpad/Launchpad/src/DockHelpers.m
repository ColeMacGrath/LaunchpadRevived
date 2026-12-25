/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "DockHelpers.h"
#import "Springboard.h"
#import <objc/runtime.h>
#import <sys/xattr.h>
#import <ImageIO/ImageIO.h>

// Globals
id gDockGlobals = nil;
BOOL gRightToLeft = NO;
BOOL gValidateSpringboardData = NO;
BOOL gSpringboardReverseScrollGesture = YES;
BOOL gEyeCandyShowBorders = NO;
BOOL gShowDeleteBadges = YES;
NSUInteger gSpringboardColumns = 7;
NSUInteger gSpringboardRows = 5;
id gGestures = nil;
id gDisplays = nil;
id gDockBar = nil;
id gNotificationCenterBadges = nil;
id gNotificationCenter = nil;
id gDragController = nil;
id gProcessUIModeManager = nil;
id gSpaces = nil;
id gExpose = nil;
__weak Springboard *gActiveSpringboard = nil;

NSString * const LPAppDockPluginChangedNotification = @"LPAppDockPluginChangedNotification";
NSString * const LPAppManagerAppAddedNotification = @"LPAppManagerAppAddedNotification";
NSString * const LPAppManagerAppRemovedNotification = @"LPAppManagerAppRemovedNotification";
NSString * const LPAppManagerAppStorePurchaseStartedNotification = @"LPAppManagerAppStorePurchaseStartedNotification";
NSString * const LPAppManagerAppStorePurchaseDoneNotification = @"LPAppManagerAppStorePurchaseDoneNotification";
NSString * const LPAppManagerAppStoreLoginRequestedNotification = @"LPAppManagerAppStoreLoginRequestedNotification";
NSString * const LPAppManagerInvalidatedNotification = @"LPAppManagerInvalidatedNotification";

static double sAnimationDuration = 0.25;

BOOL ECDisableActionsBegin(void) {
    if (![CATransaction disableActions]) {
        [CATransaction setDisableActions:YES];
        return YES;
    }
    return NO;
}

void ECDisableActionsEnd(BOOL changed) {
    if (changed) {
        [CATransaction setDisableActions:NO];
    }
}

os_log_t LPLogSpringboard(void) {
    static os_log_t log = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        log = os_log_create("com.launchpad.revived", "springboard");
    });
    return log;
}

os_log_t LPLogAppManager(void) {
    static os_log_t log = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        log = os_log_create("com.launchpad.revived", "appmanager");
    });
    return log;
}

BOOL LPIsSpotlightPlusEnabled(void) {
    // Always disabled in standalone Launchpad so real Launchpad runs!
    return NO;
}

id LPDockPrefObject(NSString *key, Class expectedClass) {
    if (!key) return nil;
    id val = [[NSUserDefaults standardUserDefaults] objectForKey:key];
    if (!val) {
        CFPropertyListRef cfVal = CFPreferencesCopyAppValue((__bridge CFStringRef)key, CFSTR("com.apple.dock"));
        if (cfVal) {
            val = CFBridgingRelease(cfVal);
        }
    }
    if (val && expectedClass && ![val isKindOfClass:expectedClass]) {
        return nil;
    }
    return val;
}

BOOL LPDockPrefBool(NSString *key, BOOL defaultValue) {
    NSNumber *num = LPDockPrefObject(key, [NSNumber class]);
    return num ? [num boolValue] : defaultValue;
}

float LPDockPrefFloat(NSString *key, float defaultValue) {
    NSNumber *num = LPDockPrefObject(key, [NSNumber class]);
    return num ? [num floatValue] : defaultValue;
}

int LPDockPrefInt(NSString *key, int defaultValue) {
    NSNumber *num = LPDockPrefObject(key, [NSNumber class]);
    return num ? [num intValue] : defaultValue;
}

void LPInitSpringboardGlobals(void) {
    gEyeCandyShowBorders = LPDockPrefBool(@"eyecandy-show-borders", NO);
    gSpringboardReverseScrollGesture = LPDockPrefBool(@"springboard-reverse-scroll-gesture", YES);
    gShowDeleteBadges = YES;
    gRightToLeft = ([NSApp userInterfaceLayoutDirection] == NSUserInterfaceLayoutDirectionRightToLeft);

    int cols = LPDockPrefInt(@"springboard-columns", 7);
    if (cols < 2) cols = 2;
    if (cols > 100) cols = 100;
    gSpringboardColumns = (NSUInteger)cols;

    int rows = LPDockPrefInt(@"springboard-rows", 5);
    if (rows < 2) rows = 2;
    if (rows > 100) rows = 100;
    gSpringboardRows = (NSUInteger)rows;

    if (!gDockGlobals) gDockGlobals = [LPStandaloneDockGlobals shared];
    if (!gDockBar) gDockBar = [LPStandaloneDockBar shared];
    if (!gGestures) gGestures = [[LPStandaloneGestures alloc] init];
    if (!gSpaces) gSpaces = [[LPStandaloneSpaces alloc] init];
    if (!gProcessUIModeManager) gProcessUIModeManager = [[LPStandaloneProcessUIModeManager alloc] init];
}

int LPBindNSString(sqlite3_stmt *stmt, int index, NSString *str) {
    if (!str || str.length == 0) {
        return sqlite3_bind_text(stmt, index, "", 0, SQLITE_STATIC);
    }
    const char *utf8 = [str UTF8String];
    if (!utf8) return SQLITE_ERROR;
    return sqlite3_bind_text(stmt, index, utf8, (int)strlen(utf8), SQLITE_TRANSIENT);
}

int LPBindObject(sqlite3_stmt *stmt, int index, id obj) {
    if (!obj || [obj isKindOfClass:[NSNull class]]) {
        return sqlite3_bind_null(stmt, index);
    }
    if ([obj isKindOfClass:[NSString class]]) {
        return LPBindNSString(stmt, index, (NSString *)obj);
    }
    if ([obj isKindOfClass:[NSNumber class]]) {
        NSNumber *num = (NSNumber *)obj;
        const char *ot = [num objCType];
        if (ot && (ot[0] == 'f' || ot[0] == 'd')) {
            return sqlite3_bind_double(stmt, index, [num doubleValue]);
        }
        return sqlite3_bind_int64(stmt, index, [num longLongValue]);
    }
    if ([obj isKindOfClass:[NSData class]]) {
        NSData *data = (NSData *)obj;
        return sqlite3_bind_blob(stmt, index, data.bytes, (int)data.length, SQLITE_TRANSIENT);
    }
    if (CFGetTypeID((__bridge CFTypeRef)obj) == CFUUIDGetTypeID()) {
        CFStringRef s = CFUUIDCreateString(kCFAllocatorDefault, (__bridge CFUUIDRef)obj);
        int rc = LPBindNSString(stmt, index, (__bridge NSString *)s);
        if (s) CFRelease(s);
        return rc;
    }
    return SQLITE_OK;
}

NSString *LPCreateUUIDString(void) {
    uuid_t u;
    char buf[40];
    uuid_generate_random(u);
    uuid_unparse_upper(u, buf);
    return [[NSString alloc] initWithUTF8String:buf];
}

NSString *LPInternString(NSString *str) {
    if (!str) return nil;
    static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
    static NSMutableSet *pool = nil;
    pthread_mutex_lock(&lock);
    if (!pool) pool = [[NSMutableSet alloc] init];
    NSString *existing = [pool member:str];
    if (!existing) {
        [pool addObject:str];
        existing = str;
    }
    pthread_mutex_unlock(&lock);
    return existing;
}

id LPDictObjectOfClass(NSDictionary *dict, id key, Class cls) {
    id val = dict[key];
    if (val && [val isKindOfClass:cls]) return val;
    return nil;
}

NSString *LPXPCStringForKey(xpc_object_t dict, const char *key) {
    if (!dict || !key) return nil;
    const char *s = xpc_dictionary_get_string(dict, key);
    return s ? [NSString stringWithUTF8String:s] : nil;
}

BOOL LPPathIsFinderAlias(const char *path) {
    if (!path) return NO;
    uint32_t finderInfo[8] = {0};
    ssize_t len = getxattr(path, "com.apple.FinderInfo", finderInfo, sizeof(finderInfo), 0, XATTR_NOFOLLOW);
    if (len >= 8) {
        uint32_t type = OSSwapBigToHostInt32(finderInfo[0]);
        if (type == 'acdp' || type == 'addp' || type == 'adrp' || type == 'fapa') {
            return YES;
        }
    }
    return NO;
}

float LPDisplayScaleFactor(CGDirectDisplayID display) {
    for (NSScreen *screen in [NSScreen screens]) {
        NSNumber *num = screen.deviceDescription[@"NSScreenNumber"];
        if (num && [num unsignedIntValue] == display) {
            return (float)screen.backingScaleFactor;
        }
    }
    NSScreen *main = [NSScreen mainScreen];
    return main ? (float)main.backingScaleFactor : 2.0f;
}

double ECGetAnimationDuration(void) {
    return sAnimationDuration;
}

void ECSetAnimationDuration(double duration) {
    sAnimationDuration = duration;
}

NSString *ECLocalizedString(NSString *key) {
    if (!key) return @"";
    NSString *val = [[NSBundle mainBundle] localizedStringForKey:key value:key table:@"Localizable"];
    return val ?: key;
}

NSString *ECAccessibilityString(NSString *key) {
    if (!key) return @"";
    NSString *val = [[NSBundle mainBundle] localizedStringForKey:key value:key table:@"Accessibility"];
    return val ?: key;
}

CGImageRef ECLoadBundleImage(NSString *name, float scaleFactor) {
    if (!name) return NULL;
    NSBundle *bundle = [NSBundle mainBundle];
    NSString *path = nil;
    if (scaleFactor > 1.5f) {
        path = [bundle pathForResource:[name stringByAppendingString:@"@2x"] ofType:@"png"];
    }
    if (!path) {
        path = [bundle pathForResource:name ofType:@"png"];
    }
    if (!path) {
        path = [bundle pathForResource:name ofType:nil];
    }
    if (!path) return NULL;
    NSURL *url = [NSURL fileURLWithPath:path];
    CGImageSourceRef src = CGImageSourceCreateWithURL((__bridge CFURLRef)url, NULL);
    if (!src) return NULL;
    CGImageRef img = CGImageSourceCreateImageAtIndex(src, 0, NULL);
    CFRelease(src);
    return img;
}

CGImageRef ECLoadBundleImageNamed(NSString *name) {
    return ECLoadBundleImage(name, 2.0f);
}

// ---- Categories ----
static char kEventDelegateAssocKey;

@implementation CALayer (ECModalEventDelegate)

- (id)eventDelegate {
    return objc_getAssociatedObject(self, &kEventDelegateAssocKey);
}

- (void)setEventDelegate:(id)delegate {
    objc_setAssociatedObject(self, &kEventDelegateAssocKey, delegate, OBJC_ASSOCIATION_ASSIGN);
}

- (id)imageFromLayerWithScaleFactor:(double)scaleFactor {
    CGRect b = self.bounds;
    size_t w = (size_t)ceil(b.size.width * scaleFactor);
    size_t h = (size_t)ceil(b.size.height * scaleFactor);
    if (w == 0 || h == 0) return nil;
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = CGBitmapContextCreate(NULL, w, h, 8, w * 4, cs,
                                             kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Host);
    CGColorSpaceRelease(cs);
    if (!ctx) return nil;
    CGContextScaleCTM(ctx, scaleFactor, scaleFactor);
    [self renderInContext:ctx];
    CGImageRef img = CGBitmapContextCreateImage(ctx);
    CGContextRelease(ctx);
    return CFBridgingRelease(img);
}

static CGColorRef _ECMaterialColor(NSUInteger control, NSUInteger appearance, NSString **outFilter) {
    // Exact decompiled FUN_10014c616 + FUN_10007c70a tables from Dock_x86_64
    static const double kPlusDTable[4] = { 0.2980392156862745, 0.5019607843137255, 0.7764705882352941, 0.9098039215686274 };
    static const double kPlusLTable[4] = { 0.8980392156862745, 0.48627450980392156, 0.2549019607843137, 0.13725490196078433 };
    double gray = 0.0;
    if (appearance == 1) {
        if (outFilter) *outFilter = @"plusD";
        if (control < 4) gray = kPlusDTable[control];
    } else {
        if (outFilter) *outFilter = @"plusL";
        if (control < 4) gray = kPlusLTable[control];
    }
    CGFloat comps[4] = { (CGFloat)gray, (CGFloat)gray, (CGFloat)gray, 1.0 };
    CGColorSpaceRef cs = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGColorRef col = CGColorCreate(cs, comps);
    CGColorSpaceRelease(cs);
    return (CGColorRef)CFAutorelease(col);
}

- (void)setMaterialControl:(NSUInteger)control appearance:(NSUInteger)appearance {
    NSString *filter = nil;
    CGColorRef color = _ECMaterialColor(control, appearance, &filter);
    self.backgroundColor = color;
    self.compositingFilter = filter;
}

- (void)setMaterialBorderControl:(NSUInteger)control appearance:(NSUInteger)appearance {
    NSString *filter = nil;
    CGColorRef color = _ECMaterialColor(control, appearance, &filter);
    self.borderColor = color;
    self.compositingFilter = filter;
}

- (void)setImageMaterialControl:(NSUInteger)control appearance:(NSUInteger)appearance {
    NSString *filter = nil;
    CGColorRef color = _ECMaterialColor(control, appearance, &filter);
    self.compositingFilter = filter;
    Class filterCls = NSClassFromString(@"CAFilter");
    if (filterCls && color) {
        id f = [filterCls filterWithType:@"colorAdd"];
        [f setValue:(__bridge id)color forKey:@"inputColor"];
        self.filters = f ? @[f] : nil;
    }
}

@end

@implementation CATextLayer (ECMaterial)
- (void)setMaterialControl:(NSUInteger)control appearance:(NSUInteger)appearance {
    NSString *filter = nil;
    CGColorRef color = _ECMaterialColor(control, appearance, &filter);
    self.foregroundColor = color;
    self.compositingFilter = filter;
}
@end

@implementation NSMutableArray (LPLayoutArrayExtension)
- (void)insertObject:(id)obj afterObjectIdenticalTo:(id)existing {
    NSUInteger idx = [self indexOfObjectIdenticalTo:existing];
    if (idx == NSNotFound) {
        [self addObject:obj];
    } else {
        [self insertObject:obj atIndex:idx + 1];
    }
}
@end

@implementation NSArray (ECDirectoryArrayExtensions)
- (NSIndexSet *)indexesOfArray:(NSArray *)other {
    NSMutableIndexSet *set = [NSMutableIndexSet indexSet];
    for (id obj in other) {
        NSUInteger idx = [self indexOfObject:obj];
        if (idx != NSNotFound) [set addIndex:idx];
    }
    return set;
}
@end

// ---- Standalone Dock stubs ----
@implementation LPStandaloneDockGlobals
+ (instancetype)shared {
    static LPStandaloneDockGlobals *s = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        s = [[LPStandaloneDockGlobals alloc] init];
        s.slowMotionAllowed = YES;
        s.systemGesturesEnabled = YES;
        s.useWallpaperTinting = YES;
    });
    return s;
}
@end

@implementation LPStandaloneGestures {
    NSMutableDictionary *_handlers;
}
- (instancetype)init {
    if ((self = [super init])) {
        _handlers = [NSMutableDictionary dictionary];
    }
    return self;
}
- (void)addHandler:(id)handler forGesture:(NSInteger)gesture {
    if (handler) _handlers[@(gesture)] = handler;
}
- (void)removeHandler:(id)handler forGesture:(NSInteger)gesture {
    [_handlers removeObjectForKey:@(gesture)];
}
- (BOOL)isFluidGesturing {
    return NO;
}
@end

@implementation LPStandaloneSpaces
- (BOOL)anySwitchingOccurring { return NO; }
@end

@implementation LPStandaloneProcessUIModeManager
- (BOOL)processSwitchEnabled { return YES; }
@end

static NSScreen *LPActiveDockScreen(void) {
    // Prefer screen containing mouse cursor (matching Springboard -display), fallback to mainScreen
    NSPoint mouse = [NSEvent mouseLocation];
    for (NSScreen *s in [NSScreen screens]) {
        if (NSPointInRect(mouse, s.frame)) return s;
    }
    return [NSScreen mainScreen] ?: [NSScreen screens].firstObject;
}

@implementation LPStandaloneDisplay
- (unsigned int)identifier {
    NSScreen *screen = LPActiveDockScreen();
    NSNumber *num = screen.deviceDescription[@"NSScreenNumber"];
    return num ? [num unsignedIntValue] : CGMainDisplayID();
}
- (CGRect)notchBounds {
    NSScreen *screen = LPActiveDockScreen();
    if (!screen) return CGRectZero;
    if (@available(macOS 12.0, *)) {
        CGFloat topInset = screen.safeAreaInsets.top;
        if (topInset > 0.0) {
            return CGRectMake(0.0, 0.0, screen.frame.size.width, topInset);
        }
    }
    return CGRectZero;
}
@end

@implementation LPStandaloneDockVisibilityController {
    NSMutableSet<NSString *> *_hideReasons;
}
- (instancetype)init {
    if ((self = [super init])) {
        _hideReasons = [NSMutableSet set];
    }
    return self;
}
- (void)setOverrideShowType:(NSInteger)type {
    (void)type;
}
- (void)removeOverrideShowType:(NSInteger)type {
    (void)type;
}
- (BOOL)isDockForcedHidden {
    return _hideReasons.count > 0;
}
- (void)forceDockHiddenWithReason:(NSString *)reason {
    if (reason) [_hideReasons addObject:reason];
    if (_hideReasons.count > 0) {
        // Hide the Dock while a folder is open; menu bar visibility stays driven by SLSSetMenuBarSystemOverrideAlpha.
        [NSApp setPresentationOptions:NSApplicationPresentationHideDock];
    }
}
- (void)removeForceDockHiddenWithReason:(NSString *)reason {
    if (reason) [_hideReasons removeObject:reason];
    if (_hideReasons.count == 0) {
        [NSApp setPresentationOptions:NSApplicationPresentationDefault];
    }
}
@end

@implementation LPStandaloneDockBar {
    LPStandaloneDisplay *_display;
    LPStandaloneDockVisibilityController *_visController;
    CGFloat _cachedDockThickness;
    long long _cachedOrientation;
    CGDirectDisplayID _cachedDisplayID;
}

+ (instancetype)shared {
    static LPStandaloneDockBar *s = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        s = [[LPStandaloneDockBar alloc] init];
    });
    return s;
}

- (instancetype)init {
    if ((self = [super init])) {
        _display = [[LPStandaloneDisplay alloc] init];
        _visController = [[LPStandaloneDockVisibilityController alloc] init];
        _cachedDockThickness = 0.0;
        _cachedOrientation = -1;
        _cachedDisplayID = 0;
    }
    return self;
}

- (long long)barOrientation {
    NSString *orient = LPDockPrefObject(@"orientation", [NSString class]);
    if ([orient isEqualToString:@"left"]) return 1;
    if ([orient isEqualToString:@"right"]) return 2;
    return 0; // bottom
}

- (CGFloat)_liveDockThickness {
    NSScreen *screen = LPActiveDockScreen();
    if (!screen) return (_cachedDockThickness >= 4.0) ? _cachedDockThickness : 70.0;
    CGDirectDisplayID dispID = (CGDirectDisplayID)[screen.deviceDescription[@"NSScreenNumber"] unsignedIntValue];
    NSRect full = screen.frame;
    NSRect vis = screen.visibleFrame;
    long long orient = [self barOrientation];
    CGFloat thickness = 0.0;
    if (orient == 0) {
        thickness = vis.origin.y - full.origin.y;
    } else if (orient == 1) {
        thickness = vis.origin.x - full.origin.x;
    } else if (orient == 2) {
        thickness = NSMaxX(full) - NSMaxX(vis);
    }
    if (thickness >= 4.0) {
        // NSScreen.visibleFrame reserves the floating screen-edge gap (~5pt) in addition to the
        // Dock platter itself; Apple's DockBar (distanceTop + tileSize + distanceBottom) reports
        // only the platter height, so subtract 5pt to match real Launchpad's exact grid & page-dot Y.
        CGFloat platterThickness = MAX(0.0, thickness - 5.0);
        _cachedDockThickness = platterThickness;
        _cachedOrientation = orient;
        _cachedDisplayID = dispID;
        return platterThickness;
    }
    // While Launchpad itself hides the Dock (e.g. while a folder is open),
    // preserve the last measured live Dock thickness so layout never jumps.
    if ([_visController isDockForcedHidden] &&
        _cachedDockThickness >= 4.0 &&
        _cachedOrientation == orient &&
        _cachedDisplayID == dispID) {
        return _cachedDockThickness;
    }
    // Dock is auto-hidden; check if autohide is enabled
    if (LPDockPrefBool(@"autohide", NO)) {
        return 0.0;
    }
    if (_cachedDockThickness >= 4.0 && _cachedOrientation == orient && _cachedDisplayID == dispID) {
        return _cachedDockThickness;
    }
    float ts = LPDockPrefFloat(@"tilesize", 48.0f);
    return (CGFloat)MIN(MAX(ts + 16.0f, 48.0f), 110.0f);
}

- (float)tileSize {
    // Springboard::layout computes dockExtent = ceil(distanceTop + tileSize + distanceBottom).
    // Return exact live Dock thickness split across tileSize/distanceTop/distanceBottom.
    CGFloat total = [self _liveDockThickness];
    return (total > 12.0) ? (float)(total - 12.0) : (float)total;
}

- (float)distanceTop {
    CGFloat total = [self _liveDockThickness];
    return (total > 12.0) ? 6.0f : 0.0f;
}

- (float)distanceBottom {
    CGFloat total = [self _liveDockThickness];
    return (total > 12.0) ? 6.0f : 0.0f;
}

- (CGRect)inBarRect {
    if ([_visController isDockForcedHidden]) {
        return CGRectZero;
    }
    NSScreen *screen = LPActiveDockScreen();
    if (!screen) return CGRectZero;
    CGDirectDisplayID dispID = (CGDirectDisplayID)[screen.deviceDescription[@"NSScreenNumber"] unsignedIntValue];
    if (!dispID) dispID = CGMainDisplayID();
    CGRect bounds = CGDisplayBounds(dispID);
    NSRect full = screen.frame;
    NSRect vis = screen.visibleFrame;
    long long orient = [self barOrientation];
    CGFloat band = 0.0;
    if (orient == 0) {
        band = vis.origin.y - full.origin.y;
    } else if (orient == 1) {
        band = vis.origin.x - full.origin.x;
    } else if (orient == 2) {
        band = NSMaxX(full) - NSMaxX(vis);
    }
    if (band < 4.0) {
        // Dock is auto-hidden: use a screen-edge hit band matching Dock's tile size so
        // dragging an app to the edge starts a native drag session and reveals the Dock.
        float ts = LPDockPrefFloat(@"tilesize", 48.0f);
        band = (CGFloat)MIN(MAX(ts + 24.0f, 64.0f), 120.0f);
    }
    if (orient == 1) {
        return CGRectMake(bounds.origin.x, bounds.origin.y, band, bounds.size.height);
    } else if (orient == 2) {
        return CGRectMake(bounds.origin.x + bounds.size.width - band, bounds.origin.y, band, bounds.size.height);
    }
    return CGRectMake(bounds.origin.x, bounds.origin.y + bounds.size.height - band, bounds.size.width, band);
}

- (id)window {
    return nil;
}

- (LPStandaloneDisplay *)display {
    return _display;
}

- (LPStandaloneDockVisibilityController *)visibilityController {
    return _visController;
}

@end
