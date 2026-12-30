/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation SBSearchPage

- (id)initWithItems:(id)arg1 {
    if ((self = [super init])) {
        _items = arg1;
    }
    return self;
}

- (id)items {
    return _items;
}

- (void)setItems:(id)arg1 {
    _items = arg1;
}

@end
