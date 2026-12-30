/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECSBGroup : NSObject
{
@public
    ECSBPager * _pager; // +0x8 (@"ECSBPager")
    ECSBPage * _page; // +0x10 (@"ECSBPage")
    __weak ECSBGroupItemLayer * _itemLayer; // +0x18 (@"ECSBGroupItemLayer")
    ECSBGroupLayer * _layer; // +0x20 (@"ECSBGroupLayer")
    ECSBGroupItem * _item; // +0x28 (@"ECSBGroupItem")
    ECSBGroupPager * _groupPager; // +0x30 (@"ECSBGroupPager")
    NSMutableArray * _overflowItems; // +0x38 (@"NSMutableArray")
    float _scaleFactor; // +0x40 (f)
    unsigned int _editing:1; // +0x44
    unsigned int _deleting:1; // +0x44
    unsigned int _isNewGroup:1; // +0x44
    BOOL _layoutRTL; // +0x45 (B)
    unsigned long long _maxItemsPerPage; // +0x48 (Q)
}
- (id)initWithPager:(id)pager forItemLayer:(id)itemLayer withItem:(id)item scaleFactor:(float)scaleFactor layoutRTL:(BOOL)layoutRTL;
- (void)setItem:(id)item;
- (void)setEditing:(BOOL)editing;
- (void)setDeleting:(BOOL)deleting;
- (BOOL)canBeRemoved;
- (void)setScaleFactor:(float)scaleFactor;
- (void)_showEditLayer:(BOOL)show;
- (void)addPageItem:(id)pageItem;
- (void)insertPageItem:(id)pageItem atIndex:(unsigned long long)index;
- (void)movePageItem:(id)pageItem toIndex:(unsigned long long)index;
- (void)removePageItem:(id)pageItem;
- (id)pageItemAtIndex:(unsigned long long)index;
- (id)pageItemForPageClientItem:(id)clientItem;
- (id)itemForClientItem:(id)clientItem;
- (void)layout;
- (void)invalidate;
- (void)cleanupOverflowFromPage:(id)page;
- (void)processOverflows;
- (void)removeEmptyPages;
- (void)cleanupPageIndices;
- (void)purgeItemContents;
- (void)reloadItemContents;
- (unsigned long long)numberOfItemsForLayer:(id)layer;
- (id)makeLayerForLayer:(id)layer;
- (id)makeLayerForLayer:(id)layer atIndex:(unsigned long long)index;
- (void)setContentInLayers:(id)layers withDataRange:(NSRange)dataRange forLayer:(id)layer usingScaleFactor:(float)scaleFactor;
- (void)layerSourceInvalidated:(id)layerSource;
- (unsigned long long)numberOfPagesForPager:(id)pager;
- (id)makePageForPager:(id)pager atIndex:(unsigned long long)index;
- (id)pageItemsForPager:(id)pager;
- (void)layoutPage:(id)page forPager:(id)pager;
- (void)addPageForPager:(id)pager;
- (void)removePage:(id)page forPager:(id)pager;
- (void)replacePageItem:(id)oldPageItem withPageItem:(id)newPageItem;
- (unsigned long long)numberOfGridItems;
- (id)gridValueForKey:(id)key atIndex:(unsigned long long)index withItemInfo:(id)itemInfo;
- (id)gridValueForKey:(id)key withInfo:(id)info;
- (void)invalidateGridCache;
- (BOOL)leftMouseDown:(id)event in:(id)layer;
- (BOOL)leftMouseUp:(id)event in:(id)layer;
- (BOOL)navigate:(long long)direction withEvent:(id)event;
- (id)item;
- (id)layer;
- (void)setLayer:(id)layer;
- (id)pager;
- (id)itemLayer;
- (void)setItemLayer:(id)itemLayer;
- (id)groupPager;
- (void)setGroupPager:(id)groupPager;
- (BOOL)editing;
- (BOOL)deleting;
- (BOOL)isNewGroup;
- (void)setIsNewGroup:(BOOL)isNewGroup;
- (float)scaleFactor;
- (id)page;
- (void)setPage:(id)page;
- (unsigned long long)maxItemsPerPage;
- (void)setMaxItemsPerPage:(unsigned long long)maxItemsPerPage;
- (BOOL)layoutRTL;
- (void)setLayoutRTL:(BOOL)layoutRTL;
@end
