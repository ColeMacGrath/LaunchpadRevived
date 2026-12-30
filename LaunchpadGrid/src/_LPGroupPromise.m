/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation _LPGroupPromise

- (id)initWithTitle:(id)arg1 kind:(unsigned long long)arg2 {
    self = [super init];
    if (self) {
        _title = arg1;
        _children = [[NSMutableArray alloc] initWithCapacity:0];
        _kind = arg2;
    }
    return self;
}

- (id)title {
    return _title;
}

- (id)children {
    return _children;
}

- (unsigned long long)kind {
    return _kind;
}

@end
