/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation ECEventObserver

- (id)initWithSession:(id)session stage:(unsigned long long)stage type:(long long)type andBlock:(id)block {
    self = [super init];
    if (self) {
        _block = [block copy];
        _stage = stage;
        _session = session;
        _type = type;
    }
    return self;
}

- (void)perform:(id)event {
    void (^blk)(id, id) = _block;
    if (blk) {
        blk(event, self);
    }
}

- (void)invalidate {
    id session = _session;
    [[ECModalEventController sharedController] removeObserver:self forSession:session];
}

- (unsigned long long)stage {
    return _stage;
}

- (long long)type {
    return _type;
}

@end
