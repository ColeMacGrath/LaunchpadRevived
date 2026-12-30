/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <dlfcn.h>
#import <ImageIO/ImageIO.h>
#import <stdatomic.h>

@protocol LPLayoutItem <NSObject>
@end

@interface LPRunnable (LPLayoutItemConformance) <LPLayoutItem>
@end

@implementation LPRunnable (LPLayoutItemConformance)
@end

static NSCache *sLargeIconCache = nil;
static NSCache *sMiniIconCache = nil;
static LPAppNSCacheDelegate *sIconCacheDelegate = nil;

static BOOL LPIsGameCategoryUTI(NSString *categoryUTI) {
    static UTType *sGamesType = nil;
    static UTType *sBoardGamesType = nil;
    if (!sGamesType) {
        sGamesType = [UTType typeWithIdentifier:@"public.app-category.games"];
        sBoardGamesType = [UTType typeWithIdentifier:@"public.app-category.board-games"];
    }
    if (!categoryUTI) {
        return NO;
    }
    UTType *type = [UTType typeWithIdentifier:categoryUTI];
    if (!type) {
        return NO;
    }
    if (sGamesType && [type conformsToType:sGamesType]) {
        return YES;
    }
    if (sBoardGamesType && [type conformsToType:sBoardGamesType]) {
        return YES;
    }
    return NO;
}

static LPVersionNumber LPRunnableNullVersion(void) {
    static const LPVersionNumber *sNullVersionPtr = NULL;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sNullVersionPtr = (const LPVersionNumber *)dlsym(RTLD_DEFAULT, "kLSVersionNumberNull");
    });
    if (sNullVersionPtr) {
        return *sNullVersionPtr;
    }
    LPVersionNumber zero = {{0}};
    return zero;
}

static LPVersionNumber LPRunnableVersionFromString(NSString *versionString) {
    typedef LPVersionNumber (*LSGetVersionFromStringFn)(CFStringRef str);
    static LSGetVersionFromStringFn sGetVersionFromString = NULL;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sGetVersionFromString = (LSGetVersionFromStringFn)dlsym(RTLD_DEFAULT, "_LSGetVersionFromString");
    });
    LPVersionNumber ver = LPRunnableNullVersion();
    if (!versionString) {
        return ver;
    }
    if (sGetVersionFromString) {
        return sGetVersionFromString((__bridge CFStringRef)versionString);
    }
    // Fallback parser if _LSGetVersionFromString is unavailable
    memset(&ver, 0, sizeof(ver));
    NSArray<NSString *> *parts = [versionString componentsSeparatedByString:@"."];
    for (NSUInteger i = 0; i < parts.count && i < 4; i++) {
        uint32_t val = (uint32_t)[parts[i] intValue];
        memcpy(&ver._opaque[i * 4], &val, sizeof(val));
    }
    return ver;
}

static NSData *LPRunnableCreateBookmarkDataForURL(NSURL *url) {
    if (!url) {
        return nil;
    }
    return [url bookmarkDataWithOptions:0x20000200ULL
         includingResourceValuesForKeys:nil
                          relativeToURL:nil
                                  error:nil];
}

static id LPRunnableCreateBitmapImage(BOOL wideGamut, size_t width, size_t height, void (^drawBlock)(CGContextRef ctx)) {
    if (width == 0 || height == 0 || width > 4096 || height > 4096 || !drawBlock) {
        return nil;
    }
    CGColorSpaceRef cs = NULL;
    size_t bpc = 8;
    CGBitmapInfo bitmapInfo = kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Host;
    size_t bpr = ((width * 4) + 63) & ~(size_t)63;
    if (wideGamut) cs = CGColorSpaceCreateWithName(kCGColorSpaceDisplayP3);
    if (!cs) {
        cs = CGColorSpaceCreateDeviceRGB();
    }
    CGContextRef ctx = CGBitmapContextCreate(NULL, width, height, bpc, bpr, cs, bitmapInfo);
    CGColorSpaceRelease(cs);
    if (!ctx) {
        return nil;
    }
    drawBlock(ctx);
    CGImageRef img = CGBitmapContextCreateImage(ctx);
    CGContextRelease(ctx);
    return CFBridgingRelease(img);
}

static void LPRunnableReadImageFromSQLStatement(sqlite3_stmt *stmt, int *col, void (^handler)(NSUInteger size, id image)) {
    int iconSize = sqlite3_column_int(stmt, (*col)++);
    const void *blob = sqlite3_column_blob(stmt, *col);
    int blobLen = sqlite3_column_bytes(stmt, (*col)++);
    id image = nil;
    if (blob != NULL && blobLen > 0) {
        NSData *data = [NSData dataWithBytes:blob length:(NSUInteger)blobLen];
        if (data) {
            CGImageSourceRef src = CGImageSourceCreateWithData((__bridge CFDataRef)data, NULL);
            if (src) {
                static NSString *sSkipMetadataKey = nil;
                static dispatch_once_t onceToken;
                dispatch_once(&onceToken, ^{
                    CFStringRef *sym = (CFStringRef *)dlsym(RTLD_DEFAULT, "kCGImageSourceSkipMetadata");
                    if (sym && *sym) sSkipMetadataKey = (__bridge NSString *)(*sym);
                });
                NSMutableDictionary *opts = [NSMutableDictionary dictionaryWithObject:@NO forKey:(__bridge id)kCGImageSourceShouldCache];
                if (sSkipMetadataKey) {
                    opts[sSkipMetadataKey] = @YES;
                }
                CGImageRef cgImg = CGImageSourceCreateImageAtIndex(src, 0, (__bridge CFDictionaryRef)opts);
                if (cgImg) {
                    image = CFBridgingRelease(cgImg);
                }
                CFRelease(src);
            }
        }
    }
    NSUInteger finalSize = image ? (NSUInteger)iconSize : 0;
    handler(finalSize, image);
}

@implementation LPRunnable

+ (id)application_info_queue {
    static dispatch_queue_t sQueue = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sQueue = dispatch_queue_create("LPApp information gathering", DISPATCH_QUEUE_SERIAL);
    });
    return sQueue;
}

+ (void)initialize {
    if (self == [LPRunnable class]) {
        sLargeIconCache = [[NSCache alloc] init];
        [sLargeIconCache setName:@"LPApp Icon Cache"];
        [sLargeIconCache setTotalCostLimit:24 * 1024 * 1024];

        sMiniIconCache = [[NSCache alloc] init];
        [sMiniIconCache setName:@"LPApp Mini Icon Cache"];
        [sMiniIconCache setTotalCostLimit:3 * 1024 * 1024];

        os_log_t log = LPLogSpringboard();
        if (os_log_type_enabled(log, OS_LOG_TYPE_DEBUG)) {
            sIconCacheDelegate = [[LPAppNSCacheDelegate alloc] init];
            [sLargeIconCache setDelegate:(id<NSCacheDelegate>)sIconCacheDelegate];
            [sMiniIconCache setDelegate:(id<NSCacheDelegate>)sIconCacheDelegate];
        }
    }
}

- (id)initWithSQLStatement:(sqlite3_stmt *)stmt withColumn:(int *)col {
    self = [super initWithSQLStatement:stmt withColumn:col];
    if (self) {
        const unsigned char *titleText = sqlite3_column_text(stmt, (*col)++);
        if (titleText) {
            _title = [[NSString alloc] initWithUTF8String:(const char *)titleText];
        }
        const unsigned char *storeIDText = sqlite3_column_text(stmt, (*col)++);
        if (storeIDText) {
            _storeID = [[NSString alloc] initWithUTF8String:(const char *)storeIDText];
        }
        _modificationTime = sqlite3_column_double(stmt, (*col)++);

        const void *bmBlob = sqlite3_column_blob(stmt, *col);
        int bmLen = sqlite3_column_bytes(stmt, (*col)++);
        if (bmLen != 0) {
            _bookmarkData = [[NSData alloc] initWithBytes:bmBlob length:(NSUInteger)bmLen];
            if (_bookmarkData) {
                NSDictionary *vals = [NSURL resourceValuesForKeys:@[NSURLPathKey] fromBookmarkData:_bookmarkData];
                NSString *path = vals[NSURLPathKey];
                if (path) {
                    _lastURL = [NSURL fileURLWithPath:path isDirectory:YES];
                }
            }
        }

        const unsigned char *catText = sqlite3_column_text(stmt, (*col)++);
        if (catText) {
            NSString *catStr = [NSString stringWithUTF8String:(const char *)catText];
            _categoryUTI = LPInternString(catStr);
        }

        LPRunnableReadImageFromSQLStatement(stmt, col, ^(NSUInteger size, id image) {
            self->_largeIconSize = size;
            [self setIcon:image];
        });
        LPRunnableReadImageFromSQLStatement(stmt, col, ^(NSUInteger size, id image) {
            self->_miniIconSize = size;
            [self setMiniIcon:image];
        });
    }
    return self;
}

- (void)insertIntoStorage:(id)storage parent:(id)parent withOrder:(long long)order {
    [super insertIntoStorage:storage parent:parent withOrder:order];
    [storage _updateImageStorageForItem:self];
    [storage _updateCategoryStorageForItem:self withCategory:[self categoryUTI]];
}

- (void)updateBundleIdentifier {
    id snapshot = [self snapshotForStorage:YES deepCopy:NO];
    __weak LPStorage *weakStorage = [self storage];
    [weakStorage addBlockToDatabaseQueue:^{
        [weakStorage _updateItem:snapshot withItemProperties:@[@"bundleIdentifier"]];
    }];
}

- (void)updateBookmarkStorage {
    __weak LPStorage *weakStorage = [self storage];
    id snapshot = [self snapshotForStorage:YES deepCopy:NO];
    [weakStorage addBlockToDatabaseQueue:^{
        [weakStorage _updateItem:snapshot withItemProperties:@[@"_bookmarkData"]];
    }];
}

- (void)updateStoreIDStorage {
    __weak LPStorage *weakStorage = [self storage];
    id snapshot = [self snapshotForStorage:YES deepCopy:NO];
    [weakStorage addBlockToDatabaseQueue:^{
        [weakStorage _updateItem:snapshot withItemProperties:@[@"storeID"]];
    }];
}

- (void)updateModeTimeStorage {
    __weak LPStorage *weakStorage = [self storage];
    id snapshot = [self snapshotForStorage:YES deepCopy:NO];
    [weakStorage addBlockToDatabaseQueue:^{
        [weakStorage _updateItem:snapshot withItemProperties:@[@"modificationTime"]];
    }];
}

- (void)updateImageStorage {
    __weak LPStorage *weakStorage = [self storage];
    id snapshot = [self snapshotForStorage:YES deepCopy:NO];
    [weakStorage addBlockToDatabaseQueue:^{
        [weakStorage _updateImageStorageForItem:snapshot];
    }];
}

- (void)updateCategoryStorage {
    id snapshot = [self snapshotForStorage:YES deepCopy:NO];
    __weak LPStorage *weakStorage = [self storage];
    [weakStorage addBlockToDatabaseQueue:^{
        [weakStorage _updateCategoryStorageForItem:snapshot withCategory:[snapshot categoryUTI]];
    }];
}

- (void)loadImage:(BOOL)isLarge block:(id)block {
    void (^completion)(NSUInteger, id) = block;
    id snapshot = [self snapshotForStorage:YES deepCopy:NO];
    __weak LPStorage *weakStorage = [self storage];
    LPCompletionBlock *guard = [[LPCompletionBlock alloc] initCompletionBlock:^{
        if (completion) {
            completion(0, nil);
        }
    }];
    [weakStorage addBlockToDatabaseQueue:^{
        [guard invalidate];
        [weakStorage _loadImage:isLarge fromApp:snapshot withBlock:completion];
    }];
}

- (id)initWithURL:(id)url forScan:(unsigned int)scan {
    self = [super initWithTitle:nil];
    if (self) {
        _lastScan = scan;
    }
    return self;
}

- (id)snapshotForStorage:(BOOL)forStorage deepCopy:(BOOL)deepCopy {
    LPRunnable *snap = [super snapshotForStorage:forStorage deepCopy:deepCopy];
    snap->_bookmarkData = _bookmarkData;
    snap->_categoryUTI = _categoryUTI;
    snap->_bundleID = _bundleID;
    snap->_storeID = _storeID;
    snap->_lastURL = _lastURL;
    snap->_hasMigratedLastURL = _hasMigratedLastURL;
    snap->_lastKnownVersion = _lastKnownVersion;
    snap->_modificationTime = _modificationTime;
    snap->_lastScan = _lastScan;
    if (forStorage) {
        id icon = [self iconForStorage];
        if (!icon) {
            icon = [sLargeIconCache objectForKey:[self uuid]];
        }
        snap->_icon = icon;

        id miniIcon = [self miniIconForStorage];
        if (!miniIcon) {
            miniIcon = [sMiniIconCache objectForKey:[self uuid]];
        }
        snap->_miniIcon = miniIcon;
    }
    return snap;
}

- (void)dealloc {
    if (![self isSnapshot]) {
        [sLargeIconCache removeObjectForKey:[self uuid]];
        [sMiniIconCache removeObjectForKey:[self uuid]];
    }
}

- (BOOL)resolvesBookmarks {
    return NO;
}

- (id)category {
    if (![self categoryUTI]) {
        return nil;
    }
    UTType *type = [UTType typeWithIdentifier:[self categoryUTI]];
    return [type localizedDescription];
}

- (void)invalidateIconAppearance {
    __atomic_add_fetch(&_loadingCounter, 1, __ATOMIC_RELAXED);
    _largeIconSize = _miniIconSize = 0;
    _loadingLarge = _loadingMini = _reloadingFromDisk = 0;
    _icon = _miniIcon = nil;
    [sLargeIconCache removeObjectForKey:self.uuid];
    [sMiniIconCache removeObjectForKey:self.uuid];
}

- (id)iconForStorage {
    return _icon;
}

- (id)icon {
    if (_customBigIcon) {
        return _customBigIcon;
    }
    if (_icon) {
        return _icon;
    }
    id cached = [sLargeIconCache objectForKey:[self uuid]];
    if (cached) {
        if (_shouldCacheIcons) {
            _icon = cached;
        }
        return cached;
    }
    if (!_loadingLarge && !_reloadingFromDisk && _largeIconSize && _miniIconSize) {
        _loadingLarge = 1;
        int request = __atomic_load_n(&_loadingCounter, __ATOMIC_RELAXED);
        [self loadImage:YES block:^(NSUInteger size, id img) {
            if (request != __atomic_load_n(&self->_loadingCounter, __ATOMIC_RELAXED)) return;
            if (!img) {
                if (!self->_reloadingFromDisk) {
                    self->_reloadingFromDisk = 1;
                    [self _retrieveImageOfLargeSize:self->_largeIconSize andMiniSize:self->_miniIconSize force:YES];
                }
            } else {
                if ([self iconForStorage] != nil && self->_largeIconSize != size) {
                    if (!self->_reloadingFromDisk) {
                        self->_reloadingFromDisk = 1;
                        [self _retrieveImageOfLargeSize:self->_largeIconSize andMiniSize:self->_miniIconSize force:YES];
                    }
                } else {
                    [self setIcon:img];
                }
            }
            self->_loadingLarge = 0;
        }];
    }
    return nil;
}

- (void)setIcon:(id)icon {
    if (!icon) {
        [sLargeIconCache removeObjectForKey:[self uuid]];
        _icon = nil;
    } else {
        CGImageRef image = (__bridge CGImageRef)icon;
        [sLargeIconCache setObject:icon forKey:[self uuid] cost:CGImageGetBytesPerRow(image) * CGImageGetHeight(image)];
        _icon = _shouldCacheIcons ? icon : nil;
    }
}

- (id)miniIconForStorage {
    return _miniIcon;
}

- (id)miniIcon {
    if (_customMiniIcon) {
        return _customMiniIcon;
    }
    if (_miniIcon) {
        return _miniIcon;
    }
    id cached = [sMiniIconCache objectForKey:[self uuid]];
    if (cached) {
        if (_shouldCacheIcons) {
            _miniIcon = cached;
        }
        return cached;
    }
    if (!_loadingMini && !_reloadingFromDisk && _largeIconSize && _miniIconSize) {
        _loadingMini = 1;
        int request = __atomic_load_n(&_loadingCounter, __ATOMIC_RELAXED);
        [self loadImage:NO block:^(NSUInteger size, id img) {
            if (request != __atomic_load_n(&self->_loadingCounter, __ATOMIC_RELAXED)) return;
            if (!img) {
                if (!self->_reloadingFromDisk) {
                    self->_reloadingFromDisk = 1;
                    [self _retrieveImageOfLargeSize:self->_largeIconSize andMiniSize:self->_miniIconSize force:YES];
                }
            } else {
                if ([self miniIconForStorage] != nil && self->_miniIconSize != size) {
                    if (!self->_reloadingFromDisk) {
                        self->_reloadingFromDisk = 1;
                        [self _retrieveImageOfLargeSize:self->_largeIconSize andMiniSize:self->_miniIconSize force:YES];
                    }
                } else {
                    [self setMiniIcon:img];
                }
            }
            self->_loadingMini = 0;
        }];
    }
    return nil;
}

- (void)setMiniIcon:(id)miniIcon {
    if (!miniIcon) {
        [sMiniIconCache removeObjectForKey:[self uuid]];
        _miniIcon = nil;
    } else {
        CGImageRef image = (__bridge CGImageRef)miniIcon;
        [sMiniIconCache setObject:miniIcon forKey:[self uuid] cost:CGImageGetBytesPerRow(image) * CGImageGetHeight(image)];
        _miniIcon = _shouldCacheIcons ? miniIcon : nil;
    }
}

- (id)statusLabelIdentifier {
    return [self bundleIdentifier];
}

- (id)excludeListName {
    if ([_lastURL path]) {
        return [[[_lastURL path] lastPathComponent] stringByDeletingPathExtension];
    }
    return [self title];
}

- (BOOL)notFound {
    return (([self flags] & 2) >> 1) != 0;
}

- (void)setNotFound:(BOOL)notFound {
    if ([self notFound] != notFound) {
        unsigned long long flags = [self flags];
        [self setFlags:(flags & ~2ULL) | (notFound ? 2ULL : 0ULL)];
    }
}

- (BOOL)deletable { return NO; }
- (BOOL)uiElement {
    return (([self flags] & 8) >> 3) != 0;
}

- (BOOL)isStoreApp {
    return ([self flags] & 1) != 0;
}

- (BOOL)isSymlink {
    return (([self flags] & 0x10) >> 4) != 0;
}

- (BOOL)isAlias {
    return (([self flags] & 0x20) >> 5) != 0;
}

- (BOOL)isGame {
    return LPIsGameCategoryUTI([self categoryUTI]);
}

- (void)setAddedByUser:(BOOL)addedByUser {
    if ([self addedByUser] != addedByUser) {
        unsigned long long flags = [self flags];
        [self setFlags:(flags & ~0x100ULL) | (addedByUser ? 0x100ULL : 0ULL)];
    }
}

- (BOOL)addedByUser {
    return (([self flags] >> 8) & 1) != 0;
}

- (void)setRecentlyAdded:(BOOL)recentlyAdded {
    if ([self recentlyAdded] != recentlyAdded) {
        unsigned long long flags = [self flags];
        [self setFlags:(flags & ~0x400ULL) | (recentlyAdded ? 0x400ULL : 0ULL)];
    }
}

- (BOOL)recentlyAdded {
    return (([self flags] >> 10) & 1) != 0;
}

- (void)setIsBeta:(BOOL)isBeta {
    if ([self isBeta] != isBeta) {
        unsigned long long flags = [self flags];
        [self setFlags:(flags & ~0x800ULL) | (isBeta ? 0x800ULL : 0ULL)];
    }
}

- (BOOL)isBeta {
    return (([self flags] >> 11) & 1) != 0;
}

- (BOOL)isWebApp {
    return (([self flags] >> 12) & 1) != 0;
}

- (BOOL)isShortcutDroplet {
    return (([self flags] >> 13) & 1) != 0;
}

- (id)description {
    return [NSString stringWithFormat:@"<%@: %p %@ (%@)>", [self class], self, [self title], [self category]];
}

- (id)debugDescription {
    NSMutableString *str = [NSMutableString string];
    [str appendString:[self title] ?: @""];
    [str appendString:@"\t\t\t("];
    [str appendFormat:@"%@, ", [self category]];
    [str appendFormat:@"%@", [[self lastURL] path]];
    [str appendString:@")"];
    return str;
}

- (void)setShouldCacheIcons:(BOOL)shouldCache {
    [super setShouldCacheIcons:shouldCache];
    if (!shouldCache) {
        _icon = nil;
        _miniIcon = nil;
    }
}

- (void)resolveURLFromBookMark:(BOOL)updateBookmark url:(id)block {
    void (^urlBlock)(NSURL *) = block;
    [self resolveURLFromBookMark:updateBookmark updateVersion:NO url:^(NSURL *url, LPVersionNumber version) {
        if (urlBlock) {
            urlBlock(url);
        }
    }];
}

- (void)resolveURLFromBookMark:(BOOL)updateBookmark updateVersion:(BOOL)updateVersion url:(id)block {
    void (^completion)(NSURL *, LPVersionNumber) = block;
    dispatch_block_t work = ^{
        NSData *bookmarkData = self->_bookmarkData;
        BOOL isSymlink = [self isSymlink];
        BOOL resolvesBookmarks = [self resolvesBookmarks];
        NSURL *lastURL = self->_lastURL;
        BOOL hasMigratedLastURL = (self->_hasMigratedLastURL != 0);

        dispatch_async([LPApp application_info_queue], ^{
            BOOL isStale = NO;
            LPVersionNumber resolvedVersion = LPRunnableNullVersion();
            NSURL *resolvedURL = nil;

            if (resolvesBookmarks) {
                if (hasMigratedLastURL && [[NSFileManager defaultManager] fileExistsAtPath:[lastURL path]]) {
                    os_log_t log = LPLogSpringboard();
                    if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
                        os_log(log, "resolveURLFromBookMark: %@ trusting migrated URL from filesystem %@", self, (id)nil);
                    }
                    resolvedURL = lastURL;
                    isStale = YES;
                } else {
                    resolvedURL = [NSURL URLByResolvingBookmarkData:bookmarkData
                                                            options:0x10300ULL
                                                      relativeToURL:nil
                                                bookmarkDataIsStale:&isStale
                                                              error:nil];
                }
            } else {
                if (lastURL && [[NSFileManager defaultManager] fileExistsAtPath:[lastURL path]]) {
                    resolvedURL = lastURL;
                } else {
                    resolvedURL = nil;
                }
                isStale = NO;
            }

            BOOL notFound = NO;
            NSData *updatedBookmark = nil;
            os_log_t log = LPLogSpringboard();
            if (!resolvedURL) {
                if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
                    os_log_error(log, "resolveURLFromBookMark: %@ couldn't resolve bookmark", self);
                }
                notFound = YES;
            } else {
                if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
                    os_log(log, "resolveURLFromBookMark: %@ resolved bookmark to %@", self, resolvedURL);
                }
                if (isStale && updateBookmark) {
                    updatedBookmark = LPRunnableCreateBookmarkDataForURL(resolvedURL);
                    if (updatedBookmark && hasMigratedLastURL) {
                        NSURL *roundTrip = [NSURL URLByResolvingBookmarkData:updatedBookmark
                                                                     options:0x10300ULL
                                                               relativeToURL:nil
                                                         bookmarkDataIsStale:NULL
                                                                       error:nil];
                        if (![roundTrip isEqual:lastURL]) {
                            os_log_t errLog = LPLogSpringboard();
                            if (os_log_type_enabled(errLog, OS_LOG_TYPE_ERROR)) {
                                os_log_error(errLog, "resolveURLFromBookMark: %@ migrated URL bookmark didn't roundtrip", self);
                            }
                            updatedBookmark = nil;
                        }
                    }
                }

                if (updateVersion) {
                    resolvedVersion = [self versionFromAppURL:resolvedURL];
                }

                if (isSymlink) {
                    NSFileManager *fm = [NSFileManager defaultManager];
                    NSString *urlPath = [resolvedURL path];
                    NSString *dest = [fm destinationOfSymbolicLinkAtPath:urlPath error:nil];
                    if (dest && ![dest isAbsolutePath]) {
                        dest = [[urlPath stringByDeletingLastPathComponent] stringByAppendingPathComponent:dest];
                    }
                    notFound = ![fm fileExistsAtPath:dest];
                } else {
                    notFound = NO;
                }
            }

            dispatch_async(dispatch_get_main_queue(), ^{
                if (isStale && !notFound) {
                    self->_lastURL = resolvedURL;
                    if (updateBookmark && updatedBookmark) {
                        os_log_t mainLog = LPLogSpringboard();
                        if (os_log_type_enabled(mainLog, OS_LOG_TYPE_DEFAULT)) {
                            os_log(mainLog, "resolveURLFromBookMark: %@ updating bookmark", self);
                        }
                        self->_bookmarkData = updatedBookmark;
                        self->_hasMigratedLastURL = 0;
                        [self updateBookmarkStorage];
                    }
                }
                if (updateVersion && !notFound) {
                    self->_lastKnownVersion = resolvedVersion;
                }
                if (notFound != [self notFound]) {
                    [self setNotFound:notFound];
                }
                if (completion) {
                    completion(resolvedURL, self->_lastKnownVersion);
                }
            });
        });
    };

    if ([NSThread isMainThread]) {
        work();
    } else {
        dispatch_async(dispatch_get_main_queue(), work);
    }
}

- (LPVersionNumber)versionFromInfoDictionary:(id)infoDict {
    id val = infoDict[@"CFBundleVersion"];
    NSString *verStr = [val isKindOfClass:[NSString class]] ? val : [val description];
    if (!verStr) {
        return LPRunnableNullVersion();
    }
    return LPRunnableVersionFromString(verStr);
}

- (LPVersionNumber)versionFromAppURL:(id)url {
    if (url) {
        NSDictionary *infoDict = CFBridgingRelease(CFBundleCopyInfoDictionaryForURL((__bridge CFURLRef)url));
        if (infoDict) {
            return [self versionFromInfoDictionary:infoDict];
        }
    }
    return LPRunnableNullVersion();
}

- (void)updateInfoFromRunnable:(id)otherObj {
    LPRunnable *other = otherObj;
    NSURL *otherURL = [other lastURL];
    NSString *otherBundleID = [other bundleIdentifier];
    if ([self class] == [other class]) {
        os_log_t log = LPLogSpringboard();
        if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
            os_log(log, "Updating %@ (%@) with %@ (%@)", self, [self lastURL], other, [other lastURL]);
        }
        _lastScan = [other lastScan];
        if (![[self title] isEqualToString:[other title]]) {
            [self setTitle:[other title]];
        }
        if ((_categoryUTI != nil || other->_categoryUTI != nil) &&
            ![_categoryUTI isEqualToString:other->_categoryUTI]) {
            _categoryUTI = other->_categoryUTI;
            [self updateCategoryStorage];
        }
        if ([[self bundleIdentifier] isEqualToString:[other bundleIdentifier]]) {
            _bundleID = otherBundleID;
            [self updateBundleIdentifier];
        }
        NSData *otherBM = other->_bookmarkData;
        if (otherBM && ![_bookmarkData isEqualToData:otherBM]) {
            os_log_t bmLog = LPLogSpringboard();
            if (os_log_type_enabled(bmLog, OS_LOG_TYPE_DEFAULT)) {
                os_log(bmLog, "updateInfoFromRunnable: %@ updating bookmark and lastURL to %@", self, otherURL);
            }
            _bookmarkData = otherBM;
            _lastURL = otherURL;
            _hasMigratedLastURL = other->_hasMigratedLastURL;
            [self updateBookmarkStorage];
        }
        if ([self modificationTime] != [other modificationTime]) {
            [self willChangeValueForKey:@"modificationTime"];
            _modificationTime = [other modificationTime];
            [self didChangeValueForKey:@"modificationTime"];
            [self updateModeTimeStorage];
        }
        if ([self isRestricted] != [other isRestricted]) {
            [self willChangeValueForKey:@"isRestricted"];
            [self setIsRestricted:[other isRestricted]];
            [self didChangeValueForKey:@"isRestricted"];
        }
        if ([self isBeta] != [other isBeta]) {
            [self willChangeValueForKey:@"isBeta"];
            [self setIsBeta:[other isBeta]];
            [self didChangeValueForKey:@"isBeta"];
        }
        _lastKnownVersion = [other lastKnownVersion];
        [self _retrieveImageOfLargeSize:_largeIconSize andMiniSize:_miniIconSize force:YES];
        unsigned long long otherFlags = [other flags];
        unsigned long long myFlags = [self flags];
        [self setFlags:(otherFlags & ~0x3f00ULL) | (myFlags & 0x3f00ULL)];
    }
}

- (void)updateStoreID:(id)storeID {
    [self willChangeValueForKey:@"storeID"];
    _storeID = storeID;
    [self didChangeValueForKey:@"storeID"];
    [self updateStoreIDStorage];
}

- (void)clearCustomIcon {
    [self willChangeValueForKey:@"icon"];
    [self willChangeValueForKey:@"miniIcon"];
    _customBigIcon = nil;
    _customMiniIcon = nil;
    [self didChangeValueForKey:@"miniIcon"];
    [self didChangeValueForKey:@"icon"];
}

- (void)setCustomIcon:(id)icon {
    if (!icon) {
        [[NSAssertionHandler currentHandler] handleFailureInMethod:_cmd
                                                            object:self
                                                              file:@"LPRunnable.m"
                                                        lineNumber:781
                                                       description:@"%s nil not valid", sel_getName(_cmd)];
        return;
    }
    size_t imgWidth = CGImageGetWidth((__bridge CGImageRef)icon);
    unsigned long long largeSize = _largeIconSize;
    unsigned long long miniSize = _miniIconSize;
    int counter = __sync_add_and_fetch(&_customImageCounter, 1);

    dispatch_async([LPRunnable application_info_queue], ^{
        if (counter != self->_customImageCounter) {
            return;
        }
        id bigIcon = nil;
        if (imgWidth == self->_largeIconSize) {
            bigIcon = icon;
        } else {
            bigIcon = LPRunnableCreateBitmapImage(NO, (size_t)largeSize, (size_t)largeSize, ^(CGContextRef ctx) {
                CGContextSaveGState(ctx);
                CGContextSetBlendMode(ctx, kCGBlendModeCopy);
                CGContextSetInterpolationQuality(ctx, kCGInterpolationHigh);
                CGContextDrawImage(ctx, CGRectMake(0, 0, (CGFloat)largeSize, (CGFloat)largeSize), (__bridge CGImageRef)icon);
                CGContextFlush(ctx);
                CGContextRestoreGState(ctx);
            });
        }
        id miniIcon = LPRunnableCreateBitmapImage(NO, (size_t)miniSize, (size_t)miniSize, ^(CGContextRef ctx) {
            CGContextSaveGState(ctx);
            CGContextSetBlendMode(ctx, kCGBlendModeCopy);
            CGContextSetInterpolationQuality(ctx, kCGInterpolationHigh);
            CGContextDrawImage(ctx, CGRectMake(0, 0, (CGFloat)miniSize, (CGFloat)miniSize), (__bridge CGImageRef)icon);
            CGContextFlush(ctx);
            CGContextRestoreGState(ctx);
        });
        dispatch_async(dispatch_get_main_queue(), ^{
            if (counter == self->_customImageCounter) {
                [self willChangeValueForKey:@"icon"];
                [self willChangeValueForKey:@"miniIcon"];
                self->_customBigIcon = bigIcon;
                self->_customMiniIcon = miniIcon;
                [self didChangeValueForKey:@"miniIcon"];
                [self didChangeValueForKey:@"icon"];
            }
        });
    });
}

- (void)retrieveImageOfLargeSize:(unsigned long long)largeSize andMiniSize:(unsigned long long)miniSize {
    [self _retrieveImageOfLargeSize:largeSize andMiniSize:miniSize force:NO];
}

- (void)loadImagesFromURL:(id)url mini:(unsigned long long)miniSize large:(unsigned long long)largeSize images:(id)block {
    void (^imagesBlock)(id, id) = block;
    if (imagesBlock) {
        imagesBlock(nil, nil);
    }
}

- (void)_retrieveImageOfLargeSize:(unsigned long long)largeSize andMiniSize:(unsigned long long)miniSize force:(BOOL)force {
    if (force || _largeIconSize != largeSize || _miniIconSize != miniSize) {
        _largeIconSize = largeSize;
        _miniIconSize = miniSize;
        _loadingLarge = _loadingMini = 0;
        _reloadingFromDisk = 1;
        int counter = __atomic_add_fetch(&_loadingCounter, 1, __ATOMIC_RELAXED);
        dispatch_async([LPRunnable application_info_queue], ^{
            if (counter != __atomic_load_n(&self->_loadingCounter, __ATOMIC_RELAXED)) {
                return;
            }
            [self resolveURLFromBookMark:NO url:^(NSURL *resolvedURL) {
                if (counter != __atomic_load_n(&self->_loadingCounter, __ATOMIC_RELAXED)) {
                    return;
                }
                dispatch_async([LPApp application_info_queue], ^{
                    NSURL *realURL = [resolvedURL URLByResolvingSymlinksInPath];
                    if (counter != __atomic_load_n(&self->_loadingCounter, __ATOMIC_RELAXED)) {
                        return;
                    }
                    os_log_t log = LPLogSpringboard();
                    if (os_log_type_enabled(log, OS_LOG_TYPE_INFO)) {
                        os_log_info(log, "Generating image %zu %zu for %@", (size_t)largeSize, (size_t)miniSize, [resolvedURL path]);
                    }
                    [self loadImagesFromURL:realURL mini:miniSize large:largeSize images:^(id largeImg, id miniImg) {
                        dispatch_async(dispatch_get_main_queue(), ^{
                            // A style or size change may have arrived while IconServices was drawing.
                            if (counter != __atomic_load_n(&self->_loadingCounter, __ATOMIC_RELAXED)) return;
                            self->_reloadingFromDisk = 0;
                            if (largeImg) {
                                [self setIcon:largeImg];
                            }
                            if (miniImg) {
                                [self setMiniIcon:miniImg];
                            }
                            if (largeImg || miniImg) {
                                [self updateImageStorage];
                            }
                        });
                    }];
                });
            }];
        });
    }
}

- (id)fileURLForDrag {
    if (_bookmarkData && [self resolvesBookmarks]) {
        NSURL *resolved = [NSURL URLByResolvingBookmarkData:_bookmarkData
                                                    options:0x10300ULL
                                              relativeToURL:nil
                                        bookmarkDataIsStale:NULL
                                                      error:nil];
        if (resolved) {
            return resolved;
        }
    }
    return _lastURL;
}

- (id)storeID {
    return _storeID;
}

- (id)lastURL {
    return _lastURL;
}

- (id)bundleIdentifier {
    return _bundleID;
}

- (double)modificationTime {
    return _modificationTime;
}

- (id)categoryUTI {
    return _categoryUTI;
}

- (unsigned int)lastScan {
    return _lastScan;
}

- (LPVersionNumber)lastKnownVersion {
    return _lastKnownVersion;
}

- (id)bookmarkData {
    return _bookmarkData;
}

- (BOOL)isRestricted {
    return _isRestricted != 0;
}

- (void)setIsRestricted:(BOOL)isRestricted {
    _isRestricted = isRestricted ? 1 : 0;
}

- (BOOL)movedByUser {
    return _movedByUser;
}

- (void)setMovedByUser:(BOOL)movedByUser {
    _movedByUser = movedByUser;
}

- (void)setIsWebApp:(BOOL)isWebApp {
    _isWebApp = isWebApp;
}

- (void)setIsShortcutDroplet:(BOOL)isShortcutDroplet {
    _isShortcutDroplet = isShortcutDroplet;
}

@end
