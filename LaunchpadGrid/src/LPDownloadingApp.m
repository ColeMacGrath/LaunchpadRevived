/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <ImageIO/ImageIO.h>
#import <sys/mount.h>
#import <dlfcn.h>

@protocol LPItemContainer <NSObject>
@end

@protocol LPItemProgress <NSObject>
@end

@protocol LPLayoutItem <NSObject>
@end

@interface LPDownloadingApp (LPProtocols) <LPItemContainer, LPItemProgress, LPLayoutItem>
@end

@implementation LPDownloadingApp (LPProtocols)
@end

static BOOL LPDownloadingAppIsGameCategoryUTI(NSString *categoryUTI) {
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

static void LPDownloadingAppReadImageFromSQLStatement(sqlite3_stmt *stmt, int *col, void (^handler)(NSUInteger size, id image)) {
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

static id LPDownloadingAppRenderBitmap(size_t size, void (^drawBlock)(CGContextRef ctx)) {
    if (size == 0 || !drawBlock) {
        return nil;
    }
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    size_t bpr = ((size * 4) + 63) & ~(size_t)63;
    CGContextRef ctx = CGBitmapContextCreate(NULL, size, size, 8, bpr, cs,
                                             kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Host);
    CGColorSpaceRelease(cs);
    if (!ctx) {
        return nil;
    }
    drawBlock(ctx);
    CGImageRef img = CGBitmapContextCreateImage(ctx);
    CGContextRelease(ctx);
    return CFBridgingRelease(img);
}

static NSDictionary *LPDownloadingAppImageSourceOptionsForURL(NSURL *url) {
    static NSString *sRespectHEIFKey = nil;
    static NSString *sShouldMemoryMapKey = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        CFStringRef *k1 = (CFStringRef *)dlsym(RTLD_DEFAULT, "kCGImageSourceRespectHEIFFileOrder");
        CFStringRef *k2 = (CFStringRef *)dlsym(RTLD_DEFAULT, "kCGImageSourceShouldMemoryMap");
        if (k1 && *k1) sRespectHEIFKey = (__bridge NSString *)(*k1);
        if (k2 && *k2) sShouldMemoryMapKey = (__bridge NSString *)(*k2);
    });

    const char *cpath = [[url path] UTF8String];
    struct statfs st;
    BOOL isLocal = NO;
    if (cpath && statfs(cpath, &st) == 0 && ((st.f_flags & MNT_LOCAL) != 0)) {
        isLocal = YES;
    }
    NSMutableDictionary *opts = [NSMutableDictionary dictionary];
    if (sRespectHEIFKey) {
        opts[sRespectHEIFKey] = @YES;
    }
    if (!isLocal && sShouldMemoryMapKey) {
        opts[sShouldMemoryMapKey] = @NO;
    }
    return opts;
}

@implementation LPDownloadingApp

+ (id)storeIDForXPCMessage:(id)message {
    return LPXPCStringForKey((xpc_object_t)message, "DASProductID");
}

+ (id)bundleIDForXPCMessage:(id)message {
    return LPXPCStringForKey((xpc_object_t)message, "bundleid");
}

- (id)initWithSQLStatement:(sqlite3_stmt *)stmt withColumn:(int *)col {
    self = [super initWithSQLStatement:stmt withColumn:col];
    if (self) {
        const unsigned char *titleText = sqlite3_column_text(stmt, (*col)++);
        if (titleText) {
            _title = [[NSString alloc] initWithUTF8String:(const char *)titleText];
        }
        const unsigned char *bundleText = sqlite3_column_text(stmt, (*col)++);
        if (bundleText) {
            _bundleID = [[NSString alloc] initWithUTF8String:(const char *)bundleText];
        }
        const unsigned char *storeText = sqlite3_column_text(stmt, (*col)++);
        if (storeText) {
            _storeID = [[NSString alloc] initWithUTF8String:(const char *)storeText];
        }
        const unsigned char *installText = sqlite3_column_text(stmt, (*col)++);
        if (installText) {
            _installPath = [[NSString alloc] initWithUTF8String:(const char *)installText];
        }
        const unsigned char *catText = sqlite3_column_text(stmt, (*col)++);
        if (catText) {
            _categoryUTI = [[NSString alloc] initWithUTF8String:(const char *)catText];
        }

        LPDownloadingAppReadImageFromSQLStatement(stmt, col, ^(NSUInteger size, id image) {
            (void)size;
            if (image) {
                self->_icon = image;
            }
        });
        LPDownloadingAppReadImageFromSQLStatement(stmt, col, ^(NSUInteger size, id image) {
            (void)size;
            if (image) {
                self->_miniIcon = image;
            }
        });
        _isApplication = 1;
    }
    return self;
}

- (long long)storageType {
    return 5;
}

- (id)storageTable {
    return @"downloading_apps";
}

- (id)storageColumnForProperty:(id)property {
    static NSDictionary *sColumnMap = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sColumnMap = @{
            @"bundleID": @"bundleid",
            @"storeID": @"storeid",
            @"installPath": @"install_path",
        };
    });
    id mapped = sColumnMap[property];
    if (mapped) {
        return mapped;
    }
    return [super storageColumnForProperty:property];
}

- (id)storageCreationProperties {
    static NSArray *sProps = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sProps = @[@"title", @"bundleID", @"storeID", @"installPath"];
    });
    return sProps;
}

- (void)insertIntoStorage:(id)storage parent:(id)parent withOrder:(long long)order {
    [super insertIntoStorage:storage parent:parent withOrder:order];
    [storage _updateCategoryStorageForItem:self withCategory:[self categoryUTI]];
    [storage _updateImageStorageForItem:self];
}

- (id)initWithInitialXPCMessage:(id)messageObj {
    xpc_object_t message = (xpc_object_t)messageObj;
    if (!message) {
        return nil;
    }

    NSString *title = LPXPCStringForKey(message, "title");
    self = [super initWithTitle:title];

    os_log_t log = LPLogSpringboard();
    if (os_log_type_enabled(log, OS_LOG_TYPE_DEBUG)) {
        char *desc = xpc_copy_description(message);
        if (os_log_type_enabled(log, OS_LOG_TYPE_DEBUG)) {
            os_log_debug(log, "%{public}s: %s", "-[LPDownloadingApp initWithInitialXPCMessage:]", desc ? desc : "(null)");
        }
        if (desc) {
            free(desc);
        }
    }

    if (!self) {
        return nil;
    }

    if (![self title]) {
        if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
            os_log_error(log, "App Store app invalid, missing title.");
        }
        return nil;
    }

    _storeID = [LPDownloadingApp storeIDForXPCMessage:message];
    if (!_storeID) {
        if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
            os_log_error(log, "App Store app invalid, missing product ID.");
        }
        return nil;
    }

    _bundleID = [LPDownloadingApp bundleIDForXPCMessage:message];
    if (!_bundleID) {
        if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
            os_log_error(log, "App Store app invalid, missing bundle ID.");
        }
        return nil;
    }

    NSString *flyRectStr = LPXPCStringForKey(message, "flyrect");
    if (flyRectStr) {
        _flyFromRect = NSRectFromString(flyRectStr);
    }

    _action = (long long)xpc_dictionary_get_uint64(message, "action");
    bool postProc = xpc_dictionary_get_bool(message, "postprocessing");
    _hasPostProcessing = postProc ? 1 : 0;
    _progressHasPostProcessing = postProc ? YES : NO;

    [self processProgressXPCMessage:message];

    xpc_object_t productType = xpc_dictionary_get_value(message, "producttype");
    if (!productType || xpc_uint64_get_value(productType) == 1) {
        _isApplication = 1;
    }

    xpc_object_t categories = xpc_dictionary_get_array(message, "categories");
    if (categories) {
        size_t count = xpc_array_get_count(categories);
        for (size_t i = 0; i < count; i++) {
            const char *catStr = xpc_array_get_string(categories, i);
            if (catStr) {
                _categoryUTI = [NSString stringWithUTF8String:catStr];
                break;
            }
        }
    }

    xpc_object_t sourceVal = xpc_dictionary_get_value(message, "source");
    _isBeta = (sourceVal && xpc_uint64_get_value(sourceVal) == 2) ? YES : NO;

    NSString *imagePath = LPXPCStringForKey(message, "imagepath");
    if (![self _loadImageAtPath:imagePath]) {
        if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
            os_log_error(log, "App Store app invalid, failed to load icon from %@.", imagePath);
        }
    }

    return self;
}

- (id)snapshotForStorage:(BOOL)forStorage deepCopy:(BOOL)deepCopy {
    LPDownloadingApp *snap = [super snapshotForStorage:forStorage deepCopy:deepCopy];
    snap->_storeID = [self storeID];
    snap->_bundleID = [self bundleID];
    snap->_installPath = [self installPath];
    return snap;
}

- (BOOL)pagesOnly {
    return NO;
}

- (BOOL)isEmpty {
    return YES;
}

- (BOOL)isDownloadingApp {
    return YES;
}

- (long long)progressState {
    return _state;
}

- (id)bundleIdentifier {
    return _bundleID;
}

- (id)category {
    if (![self categoryUTI]) {
        return nil;
    }
    UTType *type = [UTType typeWithIdentifier:[self categoryUTI]];
    return [type localizedDescription];
}

- (id)likelyInstallPath {
    if (!_uniquePathIdentifier) {
        _uniquePathIdentifier = LPCreateUUIDString();
    }
    return [[@"/Applications" stringByAppendingPathComponent:_uniquePathIdentifier] stringByAppendingPathExtension:@"app"];
}

- (BOOL)isGame {
    return LPDownloadingAppIsGameCategoryUTI([self categoryUTI]);
}

- (void)setState:(long long)state {
    if (_state == state) {
        return;
    }
    NSString *statusKey = nil;
    NSString *localizedStatus = nil;
    switch (state) {
        case 1:
            statusKey = _hasPostProcessing ? @"APP_STORE_TITLE_STATUS_LOADING" : @"APP_STORE_TITLE_STATUS_WAITING";
            break;
        case 2:
        case 8:
            statusKey = @"APP_STORE_TITLE_STATUS_LOADING";
            break;
        case 3:
            statusKey = _hasPostProcessing ? @"APP_STORE_TITLE_STATUS_LOADING" : @"APP_STORE_TITLE_STATUS_WAITING_TO_INSTALL";
            break;
        case 4:
            statusKey = _hasPostProcessing ? @"APP_STORE_TITLE_STATUS_LOADING" : @"APP_STORE_TITLE_STATUS_INSTALLING";
            break;
        case 5:
            [self setProgress:0.0f];
            statusKey = @"APP_STORE_TITLE_STATUS_PAUSED";
            break;
        case 6:
        case 7:
        default:
            statusKey = nil;
            break;
    }

    if (statusKey) {
        localizedStatus = [[NSBundle mainBundle] localizedStringForKey:statusKey value:@"" table:nil];
    }

    [self willChangeValueForKey:@"statusString"];
    _statusString = localizedStatus;
    [self didChangeValueForKey:@"statusString"];
    _state = state;
}

- (void)setRepresentedRunnable:(id)runnable {
    [self willChangeValueForKey:@"children"];
    _representedRunnable = runnable;
    [self didChangeValueForKey:@"children"];
}

- (BOOL)isStoreApp {
    return YES;
}

- (BOOL)addedByUser {
    return NO;
}

- (id)excludeListName {
    return nil;
}

- (unsigned long long)countOfSynthesizedChildren {
    return _representedRunnable != nil ? 1 : 0;
}

- (id)objectInSynthesizedChildrenAtIndex:(unsigned long long)index {
    if (index != 0) {
        return nil;
    }
    return _representedRunnable;
}

- (void)insertObject:(id)obj inSynthesizedChildrenAtIndex:(unsigned long long)index {
    id prevParent = [obj parentContainer];
    if (prevParent == self) {
        os_log_t log = LPLogSpringboard();
        if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
            os_log_error(log, "Reorder of representedApp not legal");
        }
        return;
    }
    if (![obj isKindOfClass:[LPRunnable class]]) {
        [[NSAssertionHandler currentHandler] handleFailureInMethod:_cmd
                                                            object:self
                                                              file:@"LPDownloadingApp.m"
                                                        lineNumber:355
                                                       description:@"Only an LPRunnable may be put into an LPDownloadingApp"];
    }
    [obj setParentContainer:self];
    _representedRunnable = obj;
    if (!prevParent) {
        [self insertNewChild:obj intoStorageWithOrder:(long long)index];
    } else {
        [self reparentChild:obj inStorageOrder:(long long)index];
        [[prevParent children] removeObject:obj];
    }
}

- (void)removeObjectFromSynthesizedChildrenAtIndex:(unsigned long long)index {
    (void)index;
    LPRunnable *rep = _representedRunnable;
    if (rep) {
        _representedRunnable = nil;
        if ([rep parentContainer] == self) {
            if ([rep conformsToProtocol:@protocol(LPItemContainer)] && ![(id)rep isEmpty]) {
                [[NSAssertionHandler currentHandler] handleFailureInMethod:_cmd
                                                                    object:self
                                                                      file:@"LPDownloadingApp.m"
                                                                lineNumber:398
                                                               description:@"It is illegal to delete an item from a group that is not empty"];
            }
            [rep setParentContainer:nil];
            [self deleteChildFromStorage:rep];
        }
    }
}

- (id)children {
    return [self mutableArrayValueForKey:@"synthesizedChildren"];
}

- (id)description {
    return [NSString stringWithFormat:@"<%@: %p %@ (%@)>", [self class], self, [self title], [self category]];
}

- (void)processProgressXPCMessage:(id)messageObj {
    xpc_object_t message = (xpc_object_t)messageObj;
    NSString *installPath = LPXPCStringForKey(message, "installpath");
    if (!_flyInImage) {
        NSString *imagePath = LPXPCStringForKey(message, "imagepath");
        [self _loadImageAtPath:imagePath];
    }
    [self _updateStateFromXPCProductStatus:message];

    xpc_object_t progressVal = xpc_dictionary_get_value(message, "progress");
    if (progressVal) {
        double prog = xpc_double_get_value(progressVal);
        long long st = [self state];
        xpc_object_t totalBytesVal = xpc_dictionary_get_value(message, "totalbytes");
        if (totalBytesVal) {
            _progressTotalBytes = xpc_double_get_value(totalBytesVal);
        }
        xpc_object_t downloadedVal = xpc_dictionary_get_value(message, "bytesdownloaded");
        if (downloadedVal) {
            _progressDownloadedBytes = xpc_double_get_value(downloadedVal);
        }
        float finalProgress = (st >= 2 && prog == 0.0) ? 0.0001f : (float)prog;
        [self setProgress:finalProgress];
    }
    if (installPath) {
        _installPath = installPath;
    }
}

- (void)retrieveImageOfLargeSize:(unsigned long long)largeSize andMiniSize:(unsigned long long)miniSize {
    [self retrieveImageOfLargeSize:largeSize andMiniSize:miniSize completionBlock:nil];
}

- (void)retrieveImageOfLargeSize:(unsigned long long)largeSize andMiniSize:(unsigned long long)miniSize completionBlock:(id)block {
    dispatch_block_t completion = block;
    if (!_flyInImage) {
        dispatch_async(dispatch_get_main_queue(), ^{
            LPRunnable *rep = [self representedRunnable];
            if (rep) {
                id icon = [rep icon];
                if (icon) {
                    [self setIcon:icon];
                }
                id miniIcon = [rep miniIcon];
                if (miniIcon) {
                    [self setMiniIcon:miniIcon];
                }
            }
            if (completion) {
                completion();
            }
        });
    } else {
        id flyImg = _flyInImage;
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            id largeImg = LPDownloadingAppRenderBitmap((size_t)largeSize, ^(CGContextRef ctx) {
                CGContextSetBlendMode(ctx, kCGBlendModeCopy);
                CGContextDrawImage(ctx, CGRectMake(0, 0, (CGFloat)largeSize, (CGFloat)largeSize), (__bridge CGImageRef)flyImg);
                CGContextFlush(ctx);
            });
            id miniImg = LPDownloadingAppRenderBitmap((size_t)miniSize, ^(CGContextRef ctx) {
                CGContextSetBlendMode(ctx, kCGBlendModeCopy);
                CGContextDrawImage(ctx, CGRectMake(0, 0, (CGFloat)miniSize, (CGFloat)miniSize), (__bridge CGImageRef)flyImg);
                CGContextFlush(ctx);
            });
            dispatch_async(dispatch_get_main_queue(), ^{
                [self setIcon:largeImg];
                [self setMiniIcon:miniImg];
                if (completion) {
                    completion();
                }
                [self updateImageStorage];
            });
        });
    }
}

- (BOOL)_loadImageAtPath:(id)path {
    if (!path) {
        return NO;
    }
    NSURL *url = [NSURL fileURLWithPath:path];
    if (!url) {
        return NO;
    }
    NSDictionary *srcOpts = LPDownloadingAppImageSourceOptionsForURL(url);
    CGImageSourceRef src = CGImageSourceCreateWithURL((__bridge CFURLRef)url, (__bridge CFDictionaryRef)srcOpts);
    if (!src) {
        return NO;
    }
    static NSString *sSkipMetadataKey = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        CFStringRef *sym = (CFStringRef *)dlsym(RTLD_DEFAULT, "kCGImageSourceSkipMetadata");
        if (sym && *sym) sSkipMetadataKey = (__bridge NSString *)(*sym);
    });
    NSMutableDictionary *imgOpts = [NSMutableDictionary dictionaryWithObject:@NO forKey:(__bridge id)kCGImageSourceShouldCache];
    if (sSkipMetadataKey) {
        imgOpts[sSkipMetadataKey] = @YES;
    }
    CGImageRef img = CGImageSourceCreateImageAtIndex(src, 0, (__bridge CFDictionaryRef)imgOpts);
    CFRelease(src);
    if (!img) {
        return NO;
    }
    _flyInImage = CFBridgingRelease(img);
    return YES;
}

- (void)_updateStateFromXPCProductStatus:(id)messageObj {
    static const long long sStatusToState[9] = {7, 1, 2, 4, 6, 5, 7, 3, 8};
    uint64_t productStatus = xpc_dictionary_get_uint64((xpc_object_t)messageObj, "DASProductStatus");
    long long newState = (productStatus < 9) ? sStatusToState[productStatus] : 0;
    [self setState:newState];
}

- (id)storeID {
    return _storeID;
}

- (id)bundleID {
    return _bundleID;
}

- (id)installPath {
    return _installPath;
}

- (id)categoryUTI {
    return _categoryUTI;
}

- (id)representedRunnable {
    return _representedRunnable;
}

- (long long)state {
    return _state;
}

- (float)progress {
    return _progress;
}

- (void)setProgress:(float)progress {
    _progress = progress;
}

- (double)progressTotalBytes {
    return _progressTotalBytes;
}

- (double)progressDownloadedBytes {
    return _progressDownloadedBytes;
}

- (BOOL)progressHasPostProcessing {
    return _progressHasPostProcessing;
}

- (CGRect)flyFromRect {
    return _flyFromRect;
}

- (id)flyFromImage {
    return _flyInImage;
}

- (long long)action {
    return _action;
}

- (id)statusString {
    return _statusString;
}

- (BOOL)isApplication {
    return _isApplication != 0;
}

- (BOOL)isRestricted {
    return _isRestricted;
}

- (void)setIsRestricted:(BOOL)isRestricted {
    _isRestricted = isRestricted;
}

- (BOOL)isBeta {
    return _isBeta;
}

@end
