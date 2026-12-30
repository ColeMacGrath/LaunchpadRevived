/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <dlfcn.h>

typedef uintptr_t (*EC_LSBindingGetIconRef_fn)(CFTypeRef binding);
typedef CFTypeRef (*EC_LSBindingCreateWithTypeInfo_fn)(uint32_t creator, uint32_t type, uint32_t role, CFStringRef uti, void *outErr);

static NSMapTable *sSizedIconCache = nil;
static id sDefaultFolderIconBinding = nil;
static NSMutableDictionary *sPendingCompletions = nil;

typedef struct {
    uintptr_t iconRef;
    int size;
    int scale;
} ECSizedIconKey;

static uintptr_t ECGetIconCacheID(id icon) {
    if (!icon) return 0;
    // If icon is an NSImage, NSURL, or CGImageRef, use its pointer directly; otherwise try _LSBindingGetIconRef.
    if ([icon isKindOfClass:[NSImage class]] || [icon isKindOfClass:[NSURL class]] ||
        CFGetTypeID((__bridge CFTypeRef)icon) == CGImageGetTypeID()) {
        return (uintptr_t)(__bridge void *)icon;
    }
    static EC_LSBindingGetIconRef_fn getIconRef = NULL;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        getIconRef = (EC_LSBindingGetIconRef_fn)dlsym(RTLD_DEFAULT, "_LSBindingGetIconRef");
    });
    if (getIconRef) {
        uintptr_t ref = getIconRef((__bridge CFTypeRef)icon);
        if (ref != 0) return ref;
    }
    return (uintptr_t)(__bridge void *)icon;
}

static ECSizedIconImageCacheEntry *ECCacheLookupEntry(NSData *keyData) {
    ECSizedIconImageCacheRenderObject *renderObj = [sSizedIconCache objectForKey:keyData];
    if (renderObj == nil) return nil;
    return [renderObj entry];
}

@implementation ECSizedIconImageCache

+ (id)entryWithIcon:(id)icon forSize:(int)size andScaleFactor:(float)scaleFactor {
    if (sSizedIconCache == nil) {
        sSizedIconCache = [[NSMapTable alloc] initWithKeyOptions:NSPointerFunctionsStrongMemory
                                                    valueOptions:NSPointerFunctionsWeakMemory
                                                        capacity:0];
    }

    ECSizedIconKey key = {0, size, (int)scaleFactor};
    if (icon != nil) {
        key.iconRef = ECGetIconCacheID(icon);
    }
    NSData *keyData = [NSData dataWithBytes:&key length:sizeof(key)];
    ECSizedIconImageCacheEntry *entry = ECCacheLookupEntry(keyData);

    if (icon == nil && entry == nil) {
        if (sDefaultFolderIconBinding == nil) {
            static EC_LSBindingCreateWithTypeInfo_fn createBinding = NULL;
            static dispatch_once_t onceToken;
            dispatch_once(&onceToken, ^{
                createBinding = (EC_LSBindingCreateWithTypeInfo_fn)dlsym(RTLD_DEFAULT, "_LSBindingCreateWithTypeInfo");
            });
            if (createBinding) {
                CFTypeRef binding = createBinding(0, 0, 0x6e6c6464 /* 'nldd' */, NULL, NULL);
                if (binding) {
                    sDefaultFolderIconBinding = CFBridgingRelease(binding);
                }
            }
            if (sDefaultFolderIconBinding == nil) {
                return nil;
            }
        }
        ECSizedIconImageCacheRenderObject *renderObj = [[ECSizedIconImageCacheRenderObject alloc] initWithIcon:sDefaultFolderIconBinding
                                                                                                       andSize:size
                                                                                              usingScaleFactor:scaleFactor];
        if (renderObj != nil) {
            [sSizedIconCache setObject:renderObj forKey:keyData];
            entry = [renderObj entry];
        }
    }

    return entry;
}

+ (id)entryWithIcon:(id)icon forSize:(int)size andScaleFactor:(float)scaleFactor queue:(id)queue completion:(id)completion {
    if (icon == nil) {
        return nil;
    }

    if (sSizedIconCache == nil) {
        sSizedIconCache = [[NSMapTable alloc] initWithKeyOptions:NSPointerFunctionsStrongMemory
                                                    valueOptions:NSPointerFunctionsWeakMemory
                                                        capacity:0];
    }

    ECSizedIconKey key = { ECGetIconCacheID(icon), size, (int)scaleFactor };
    NSData *keyData = [NSData dataWithBytes:&key length:sizeof(key)];
    ECSizedIconImageCacheEntry *entry = ECCacheLookupEntry(keyData);

    if (entry == nil) {
        if (sPendingCompletions == nil) {
            sPendingCompletions = [[NSMutableDictionary alloc] initWithCapacity:0];
        }
        NSMutableArray *completions = sPendingCompletions[keyData];
        id completionCopy = [completion copy];
        if (completions == nil) {
            completions = [NSMutableArray arrayWithObject:completionCopy];
            sPendingCompletions[keyData] = completions;

            void (^renderBlock)(void) = ^{
                ECSizedIconImageCacheRenderObject *renderObj = [[ECSizedIconImageCacheRenderObject alloc] initWithIcon:icon
                                                                                                               andSize:size
                                                                                                      usingScaleFactor:scaleFactor];
                dispatch_async(dispatch_get_main_queue(), ^{
                    if (renderObj != nil) {
                        [sSizedIconCache setObject:renderObj forKey:keyData];
                    }
                    NSArray *pending = sPendingCompletions[keyData];
                    ECSizedIconImageCacheEntry *renderedEntry = [renderObj entry];
                    for (void (^cb)(id) in pending) {
                        cb(renderedEntry);
                    }
                    [sPendingCompletions removeObjectForKey:keyData];
                });
            };

            [queue async:renderBlock];
        } else {
            [completions addObject:completionCopy];
        }
    }

    return entry;
}

+ (void)removeEntryForIcon:(id)icon withSize:(int)size andScaleFactor:(float)scaleFactor {
    if (sSizedIconCache != nil) {
        ECSizedIconKey key = {0, size, (int)scaleFactor};
        if (icon != nil) {
            key.iconRef = ECGetIconCacheID(icon);
        }
        NSData *keyData = [NSData dataWithBytes:&key length:sizeof(key)];
        [sSizedIconCache removeObjectForKey:keyData];
    }
}

+ (void)removeAllCacheItems {
    [sSizedIconCache removeAllObjects];
}

@end
