/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation LPPage

- (long long)storageType {
    return 3;
}

- (void)updateTitleStorage {
    return;
}

- (id)initWithItems:(id)items {
    return [super initGroupWithTitle:nil andChildren:items];
}

- (BOOL)pagesOnly {
    return NO;
}

- (BOOL)isEmpty {
    return [[self children] count] == 0;
}

- (BOOL)isGroup {
    return NO;
}

- (BOOL)isPage {
    return YES;
}

@end
