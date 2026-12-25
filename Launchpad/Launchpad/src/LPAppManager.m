/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <dlfcn.h>
#import <unistd.h>

static LPAppManager *sSharedAppManager = nil;
static int sSourceBringupKVOContext = 0;

static NSString *LPAppManagerResolveCFStringSymbol(const char *symbolName) {
    CFStringRef *sym = (CFStringRef *)dlsym(RTLD_DEFAULT, symbolName);
    if (sym && *sym) {
        return (__bridge NSString *)(*sym);
    }
    return nil;
}

static LPVersionNumber LPAppManagerNullVersion(void) {
    static const LPVersionNumber *sNullPtr = NULL;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sNullPtr = (const LPVersionNumber *)dlsym(RTLD_DEFAULT, "kLSVersionNumberNull");
    });
    if (sNullPtr) {
        return *sNullPtr;
    }
    LPVersionNumber zero = {{0}};
    return zero;
}

static NSComparisonResult LPAppManagerCompareVersions(LPVersionNumber v1, LPVersionNumber v2) {
    typedef CFComparisonResult (*LSVersionNumberCompareFn)(LPVersionNumber, LPVersionNumber);
    static LSVersionNumberCompareFn sCompareFn = NULL;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sCompareFn = (LSVersionNumberCompareFn)dlsym(RTLD_DEFAULT, "_LSVersionNumberCompare");
    });
    if (sCompareFn) {
        return (NSComparisonResult)sCompareFn(v1, v2);
    }
    int cmp = memcmp(v1._opaque, v2._opaque, sizeof(v1._opaque));
    if (cmp < 0) return NSOrderedAscending;
    if (cmp > 0) return NSOrderedDescending;
    return NSOrderedSame;
}

static NSString *LPAppManagerVersionString(LPVersionNumber ver) {
    typedef CFStringRef (*LSVersionNumberCopyStringFn)(LPVersionNumber);
    static LSVersionNumberCopyStringFn sCopyFn = NULL;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sCopyFn = (LSVersionNumberCopyStringFn)dlsym(RTLD_DEFAULT, "_LSVersionNumberCopyStringRepresentation");
    });
    if (sCopyFn) {
        CFStringRef cfStr = sCopyFn(ver);
        if (cfStr) {
            return CFBridgingRelease(cfStr);
        }
    }
    return @"";
}

static BOOL LPAppManagerIsAppHiddenForRegion(NSDictionary *resourceValues, NSString *regionCode) {
    static NSString *sSupportedRegionsKey = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sSupportedRegionsKey = LPAppManagerResolveCFStringSymbol("_kCFURLApplicationSupportedRegionsKey");
    });
    if (!resourceValues || !sSupportedRegionsKey) {
        return NO;
    }
    NSArray *supportedRegions = resourceValues[sSupportedRegionsKey];
    if ([supportedRegions isKindOfClass:[NSArray class]] && supportedRegions.count > 0 && regionCode.length > 0) {
        return ![supportedRegions containsObject:regionCode];
    }
    return NO;
}

static BOOL LPAppManagerIsURLHiddenForRegion(NSURL *url, NSString *regionCode) {
    static NSString *sSupportedRegionsKey = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sSupportedRegionsKey = LPAppManagerResolveCFStringSymbol("_kCFURLApplicationSupportedRegionsKey");
    });
    if (!url || !sSupportedRegionsKey) {
        return NO;
    }
    NSDictionary *vals = [url resourceValuesForKeys:@[sSupportedRegionsKey] error:nil];
    return LPAppManagerIsAppHiddenForRegion(vals, regionCode);
}

static void LPAppManagerPruneEmptyContainer(id container) {
    if (!container) return;
    LPRoot *root = [container root];
    if (root == container) return;
    if ([root purgatory] == container) return;
    if (![container isEmpty]) return;

    id parent = [container parentContainer];
    NSMutableArray *children = [parent children];
    if (parent != root || [children count] != 1) {
        [children removeObjectIdenticalTo:container];
        LPAppManagerPruneEmptyContainer(parent);
    }
}

static NSDictionary *LPAppManagerLoadAppMigrationPlist(void) {
    // Load macOS system app migration manifest if present on disk
    NSString *path = @"/System/Library/CoreServices/Dock.app/Contents/Resources/AppMigration.plist";
    NSDictionary *dict = [NSDictionary dictionaryWithContentsOfFile:path];
    if (!dict) {
        NSString *bundlePath = [[NSBundle mainBundle] pathForResource:@"AppMigration" ofType:@"plist"];
        if (bundlePath) {
            dict = [NSDictionary dictionaryWithContentsOfFile:bundlePath];
        }
    }
    return dict;
}

@implementation LPAppManager

+ (id)sharedManager {
    if (!sSharedAppManager) {
        char buf[1024];
        NSString *dbDir = nil;
        size_t len = confstr(_CS_DARWIN_USER_DIR, buf, sizeof(buf));
        if (len > 0 && len < sizeof(buf)) {
            strlcat(buf, "com.apple.dock.launchpad/db", sizeof(buf));
            dbDir = [NSString stringWithUTF8String:buf];
        }
        NSString *dbPath = [dbDir stringByAppendingPathComponent:@"db"];
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        NSFileManager *fm = [NSFileManager defaultManager];
        NSDictionary *attrs = @{NSFilePosixPermissions: @0700};

        if ([defaults boolForKey:@"ResetLaunchPad"]) {
            typedef bool (*OSVariantInternalFn)(const char *);
            OSVariantInternalFn variantFn = (OSVariantInternalFn)dlsym(RTLD_DEFAULT, "os_variant_allows_internal_security_policies");
            if (!variantFn || variantFn("com.apple.dock")) {
                [defaults removeObjectForKey:@"ResetLaunchPad"];
                CFPreferencesAppSynchronize(kCFPreferencesCurrentApplication);
                [fm removeItemAtPath:dbPath error:nil];
            }
        }

        BOOL isDir = NO;
        BOOL exists = [fm fileExistsAtPath:dbDir isDirectory:&isDir];
        if (!exists || !isDir) {
            if (exists && !isDir) {
                [fm removeItemAtPath:[dbDir stringByDeletingLastPathComponent] error:nil];
            }
            if (![fm createDirectoryAtPath:dbDir withIntermediateDirectories:YES attributes:attrs error:nil]) {
                NSLog(@"LaunchPad: Failed to create LaunchPad database path '%@'", dbDir);
            }
        } else {
            [fm setAttributes:attrs ofItemAtPath:[dbDir stringByDeletingLastPathComponent] error:nil];
        }

        sSharedAppManager = [[LPAppManager alloc] initAtPath:dbPath readOnly:NO];
    }
    return sSharedAppManager;
}

- (void)_setupAppStoreXPCService {
    xpc_connection_t conn = xpc_connection_create_mach_service("com.apple.dock.appstore",
                                                               dispatch_get_main_queue(),
                                                               XPC_CONNECTION_MACH_SERVICE_LISTENER);
    if (!conn) {
        os_log_t log = LPLogSpringboard();
        if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
            os_log_error(log, "Failed to set up com.apple.dock.appstore service");
        }
    } else {
        xpc_connection_set_event_handler(conn, ^(xpc_object_t event) {
            xpc_type_t type = xpc_get_type(event);
            if (type == XPC_TYPE_ERROR) {
                os_log_t log = LPLogSpringboard();
                if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
                    os_log_error(log, "AppStore XPC listener error: %s",
                                 xpc_dictionary_get_string(event, XPC_ERROR_KEY_DESCRIPTION) ?: "");
                }
            } else if (type == XPC_TYPE_CONNECTION) {
                xpc_connection_set_target_queue((xpc_connection_t)event, dispatch_get_main_queue());
                [self _acceptStoreConnection:event];
            } else {
                char *desc = xpc_copy_description(event);
                if (desc) {
                    os_log_t log = LPLogSpringboard();
                    if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
                        os_log_error(log, "Unexpected XPC event on appstore listener: %s", desc);
                    }
                    free(desc);
                }
            }
        });
        xpc_connection_resume(conn);
    }
    _appstore_connection = conn;
}

- (void)_acceptStoreConnection:(id)connectionObj {
    xpc_connection_t conn = (xpc_connection_t)connectionObj;
    xpc_connection_set_event_handler(conn, ^(xpc_object_t event) {
        xpc_type_t type = xpc_get_type(event);
        if (type == XPC_TYPE_ERROR) {
            os_log_t log = LPLogSpringboard();
            if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
                os_log_error(log, "AppStore XPC peer error: %s",
                             xpc_dictionary_get_string(event, XPC_ERROR_KEY_DESCRIPTION) ?: "");
            }
        } else if (type == XPC_TYPE_DICTIONARY) {
            uint64_t msgType = xpc_dictionary_get_uint64(event, "DASMessageType");
            switch (msgType) {
                case 1:
                    [self _appStoreXPCSPurchaseInitialMessage:conn dictionary:event];
                    break;
                case 2:
                    [self _appStoreXPCSPurchaseUpdateMessage:conn dictionary:event];
                    break;
                case 3:
                    [self _appStoreXPCSPurchaseCompleteMessage:conn dictionary:event];
                    break;
                case 4:
                    [self _appStoreXPCCredentialsRequestedMessage:conn dictionary:event];
                    break;
                default:
                    break;
            }
        } else {
            char *desc = xpc_copy_description(event);
            if (desc) {
                os_log_t log = LPLogSpringboard();
                if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
                    os_log_error(log, "Unexpected XPC object from appstore peer: %s", desc);
                }
                free(desc);
            }
        }
    });
    xpc_connection_resume(conn);
}

- (void)_pingStoreForUpdates {
    NSArray<NSString *> *storeIDs = [_storeAppsByStoreID allKeys];
    NSUInteger count = [storeIDs count];
    if (count == 0) {
        return;
    }
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        xpc_connection_t conn = xpc_connection_create_mach_service("com.apple.appstoreagent.legacy",
                                                                   dispatch_get_main_queue(), 0);
        if (!conn) {
            return;
        }
        xpc_connection_set_event_handler(conn, ^(xpc_object_t event) {
            (void)event;
        });
        xpc_connection_resume(conn);

        xpc_object_t arr = xpc_array_create(NULL, 0);
        for (NSUInteger i = 0; i < count; i++) {
            const char *utf8 = [storeIDs[i] UTF8String];
            if (utf8) {
                xpc_object_t s = xpc_string_create(utf8);
                xpc_array_append_value(arr, s);
            }
        }
        xpc_object_t msg = xpc_dictionary_create(NULL, NULL, 0);
        xpc_dictionary_set_uint64(msg, "DASMessageType", 1);
        xpc_dictionary_set_value(msg, "DASProductIDs", arr);

        xpc_connection_send_message_with_reply(conn, msg, dispatch_get_main_queue(), ^(xpc_object_t reply) {
            xpc_type_t type = xpc_get_type(reply);
            if (type == XPC_TYPE_ERROR) {
                if (reply == XPC_ERROR_CONNECTION_INVALID) {
                    fprintf(stderr, "Could not talk talk to the store!\n");
                } else if (reply == XPC_ERROR_CONNECTION_INTERRUPTED) {
                    fprintf(stderr, "Connection to store interrupted!\n");
                }
                return;
            }
            if (type != XPC_TYPE_DICTIONARY) {
                return;
            }
            xpc_object_t statuses = xpc_dictionary_get_value(reply, "DASProductIDsStatus");
            if (!statuses) {
                os_log_t log = LPLogSpringboard();
                if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
                    os_log_error(log, "AppStore ping reply missing DASProductIDsStatus");
                }
                return;
            }
            size_t replyCount = xpc_array_get_count(statuses);
            if (replyCount != count) {
                os_log_t log = LPLogSpringboard();
                if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
                    os_log_error(log, "AppStore ping reply count mismatch: expected %zu, got %zu", count, replyCount);
                }
                return;
            }
            for (size_t i = 0; i < replyCount; i++) {
                NSString *storeID = storeIDs[i];
                xpc_object_t item = xpc_array_get_value(statuses, i);
                uint64_t status = (xpc_get_type(item) == XPC_TYPE_DICTIONARY)
                    ? xpc_dictionary_get_uint64(item, "DASProductStatus")
                    : 0;
                LPDownloadingApp *app = self->_storeAppsByStoreID[storeID];
                if (app) {
                    switch (status) {
                        case 0:
                        case 6:
                            [app setState:7];
                            [self _appStoreAppCancelledOrError:app];
                            break;
                        case 1:
                        case 5:
                            [app setState:(long long)status];
                            break;
                        default:
                            break;
                    }
                }
            }
        });
    });
}

- (void)_appStoreAppCancelledOrError:(id)app {
    NSDictionary *userInfo = @{@"kLPAppManagerStoreApplicationKey": app};
    [_storeAppsByStoreID removeObjectForKey:[app storeID]];
    NSUInteger remaining = [_storeAppsByStoreID count];
    [[NSNotificationCenter defaultCenter] postNotificationName:@"kLPAppManagerApplicationStorePurchaseRemove"
                                                        object:self
                                                      userInfo:userInfo];
    if (remaining == 0 && _authorizationRef != NULL) {
        AuthorizationFree(_authorizationRef, kAuthorizationFlagDefaults);
        _authorizationRef = NULL;
    }
}

- (id)_appStoreUnknownAppThroughXPCInterface:(id)message {
    LPDownloadingApp *dlApp = [[LPDownloadingApp alloc] initWithInitialXPCMessage:message];
    if (!dlApp || [dlApp state] > 5) {
        return nil;
    }
    _storeAppsByStoreID[[dlApp storeID]] = dlApp;
    NSString *installPath = [dlApp installPath];
    NSSet *existingSet = _runnablesByBundleID[[dlApp bundleID]];

    LPRunnable *exactMatch = nil;
    LPRunnable *fallbackMatch = nil;
    for (LPRunnable *runnable in [existingSet copy]) {
        BOOL pathMatches = [[[runnable lastURL] path] isEqualToString:installPath];
        BOOL inMainRoot = ([runnable root] == _lproot);
        if (pathMatches) {
            if (inMainRoot) {
                exactMatch = runnable;
            } else {
                [self forgetRunnable:runnable];
            }
            break;
        }
        if (inMainRoot) {
            fallbackMatch = runnable;
        }
    }

    LPRunnable *matched = exactMatch ?: fallbackMatch;
    if (matched) {
        NSDictionary *userInfo = @{
            @"kLPAppManagerStoreApplicationKey": dlApp,
            @"kLPAppManagerRunnableKey": matched,
        };
        [[NSNotificationCenter defaultCenter] postNotificationName:@"kLPAppManagerApplicationStoreUpgrade"
                                                            object:self
                                                          userInfo:userInfo];
    } else {
        NSDictionary *userInfo = @{
            @"kLPAppManagerStoreApplicationKey": dlApp,
        };
        [[NSNotificationCenter defaultCenter] postNotificationName:@"kLPAppManagerApplicationStorePurchase"
                                                            object:self
                                                          userInfo:userInfo];
    }
    return dlApp;
}

- (void)_appStoreXPCSPurchaseInitialMessage:(id)conn dictionary:(id)dict {
    (void)conn;
    NSString *storeID = [LPDownloadingApp storeIDForXPCMessage:dict];
    if (!storeID) return;

    os_log_t log = LPLogSpringboard();
    if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
        os_log(log, "AppStore: Initial Message: %@", storeID);
    }
    if (!_storeAppsByStoreID[storeID]) {
        [self _appStoreUnknownAppThroughXPCInterface:dict];
    }
}

- (void)_appStoreXPCSPurchaseUpdateMessage:(id)conn dictionary:(id)dict {
    (void)conn;
    NSString *storeID = [LPDownloadingApp storeIDForXPCMessage:dict];
    if (!storeID) return;

    os_log_t log = LPLogSpringboard();
    if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
        os_log(log, "AppStore: Update Message: %@", storeID);
    }
    LPDownloadingApp *app = _storeAppsByStoreID[storeID];
    if (!app) {
        [self _appStoreUnknownAppThroughXPCInterface:dict];
    } else {
        [app processProgressXPCMessage:dict];
        if ([app state] == 7) {
            [self _appStoreAppCancelledOrError:app];
        }
    }
}

- (void)_appStoreXPCSPurchaseCompleteMessage:(id)conn dictionary:(id)dict {
    (void)conn;
    NSString *storeID = [LPDownloadingApp storeIDForXPCMessage:dict];
    if (!storeID) return;

    LPDownloadingApp *app = _storeAppsByStoreID[storeID];
    if (!app) return;

    long long oldState = [app state];
    [app processProgressXPCMessage:dict];
    long long newState = [app state];
    if (oldState == 6) return;

    os_log_t log = LPLogSpringboard();
    if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
        os_log(log, "AppStore: Completion Message: %@ %f %ld", storeID, (double)[app progress], (long)newState);
    }

    if (newState == 7 || newState == 0) {
        [self _appStoreAppCancelledOrError:app];
        return;
    }

    if ([app progress] == 1.0f) {
        NSDictionary *userInfo = @{@"kLPAppManagerStoreApplicationKey": app};
        NSString *installPath = [app installPath];
        id icon = [app icon];
        id miniIcon = [app miniIcon];
        BOOL needsNewApp = ([app representedRunnable] == nil && installPath != nil);
        BOOL isApplication = [app isApplication];

        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            LPApp *newApp = nil;
            if (needsNewApp) {
                NSURL *url = [NSURL fileURLWithPath:installPath isDirectory:YES];
                if (isApplication) {
                    newApp = [[LPApp alloc] initWithURL:url forScan:0];
                }
                [newApp setIcon:icon];
                [newApp setMiniIcon:miniIcon];
            }
            os_log_t bgLog = LPLogSpringboard();
            if (os_log_type_enabled(bgLog, OS_LOG_TYPE_DEFAULT)) {
                os_log(bgLog, "AppStore: Download Complete %@: %@", [app bundleID], [app installPath]);
            }
            dispatch_async(dispatch_get_main_queue(), ^{
                if (newApp) {
                    [self _cacheRunnable:newApp];
                    [app setRepresentedRunnable:newApp];
                }
                [[NSNotificationCenter defaultCenter] postNotificationName:@"kLPAppManagerApplicationStorePurchaseComplete"
                                                                    object:self
                                                                  userInfo:userInfo];
                [self->_storeAppsByStoreID removeObjectForKey:[app storeID]];
                if ([self->_storeAppsByStoreID count] == 0 && self->_authorizationRef != NULL) {
                    AuthorizationFree(self->_authorizationRef, kAuthorizationFlagDefaults);
                    self->_authorizationRef = NULL;
                }
            });
        });
    }
}

- (void)_appStoreXPCCredentialsRequestedMessage:(id)conn dictionary:(id)dict {
    (void)conn;
    (void)dict;
    [[NSNotificationCenter defaultCenter] postNotificationName:@"kLPAppManagerApplicationStoreLoginRequestedNotification"
                                                        object:self];
}

- (id)initAtPath:(id)path readOnly:(BOOL)readOnly {
    self = [super init];
    if (self) {
        _readOnly = readOnly;
        _stillScanning = YES;

        _storage = [[LPStorage alloc] initWithPath:path
                                          readOnly:readOnly
                          retrievingExistingValues:^(LPRoot *root, LPRoot *versRoot, NSSet *sources) {
            dispatch_async(dispatch_get_main_queue(), ^{
                self->_lproot = root;
                self->_lpversroot = versRoot;
                [self _processRootPages];
                [self _processInitialSources:sources];
                for (void (^waitingBlock)(LPRoot *, LPRoot *) in self->_rootWaitingBlocks) {
                    waitingBlock(root, versRoot);
                }
                self->_rootWaitingBlocks = nil;
                if (!self->_readOnly) {
                    [self _setupAppStoreXPCService];
                }
                [self _setupScreenTime];
                [self _addSiriAppIconObserver];
            });
        }];

        if (!_storage) {
            os_log_t log = LPLogSpringboard();
            if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
                os_log_error(log, "Failed to initialize storage at %@", path);
            }
            return nil;
        }

        NSString *layoutPlistPath = [[NSBundle mainBundle] pathForResource:@"LaunchPadLayout" ofType:@"plist"];
        if (layoutPlistPath) {
            NSDictionary *plist = [[NSDictionary alloc] initWithContentsOfFile:layoutPlistPath];
            NSArray *exceptions = plist[@"launchpad"][@"version_exceptions"];
            if ([exceptions count] > 0) {
                _appVersionExceptions = [[NSSet alloc] initWithArray:exceptions];
            }
        }

        _scanningQueue = [[ECLimitQueue alloc] initWithName:"LPAppManager-scanning-queue"];
        _sources = [[NSMutableArray alloc] initWithCapacity:0];
        _sourcesByUUID = [[NSMutableDictionary alloc] initWithCapacity:0];
        _storeAppsByStoreID = [[NSMutableDictionary alloc] initWithCapacity:0];
        _appPathsBeingProcessed = [[NSMutableSet alloc] initWithCapacity:0];
    }
    return self;
}

- (void)dealloc {
    [self invalidate];
    for (LPAppSource *source in _sources) {
        [source setOwningManager:nil];
    }
    if (_rescanTimer) {
        dispatch_source_cancel(_rescanTimer);
        _rescanTimer = nil;
    }
    if (_authorizationRef != NULL) {
        AuthorizationFree(_authorizationRef, kAuthorizationFlagDefaults);
        _authorizationRef = NULL;
    }
    if (sSharedAppManager == self) {
        sSharedAppManager = nil;
    }
}

- (void)invalidate {
    if (_invalidated) {
        return;
    }
    _invalidated = YES;
    [self _removeSiriAppIconObserver];
    if (sSharedAppManager == self) {
        sSharedAppManager = nil;
    }
    if (_appstore_connection) {
        xpc_connection_cancel(_appstore_connection);
        _appstore_connection = nil;
    }
    [_storage invalidate];
    [[NSNotificationCenter defaultCenter] postNotificationName:@"kLPAppManagerInvalidatedNotification"
                                                        object:self];
}

- (id)sources {
    return [NSArray arrayWithArray:_sources];
}

- (id)applicationSources {
    NSMutableArray *result = [NSMutableArray array];
    for (LPAppSource *source in _sources) {
        [result addObject:source];
    }
    return result;
}

- (BOOL)isStillScanning {
    if (_addingSources) {
        return YES;
    }
    if ([_sources count] == 0) {
        return YES;
    }
    for (LPAppSource *source in _sources) {
        if (![source initialBringupComplete]) {
            return YES;
        }
    }
    return NO;
}

- (void)observeValueForKeyPath:(id)keyPath ofObject:(id)object change:(id)change context:(void *)context {
    if (context == &sSourceBringupKVOContext) {
        BOOL scanning = [self isStillScanning];
        if (scanning != [self sourcesStillScanning]) {
            [self setSourcesStillScanning:scanning];
        }
    } else {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    }
}

- (void)_addSource:(id)source {
    if (!source) return;
    [self willChangeValueForKey:@"sources"];
    [source setOwningManager:self];
    [_sources addObject:source];
    NSString *uuid = [source uuid];
    if (uuid) {
        _sourcesByUUID[uuid] = source;
    }
    [source addObserver:self forKeyPath:@"initialBringupComplete" options:0 context:&sSourceBringupKVOContext];
    [_storage registerAppSourceWithStorage:source];
    [self didChangeValueForKey:@"sources"];
}

- (void)_removeSource:(id)source {
    if (!source) return;
    [self willChangeValueForKey:@"sources"];
    [source setOwningManager:nil];
    [_storage unregisterAppSourceWithStorage:source];
    [source removeObserver:self forKeyPath:@"initialBringupComplete"];
    [_sources removeObject:source];
    NSString *uuid = [source uuid];
    if (uuid) {
        [_sourcesByUUID removeObjectForKey:uuid];
    }
    [self didChangeValueForKey:@"sources"];
}

- (void)forgetRunnable:(id)runnable {
    NSString *bundleID = [runnable bundleIdentifier];
    NSMutableSet *set = bundleID ? _runnablesByBundleID[bundleID] : nil;
    if ([runnable isKindOfClass:[LPApp class]]) {
        NSString *uuid = [runnable uuid];
        if (uuid) {
            [_appsByUUID removeObjectForKey:uuid];
        }
    }
    [set removeObject:runnable];
    if (set && [set count] == 0 && bundleID) {
        [_runnablesByBundleID removeObjectForKey:bundleID];
    }
    if ([runnable root] == _lpversroot) {
        NSMutableArray *stashed = bundleID ? _stashedVersionApps[bundleID] : nil;
        if (stashed) {
            NSUInteger idx = [stashed indexOfObjectIdenticalTo:runnable];
            if (idx != NSNotFound) {
                [stashed removeObjectAtIndex:idx];
                if ([stashed count] == 0) {
                    [_stashedVersionApps removeObjectForKey:bundleID];
                }
            }
        }
        [[[runnable parentContainer] children] removeObject:runnable];
        if ([_screenTimeController isEnabled]) {
            [_screenTimeController setApplications:[_runnablesByBundleID allKeys]];
        }
    }
}

- (void)regionOrHiddenAppEligibilityChanged:(id)newRegionCode {
    NSString *storedRegion = [_storage regionCode];
    if (newRegionCode && (!storedRegion || ![storedRegion isEqualToString:newRegionCode])) {
        LPCompletionBlock *regionUpdateGuard = [[LPCompletionBlock alloc] initCompletionBlock:^{
            [self->_storage updateRegionCode];
        }];
        (void)regionUpdateGuard;
    }

    NSArray *allApps = [_appsByUUID allValues];
    for (LPApp *app in allApps) {
        [app resolveURLFromBookMark:YES url:^(NSURL *url) {
            if (url && LPAppManagerIsURLHiddenForRegion(url, newRegionCode)) {
                NSDictionary *userInfo = @{@"kLPAppManagerRunnableKey": app};
                [[NSNotificationCenter defaultCenter] postNotificationName:@"kLPAppManagerRunnableDeleted"
                                                                    object:self
                                                                  userInfo:userInfo];
            }
        }];
    }

    for (LPAppSource *source in [self sources]) {
        if ([source location] == 1) {
            [source rescan];
        }
    }
}

- (BOOL)pathValidForApplications:(id)path {
    if ([path isEqualToString:@"/"]) {
        return YES;
    }
    if ([path length] == 0) {
        return NO;
    }
    if ([[path lastPathComponent] hasPrefix:@"."]) {
        return NO;
    }
    NSURL *url = [NSURL fileURLWithPath:path];
    id isPackageVal = nil;
    if ([url getResourceValue:&isPackageVal forKey:NSURLIsPackageKey error:nil]) {
        if ([isPackageVal boolValue]) {
            return NO;
        }
    }
    return [self pathValidForApplications:[path stringByDeletingLastPathComponent]];
}

- (void)roots:(id)block {
    void (^rootsBlock)(LPRoot *, LPRoot *) = block;
    if (!_lproot) {
        if (!_rootWaitingBlocks) {
            _rootWaitingBlocks = [[NSMutableArray alloc] initWithCapacity:0];
        }
        if (rootsBlock) {
            [_rootWaitingBlocks addObject:[rootsBlock copy]];
        }
    } else {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (rootsBlock) {
                rootsBlock(self->_lproot, self->_lpversroot);
            }
        });
    }
}

- (void)scanForApplicationsAtPath:(id)path fromSource:(id)source options:(unsigned long long)options completion:(id)completionObj {
    dispatch_block_t completion = completionObj;
    BOOL checkMissing = ((options >> 3) & 1) != 0;
    BOOL isUserAdded = (options & 0x10) != 0;
    BOOL singleItem = ((options >> 1) & 1) != 0;
    BOOL recurse = (options & 1) != 0;

    LPCompletionBlock *context = [[LPCompletionBlock alloc] initCompletionBlock:^(unsigned int scanID) {
        if (checkMissing) {
            LPCompletionBlock *missingCtx = [[LPCompletionBlock alloc] initCompletionBlock:^{
                if (completion) completion();
            }];
            [missingCtx setIdentifier:scanID];
            [self _checkForMissingApplicationsAtPath:path withLatestScanIdentifier:scanID withCompletion:missingCtx];
        } else if (completion) {
            completion();
        }
    }];
    if (isUserAdded) {
        [context setUserinfo:@{@"userAdded": @YES}];
    }

    [_scanningQueue async:^{
        if (![self pathValidForApplications:[path stringByDeletingLastPathComponent]]) {
            return;
        }
        NSURL *url = [NSURL fileURLWithPath:path];
        id isPackageObj = nil;
        BOOL isPackage = NO;
        if ([url getResourceValue:&isPackageObj forKey:NSURLIsPackageKey error:nil]) {
            isPackage = [isPackageObj boolValue];
        }

        unsigned int scanID = ++self->_scanIdentifier;
        [context setIdentifier:scanID];

        if (singleItem) {
            BOOL isLink = NO;
            BOOL preventRecursion = NO;
            [self _processScannedApplicationURL:(__bridge CFURLRef)url
                          unresolvedSymlinkPath:nil
                                     fromSource:source
                                         isLink:&isLink
                               preventRecursion:&preventRecursion
                                    withContext:context];
            if (isLink) {
                NSString *resolvedPath = [[path stringByResolvingSymlinksInPath] stringByStandardizingPath];
                NSURL *resolvedURL = [NSURL fileURLWithPath:resolvedPath];
                isLink = NO;
                preventRecursion = NO;
                [self _processScannedApplicationURL:(__bridge CFURLRef)resolvedURL
                              unresolvedSymlinkPath:path
                                         fromSource:source
                                             isLink:&isLink
                                   preventRecursion:&preventRecursion
                                        withContext:context];
                if (!isLink && !preventRecursion && recurse) {
                    NSMutableSet *linksFollowed = [NSMutableSet setWithObject:resolvedPath];
                    [self _scanForApplicationsAtPath:resolvedPath
                               symlinkUnresolvedPath:path
                                          fromSource:source
                                       linksFollowed:linksFollowed
                                             recurse:YES
                                         withContext:context];
                }
            } else if (!isPackage && !preventRecursion && recurse) {
                NSString *resolvedPath = [[path stringByResolvingSymlinksInPath] stringByStandardizingPath];
                [self _scanForApplicationsAtPath:resolvedPath
                           symlinkUnresolvedPath:path
                                      fromSource:source
                                   linksFollowed:nil
                                         recurse:recurse
                                     withContext:context];
            }
        } else if (!isPackage) {
            NSString *resolvedPath = [[path stringByResolvingSymlinksInPath] stringByStandardizingPath];
            [self _scanForApplicationsAtPath:resolvedPath
                       symlinkUnresolvedPath:path
                                  fromSource:source
                               linksFollowed:nil
                                     recurse:recurse
                                 withContext:context];
        }
    }];
}

- (void)notePathMissing:(id)path fromSource:(id)source completion:(id)completionObj {
    (void)source;
    dispatch_block_t completion = completionObj;
    LPCompletionBlock *ctx = [[LPCompletionBlock alloc] initCompletionBlock:^{
        if (completion) completion();
    }];
    for (NSString *comp in [path pathComponents]) {
        if ([comp hasPrefix:@"."]) {
            return;
        }
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        [self _checkForMissingApplicationsAtPath:path withLatestScanIdentifier:UINT_MAX withCompletion:ctx];
    });
}

- (void)checkMissingAliasesFromSource:(id)source completion:(id)completionObj {
    (void)source;
    dispatch_block_t completion = completionObj;
    LPCompletionBlock *ctx = [[LPCompletionBlock alloc] initCompletionBlock:^{
        if (completion) completion();
    }];
    dispatch_async(dispatch_get_main_queue(), ^{
        [self->_appsByUUID enumerateKeysAndObjectsUsingBlock:^(id key, LPRunnable *app, BOOL *stop) {
            (void)key;
            (void)stop;
            if ([app isAlias]) {
                [self _checkRunnablePossibleMissingRunnable:app withCompletion:ctx];
            }
        }];
    });
}

- (id)appsMatchingBundleID:(id)bundleID {
    return [_runnablesByBundleID[bundleID] allObjects];
}

- (void)_sendStoreXPCMessage:(id)messageObj {
    xpc_object_t msg = (xpc_object_t)messageObj;
    xpc_connection_t conn = xpc_connection_create_mach_service("com.apple.appstoreagent.legacy",
                                                               dispatch_get_main_queue(), 0);
    if (!conn) return;
    xpc_connection_set_event_handler(conn, ^(xpc_object_t event) {
        (void)event;
    });
    xpc_connection_resume(conn);
    xpc_connection_send_message(conn, msg);
}

- (BOOL)_addResumeAuthorizationToMessage:(id)messageObj {
    xpc_object_t msg = (xpc_object_t)messageObj;
    BOOL hadExisting = (_authorizationRef != NULL);
    if (!_authorizationRef) {
        OSStatus status = AuthorizationCreate(NULL, kAuthorizationEmptyEnvironment, kAuthorizationFlagDefaults, &_authorizationRef);
        if (status != errAuthorizationSuccess) {
            os_log_t log = LPLogSpringboard();
            if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
                os_log_error(log, "Authorization create failed for resume. %d", (int)status);
            }
            return NO;
        }
    }

    AuthorizationItem rightItem = {"system.install.app-store-software", 0, NULL, 0};
    AuthorizationRights rights = {1, &rightItem};
    OSStatus status = AuthorizationCopyRights(_authorizationRef, &rights, kAuthorizationEmptyEnvironment,
                                              kAuthorizationFlagInteractionAllowed | kAuthorizationFlagExtendRights, NULL);
    if (status != errAuthorizationSuccess && hadExisting) {
        AuthorizationFree(_authorizationRef, kAuthorizationFlagDefaults);
        _authorizationRef = NULL;
        return [self _addResumeAuthorizationToMessage:msg];
    }
    if (status == errAuthorizationSuccess) {
        AuthorizationExternalForm extForm;
        status = AuthorizationMakeExternalForm(_authorizationRef, &extForm);
        if (status == errAuthorizationSuccess) {
            xpc_dictionary_set_data(msg, "authorization", extForm.bytes, sizeof(extForm.bytes));
            return YES;
        } else {
            os_log_t log = LPLogSpringboard();
            if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
                os_log_error(log, "Failed to externalize authorization ref. %d", (int)status);
            }
            return NO;
        }
    }

    AuthorizationFree(_authorizationRef, kAuthorizationFlagDefaults);
    _authorizationRef = NULL;
    os_log_t log = LPLogSpringboard();
    if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
        os_log_error(log, "Failed to get %{public}s entitlement. %d. This process is not properly signed.",
                     rightItem.name, (int)status);
    }
    return NO;
}

- (void)pauseDownloadingApp:(id)app {
    if ([app state] == 5) return;
    xpc_object_t msg = xpc_dictionary_create(NULL, NULL, 0);
    xpc_dictionary_set_uint64(msg, "DASMessageType", 2);
    const char *storeID = [[app storeID] UTF8String];
    if (storeID) {
        xpc_dictionary_set_string(msg, "DASProductID", storeID);
    }
    [self _sendStoreXPCMessage:msg];
}

- (void)resumeDownloadingApp:(id)app {
    if ([app state] != 5) return;
    xpc_object_t msg = xpc_dictionary_create(NULL, NULL, 0);
    xpc_dictionary_set_uint64(msg, "DASMessageType", 3);
    const char *storeID = [[app storeID] UTF8String];
    if (storeID) {
        xpc_dictionary_set_string(msg, "DASProductID", storeID);
    }
    [self _addResumeAuthorizationToMessage:msg];
    [self _sendStoreXPCMessage:msg];
}

- (void)cancelDownloadingApp:(id)app {
    xpc_object_t msg = xpc_dictionary_create(NULL, NULL, 0);
    xpc_dictionary_set_uint64(msg, "DASMessageType", 4);
    const char *storeID = [[app storeID] UTF8String];
    if (storeID) {
        xpc_dictionary_set_string(msg, "DASProductID", storeID);
    }
    [self _sendStoreXPCMessage:msg];
}

- (void)_processRootPages {
    NSString *storedLoc = [_storage localization];
    NSString *storedReg = [_storage regionCode];
    NSString *curLoc = [LPStorage currentLocalization];
    NSString *curReg = [LPStorage currentRegionCode];

    BOOL locChanged = (curLoc != nil) && (!storedLoc || ![storedLoc isEqualToString:curLoc]);
    BOOL regChanged = (curReg != nil) && (!storedReg || ![storedReg isEqualToString:curReg]);

    BOOL updatedROSP = [[[[self storage] dbInfo] objectForKey:@"UpdatedForROSP"] boolValue];
    BOOL updatedITunesSplit = [[[[self storage] dbInfo] objectForKey:@"UpdatedForiTunesSplit"] boolValue];

    Class runnableClass = [LPRunnable class];
    Class downloadingClass = [LPDownloadingApp class];
    NSMutableArray *allRunnables = [NSMutableArray array];

    void (^processItem)(id, NSMutableDictionary *, NSMutableSet *) = ^(id item, NSMutableDictionary *seenByPath, NSMutableSet *duplicates) {
        if ([item isKindOfClass:runnableClass]) {
            LPRunnable *r = item;
            NSString *path = [[r lastURL] path];
            [self _cacheRunnable:r];
            [allRunnables addObject:r];
            if (path) {
                LPRunnable *existing = seenByPath[path];
                if (!existing) {
                    seenByPath[path] = r;
                } else {
                    if ([r parentPage] == [r parentContainer] && [existing parentPage] != [existing parentContainer]) {
                        [duplicates addObject:existing];
                        seenByPath[path] = r;
                    } else {
                        [duplicates addObject:r];
                    }
                }
            }
        } else if ([item isKindOfClass:downloadingClass]) {
            LPDownloadingApp *dl = item;
            NSString *sid = [dl storeID];
            if (sid) {
                self->_storeAppsByStoreID[sid] = dl;
            }
        }
    };

    void (^scanRoot)(LPRoot *) = ^(LPRoot *root) {
        NSMutableDictionary *seenByPath = [NSMutableDictionary dictionary];
        NSMutableSet *duplicates = [NSMutableSet set];
        [root iterateChildren:^(id item) {
            processItem(item, seenByPath, duplicates);
        }];
        [[root purgatory] iterateChildren:^(id item) {
            processItem(item, seenByPath, duplicates);
        }];
        for (LPItem *dup in duplicates) {
            id parent = [dup parentContainer];
            if (![parent isKindOfClass:downloadingClass]) {
                os_log_t log = LPLogSpringboard();
                if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
                    os_log(log, "Removing duplicate entry %@ at %@", dup, [(LPRunnable *)dup lastURL]);
                }
                [[parent children] removeObject:dup];
                LPAppManagerPruneEmptyContainer(parent);
            }
        }
    };

    scanRoot(_lproot);
    [[_lpversroot purgatory] iterateChildren:^(id item) {
        if ([item isKindOfClass:runnableClass]) {
            [self _cacheRunnable:item];
            [self _cacheStashedApp:item];
        }
    }];

    [self _pingStoreForUpdates];

    NSMutableArray *postResolveHandlers = [NSMutableArray arrayWithCapacity:0];
    NSMutableArray *completionGuards = [NSMutableArray arrayWithCapacity:0];

    __block LPCompletionBlock *locGuard = nil;
    void (^locHandler)(LPRunnable *, NSURL *) = ^(LPRunnable *app, NSURL *url) {
        (void)app;
        if (url) {
            [self->_scanningQueue async:^{
                [self _source:nil atURL:url withContext:locGuard];
            }];
        }
    };
    if (locChanged) {
        locGuard = [[LPCompletionBlock alloc] initCompletionBlock:^{
            [self->_storage updateLocalization];
        }];
        [completionGuards addObject:locGuard];
        if (storedLoc) {
            [postResolveHandlers addObject:[locHandler copy]];
        }
    }

    void (^regHandler)(LPRunnable *, NSURL *) = ^(LPRunnable *app, NSURL *url) {
        if (url && LPAppManagerIsURLHiddenForRegion(url, curReg)) {
            NSDictionary *userInfo = @{@"kLPAppManagerRunnableKey": app};
            [[NSNotificationCenter defaultCenter] postNotificationName:@"kLPAppManagerRunnableDeleted"
                                                                object:self
                                                              userInfo:userInfo];
        }
    };
    if (regChanged) {
        LPCompletionBlock *regGuard = [[LPCompletionBlock alloc] initCompletionBlock:^{
            [self->_storage updateRegionCode];
        }];
        [completionGuards addObject:regGuard];
        if (storedReg) {
            [postResolveHandlers addObject:[regHandler copy]];
        }
    }

    __block NSDictionary *moveMap = nil;
    __block NSDictionary *removeMap = nil;
    LPCompletionBlock *migrationGuard = nil;
    if (!updatedROSP || !updatedITunesSplit) {
        migrationGuard = [[LPCompletionBlock alloc] initCompletionBlock:^{
            [self->_storage setDBInfoValue:@YES forKey:@"UpdatedForROSP"];
            [self->_storage setDBInfoValue:@YES forKey:@"UpdatedForiTunesSplit"];
        }];
        [completionGuards addObject:migrationGuard];
        NSDictionary *migrationPlist = LPAppManagerLoadAppMigrationPlist();
        if (migrationPlist) {
            moveMap = migrationPlist[@"move"];
            removeMap = migrationPlist[@"remove_file"];
            void (^migrationHandler)(LPRunnable *, NSURL *) = ^(LPRunnable *app, NSURL *url) {
                NSString *resolvedPath = url ? [url path] : [[app lastURL] path];
                if (!resolvedPath) return;
                NSString *removeAction = removeMap[resolvedPath];
                if (removeAction && [removeAction isEqualToString:@"always"]) {
                    [self->_scanningQueue async:^{
                        [self _checkRunnablePossibleMissingRunnable:app withCompletion:nil];
                    }];
                } else {
                    NSString *movedPath = moveMap[resolvedPath];
                    if (movedPath) {
                        NSURL *movedURL = [NSURL fileURLWithPath:movedPath];
                        [self->_scanningQueue async:^{
                            [self _source:nil atURL:movedURL withContext:migrationGuard];
                        }];
                    }
                }
            };
            [postResolveHandlers addObject:[migrationHandler copy]];
        }
    }

    if ([postResolveHandlers count] > 0) {
        for (LPRunnable *app in allRunnables) {
            [app resolveURLFromBookMark:YES url:^(NSURL *url) {
                for (void (^handler)(LPRunnable *, NSURL *) in postResolveHandlers) {
                    handler(app, url);
                }
            }];
        }
        [completionGuards removeAllObjects];
    }
}

- (void)_processInitialSources:(id)existingSources {
    _addingSources = YES;
    NSMutableDictionary *byLocation = [NSMutableDictionary dictionaryWithCapacity:3];
    for (LPAppSource *src in existingSources) {
        long long loc = [src location];
        if (loc != 0) {
            byLocation[@(loc)] = src;
        }
    }

    void (^ensureLocation)(long long) = ^(long long loc) {
        LPAppSource *src = byLocation[@(loc)];
        if (!src) {
            src = [[LPAppSource alloc] initForLocation:loc];
        }
        [self _addSource:src];
    };

    ensureLocation(1); // /System/Applications
    ensureLocation(2); // /Applications
    ensureLocation(6); // /System/Volumes/Preboot/Cryptexes/App/System/Applications
    ensureLocation(3); // ~/Applications
    ensureLocation(4); // /Users/Shared
    ensureLocation(5); // /AppleInternal/Applications

    _addingSources = NO;
    if (![self isStillScanning]) {
        [self setSourcesStillScanning:NO];
    }
}

- (void)_setupScreenTime {
    _screenTimeController = [[ECScreenTimeController alloc] initWithPolicyChangedCompletion:^(ECScreenTimeController *ctrl, NSDictionary *policies) {
        (void)ctrl;
        for (NSString *bundleID in policies) {
            BOOL restricted = [policies[bundleID] boolValue];
            NSSet *runnables = self->_runnablesByBundleID[bundleID];
            [runnables enumerateObjectsUsingBlock:^(LPRunnable *r, BOOL *stop) {
                (void)stop;
                [r setIsRestricted:restricted];
            }];
        }
    } stateChangedCompletion:^(ECScreenTimeController *ctrl, BOOL enabled) {
        if (enabled) {
            [ctrl setApplications:[self->_runnablesByBundleID allKeys]];
        } else {
            [self->_runnablesByBundleID enumerateKeysAndObjectsUsingBlock:^(id key, NSSet *runnables, BOOL *stop) {
                (void)key;
                (void)stop;
                [runnables enumerateObjectsUsingBlock:^(LPRunnable *r, BOOL *s2) {
                    (void)s2;
                    if ([r isRestricted]) {
                        [r setIsRestricted:NO];
                    }
                }];
            }];
        }
    }];

    if ([_screenTimeController isEnabled]) {
        [_screenTimeController setApplications:[_runnablesByBundleID allKeys]];
    }
}

- (void)_addSiriAppIconObserver {
    __weak LPAppManager *weakSelf = self;
    _siriAppIconObserver = [[NSNotificationCenter defaultCenter] addObserverForName:@"SiriDockIconChangeNotification"
                                                                             object:nil
                                                                              queue:[NSOperationQueue mainQueue]
                                                                         usingBlock:^(NSNotification *note) {
        (void)note;
        [weakSelf _updateSiriAppIcons];
    }];
}

- (void)_updateInfoForAppsWithBundleID:(id)bundleID {
    for (LPRunnable *app in [self appsMatchingBundleID:bundleID]) {
        [app updateInfoFromRunnable:app];
    }
}

- (id)_siriAppBundleIDs {
    return @[@"com.apple.Siri", @"com.apple.siri.launcher", @"com.apple.campo"];
}

- (void)syncSiriAIEnablementIfNeeded {
    extern BOOL LPIsSiriAIEnabled(void);
    static int sLastSiriAIState = -1;
    BOOL enabled = LPIsSiriAIEnabled();
    int curState = enabled ? 1 : 0;
    if (sLastSiriAIState == curState) return;
    sLastSiriAIState = curState;

    NSString *activeBid   = enabled ? @"com.apple.campo" : @"com.apple.siri.launcher";
    NSString *inactiveBid = enabled ? @"com.apple.siri.launcher" : @"com.apple.campo";
    NSString *activePath  = enabled ? @"/System/Applications/Siri AI.app" : @"/System/Applications/Siri.app";

    // Remove the inactive Siri app if currently present in the grid
    NSArray *inactiveApps = [[self appsMatchingBundleID:inactiveBid] copy];
    for (LPApp *oldApp in inactiveApps) {
        id parent = [oldApp parentContainer];
        if (parent) {
            [[parent children] removeObjectIdenticalTo:oldApp];
            LPAppManagerPruneEmptyContainer(parent);
        }
        [self forgetRunnable:oldApp];
    }

    // Ensure the active Siri app is present in Launchpad
    NSArray *activeApps = [self appsMatchingBundleID:activeBid];
    if (activeApps.count == 0 && [[NSFileManager defaultManager] fileExistsAtPath:activePath]) {
        [self scanForApplicationsAtPath:activePath fromSource:nil options:0x2 completion:nil];
    }
}

- (void)_updateSiriAppIcons {
    for (NSString *bundleID in [self _siriAppBundleIDs]) {
        [self _updateInfoForAppsWithBundleID:bundleID];
    }
}

- (void)_removeSiriAppIconObserver {
    if (_siriAppIconObserver) {
        [[NSNotificationCenter defaultCenter] removeObserver:_siriAppIconObserver];
        _siriAppIconObserver = nil;
    }
}

- (void)_matchRunnable:(id)targetRunnable
              withPath:(id)targetPath
           toRunnables:(id)candidates
               checked:(id)checked
              withURLS:(id)urlsByRunnable
           returnBlock:(id)blockObj {
    void (^returnBlock)(LPRunnable *, NSMutableSet *) = blockObj;
    LPRunnable *candidate = [candidates anyObject];
    if (!candidate) {
        if (returnBlock) {
            returnBlock(nil, checked);
        }
        return;
    }

    NSString *candidatePath = [urlsByRunnable objectForKey:candidate];
    [checked addObject:candidate];
    [candidates removeObject:candidate];

    if ([candidatePath isEqualToString:targetPath]) {
        if (returnBlock) {
            returnBlock(candidate, checked);
        }
    } else {
        [candidate resolveURLFromBookMark:YES updateVersion:YES url:^(NSURL *resolvedURL, LPVersionNumber version) {
            (void)version;
            dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
                NSString *resolvedPath = [[resolvedURL path] stringByResolvingSymlinksInPath];
                dispatch_async(dispatch_get_main_queue(), ^{
                    if (!resolvedPath) {
                        if ([candidate root] == self->_lpversroot) {
                            [self forgetRunnable:candidate];
                            return;
                        }
                    }
                    if ([resolvedPath isEqualToString:targetPath]) {
                        if (returnBlock) {
                            returnBlock(candidate, checked);
                        }
                    } else {
                        [self _matchRunnable:targetRunnable
                                    withPath:targetPath
                                 toRunnables:candidates
                                     checked:checked
                                    withURLS:urlsByRunnable
                                 returnBlock:returnBlock];
                    }
                });
            });
        }];
    }
}

- (void)_findExistingRunnableMatching:(id)runnable
                               atPath:(id)path
                          resolveURLs:(BOOL)resolveURLs
                         withExisting:(id)blockObj {
    void (^completion)(LPRunnable *, NSSet *) = blockObj;
    NSString *bundleID = [runnable bundleIdentifier];
    NSMutableSet *candidates = bundleID ? [_runnablesByBundleID[bundleID] mutableCopy] : nil;
    NSMutableSet *checked = [NSMutableSet set];
    Class targetClass = [runnable class];

    if (!path) {
        if (completion) {
            completion(nil, nil);
        }
        return;
    }

    NSMapTable *urlsByRunnable = [NSMapTable mapTableWithKeyOptions:NSPointerFunctionsStrongMemory
                                                       valueOptions:NSPointerFunctionsStrongMemory];
    NSArray *allApps = [_appsByUUID allValues];
    if (!candidates) {
        candidates = [NSMutableSet set];
    }

    for (LPRunnable *cand in candidates) {
        if ([cand isKindOfClass:targetClass]) {
            NSString *candPath = [[cand lastURL] path];
            if (candPath) {
                [urlsByRunnable setObject:candPath forKey:cand];
            }
        }
    }

    for (LPRunnable *app in allApps) {
        NSString *appPath = [[app lastURL] path];
        if ([appPath isEqualToString:path]) {
            [urlsByRunnable setObject:appPath forKey:app];
            [candidates addObject:app];
        }
    }

    [self _matchRunnable:runnable
                withPath:path
             toRunnables:candidates
                 checked:checked
                withURLS:urlsByRunnable
             returnBlock:^(LPRunnable *found, NSMutableSet *checkedSet) {
        (void)checkedSet;
        if (!found && resolveURLs) {
            [self _findExistingRunnableMatching:runnable atPath:path resolveURLs:NO withExisting:completion];
        } else {
            if (completion) {
                completion(found, checked);
            }
        }
    }];
}

- (id)_downloadingStoreAppMatchingApp:(id)app {
    NSString *bundleID = [app bundleIdentifier];
    for (LPDownloadingApp *dlApp in [_storeAppsByStoreID allValues]) {
        if ([[dlApp bundleID] isEqualToString:bundleID]) {
            return dlApp;
        }
    }
    return nil;
}

- (void)_cacheRunnable:(id)runnable {
    NSString *bundleID = [runnable bundleIdentifier];
    if (!_runnablesByBundleID) {
        _runnablesByBundleID = [[NSMutableDictionary alloc] initWithCapacity:0];
    }
    NSMutableSet *set = bundleID ? _runnablesByBundleID[bundleID] : nil;
    if (!set && bundleID) {
        set = [NSMutableSet setWithCapacity:0];
        _runnablesByBundleID[bundleID] = set;
    }
    [set addObject:runnable];

    if ([runnable isKindOfClass:[LPApp class]]) {
        if (!_appsByUUID) {
            _appsByUUID = [[NSMutableDictionary alloc] initWithCapacity:0];
        }
        NSString *uuid = [runnable uuid];
        if (uuid) {
            _appsByUUID[uuid] = runnable;
        }
        if ([_screenTimeController isEnabled]) {
            [_screenTimeController setApplications:[_runnablesByBundleID allKeys]];
            BOOL restricted = [_screenTimeController isApplicationRestrictedWithBundleID:bundleID] != 0;
            [runnable setIsRestricted:restricted];
        }
    }
}

- (void)_cacheStashedApp:(id)app {
    if (!_stashedVersionApps) {
        _stashedVersionApps = [[NSMutableDictionary alloc] initWithCapacity:0];
    }
    NSString *bundleID = [app bundleIdentifier];
    if (!bundleID) return;

    NSMutableArray *list = _stashedVersionApps[bundleID];
    if (!list) {
        list = [NSMutableArray array];
        _stashedVersionApps[bundleID] = list;
    }
    NSUInteger count = [list count];
    if (count == 0) {
        [list addObject:app];
    } else {
        NSUInteger insertIdx = [list indexOfObject:app
                                    inSortedRange:NSMakeRange(0, count)
                                          options:NSBinarySearchingInsertionIndex
                                  usingComparator:^NSComparisonResult(LPRunnable *a, LPRunnable *b) {
            LPVersionNumber v1 = a ? [a lastKnownVersion] : LPAppManagerNullVersion();
            LPVersionNumber v2 = b ? [b lastKnownVersion] : LPAppManagerNullVersion();
            return LPAppManagerCompareVersions(v1, v2);
        }];
        [list insertObject:app atIndex:insertIdx];
    }
}

- (void)_stashUnusedAppVersion:(id)app {
    [self _cacheRunnable:app];
    [self _cacheStashedApp:app];
    [_lpversroot addItemToPurgatory:app];
}

- (void)_swapRunnable:(id)existing withRunnable:(id)replacement stashExisting:(BOOL)stashExisting {
    if (stashExisting) {
        id snap = [existing snapshotForStorage:NO deepCopy:NO];
        [self _stashUnusedAppVersion:snap];
    }
    NSString *oldBundleID = [existing bundleIdentifier];
    [existing updateInfoFromRunnable:replacement];
    NSString *newBundleID = [existing bundleIdentifier];
    if (![oldBundleID isEqualToString:newBundleID]) {
        [self _bundleIDForRunnable:existing changedFrom:oldBundleID to:newBundleID];
    }
}

- (void)_bundleIDForRunnable:(id)runnable changedFrom:(id)oldBundleID to:(id)newBundleID {
    NSMutableSet *oldSet = oldBundleID ? _runnablesByBundleID[oldBundleID] : nil;
    NSMutableSet *newSet = newBundleID ? _runnablesByBundleID[newBundleID] : nil;
    [oldSet removeObject:runnable];
    if (oldBundleID && [oldSet count] == 0) {
        [_runnablesByBundleID removeObjectForKey:oldBundleID];
    }
    if (!newSet && newBundleID) {
        newSet = [NSMutableSet setWithCapacity:0];
        _runnablesByBundleID[newBundleID] = newSet;
    }
    [newSet addObject:runnable];
}

- (void)_source:(id)source atURL:(id)urlObj withContext:(id)context {
    (void)source;
    NSURL *url = urlObj;
    BOOL isBeta = NO;

    if (url) {
        static NSString *sSupportedRegionsKey = nil;
        static NSString *sIsBetaKey = nil;
        static dispatch_once_t onceToken;
        dispatch_once(&onceToken, ^{
            sSupportedRegionsKey = LPAppManagerResolveCFStringSymbol("_kCFURLApplicationSupportedRegionsKey");
            sIsBetaKey = LPAppManagerResolveCFStringSymbol("_kCFURLApplicationIsBetaKey");
        });
        NSMutableArray *keys = [NSMutableArray array];
        if (sSupportedRegionsKey) [keys addObject:sSupportedRegionsKey];
        if (sIsBetaKey) [keys addObject:sIsBetaKey];

        NSDictionary *resVals = keys.count > 0 ? [url resourceValuesForKeys:keys error:nil] : nil;
        NSString *regionCode = [LPStorage currentRegionCode];
        if (LPAppManagerIsAppHiddenForRegion(resVals, regionCode)) {
            return;
        }
        id betaVal = sIsBetaKey ? resVals[sIsBetaKey] : nil;
        if ([betaVal isKindOfClass:[NSNumber class]]) {
            isBeta = [betaVal boolValue];
        }
    }

    LPApp *app = [[LPApp alloc] initWithURL:url forScan:[(LPCompletionBlock *)context identifier]];
    if (!app) {
        return;
    }
    if ([context userinfo][@"userAdded"] != nil) {
        [app setAddedByUser:YES];
    }
    [app setIsBeta:isBeta];
    NSString *resolvedPath = [[url path] stringByResolvingSymlinksInPath];

    dispatch_async(dispatch_get_main_queue(), ^{
        BOOL restricted = [self->_screenTimeController isApplicationRestrictedWithBundleID:[app bundleIdentifier]] != 0;
        [app setIsRestricted:restricted];

        os_log_t log = LPLogSpringboard();
        if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
            os_log(log, "Processing app at %@", url);
        }

        if (resolvedPath && [self->_appPathsBeingProcessed containsObject:resolvedPath]) {
            if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
                os_log(log, "Ignoring existing app being processed at %@", url);
            }
            return;
        }

        if (resolvedPath) {
            [self->_appPathsBeingProcessed addObject:resolvedPath];
        }

        [self _findExistingRunnableMatching:app
                                     atPath:resolvedPath
                                resolveURLs:YES
                               withExisting:^(LPRunnable *existing, NSSet *checked) {
            BOOL isVersionException = [self->_appVersionExceptions containsObject:[app bundleIdentifier]];
            if (existing) {
                os_log_t updLog = LPLogSpringboard();
                if (os_log_type_enabled(updLog, OS_LOG_TYPE_DEFAULT)) {
                    os_log(updLog, "Existing app %@ updated. To %@", existing, app);
                }
                [self _updateExistingRunnable:existing withNewRunnable:app context:context];
            } else if (![app addedByUser] && !isVersionException && [checked count] != 0) {
                NSArray *sorted = [[checked allObjects] sortedArrayUsingComparator:^NSComparisonResult(LPRunnable *a, LPRunnable *b) {
                    LPVersionNumber v1 = a ? [a lastKnownVersion] : LPAppManagerNullVersion();
                    LPVersionNumber v2 = b ? [b lastKnownVersion] : LPAppManagerNullVersion();
                    NSComparisonResult cmp = LPAppManagerCompareVersions(v1, v2);
                    if (cmp == NSOrderedSame) {
                        BOOL aStashed = ([a root] == self->_lpversroot);
                        BOOL bStashed = ([b root] == self->_lpversroot);
                        if (!aStashed) return NSOrderedAscending;
                        return bStashed ? NSOrderedSame : NSOrderedDescending;
                    }
                    return cmp;
                }];
                LPRunnable *bestExisting = [sorted firstObject];
                [self _newRunnbleFound:app withExistingRunnable:bestExisting];
            } else {
                [self _addNewRunnable:app];
            }
            if (resolvedPath) {
                [self->_appPathsBeingProcessed removeObject:resolvedPath];
            }
        }];
    });
}

- (void)_addNewRunnable:(id)runnable {
    LPDownloadingApp *dlApp = [self _downloadingStoreAppMatchingApp:runnable];
    [self _cacheRunnable:runnable];
    if (dlApp) {
        [dlApp setRepresentedRunnable:runnable];
        os_log_t log = LPLogSpringboard();
        if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
            os_log_error(log, "Found new app, while similar app being downloaded. Considering them related. %@", [runnable lastURL]);
        }
    } else {
        NSDictionary *userInfo = @{@"kLPAppManagerRunnableKey": runnable};
        os_log_t log = LPLogSpringboard();
        if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
            os_log(log, "Found new app %@", [runnable lastURL]);
        }
        [_lproot addItemToPurgatory:runnable];
        [[NSNotificationCenter defaultCenter] postNotificationName:@"kLPAppManagerRunnableAdded"
                                                            object:self
                                                          userInfo:userInfo];
    }
}

- (void)_checkForOlderAppsToReplace:(id)candidates withApp:(id)newApp version:(LPVersionNumber)newVersion context:(id)context {
    if ([candidates count] == 0) {
        return;
    }
    LPRunnable *candidate = [candidates anyObject];
    while (candidate != nil) {
        if (candidate != newApp && ![candidate addedByUser] && [candidate root] != _lpversroot) {
            void (^compareBlock)(LPVersionNumber) = ^(LPVersionNumber candVersion) {
                [candidates removeObject:candidate];
                if (LPAppManagerCompareVersions(newVersion, candVersion) == NSOrderedDescending) {
                    [self _swapRunnable:candidate withRunnable:newApp stashExisting:YES];
                    [self forgetRunnable:newApp];
                } else {
                    [self _checkForOlderAppsToReplace:candidates withApp:newApp version:newVersion context:context];
                }
            };
            LPVersionNumber curVer = [candidate lastKnownVersion];
            LPVersionNumber nullVer = LPAppManagerNullVersion();
            if (LPAppManagerCompareVersions(curVer, nullVer) == NSOrderedSame) {
                [candidate resolveURLFromBookMark:YES updateVersion:YES url:^(NSURL *url, LPVersionNumber resolvedVer) {
                    (void)url;
                    compareBlock(resolvedVer);
                }];
            } else {
                compareBlock(curVer);
            }
            break;
        }
        [candidates removeObject:candidate];
        candidate = [candidates anyObject];
    }
}

- (void)_updateExistingRunnable:(id)existing withNewRunnable:(id)newRunnable context:(id)context {
    [self _swapRunnable:existing withRunnable:newRunnable stashExisting:NO];
    if ([existing root] == _lpversroot) {
        LPVersionNumber ver = existing ? [existing lastKnownVersion] : LPAppManagerNullVersion();
        NSArray *matching = [self appsMatchingBundleID:[existing bundleIdentifier]];
        if ([matching count] != 0) {
            NSMutableSet *set = [NSMutableSet setWithArray:matching];
            if ([set count] != 0) {
                [self _checkForOlderAppsToReplace:set withApp:existing version:ver context:context];
            }
        }
    }
}

- (void)_newRunnbleFound:(id)newApp withExistingRunnable:(id)existing {
    LPVersionNumber existingVer = existing ? [existing lastKnownVersion] : LPAppManagerNullVersion();
    LPVersionNumber newVer = newApp ? [newApp lastKnownVersion] : LPAppManagerNullVersion();
    NSComparisonResult cmp = LPAppManagerCompareVersions(existingVer, newVer);
    os_log_t log = LPLogSpringboard();

    if (cmp == NSOrderedAscending) {
        [self _swapRunnable:existing withRunnable:newApp stashExisting:YES];
        if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
            os_log(log, "Newer version %@ (%@) replacing %@ (%@)",
                   [newApp lastURL], LPAppManagerVersionString(newVer),
                   [existing lastURL], LPAppManagerVersionString(existingVer));
        }
    } else if (cmp == NSOrderedSame) {
        BOOL newInApps = [[[newApp lastURL] path] hasPrefix:@"/Applications"];
        BOOL existingInApps = [[[existing lastURL] path] hasPrefix:@"/Applications"];
        if (newInApps && !existingInApps) {
            if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
                os_log(log, "New app (%@) of same version (%@) replacing %@.",
                       [newApp lastURL], LPAppManagerVersionString(newVer), [existing lastURL]);
            }
            [self _swapRunnable:existing withRunnable:newApp stashExisting:YES];
        } else {
            if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
                os_log(log, "Skipping %@ (%@) a version already present %@ (%@).",
                       [newApp lastURL], LPAppManagerVersionString(newVer),
                       [existing lastURL], LPAppManagerVersionString(existingVer));
            }
            [self _stashUnusedAppVersion:newApp];
        }
    } else if (cmp == NSOrderedDescending) {
        if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
            os_log(log, "Skipping %@ (%@) a newer version already present %@ (%@).",
                   [newApp lastURL], LPAppManagerVersionString(newVer),
                   [existing lastURL], LPAppManagerVersionString(existingVer));
        }
        [self _stashUnusedAppVersion:newApp];
    }
}

- (void)_processScannedApplicationURL:(CFURLRef)cfURL
                unresolvedSymlinkPath:(id)unresolvedPath
                           fromSource:(id)source
                               isLink:(BOOL *)isLinkOut
                     preventRecursion:(BOOL *)preventRecursionOut
                          withContext:(id)context {
    NSURL *url = (__bridge NSURL *)cfURL;
    NSArray *keys = @[NSURLNameKey, NSURLIsDirectoryKey, NSURLIsSymbolicLinkKey, NSURLIsAliasFileKey, NSURLIsPackageKey];
    NSDictionary *vals = [url resourceValuesForKeys:keys error:nil];
    if (!vals) {
        return;
    }

    BOOL isDir = [vals[NSURLIsDirectoryKey] boolValue];
    BOOL isAlias = [vals[NSURLIsAliasFileKey] boolValue];
    BOOL isPackage = [vals[NSURLIsPackageKey] boolValue];
    BOOL isSymlink = [vals[NSURLIsSymbolicLinkKey] boolValue];
    NSString *regionCode = [LPStorage currentRegionCode];
    NSString *name = vals[NSURLNameKey];
    NSString *ext = [name pathExtension];

    if (isSymlink) {
        if (isLinkOut) *isLinkOut = YES;
        return;
    }

    if ([[url lastPathComponent] hasPrefix:@"."]) {
        if (preventRecursionOut) *preventRecursionOut = YES;
        return;
    }

    // Skip /System/Applications/Apps.app, our own app bundle, and the inactive Siri / Siri AI app
    NSString *fullPath = [url path];
    if ([fullPath isEqualToString:@"/System/Applications/Apps.app"] ||
        [fullPath isEqualToString:[[NSBundle mainBundle] bundlePath]]) {
        if (preventRecursionOut) *preventRecursionOut = YES;
        return;
    }
    extern BOOL LPIsSiriAIEnabled(void);
    if ([fullPath isEqualToString:@"/System/Applications/Siri.app"] && LPIsSiriAIEnabled()) {
        if (preventRecursionOut) *preventRecursionOut = YES;
        return;
    }
    if ([fullPath isEqualToString:@"/System/Applications/Siri AI.app"] && !LPIsSiriAIEnabled()) {
        if (preventRecursionOut) *preventRecursionOut = YES;
        return;
    }

    BOOL shouldProcess = NO;
    if (isAlias) {
        shouldProcess = LPPathIsFinderAlias([[url path] UTF8String]);
    } else if (isDir) {
        if ([ext length] == 0) {
            if (isPackage && preventRecursionOut) {
                *preventRecursionOut = YES;
            }
        } else {
            static NSString *sSupportedRegionsKey = nil;
            static dispatch_once_t onceToken;
            dispatch_once(&onceToken, ^{
                sSupportedRegionsKey = LPAppManagerResolveCFStringSymbol("_kCFURLApplicationSupportedRegionsKey");
            });
            NSArray *detailKeys = sSupportedRegionsKey
                ? @[NSURLContentTypeKey, sSupportedRegionsKey]
                : @[NSURLContentTypeKey];
            NSDictionary *detailVals = [url resourceValuesForKeys:detailKeys error:nil];
            if (LPAppManagerIsAppHiddenForRegion(detailVals, regionCode)) {
                return;
            }
            UTType *contentType = detailVals[NSURLContentTypeKey];
            if (contentType) {
                BOOL isApp = [contentType conformsToType:UTTypeApplication];
                BOOL isBundle = isApp || [contentType conformsToType:UTTypeBundle];
                if (isBundle && preventRecursionOut) {
                    *preventRecursionOut = YES;
                }
                shouldProcess = isApp;
            }
        }
    }

    if (shouldProcess) {
        if (!unresolvedPath) {
            [self _source:source atURL:url withContext:context];
        } else {
            NSURL *unresolvedURL = [NSURL fileURLWithPath:unresolvedPath];
            [self _source:source atURL:unresolvedURL withContext:context];
        }
    }
}

- (void)_scanForApplicationsAtPath:(id)path
             symlinkUnresolvedPath:(id)symlinkUnresolvedPath
                        fromSource:(id)source
                     linksFollowed:(id)linksFollowed
                           recurse:(BOOL)recurse
                       withContext:(id)context {
    NSArray *keys = @[NSURLNameKey, NSURLIsPackageKey, NSURLIsDirectoryKey, NSURLIsSymbolicLinkKey];
    NSURL *dirURL = [NSURL fileURLWithPath:path];

    os_log_t log = LPLogSpringboard();
    if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
        os_log(log, "Scanning path %@ - %{public}@", path, recurse ? @" recurse" : @"");
    }

    NSMutableSet *followed = linksFollowed ? linksFollowed : [NSMutableSet set];

    NSDirectoryEnumerationOptions enumOpts = NSDirectoryEnumerationSkipsHiddenFiles | NSDirectoryEnumerationSkipsPackageDescendants;
    if (!recurse) {
        enumOpts |= NSDirectoryEnumerationSkipsSubdirectoryDescendants;
    }

    NSDirectoryEnumerator<NSURL *> *enumerator = [[NSFileManager defaultManager] enumeratorAtURL:dirURL
                                                                      includingPropertiesForKeys:keys
                                                                                         options:enumOpts
                                                                                    errorHandler:^BOOL(NSURL *errURL, NSError *error) {
        (void)errURL;
        if (error) {
            os_log_t errLog = LPLogSpringboard();
            if (os_log_type_enabled(errLog, OS_LOG_TYPE_ERROR)) {
                os_log_error(errLog, "Error iterating %@. %{public}@", path, error);
            }
        }
        return YES;
    }];

    for (NSURL *itemURL in enumerator) {
        @autoreleasepool {
            NSString *itemPath = [itemURL path];
            BOOL isLink = NO;
            BOOL preventRecursion = NO;

            if ([[itemPath lastPathComponent] hasPrefix:@"."]) {
                preventRecursion = YES;
            } else {
                NSString *unresolvedItemPath = nil;
                if (symlinkUnresolvedPath && itemPath.length > [path length] + 1) {
                    NSString *suffix = [itemPath substringFromIndex:[path length] + 1];
                    unresolvedItemPath = [symlinkUnresolvedPath stringByAppendingPathComponent:suffix];
                }

                [self _processScannedApplicationURL:(__bridge CFURLRef)itemURL
                              unresolvedSymlinkPath:unresolvedItemPath
                                         fromSource:source
                                             isLink:&isLink
                                   preventRecursion:&preventRecursion
                                        withContext:context];

                if (isLink) {
                    NSString *targetPath = [[itemPath stringByResolvingSymlinksInPath] stringByStandardizingPath];
                    NSString *effectiveUnresolved = unresolvedItemPath ?: itemPath;
                    if (!targetPath) {
                        if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
                            os_log_error(log, "Couldn't get link contents. %@.", itemURL);
                        }
                    } else {
                        NSURL *targetURL = [NSURL fileURLWithPath:targetPath];
                        isLink = NO;
                        preventRecursion = NO;
                        [self _processScannedApplicationURL:(__bridge CFURLRef)targetURL
                                      unresolvedSymlinkPath:effectiveUnresolved
                                                 fromSource:source
                                                     isLink:&isLink
                                           preventRecursion:&preventRecursion
                                                withContext:context];
                        if (!preventRecursion && recurse && ![followed containsObject:targetPath]) {
                            if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
                                os_log(log, "Skipping symlink folder %@ %@", effectiveUnresolved, targetPath);
                            }
                        }
                    }
                }
            }

            if (preventRecursion) {
                [enumerator skipDescendants];
            }
        }
    }
}

- (void)_checkRunnablePossibleMissingRunnable:(id)runnable withCompletion:(id)completion {
    [runnable resolveURLFromBookMark:YES url:^(NSURL *url) {
        (void)completion; // retained by block until resolution finishes
        NSArray *components = [url pathComponents];
        BOOL startsWithDot = [[url lastPathComponent] hasPrefix:@"."];
        os_log_t log = LPLogSpringboard();

        if (url && !startsWithDot) {
            if (![components containsObject:@".Trashes"] && ![components containsObject:@".Trash"]) {
                if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
                    os_log(log, "Missing/moved item found at %@", url);
                }
                return;
            }
            if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
                os_log(log, "Missing/moved item found in trash. %@", url);
            }
        } else if (url && startsWithDot) {
            if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
                os_log(log, "Missing/moved item found with . prefix. %@. Will not be re-added.", url);
            }
        } else {
            if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
                os_log_error(log, "Missing/moved item could not be resolved.");
            }
        }

        if ([runnable root] == self->_lpversroot) {
            [self forgetRunnable:runnable];
            return;
        }

        NSString *bundleID = [runnable isKindOfClass:[LPApp class]] ? [runnable bundleIdentifier] : nil;
        NSArray *stashed = bundleID ? self->_stashedVersionApps[bundleID] : nil;
        if ([stashed count] != 0) {
            LPRunnable *replacement = [stashed lastObject];
            [self _swapRunnable:runnable withRunnable:replacement stashExisting:NO];
        } else {
            NSDictionary *userInfo = @{@"kLPAppManagerRunnableKey": runnable};
            [[NSNotificationCenter defaultCenter] postNotificationName:@"kLPAppManagerRunnableDeleted"
                                                                object:self
                                                              userInfo:userInfo];
        }
    }];
}

- (void)_checkForMissingApplicationsAtPath:(id)path
                  withLatestScanIdentifier:(unsigned int)scanIdentifier
                            withCompletion:(id)completion {
    NSArray *allApps = [_appsByUUID allValues];
    NSMutableArray *toCheck = [NSMutableArray array];
    Class downloadingClass = [LPDownloadingApp class];
    NSMapTable *checkedPaths = [NSMapTable mapTableWithKeyOptions:NSPointerFunctionsStrongMemory
                                                     valueOptions:NSPointerFunctionsStrongMemory];

    os_log_t log = LPLogSpringboard();
    if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
        os_log(log, "Checking for missing items at %@", path);
    }

    if ([allApps count] != 0) {
        [toCheck addObjectsFromArray:allApps];
    }

    for (LPRunnable *app in allApps) {
        NSString *appPath = [[app lastURL] path];
        if (!appPath || ![appPath hasPrefix:path]) {
            [toCheck removeObject:app];
            continue;
        }
        if ([[app parentContainer] isKindOfClass:downloadingClass]) {
            [toCheck removeObject:app];
            continue;
        }
        if ([app lastScan] == scanIdentifier) {
            [toCheck removeObject:app];
            continue;
        }
        if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
            os_log(log, "Checking item for scan %d at last known location %@", (int)scanIdentifier, appPath);
        }
        [checkedPaths setObject:appPath forKey:app];
    }

    for (LPRunnable *app in toCheck) {
        [self _checkRunnablePossibleMissingRunnable:app withCompletion:completion];
    }
}

- (id)storage {
    return _storage;
}

- (BOOL)sourcesStillScanning {
    return _stillScanning;
}

- (void)setSourcesStillScanning:(BOOL)stillScanning {
    _stillScanning = stillScanning;
}

- (BOOL)readonly {
    return _readOnly;
}

@end
