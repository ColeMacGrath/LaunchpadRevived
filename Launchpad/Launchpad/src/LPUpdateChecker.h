/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN
@interface LPUpdateChecker : NSObject
@property (nonatomic, readonly, getter=isChecking) BOOL checking;
- (void)checkManually:(BOOL)manual;
+ (nullable NSString *)stableVersion:(id)value;
+ (NSComparisonResult)compareVersion:(NSString *)left toVersion:(NSString *)right;
@end
NS_ASSUME_NONNULL_END
