/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "ECSBMoveItemDragState.h"

@interface ECSBChangePageDragState : ECSBMoveItemDragState
{
@public
    __weak ECSBPage * _fromPage; // +0x70 (@"ECSBPage")
    long long _value; // +0x78 (q)
}
- (long long)type;
- (BOOL)isSimilarToState:(id)otherState;
- (void)beginTransition;
- (void)endTransition;
- (id)description;
- (id)fromPage;
- (void)setFromPage:(id)fromPage;
- (long long)value;
- (void)setValue:(long long)value;
@end
