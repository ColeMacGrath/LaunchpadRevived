/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface LPStorageTransaction : NSObject
{
@public
    NSMutableArray * _blocks; // +0x8 (@"NSMutableArray")
    NSString * _uuid; // +0x10 (@"NSString")
    int _dbref; // +0x18 (i)
}
- (id)initWithDatabaseReference:(int)dbref;
- (void)addBlock:(id)block;
- (int)dbref;
- (id)blocks;
- (id)uuid;
@end
