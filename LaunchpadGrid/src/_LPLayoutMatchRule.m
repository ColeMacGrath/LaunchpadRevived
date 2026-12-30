/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation _LPLayoutMatchRule

- (BOOL)match:(id)arg1 {
    if (arg1) {
        return [_stringToMatch compare:arg1 options:NSCaseInsensitiveSearch] == NSOrderedSame;
    }
    return NO;
}

@end
