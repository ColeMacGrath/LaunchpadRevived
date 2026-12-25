/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECLimitQueue : NSObject
{
@public
    dispatch_queue_t _workQueue; // +0x8 (@"NSObject<OS_dispatch_queue>")
    dispatch_queue_t _serialQueue; // +0x10 (@"NSObject<OS_dispatch_queue>")
    NSMutableArray * _waitingWork; // +0x18 (@"NSMutableArray")
    unsigned int _activeWork; // +0x20 (I)
}
+ (void)initialize;
- (id)initWithName:(char *)name;
- (void)async:(id)block;
- (void)_async:(id)block;
@end
