/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation _LPLayoutPrefixRule

- (BOOL)match:(id)arg1 {
    NSRange range = [arg1 rangeOfString:_stringToMatch options:NSCaseInsensitiveSearch];
    return (range.location == 0 && range.length != 0);
}

@end
