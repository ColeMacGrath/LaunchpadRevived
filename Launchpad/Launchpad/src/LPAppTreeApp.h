/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "LPAppTreeNode.h"

@interface LPAppTreeApp : LPAppTreeNode
{
@public
    LPItem * _app; // +0x28 (@"LPItem<LPLayoutItem>")
}
+ (id)_pathForApp:(id)app;
- (id)initWithApp:(id)app;
- (BOOL)isLeaf;
- (id)pathComponents;
- (id)app;
@end
