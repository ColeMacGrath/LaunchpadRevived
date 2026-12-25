/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "ECSBDragState.h"

@interface ECSBMoveItemDragState : ECSBDragState
{
@public
    ECSBItem * _targetItem; // +0x60 (@"ECSBItem")
    unsigned long long _targetItemIndex; // +0x68 (Q)
}
- (long long)type;
- (void)beginTransition;
- (void)cancelDrag:(id)beginningState animateSlideBack:(BOOL)animateSlideBack;
- (void)updateDataSource:(id)beginningState;
- (void)endDrag:(id)beginningState withEvent:(id)event;
- (id)targetItem;
- (void)setTargetItem:(id)targetItem;
- (unsigned long long)targetItemIndex;
- (void)setTargetItemIndex:(unsigned long long)targetItemIndex;
@end
