/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation LPStorageTransaction

- (id)initWithDatabaseReference:(int)dbref {
    self = [super init];
    if (self) {
        _blocks = [[NSMutableArray alloc] initWithCapacity:0];
        _uuid = LPCreateUUIDString();
        _dbref = dbref;
    }
    return self;
}

- (void)addBlock:(id)block {
    [_blocks addObject:[block copy]];
}

- (int)dbref {
    return _dbref;
}

- (id)blocks {
    return _blocks;
}

- (id)uuid {
    return _uuid;
}

@end
