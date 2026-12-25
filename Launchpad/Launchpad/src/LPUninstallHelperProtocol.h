/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import <Foundation/Foundation.h>

#define LP_UNINSTALL_HELPER_SERVICE @"com.mac.launchpad.uninstall-helper"
#define LP_UNINSTALL_HELPER_PROTOCOL 1

NS_ASSUME_NONNULL_BEGIN

@protocol LPUninstallHelperProtocol <NSObject>
- (void)statusWithReply:(void (^)(NSDictionary *status))reply;
- (void)trashAppAtPath:(NSString *)appPath reply:(void (^)(BOOL succeeded, NSString * _Nullable errorMessage))reply;
@end

NS_ASSUME_NONNULL_END
