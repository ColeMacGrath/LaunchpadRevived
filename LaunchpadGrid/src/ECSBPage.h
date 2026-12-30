/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "ECPage.h"

@interface ECSBPage : ECPage
{
@public
    id _handler; // +0x18 (@"<ECSBDelegate><ECSBDataSource><ECSBActionHandling>")
    ECSBPageItem * _item; // +0x20 (@"ECSBPageItem")
    float _scaleFactor; // +0x28 (f)
    unsigned int _editing:1; // +0x2c
    unsigned int _deleting:1; // +0x2c
    unsigned int _dragCanceled:1; // +0x2c
    unsigned int _recentlyViewed:1; // +0x2c
    BOOL _layoutRTL; // +0x2d (B)
}
- (id)initWithPager:(id)pager andLayer:(id)layer forIndex:(unsigned long long)index withItem:(id)item scaleFactor:(float)scaleFactor layoutRTL:(BOOL)layoutRTL;
- (void)dealloc;
- (void)setEditing:(BOOL)editing;
- (void)setDeleting:(BOOL)deleting;
- (id)gridLayer;
- (void)setPlaceholderIndex:(unsigned long long)placeholderIndex;
- (unsigned long long)placeholderIndex;
- (void)setScaleFactor:(float)scaleFactor;
- (void)setLayoutRTL:(BOOL)layoutRTL;
- (void)addItem:(id)item;
- (void)insertItem:(id)item atIndex:(unsigned long long)index;
- (void)moveItem:(id)item toIndex:(unsigned long long)index;
- (void)removeItem:(id)item;
- (void)addItem:(id)item toGroupAtIndex:(unsigned long long)index;
- (id)addItem:(id)item toItemAtIndex:(unsigned long long)index;
- (id)convertItemToGroupAtIndex:(unsigned long long)index;
- (id)itemAtIndex:(unsigned long long)index;
- (id)itemForClientItem:(id)clientItem;
- (void)purgeItemContents;
- (void)reloadItemContents;
- (void)cancelTimers;
- (unsigned long long)numberOfItemsForLayer:(id)layer;
- (id)makeLayerForLayer:(id)layer atIndex:(unsigned long long)index;
- (void)setContentInLayers:(id)layers withDataRange:(NSRange)dataRange forLayer:(id)layer usingScaleFactor:(float)scaleFactor;
- (unsigned long long)numberOfGridItems;
- (id)gridValueForKey:(id)key atIndex:(unsigned long long)index withItemInfo:(id)itemInfo;
- (id)gridValueForKey:(id)key withInfo:(id)info;
- (void)invalidateGridCache;
- (void)gridDataSourceInvalidated;
- (void)gridDataSourceInvalidatedAtRange:(NSRange)range;
- (void)setGridValue:(id)value forKey:(id)key atIndex:(unsigned long long)index;
- (BOOL)leftMouseDown:(id)event in:(id)layer;
- (BOOL)leftMouseDragged:(id)event in:(id)layer;
- (BOOL)leftMouseUp:(id)event in:(id)layer;
- (BOOL)dragEntered:(id)event in:(id)layer;
- (BOOL)dragMoved:(id)event in:(id)layer;
- (BOOL)dragExited:(id)event in:(id)layer;
- (BOOL)dragDropped:(id)event in:(id)layer;
- (BOOL)flagsChanged:(id)event in:(id)layer;
- (BOOL)navigate:(long long)direction withEvent:(id)event;
- (id)handler;
- (void)setHandler:(id)handler;
- (id)item;
- (void)setItem:(id)item;
- (BOOL)editing;
- (BOOL)deleting;
- (BOOL)dragCanceled;
- (void)setDragCanceled:(BOOL)dragCanceled;
- (float)scaleFactor;
- (BOOL)recentlyViewed;
- (void)setRecentlyViewed:(BOOL)recentlyViewed;
- (BOOL)layoutRTL;
@end
