/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "ECSBContainerItem.h"

@interface ECSBGroupItem : ECSBContainerItem
{
@public
    __weak ECSBGroup * _group; // +0x8 (@"ECSBGroup")
}
- (id)groupItemLayer;
- (void)setGroupItemLayer:(id)layer;
- (id)group;
- (void)setGroup:(id)group;
@end
