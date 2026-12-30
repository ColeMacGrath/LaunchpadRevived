/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation ECSBGroupItem

- (id)groupItemLayer
{
    return [self itemLayer];
}

- (void)setGroupItemLayer:(id)layer
{
    [self setItemLayer:layer];
}

- (id)group
{
    return _group;
}

- (void)setGroup:(id)group
{
    _group = group;
}

@end
