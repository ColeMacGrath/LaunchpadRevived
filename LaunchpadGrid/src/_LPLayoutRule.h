/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface _LPLayoutRule : NSObject
{
@public
    NSString * _stringToMatch; // +0x8 (@"NSString")
    BOOL _matchesToBundleIdentifier; // +0x10 (B)
}
+ (id)rule:(id)arg1;
- (id)initWithRule:(id)arg1;
- (BOOL)matchItem:(id)arg1;
- (BOOL)match:(id)arg1;
- (id)stringToMatch;
- (BOOL)matchesToBundleIdentifier;
@end
