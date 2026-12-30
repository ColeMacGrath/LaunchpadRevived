/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECScreenTimeController : NSObject
{
@public
    id policyChangedCompletion; // +0x8 ()
    id stateChangedCompletion; // +0x18 ()
    id policyMonitor; // +0x28 ()
    id policiesByApplication; // +0x30 ()
    id assignmentTimer; // +0x38 ()
    id applications; // +0x40 ()
    id isEnabled; // +0x48 ()
}
+ (id)queue;
+ (CGImageRef)restrictedImageFor:(float)scaleFactor;
- (id)debugDescription;
- (id)applications;
- (void)setApplications:(id)newApps;
- (id)restrictedApplications;
- (char)isEnabled;
- (void)setIsEnabled:(char)enabled;
- (id)initWithPolicyChangedCompletion:(id)policyCompletion stateChangedCompletion:(id)stateCompletion;
- (char)isApplicationRestrictedWithBundleID:(id)bundleID;
- (id)init;
@end
