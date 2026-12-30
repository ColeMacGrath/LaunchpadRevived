/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation LPCompletionBlock

- (id)initCompletionBlock:(id)block {
    self = [super init];
    if (self && block) {
        _block = [block copy];
    }
    return self;
}

- (void)dealloc {
    if (_block != nil) {
        unsigned int identifier = _identifier;
        void (^block)(unsigned int) = [_block copy];
        dispatch_async(dispatch_get_main_queue(), ^{
            block(identifier);
        });
        [self invalidate];
    }
}

- (void)invalidate {
    if (_block != nil) {
        _block = nil;
    }
}

- (unsigned int)identifier {
    return _identifier;
}

- (void)setIdentifier:(unsigned int)identifier {
    _identifier = identifier;
}

- (id)userinfo {
    return _userinfo;
}

- (void)setUserinfo:(id)userinfo {
    _userinfo = userinfo;
}

@end
