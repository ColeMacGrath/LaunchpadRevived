/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation ECSBPlaceholderItem

- (id)valueForKey:(id)key withHandler:(id)handler andInfo:(id)info
{
    id value = [super valueForKey:key withHandler:handler andInfo:info];
    if (value == nil) {
        if ([key isEqualToString:@"progress"]) {
            value = @{
                @"progressValue": @(-1.0f),
                @"progressString": @"",
            };
        }
    }
    return value;
}

@end
