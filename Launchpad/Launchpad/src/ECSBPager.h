/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "ECPager.h"

@interface ECSBPager : ECPager
{
@public
    __weak id _handler; // +0x28 (@"<ECSBDelegate><ECSBDataSource><ECSBActionHandling>")
    __weak ECSBEventHandler * _eventHandler; // +0x30 (@"ECSBEventHandler")
    float _scaleFactor; // +0x38 (f)
    ECSBItem * _selectedItem; // +0x40 (@"ECSBItem")
    __weak id _gridActionHandler; // +0x48 (@"<ECSBGridActionHandling>")
    ECSBPage * _pageForShownGroup; // +0x50 (@"ECSBPage")
    ECSBGroupItemLayer * _shownGroupItemLayer; // +0x58 (@"ECSBGroupItemLayer")
    ECSBGroup * _shownGroup; // +0x60 (@"ECSBGroup")
    NSMutableArray * _groupOpenedBlocks; // +0x68 (@"NSMutableArray")
    NSMutableArray * _groupClosedBlocks; // +0x70 (@"NSMutableArray")
    __weak ECSBGroupItemLayer * _lastNewGroupItemLayer; // +0x78 (@"ECSBGroupItemLayer")
    ECAlertPanel * _alertPanel; // +0x80 (@"ECAlertPanel")
    ECSBItem * _deletionItem; // +0x88 (@"ECSBItem")
    ECEvent * _deletionEvent; // +0x90 (@"ECEvent")
    ECSBItem * _draggedOverItem; // +0x98 (@"ECSBItem")
    NSMutableArray * _overflowItems; // +0xa0 (@"NSMutableArray")
    unsigned int _editing:1; // +0xa8
    unsigned int _deleting:1; // +0xa8
    unsigned int _openingGroup:1; // +0xa8
    unsigned int _closingGroup:1; // +0xa8
    unsigned int _removingGroup:1; // +0xa8
    unsigned int _willBeOpeningGroup:1; // +0xa8
    unsigned int _supportsGroups:1; // +0xa8
    unsigned int _controlLayerWasHidden:1; // +0xa8
    unsigned int _restrictDragsToPager:1; // +0xa9
    unsigned int _filtering:1; // +0xa9
    unsigned int _visible:1; // +0xa9
}
- (id)initWithPagerSource:(id)pagerSource scaleFactor:(float)scaleFactor layoutRTL:(BOOL)layoutRTL;
- (BOOL)editing;
- (void)setEditing:(BOOL)editing;
- (BOOL)deleting;
- (void)setDeleting:(BOOL)deleting;
- (BOOL)groupShown;
- (void)setGroupShown:(BOOL)groupShown;
- (Class)pagerLayerClass;
- (BOOL)makingGroup;
- (void)setVisible:(BOOL)visible;
- (BOOL)canScroll;
- (void)setScaleFactor:(float)scaleFactor;
- (void)setLayoutRTL:(BOOL)layoutRTL;
- (void)setSelectedItem:(id)selectedItem;
- (id)currentPage;
- (void)setCurrentPage:(id)page;
- (void)showGroupForItemLayer:(id)itemLayer onPage:(id)page;
- (void)showGroupForItemLayer:(id)itemLayer onPage:(id)page selectingFirstItem:(BOOL)selectingFirstItem;
- (void)hideGroup;
- (void)addGroupOpenedBlock:(id)block;
- (void)addGroupClosedBlock:(id)block;
- (id)addClientPage;
- (void)removeClientPage:(id)clientPage;
- (void)cleanupOverflowFromPage:(id)page;
- (void)processOverflows;
- (void)removeEmptyPages;
- (void)cleanupPageIndices;
- (void)presentDeletionPanelForItem:(id)item withEvent:(id)event;
- (void)purgeItemContents:(BOOL)skipCurrentPage;
- (void)reloadItemContents:(BOOL)skipCurrentPage;
- (BOOL)performAction:(id)event;
- (void)willChangeToPageIndex:(unsigned long long)pageIndex;
- (void)didChangeToPageIndex:(unsigned long long)pageIndex;
- (BOOL)keyDown:(id)event;
- (BOOL)keyUp:(id)event;
- (void)_scheduleFirstItemToBeSelectedWhenGroupOpened;
- (BOOL)navigate:(long long)direction withEvent:(id)event;
- (void)alertPanel:(id)alertPanel clickedButtonIndex:(long long)buttonIndex;
- (void)alertPanelCancel:(id)alertPanel;
- (void)willPresentAlertPanel:(id)alertPanel;
- (void)didPresentAlertPanel:(id)alertPanel;
- (void)alertPanel:(id)alertPanel willDismissWithButtonIndex:(long long)buttonIndex;
- (void)alertPanel:(id)alertPanel didDismissWithButtonIndex:(long long)buttonIndex;
- (id)layerForCenteringOfAlertPanel:(id)alertPanel;
- (void)gridDataSourceInvalidatedForPageAtIndex:(unsigned long long)pageIndex;
- (void)gridDataSourceInvalidatedAtRange:(NSRange)range forPageAtIndex:(unsigned long long)pageIndex;
- (void)setGridValue:(id)value forKey:(id)key atIndex:(unsigned long long)index forPageAtIndex:(unsigned long long)pageIndex;
- (id)handler;
- (void)setHandler:(id)handler;
- (id)gridActionHandler;
- (void)setGridActionHandler:(id)gridActionHandler;
- (BOOL)openingGroup;
- (BOOL)closingGroup;
- (BOOL)removingGroup;
- (void)setRemovingGroup:(BOOL)removingGroup;
- (BOOL)willBeOpeningGroup;
- (void)setWillBeOpeningGroup:(BOOL)willBeOpeningGroup;
- (id)shownGroup;
- (id)shownGroupItemLayer;
- (id)lastNewGroupItemLayer;
- (void)setLastNewGroupItemLayer:(id)lastNewGroupItemLayer;
- (BOOL)supportsGroups;
- (void)setSupportsGroups:(BOOL)supportsGroups;
- (BOOL)restrictDragsToPager;
- (BOOL)visible;
- (float)scaleFactor;
- (BOOL)isFiltering;
- (void)setFiltering:(BOOL)filtering;
- (id)selectedItem;
- (id)draggedOverItem;
- (void)setDraggedOverItem:(id)draggedOverItem;
- (id)eventHandler;
- (void)setEventHandler:(id)eventHandler;
@end
