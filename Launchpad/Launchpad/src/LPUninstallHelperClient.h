/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface LPUninstallHelperClient : NSObject

+ (void)trashAppAtPath:(NSString *)appPath
            completion:(void (^)(BOOL succeeded, NSString * _Nullable errorMessage))completion;

@end

NS_ASSUME_NONNULL_END
