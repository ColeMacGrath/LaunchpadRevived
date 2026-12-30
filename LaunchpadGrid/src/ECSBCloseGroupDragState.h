/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "ECSBMoveItemDragState.h"

@interface ECSBCloseGroupDragState : ECSBMoveItemDragState
{
@public
    ECSBGroupItem * _groupItem; // +0x70 (@"ECSBGroupItem")
    BOOL _removeWhenClosed; // +0x78 (B)
}
- (long long)type;
- (void)beginTransition;
- (void)endTransition;
- (BOOL)removeWhenClosed;
- (void)setRemoveWhenClosed:(BOOL)removeWhenClosed;
- (id)groupItem;
@end
