/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import "LPIconAppearance.h"
#import <dlfcn.h>

@interface _LPAppLSApplicationRecord : NSObject
- (instancetype)initWithURL:(NSURL *)url allowPlaceholder:(BOOL)allowPlaceholder error:(NSError **)error;
- (BOOL)isWebApp;
@end

static NSString *LPAppResolveCFStringSymbol(const char *symbolName) {
    CFStringRef *sym = (CFStringRef *)dlsym(RTLD_DEFAULT, symbolName);
    if (sym && *sym) {
        return (__bridge NSString *)(*sym);
    }
    return nil;
}

static NSData *LPAppCreateBookmarkData(NSURL *url) {
    if (!url) {
        return nil;
    }
    return [url bookmarkDataWithOptions:0x20000200ULL
         includingResourceValuesForKeys:nil
                          relativeToURL:nil
                                  error:nil];
}

static int LPAppUninstallabilityOfURL(NSURL *url) { return 0; }
@implementation LPApp

- (id)initWithSQLStatement:(sqlite3_stmt *)stmt withColumn:(int *)col {
    self = [super initWithSQLStatement:stmt withColumn:col];
    if (self) {
        const unsigned char *bundleIDText = sqlite3_column_text(stmt, (*col)++);
        if (bundleIDText) {
            _bundleID = [[NSString alloc] initWithUTF8String:(const char *)bundleIDText];
        }

        NSString *lowerBundleID = [_bundleID lowercaseString];
        NSArray<NSArray<NSString *> *> *migrations = @[
            @[@"com.apple.ical", @"/Applications/iCal.app", @"/System/Applications/Calendar.app"],
            @[@"com.apple.addressbook", @"/Applications/Address Book.app", @"/System/Applications/Contacts.app"],
            @[@"com.apple.ichat", @"/Applications/iChat.app", @"/System/Applications/Messages.app"],
            @[@"com.apple.ibooksx", @"/Applications/iBooks.app", @"/System/Applications/Books.app"],
            @[@"com.apple.keychainaccess", @"/Applications/Utilities/Keychain Access.app", @"/System/Library/CoreServices/Applications/Keychain Access.app"],
        ];
        for (NSArray<NSString *> *entry in migrations) {
            if ([lowerBundleID isEqualToString:entry[0]]) {
                if ([[_lastURL path] isEqualToString:entry[1]]) {
                    _lastURL = [NSURL fileURLWithPath:entry[2]];
                    _hasMigratedLastURL = 1;
                }
            }
        }
    }
    return self;
}

- (long long)storageType {
    return 4;
}

- (id)storageColumnForProperty:(id)property {
    static NSDictionary *sColumnMap = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sColumnMap = @{
            @"bundleIdentifier": @"bundleid",
            @"storeID": @"storeid",
            @"modificationTime": @"moddate",
            @"_bookmarkData": @"bookmark",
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
        sProps = @[@"title", @"bundleIdentifier", @"storeID", @"modificationTime", @"_bookmarkData"];
    });
    return sProps;
}

- (id)storageTable {
    return @"apps";
}

- (void)insertIntoStorage:(id)storage parent:(id)parent withOrder:(long long)order {
    [super insertIntoStorage:storage parent:parent withOrder:order];
    [storage _updateImageStorageForItem:self];
    [storage _updateCategoryStorageForItem:self withCategory:[self categoryUTI]];
}

- (id)initWithURL:(id)url forScan:(unsigned int)scan {
    self = [super initWithURL:url forScan:scan];
    if (self) {
        if (![self _collectApplicationInfoForURL:url]) {
            return nil;
        }
    }
    return self;
}

- (id)snapshotForStorage:(BOOL)forStorage deepCopy:(BOOL)deepCopy {
    return [super snapshotForStorage:forStorage deepCopy:deepCopy];
}

- (BOOL)isApp {
    return YES;
}

- (BOOL)resolvesBookmarks {
    return YES;
}

- (BOOL)hasExtraPlugin {
    return (([self flags] >> 7) & 1) != 0;
}

- (BOOL)uiElement {
    return (([self flags] & 8) >> 3) != 0;
}

- (id)debugDescription {
    NSMutableString *str = [NSMutableString string];
    [str appendString:[self title] ?: @""];
    [str appendString:@"\t\t\t("];
    [str appendFormat:@"%@, ", [self bundleIdentifier]];
    [str appendFormat:@"%@, ", [self category]];
    [str appendFormat:@"%@", [[self lastURL] path]];
    [str appendString:@")"];
    return str;
}

- (void)updateInfoFromRunnable:(id)other {
    if ([other isKindOfClass:[LPApp class]]) {
        BOOL hadExtraPlugin = [self hasExtraPlugin];
        [super updateInfoFromRunnable:other];
        BOOL hasExtraPluginNow = [self hasExtraPlugin];
        if (hadExtraPlugin != hasExtraPluginNow) {
            [[NSNotificationCenter defaultCenter] postNotificationName:LPAppDockPluginChangedNotification
                                                                object:self];
        }
        if ([gNotificationCenterBadges respondsToSelector:@selector(tellNCAboutUpdatedApp:)]) {
            [gNotificationCenterBadges performSelector:@selector(tellNCAboutUpdatedApp:)
                                            withObject:[other bundleIdentifier]];
        }
    }
}

- (void)loadImagesFromURL:(id)url mini:(unsigned long long)miniSize large:(unsigned long long)largeSize images:(id)block {
    void (^imagesBlock)(id, id) = block;

    if (!imagesBlock) return;
    LPIconAppearance *appearance = LPIconAppearance.current;
    BOOL calendar = [[[self bundleIdentifier] lowercaseString] isEqualToString:@"com.apple.ical"]
        || [[url path] isEqualToString:@"/System/Applications/Calendar.app"];
    [appearance renderURL:url calendar:calendar large:largeSize mini:miniSize images:imagesBlock];
}

- (void)_updateFlags:(unsigned long long *)flagsOut forUninstalabilityAtURL:(id)url {
    unsigned long long flags = *flagsOut;
    NSString *receiptPath = [[url path] stringByAppendingPathComponent:@"Contents/_MASReceipt/receipt"];
    BOOL hasReceipt = [[NSFileManager defaultManager] fileExistsAtPath:receiptPath];
    int uninstallability = LPAppUninstallabilityOfURL(url);
    if (uninstallability == 1) {
        *flagsOut = (flags & ~1ULL) | (hasReceipt ? 1ULL : 0ULL) | 4ULL;
    } else {
        *flagsOut = (flags & ~5ULL) | (hasReceipt ? 1ULL : 0ULL);
    }
}

- (void)_updateFlagsForURL:(id)url andBundleInfo:(id)bundleInfo {
    unsigned long long flags = [self flags];
    [self _updateFlags:&flags forUninstalabilityAtURL:url];

    NSDictionary *info = bundleInfo;
    if (!info && url) {
        info = CFBridgingRelease(CFBundleCopyInfoDictionaryForURL((__bridge CFURLRef)url));
    }

    BOOL (^boolForKey)(NSString *) = ^BOOL(NSString *key) {
        id val = info[key];
        if (val && [val respondsToSelector:@selector(boolValue)]) {
            return [val boolValue];
        }
        return NO;
    };

    if (boolForKey(@"NSBGOnly") || boolForKey(@"LSBackgroundOnly") ||
        boolForKey(@"LSUIElement") || boolForKey(@"NSUIElement")) {
        flags |= 8ULL;
    } else {
        flags &= ~8ULL;
    }

    NSString *dockTilePlugin = LPDictObjectOfClass(info, @"NSDockTilePlugIn", [NSString class]);
    if ([dockTilePlugin length] != 0 && !boolForKey(@"NSDockTilePlugInMenuOnly")) {
        flags |= 0x80ULL;
    } else {
        flags &= ~0x80ULL;
    }

    [self setFlags:flags];
}

- (BOOL)_collectApplicationInfoForURL:(id)urlObj {
    static NSArray *sAppDetailKeys = nil;
    static NSArray *sBasicKeys = nil;
    static NSString *sAppHasSupportedFormatKey = nil;
    static NSString *sAppCategoriesKey = nil;
    static NSString *sAppIsBetaKey = nil;
    static NSString *sBundleIconFileKey = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sAppHasSupportedFormatKey = LPAppResolveCFStringSymbol("_kCFURLApplicationHasSupportedFormatKey");
        sAppCategoriesKey = LPAppResolveCFStringSymbol("_kCFURLApplicationCategoriesKey");
        sAppIsBetaKey = LPAppResolveCFStringSymbol("_kCFURLApplicationIsBetaKey");
        sBundleIconFileKey = LPAppResolveCFStringSymbol("_kCFBundleIconFileKey") ?: @"CFBundleIconFile";

        NSMutableArray *detailKeys = [NSMutableArray arrayWithObject:NSURLContentModificationDateKey];
        if (sAppCategoriesKey) [detailKeys addObject:sAppCategoriesKey];
        if (sAppIsBetaKey) [detailKeys addObject:sAppIsBetaKey];
        sAppDetailKeys = [detailKeys copy];

        sBasicKeys = @[NSURLLocalizedNameKey, NSURLIsSymbolicLinkKey, NSURLIsAliasFileKey];
    });

    NSURL *origURL = urlObj;
    NSString *pathStr = [origURL path];
    NSDictionary *basicValues = [origURL resourceValuesForKeys:sBasicKeys error:nil];

    os_log_t log = LPLogSpringboard();
    if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
        os_log(log, "%@: Collecting app info", pathStr);
    }

    BOOL isAlias = [basicValues[NSURLIsAliasFileKey] boolValue];
    BOOL isSymlink = [basicValues[NSURLIsSymbolicLinkKey] boolValue];

    NSURL *resolvedURL = origURL;
    if (isSymlink) {
        resolvedURL = [origURL URLByResolvingSymlinksInPath];
    } else if (isAlias) {
        NSData *aliasBookmark = [NSURL bookmarkDataWithContentsOfURL:origURL error:nil];
        if (aliasBookmark) {
            NSURL *targetURL = [NSURL URLByResolvingBookmarkData:aliasBookmark
                                                         options:0x10100ULL
                                                   relativeToURL:nil
                                             bookmarkDataIsStale:NULL
                                                           error:nil];
            if (targetURL) {
                resolvedURL = targetURL;
            }
        }
    }

    NSDictionary *infoDict = CFBridgingRelease(CFBundleCopyInfoDictionaryForURL((__bridge CFURLRef)resolvedURL));
    if ([infoDict count] == 0) {
        if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
            os_log_error(log, "%@: Invalid Info.plist", pathStr);
        }
        if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
            os_log_error(log, "%@: App identification failed.", pathStr);
        }
        return NO;
    }

    _bundleID = LPDictObjectOfClass(infoDict, (__bridge NSString *)kCFBundleIdentifierKey, [NSString class]);
    _lastKnownVersion = [self versionFromInfoDictionary:infoDict];

    if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
        os_log(log, "%@: CFBundleIdentifier = %@", pathStr, _bundleID);
    }

    NSArray *appCheckKeys = sAppHasSupportedFormatKey
        ? @[NSURLIsApplicationKey, sAppHasSupportedFormatKey]
        : @[NSURLIsApplicationKey];
    NSDictionary *appCheckValues = [resolvedURL resourceValuesForKeys:appCheckKeys error:nil];
    if (!appCheckValues) {
        if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
            os_log_error(log, "%@: Unable to copy item info", pathStr);
            os_log_error(log, "%@: App identification failed.", pathStr);
        }
        return NO;
    }

    if (![appCheckValues[NSURLIsApplicationKey] boolValue]) {
        if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
            os_log_error(log, "%@: Not a valid application", pathStr);
            os_log_error(log, "%@: App identification failed.", pathStr);
        }
        return NO;
    }

    if (sAppHasSupportedFormatKey && ![appCheckValues[sAppHasSupportedFormatKey] boolValue]) {
        if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
            os_log_error(log, "%@: Cannot run this app on this machine", pathStr);
            os_log_error(log, "%@: App identification failed.", pathStr);
        }
        return NO;
    }

    NSString *localizedName = basicValues[NSURLLocalizedNameKey];
    if ([[localizedName pathExtension] isEqualToString:@"app"]) {
        localizedName = [localizedName stringByDeletingPathExtension];
    }
    _title = [localizedName copy];

    if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
        os_log(log, "%@: Name = %@", pathStr, _title);
    }

    if (!_title) {
        if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
            os_log_error(log, "%@: Invalid name.", pathStr);
            os_log_error(log, "%@: App identification failed.", pathStr);
        }
        return NO;
    }

    if ([_bundleID length] == 0) {
        _bundleID = LPDictObjectOfClass(infoDict, (__bridge NSString *)kCFBundleNameKey, [NSString class]);
        if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
            os_log(log, "%@: No CFBundleIdentifier. Using CFBundleName instead %@", pathStr, _bundleID);
        }
        if ([_bundleID length] == 0) {
            if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
                os_log(log, "%@: No CFBundleName. Using app name.", pathStr);
            }
            _bundleID = [_title copy];
            NSString *execName = LPDictObjectOfClass(infoDict, (__bridge NSString *)kCFBundleExecutableKey, [NSString class]);
            NSString *iconFile = LPDictObjectOfClass(infoDict, sBundleIconFileKey, [NSString class]);
            if ([execName isEqualToString:@"run.sh"] && [iconFile isEqualToString:@"shortcut.icns"]) {
                _categoryUTI = @"public.app-category.games";
            }
        }
        if ([_bundleID length] == 0) {
            _bundleID = nil;
            if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
                os_log_error(log, "%@: No possible bundle name, rejecting.", pathStr);
                os_log_error(log, "%@: App identification failed.", pathStr);
            }
            return NO;
        }
    }

    NSDictionary *detailValues = [resolvedURL resourceValuesForKeys:sAppDetailKeys error:nil];
    NSArray *categories = sAppCategoriesKey ? detailValues[sAppCategoriesKey] : nil;
    if (!categories) {
        NSString *plistCat = LPDictObjectOfClass(infoDict, @"LSApplicationCategoryType", [NSString class]);
        if (plistCat) {
            categories = @[plistCat];
        }
    }
    BOOL isBeta = sAppIsBetaKey ? [detailValues[sAppIsBetaKey] boolValue] : NO;

    if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
        os_log(log, "%@: Categories = %@", pathStr, categories);
    }

    if ([categories count] != 0) {
        _categoryUTI = LPInternString(categories[0]);
    }

    NSDate *modDate = detailValues[NSURLContentModificationDateKey];
    if (modDate) {
        _modificationTime = [modDate timeIntervalSinceReferenceDate];
    }

    _bookmarkData = LPAppCreateBookmarkData(origURL);
    if (!_bookmarkData) {
        if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
            os_log_error(log, "%@: Creating bookmark data failed.", pathStr);
            os_log_error(log, "%@: App identification failed.", pathStr);
        }
        return NO;
    }

    _lastURL = [origURL copy];
    _hasMigratedLastURL = 0;

    [self _updateFlagsForURL:resolvedURL andBundleInfo:infoDict];
    if (isSymlink) {
        [self setFlags:[self flags] | 0x10ULL];
    }
    if (isAlias) {
        [self setFlags:[self flags] | 0x20ULL];
    }

    unsigned long long curFlags = [self flags];
    if (isBeta) {
        [self setFlags:curFlags | 0x800ULL];
    } else if ((curFlags & 1ULL) == 0) {
        Class lsAppRecordClass = NSClassFromString(@"LSApplicationRecord");
        if (lsAppRecordClass) {
            NSError *recErr = nil;
            _LPAppLSApplicationRecord *record = [((_LPAppLSApplicationRecord *)[lsAppRecordClass alloc]) initWithURL:origURL allowPlaceholder:NO error:&recErr];
            if (recErr) {
                if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
                    os_log_error(log, "isWebApp: %@ failed to obtain application record: %{public}@", self, recErr);
                }
            }
            BOOL isWebApp = [record respondsToSelector:@selector(isWebApp)] && [record isWebApp];
            BOOL isShortcutDroplet = [_bundleID hasPrefix:@"com.apple.shortcuts.droplet"];
            if (isWebApp) {
                [self setFlags:[self flags] | 0x1000ULL];
            }
            if (isShortcutDroplet) {
                [self setFlags:[self flags] | 0x2000ULL];
            }
        }
    }

    if ([self uiElement]) {
        if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
            os_log(log, "%@: Is UIElement", pathStr);
        }
    }
    if ([self isStoreApp]) {
        if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
            os_log_error(log, "%@: Is App Store App", pathStr);
        }
    }

    if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
        os_log(log, "%@: App identification a success.", pathStr);
    }
    return YES;
}

@end
