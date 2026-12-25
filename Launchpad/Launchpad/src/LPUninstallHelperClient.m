/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LPUninstallHelperClient.h"
#import "LPUninstallHelperProtocol.h"
#import <ServiceManagement/ServiceManagement.h>
#import <Security/Authorization.h>
#import <Security/AuthorizationTags.h>

@interface LPUninstallHelperClient ()
@property (nonatomic, strong) NSXPCConnection *connection;
@end

@implementation LPUninstallHelperClient

+ (instancetype)sharedClient {
    static LPUninstallHelperClient *sClient = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sClient = [[LPUninstallHelperClient alloc] init];
    });
    return sClient;
}

+ (void)trashAppAtPath:(NSString *)appPath
            completion:(void (^)(BOOL succeeded, NSString * _Nullable errorMessage))completion {
    [[self sharedClient] _trashAppAtPath:appPath completion:completion];
}

- (void)_reconnect {
    [self.connection invalidate];
    NSXPCConnection *conn = [[NSXPCConnection alloc] initWithMachServiceName:LP_UNINSTALL_HELPER_SERVICE
                                                                     options:NSXPCConnectionPrivileged];
    conn.remoteObjectInterface = [NSXPCInterface interfaceWithProtocol:@protocol(LPUninstallHelperProtocol)];
    NSString *requirement = NSBundle.mainBundle.infoDictionary[@"SMPrivilegedExecutables"][LP_UNINSTALL_HELPER_SERVICE];
    if (@available(macOS 13.0, *)) {
        if (requirement.length > 0) {
            [conn setCodeSigningRequirement:requirement];
        }
    }
    __weak typeof(self) weakSelf = self;
    conn.invalidationHandler = ^{
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (strongSelf && strongSelf.connection == conn) {
                strongSelf.connection = nil;
            }
        });
    };
    [conn resume];
    self.connection = conn;
}

- (void)_checkHelperReady:(void (^)(BOOL ready))completion {
    NSString *expectedHash = NSBundle.mainBundle.infoDictionary[@"LPUninstallHelperSourceHash"];
    if (expectedHash.length == 0) {
        completion(NO);
        return;
    }
    if (!self.connection) {
        [self _reconnect];
    }
    __block BOOL answered = NO;
    void (^finish)(BOOL) = ^(BOOL ready) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (answered) return;
            answered = YES;
            completion(ready);
        });
    };
    id<LPUninstallHelperProtocol> proxy = [self.connection remoteObjectProxyWithErrorHandler:^(NSError *error) {
        (void)error;
        finish(NO);
    }];
    [proxy statusWithReply:^(NSDictionary *status) {
        BOOL ok = ([status[@"Protocol"] isEqual:@(LP_UNINSTALL_HELPER_PROTOCOL)] &&
                   [status[@"SourceHash"] isEqual:expectedHash]);
        finish(ok);
    }];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        finish(NO);
    });
}

- (void)_installHelperWithCompletion:(void (^)(BOOL blessed, NSString * _Nullable errorMessage))completion {
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        AuthorizationRef authorization = NULL;
        OSStatus status = AuthorizationCreate(NULL, kAuthorizationEmptyEnvironment, 0, &authorization);
        AuthorizationItem right = { kSMRightBlessPrivilegedHelper, 0, NULL, 0 };
        AuthorizationRights rights = { 1, &right };
        if (status == errAuthorizationSuccess) {
            status = AuthorizationCopyRights(authorization,
                                             &rights,
                                             kAuthorizationEmptyEnvironment,
                                             (kAuthorizationFlagExtendRights |
                                              kAuthorizationFlagPreAuthorize |
                                              kAuthorizationFlagInteractionAllowed),
                                             NULL);
        }
        CFErrorRef cfError = NULL;
        BOOL blessed = NO;
        if (status == errAuthorizationSuccess) {
            blessed = SMJobBless(kSMDomainSystemLaunchd,
                                 (__bridge CFStringRef)LP_UNINSTALL_HELPER_SERVICE,
                                 authorization,
                                 &cfError);
        }
        if (authorization) {
            AuthorizationFree(authorization, kAuthorizationFlagDestroyRights);
        }
        NSError *error = CFBridgingRelease(cfError);
        NSString *msg = nil;
        if (status == errAuthorizationCanceled) {
            msg = @"Authorization cancelled.";
        } else if (status != errAuthorizationSuccess || !blessed) {
            msg = error.localizedDescription ?: @"Could not authorize Launchpad uninstall helper.";
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(blessed && status == errAuthorizationSuccess, msg);
        });
    });
}

- (void)_invokeTrashAtPath:(NSString *)appPath
                completion:(void (^)(BOOL succeeded, NSString * _Nullable errorMessage))completion {
    __block BOOL answered = NO;
    void (^finish)(BOOL, NSString *) = ^(BOOL ok, NSString *err) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (answered) return;
            answered = YES;
            completion(ok, err);
        });
    };
    id<LPUninstallHelperProtocol> proxy = [self.connection remoteObjectProxyWithErrorHandler:^(NSError *error) {
        finish(NO, error.localizedDescription ?: @"Lost connection to uninstall helper.");
    }];
    [proxy trashAppAtPath:appPath reply:^(BOOL succeeded, NSString * _Nullable errorMessage) {
        finish(succeeded, errorMessage);
    }];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(30.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        finish(NO, @"Timed out waiting for uninstall helper.");
    });
}

- (void)_trashAppAtPath:(NSString *)appPath
             completion:(void (^)(BOOL succeeded, NSString * _Nullable errorMessage))completion {
    NSString *expectedHash = NSBundle.mainBundle.infoDictionary[@"LPUninstallHelperSourceHash"];
    if (expectedHash.length == 0) {
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(NO, @"Launchpad uninstall helper is not embedded in this build.");
        });
        return;
    }

    [self _reconnect];
    [self _checkHelperReady:^(BOOL ready) {
        if (ready) {
            [self _invokeTrashAtPath:appPath completion:completion];
            return;
        }
        [self _installHelperWithCompletion:^(BOOL blessed, NSString * _Nullable errorMessage) {
            if (!blessed) {
                completion(NO, errorMessage);
                return;
            }
            [self _reconnect];
            [self _checkHelperReady:^(BOOL valid) {
                if (!valid) {
                    completion(NO, @"Uninstall helper did not respond after authorization.");
                    return;
                }
                [self _invokeTrashAtPath:appPath completion:completion];
            }];
        }];
    }];
}

@end
