/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECSBDragCapture : NSObject
{
@public
    __weak ECSBEventHandler * _eventHandler; // +0x8 (@"ECSBEventHandler")
    __weak id _modalEventHandler; // +0x10 (@"<ECModalEventHandler>")
    ECSBItem * _item; // +0x18 (@"ECSBItem")
    ECSBItemLayer * _itemLayer; // +0x20 (@"ECSBItemLayer")
    ECSBPager * _pager; // +0x28 (@"ECSBPager")
    id _pagerHandler; // +0x30 (@"<ECSBDelegate><ECSBDataSource>")
    CAScrollLayer * _pagerScrollLayer; // +0x38 (@"CAScrollLayer")
    ECSBPager * _mainPager; // +0x40 (@"ECSBPager")
    id _mainPagerHandler; // +0x48 (@"<ECSBDelegate><ECSBDataSource>")
    CAScrollLayer * _mainPagerScrollLayer; // +0x50 (@"CAScrollLayer")
    CALayer * _rootLayer; // +0x58 (@"CALayer")
    CGPoint _lastLocation; // +0x60 ({CGPoint="x"d"y"d})
    unsigned long long _lastTime; // +0x70 (Q)
    NSMutableArray * _stateStack; // +0x78 (@"NSMutableArray")
    ECSBBeginningDragState * _beginningState; // +0x80 (@"ECSBBeginningDragState")
    unsigned long long _newGroupIndex; // +0x88 (Q)
    ECSBItemLayer * _minimizedItemLayer; // +0x90 (@"ECSBItemLayer")
    ECSBGroupItem * _removedGroupItem; // +0x98 (@"ECSBGroupItem")
    ECSBItem * _lastItemInGroup; // +0xa0 (@"ECSBItem")
    unsigned long long _lastGroupIndex; // +0xa8 (Q)
    NSMutableArray * _groupsToProcess; // +0xb0 (@"NSMutableArray")
    CGRect _imageFrame; // +0xb8 ({CGRect="origin"{CGPoint="x"d"y"d}"size"{CGSize="width"d"height"d}})
    dispatch_source_t _velocityTimer; // +0xd8 (@"NSObject<OS_dispatch_source>")
    dispatch_source_t _closeGroupTimer; // +0xe0 (@"NSObject<OS_dispatch_source>")
    dispatch_source_t _openGroupTimer; // +0xe8 (@"NSObject<OS_dispatch_source>")
    unsigned int _dragging:1; // +0xf0
    unsigned int _dragStarted:1; // +0xf0
    unsigned int _dragCanceled:1; // +0xf0
    unsigned int _fromInLockedRange:1; // +0xf0
    unsigned int _removingFilter:1; // +0xf0
    unsigned int _didDragIntoGroup:1; // +0xf0
    unsigned int _canStartGroup:1; // +0xf0
    unsigned int _madeNewGroup:1; // +0xf0
    unsigned int _shouldCallDragComplete:1; // +0xf1
    unsigned int _dragCanceledWhileFiltering:1; // +0xf1
    unsigned int _externalDrag:1; // +0xf1
    unsigned int _removeWhenClosed:1; // +0xf1
}
- (id)initWithItemLayer:(id)itemLayer fromPage:(id)page usingEventHandler:(id)eventHandler;
- (void)dealloc;
- (void)_switchToPager:(id)pager;
- (void)_cancelFiltering;
- (void)_beginDragOfItemLayerWithEvent:(id)event itemFrame:(CGRect)itemFrame;
- (void)_dragItemLayerWithEvent:(id)event itemFrame:(CGRect)itemFrame;
- (void)_endDragOfItemLayerWithEvent:(id)event;
- (id)_dragStateForEvent:(id)event itemFrame:(CGRect)itemFrame;
- (BOOL)_groupActionInProgress;
- (void)cancelDrag:(BOOL)animateSlideBack;
- (void)addGroupToProcess:(id)group;
- (BOOL)shouldRemoveGroup:(id)groupItem;
- (BOOL)leftMouseDown:(id)event in:(id)layer;
- (BOOL)leftMouseDragged:(id)event in:(id)layer;
- (BOOL)leftMouseUp:(id)event in:(id)layer;
- (id)itemLayer;
- (BOOL)dragging;
- (BOOL)dragCanceled;
- (BOOL)fromInLockedRange;
- (id)modalEventHandler;
- (id)eventHandler;
- (id)pager;
- (id)mainPager;
- (unsigned long long)lastGroupIndex;
- (void)setLastGroupIndex:(unsigned long long)lastGroupIndex;
- (unsigned long long)newGroupIndex;
- (void)setNewGroupIndex:(unsigned long long)newGroupIndex;
- (id)minimizedItemLayer;
- (void)setMinimizedItemLayer:(id)minimizedItemLayer;
- (id)removedGroupItem;
- (void)setRemovedGroupItem:(id)removedGroupItem;
- (BOOL)removeWhenClosed;
- (void)setRemoveWhenClosed:(BOOL)removeWhenClosed;
- (id)lastItemInGroup;
- (void)setLastItemInGroup:(id)lastItemInGroup;
- (BOOL)madeNewGroup;
- (void)setMadeNewGroup:(BOOL)madeNewGroup;
- (BOOL)shouldCallDragComplete;
- (void)setShouldCallDragComplete:(BOOL)shouldCallDragComplete;
@end
