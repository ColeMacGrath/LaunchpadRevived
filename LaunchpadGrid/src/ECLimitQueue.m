/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <sys/sysctl.h>

static unsigned int sMaxActiveWork = 0;

@implementation ECLimitQueue

+ (void)initialize {
    if (self == [ECLimitQueue class]) {
        unsigned int cpus = 1;
        size_t size = sizeof(cpus);
        int rc = sysctlbyname("hw.logicalcpu_max", &cpus, &size, NULL, 0);
        sMaxActiveWork = (rc == 0) ? cpus : 4;
    }
}

- (id)initWithName:(char *)name {
    self = [super init];
    if (self) {
        _workQueue = dispatch_queue_create(name, DISPATCH_QUEUE_CONCURRENT);
        _serialQueue = dispatch_queue_create(NULL, DISPATCH_QUEUE_SERIAL);
    }
    return self;
}

- (void)async:(id)block {
    dispatch_sync(_serialQueue, ^{
        [self _async:block];
    });
}

- (void)_async:(id)block {
    if (_activeWork < sMaxActiveWork) {
        _activeWork++;
        void (^workBlock)(void) = block;
        dispatch_async(_workQueue, ^{
            if (workBlock) {
                workBlock();
            }
            dispatch_sync(self->_serialQueue, ^{
                self->_activeWork--;
                if (self->_waitingWork != nil) {
                    id nextWork = self->_waitingWork[0];
                    [self->_waitingWork removeObjectAtIndex:0];
                    if (self->_waitingWork.count == 0) {
                        self->_waitingWork = nil;
                    }
                    [self _async:nextWork];
                }
            });
        });
    } else {
        if (_waitingWork == nil) {
            _waitingWork = [[NSMutableArray alloc] initWithCapacity:0];
        }
        [_waitingWork addObject:[block copy]];
    }
}

@end
