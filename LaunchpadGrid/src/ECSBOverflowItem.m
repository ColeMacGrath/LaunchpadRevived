/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation ECSBOverflowItem

- (id)initWithItem:(id)item onPageItem:(id)pageItem
{
    self = [super init];
    if (self != nil) {
        _item = item;
        _pageItem = pageItem;
    }
    return self;
}

- (id)item
{
    return _item;
}

- (id)pageItem
{
    return _pageItem;
}

@end
