/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "ECSBMoveItemDragState.h"

@interface ECSBOpenGroupDragState : ECSBMoveItemDragState
- (long long)type;
- (void)_minimizeLayer:(id)itemLayer toGroupItemLayer:(id)groupItemLayer atMiniImageLayer:(id)miniImageLayer;
- (void)_beginOpenGroupTransition;
- (void)_beginNewGroupTransition;
- (void)beginTransition;
- (void)endTransition;
- (void)cancelTransition;
- (void)endDrag:(id)beginningState withEvent:(id)event;
@end
