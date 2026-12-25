// Minimal, single-purpose SMJobBless privileged helper for Launchpad Revived.
// Moves eligible .app bundles from /Applications or ~/Applications into the
// requesting user's ~/.Trash so Mac App Store uninstalls only require one-time
// administrator approval. No shell execution or arbitrary filesystem access.

#import "LPUninstallHelperProtocol.h"
#import "LPUninstallHelperTrust.h"
#import <Security/Security.h>
#include <fts.h>
#include <pwd.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <unistd.h>

static dispatch_source_t gIdleTimer = nil;
static NSUInteger gActiveRequests = 0;

static void LPResetIdleTimer(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (gIdleTimer) {
            dispatch_source_cancel(gIdleTimer);
            gIdleTimer = nil;
        }
        if (gActiveRequests > 0) return;
        dispatch_source_t timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
        dispatch_source_set_timer(timer, dispatch_time(DISPATCH_TIME_NOW, (int64_t)(30.0 * NSEC_PER_SEC)), DISPATCH_TIME_FOREVER, (uint64_t)(1.0 * NSEC_PER_SEC));
        dispatch_source_set_event_handler(timer, ^{
            if (gActiveRequests == 0) {
                exit(0);
            }
        });
        gIdleTimer = timer;
        dispatch_resume(timer);
    });
}

static BOOL LPPathIsSameOrInside(NSString *path, NSString *root) {
    if (!path.length || !root.length) return NO;
    if ([path isEqualToString:root]) return YES;
    NSString *prefix = [root hasSuffix:@"/"] ? root : [root stringByAppendingString:@"/"];
    return [path hasPrefix:prefix];
}

static void LPChownTreeNoFollow(NSString *rootPath, uid_t uid, gid_t gid) {
    char *paths[2] = { (char *)rootPath.fileSystemRepresentation, NULL };
    FTS *fts = fts_open(paths, FTS_PHYSICAL | FTS_NOCHDIR, NULL);
    if (!fts) return;
    FTSENT *ent = NULL;
    while ((ent = fts_read(fts)) != NULL) {
        if (ent->fts_info == FTS_D || ent->fts_info == FTS_F || ent->fts_info == FTS_SL || ent->fts_info == FTS_SLNONE) {
            (void)lchown(ent->fts_accpath, uid, gid);
        }
    }
    fts_close(fts);
}

@interface LPUninstallHelperService : NSObject <NSXPCListenerDelegate, LPUninstallHelperProtocol>
@property (nonatomic, assign) uid_t callerUID;
@property (nonatomic, assign) gid_t callerGID;
@end

@implementation LPUninstallHelperService

- (BOOL)listener:(NSXPCListener *)listener shouldAcceptNewConnection:(NSXPCConnection *)connection {
    (void)listener;
    if (connection.effectiveUserIdentifier == 0) {
        return NO;
    }
    if (@available(macOS 13.0, *)) {
        [connection setCodeSigningRequirement:LP_UNINSTALL_CLIENT_REQUIREMENT];
    } else {
        return NO;
    }

    SecCodeRef code = NULL;
    SecRequirementRef requirement = NULL;
    NSDictionary *attrs = @{ (__bridge NSString *)kSecGuestAttributePid: @(connection.processIdentifier) };
    OSStatus status = SecCodeCopyGuestWithAttributes(NULL, (__bridge CFDictionaryRef)attrs, 0, &code);
    if (status == errSecSuccess) {
        status = SecRequirementCreateWithString((__bridge CFStringRef)LP_UNINSTALL_CLIENT_REQUIREMENT, 0, &requirement);
    }
    if (status == errSecSuccess) {
        status = SecCodeCheckValidity(code, kSecCSDefaultFlags, requirement);
    }
    if (code) CFRelease(code);
    if (requirement) CFRelease(requirement);
    if (status != errSecSuccess) {
        return NO;
    }

    LPUninstallHelperService *exported = [[LPUninstallHelperService alloc] init];
    exported.callerUID = connection.effectiveUserIdentifier;
    exported.callerGID = connection.effectiveGroupIdentifier;
    connection.exportedObject = exported;
    connection.exportedInterface = [NSXPCInterface interfaceWithProtocol:@protocol(LPUninstallHelperProtocol)];
    connection.invalidationHandler = ^{
        LPResetIdleTimer();
    };
    [connection resume];
    LPResetIdleTimer();
    return YES;
}

- (void)statusWithReply:(void (^)(NSDictionary *status))reply {
    LPResetIdleTimer();
    reply(@{
        @"Protocol": @(LP_UNINSTALL_HELPER_PROTOCOL),
        @"SourceHash": LP_UNINSTALL_SOURCE_HASH,
    });
}

- (void)trashAppAtPath:(NSString *)appPath reply:(void (^)(BOOL succeeded, NSString * _Nullable errorMessage))reply {
    dispatch_async(dispatch_get_main_queue(), ^{ gActiveRequests++; });
    void (^finish)(BOOL, NSString *) = ^(BOOL ok, NSString *msg) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (gActiveRequests > 0) gActiveRequests--;
            LPResetIdleTimer();
        });
        reply(ok, msg);
    };

    if (![appPath isKindOfClass:[NSString class]] || appPath.length == 0 || ![appPath hasPrefix:@"/"]) {
        finish(NO, @"Invalid application path.");
        return;
    }
    for (NSString *comp in [appPath pathComponents]) {
        if ([comp isEqualToString:@".."]) {
            finish(NO, @"Path traversal is not allowed.");
            return;
        }
    }
    if (![[appPath pathExtension].lowercaseString isEqualToString:@"app"]) {
        finish(NO, @"Only .app bundles may be uninstalled.");
        return;
    }

    struct passwd *pw = getpwuid(self.callerUID);
    if (!pw || !pw->pw_dir) {
        finish(NO, @"Unable to resolve caller home directory.");
        return;
    }
    NSString *homeDir = [NSString stringWithUTF8String:pw->pw_dir];
    if (!homeDir.length) {
        finish(NO, @"Unable to resolve caller home directory.");
        return;
    }

    // Refuse symlinks at the target itself and refuse SIP-restricted bundles.
    struct stat targetSt;
    if (lstat(appPath.fileSystemRepresentation, &targetSt) != 0) {
        finish(NO, @"Application bundle no longer exists.");
        return;
    }
    if (!S_ISDIR(targetSt.st_mode)) {
        finish(NO, @"Target is not an application bundle directory.");
        return;
    }
    if ((targetSt.st_flags & SF_RESTRICTED) != 0) {
        finish(NO, @"System-protected applications cannot be uninstalled.");
        return;
    }

    // Verify canonical parent directory is strictly under /Applications or ~/Applications.
    NSString *parentDir = [appPath stringByDeletingLastPathComponent];
    char *realParent = realpath(parentDir.fileSystemRepresentation, NULL);
    if (!realParent) {
        finish(NO, @"Unable to resolve application parent directory.");
        return;
    }
    NSString *resolvedParent = [NSString stringWithUTF8String:realParent];
    free(realParent);

    char *realSysApps = realpath("/Applications", NULL);
    NSString *sysApps = realSysApps ? [NSString stringWithUTF8String:realSysApps] : @"/Applications";
    if (realSysApps) free(realSysApps);

    NSString *userAppsRaw = [homeDir stringByAppendingPathComponent:@"Applications"];
    char *realUserApps = realpath(userAppsRaw.fileSystemRepresentation, NULL);
    NSString *userApps = realUserApps ? [NSString stringWithUTF8String:realUserApps] : userAppsRaw;
    if (realUserApps) free(realUserApps);

    if (!LPPathIsSameOrInside(resolvedParent, sysApps) && !LPPathIsSameOrInside(resolvedParent, userApps)) {
        finish(NO, @"Only applications inside /Applications or ~/Applications may be uninstalled.");
        return;
    }

    NSString *canonicalSrc = [resolvedParent stringByAppendingPathComponent:appPath.lastPathComponent];
    // Support standard macOS bundles (Contents/Info.plist), wrapped iOS/iPadOS App Store
    // bundles on Apple Silicon (WrappedBundle/Info.plist), and flat bundles (Info.plist).
    NSDictionary *bundleInfo = nil;
    for (NSString *relInfo in @[@"Contents/Info.plist", @"WrappedBundle/Info.plist", @"Info.plist"]) {
        NSString *candidate = [canonicalSrc stringByAppendingPathComponent:relInfo];
        NSDictionary *dict = [NSDictionary dictionaryWithContentsOfFile:candidate];
        if ([dict isKindOfClass:[NSDictionary class]]) {
            bundleInfo = dict;
            break;
        }
    }
    if (!bundleInfo) {
        finish(NO, @"Target does not appear to be a valid application bundle.");
        return;
    }
    NSString *bundleID = bundleInfo[@"CFBundleIdentifier"];
    if ([bundleID isEqualToString:@"com.mac.launchpad"]) {
        finish(NO, @"Launchpad cannot uninstall itself.");
        return;
    }

    // Prepare caller's ~/.Trash
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *trashDir = [homeDir stringByAppendingPathComponent:@".Trash"];
    if (![fm fileExistsAtPath:trashDir]) {
        NSError *mkErr = nil;
        if (![fm createDirectoryAtPath:trashDir withIntermediateDirectories:YES attributes:@{
            NSFileOwnerAccountID: @(self.callerUID),
            NSFileGroupOwnerAccountID: @(self.callerGID),
            NSFilePosixPermissions: @(0700),
        } error:&mkErr]) {
            finish(NO, mkErr.localizedDescription ?: @"Could not create Trash directory.");
            return;
        }
    }

    NSString *baseName = canonicalSrc.lastPathComponent;
    NSString *stem = [baseName stringByDeletingPathExtension];
    NSString *ext = [baseName pathExtension];
    NSString *dstPath = [trashDir stringByAppendingPathComponent:baseName];
    int suffix = 2;
    while ([fm fileExistsAtPath:dstPath]) {
        NSString *candidate = ext.length > 0
            ? [NSString stringWithFormat:@"%@ %d.%@", stem, suffix, ext]
            : [NSString stringWithFormat:@"%@ %d", stem, suffix];
        dstPath = [trashDir stringByAppendingPathComponent:candidate];
        suffix++;
    }

    struct stat trashSt;
    BOOL sameFS = (stat(trashDir.fileSystemRepresentation, &trashSt) == 0 && targetSt.st_dev == trashSt.st_dev);
    BOOL moved = NO;
    NSString *errMsg = nil;

    if (sameFS) {
        if (rename(canonicalSrc.fileSystemRepresentation, dstPath.fileSystemRepresentation) == 0) {
            moved = YES;
        } else {
            errMsg = [NSString stringWithUTF8String:strerror(errno)];
        }
    } else {
        NSError *fsErr = nil;
        if ([fm copyItemAtPath:canonicalSrc toPath:dstPath error:&fsErr]) {
            if ([fm removeItemAtPath:canonicalSrc error:&fsErr]) {
                moved = YES;
            } else {
                [fm removeItemAtPath:dstPath error:nil];
                errMsg = fsErr.localizedDescription;
            }
        } else {
            errMsg = fsErr.localizedDescription;
        }
    }

    if (moved) {
        // Hand ownership of the trashed bundle to the caller so Finder can empty Trash without prompting.
        LPChownTreeNoFollow(dstPath, self.callerUID, self.callerGID);
    }

    finish(moved, moved ? nil : (errMsg ?: @"Could not move application to Trash."));
}

@end

int main(int argc, const char *argv[]) {
    (void)argc;
    (void)argv;
    @autoreleasepool {
        LPUninstallHelperService *delegate = [[LPUninstallHelperService alloc] init];
        NSXPCListener *listener = [[NSXPCListener alloc] initWithMachServiceName:LP_UNINSTALL_HELPER_SERVICE];
        listener.delegate = delegate;
        [listener resume];
        LPResetIdleTimer();
        dispatch_main();
    }
    return 0;
}
