/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECSBDragState : NSObject
{
@public
    __weak ECSBPager * _pager; // +0x8 (@"ECSBPager")
    __weak ECSBPage * _page; // +0x10 (@"ECSBPage")
    __weak ECSBPage * _groupPage; // +0x18 (@"ECSBPage")
    __weak ECSBGroup * _group; // +0x20 (@"ECSBGroup")
    __weak ECSBItem * _item; // +0x28 (@"ECSBItem")
    __weak CALayer * _rootLayer; // +0x30 (@"CALayer")
    __weak ECSBDragCapture * _dragCapture; // +0x38 (@"ECSBDragCapture")
    id _finishedBlock; // +0x40 (@?)
    dispatch_source_t _timer; // +0x48 (@"NSObject<OS_dispatch_source>")
    unsigned long long _itemIndex; // +0x50 (Q)
    unsigned int _hasTransitioned:1; // +0x58
    unsigned int _transitioning:1; // +0x58
}
- (id)initWithDragCapture:(id)dragCapture pager:(id)pager page:(id)page group:(id)group item:(id)item rootLayer:(id)rootLayer;
- (void)dealloc;
- (long long)type;
- (BOOL)isSimilarToState:(id)otherState;
- (void)beginTransition;
- (void)endTransition;
- (void)cancelTransition;
- (void)transitionFinished;
- (void)updateDataSource:(id)beginningState;
- (void)endDrag:(id)beginningState withEvent:(id)event;
- (void)cancelDrag:(id)beginningState animateSlideBack:(BOOL)animateSlideBack;
- (void)cancelTimer;
- (id)description;
- (id)dragCapture;
- (void)setDragCapture:(id)dragCapture;
- (id)pager;
- (void)setPager:(id)pager;
- (id)page;
- (void)setPage:(id)page;
- (id)groupPage;
- (void)setGroupPage:(id)groupPage;
- (id)group;
- (void)setGroup:(id)group;
- (id)item;
- (void)setItem:(id)item;
- (id)rootLayer;
- (void)setRootLayer:(id)rootLayer;
- (unsigned long long)itemIndex;
- (void)setItemIndex:(unsigned long long)itemIndex;
- (BOOL)hasTransitioned;
- (void)setHasTransitioned:(BOOL)hasTransitioned;
- (BOOL)transitioning;
- (void)setTransitioning:(BOOL)transitioning;
- (id)timer;
- (id)finishedBlock;
- (void)setFinishedBlock:(id)finishedBlock;
@end
