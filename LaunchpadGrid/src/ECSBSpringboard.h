/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECSBSpringboard : NSObject
{
@public
    id _handler; // +0x8 (@"<ECSBDelegate><ECSBDataSource><ECSBActionHandling>")
    ECSBSpringboardItem * _item; // +0x10 (@"ECSBSpringboardItem")
    unsigned long long _numberOfRowsPerPage; // +0x18 (Q)
    unsigned long long _numberOfColumnsPerPage; // +0x20 (Q)
    ECSBPager * _pager; // +0x28 (@"ECSBPager")
    ECSBEventHandler * _eventHandler; // +0x30 (@"ECSBEventHandler")
    ECTextInputLayer * _textInputLayer; // +0x38 (@"ECTextInputLayer")
    ECTextLayer * _labelEditLayer; // +0x40 (@"ECTextLayer")
    NSString * _originalEditGroupTitle; // +0x48 (@"NSString")
    float _scaleFactor; // +0x50 (f)
    NSArray * _filteredItems; // +0x58 (@"NSArray")
    unsigned long long _filteredPageIndex; // +0x60 (Q)
    unsigned int _visible:1; // +0x68
    unsigned int _editCancelled:1; // +0x68
    unsigned int _optionKeyDown:1; // +0x68
    unsigned int _filtering:1; // +0x68
    BOOL _layoutRTL; // +0x69 (B)
}
+ (void)calculateIconSize:(unsigned long long *)iconSize miniIconSize:(unsigned long long *)miniIconSize forBounds:(CGRect)bounds andScaleFactor:(float)scaleFactor usingLeftMargin:(double)leftMargin rightMargin:(double)rightMargin topMargin:(double)topMargin bottomMargin:(double)bottomMargin zoomStyle:(long long)zoomStyle zoomFactor:(double)zoomFactor withNumberOfRows:(unsigned long long)rows andColumns:(unsigned long long)columns;
- (id)initWithHandler:(id)handler numberOfRowsPerPage:(unsigned long long)rows numberOfColumnsPerPage:(unsigned long long)columns scaleFactor:(float)scaleFactor layoutRTL:(BOOL)layoutRTL;
- (Class)pagerLayerClass;
- (id)layer;
- (void)setVisible:(BOOL)visible;
- (BOOL)editing;
- (void)setEditing:(BOOL)editing;
- (BOOL)deleting;
- (void)setDeleting:(BOOL)deleting;
- (BOOL)groupShown;
- (void)setGroupShown:(BOOL)groupShown;
- (BOOL)dragging;
- (unsigned long long)currentPageIndex;
- (void)setCurrentPageIndex:(unsigned long long)pageIndex;
- (id)currentPage;
- (double)leftMargin;
- (void)setLeftMargin:(double)margin;
- (double)rightMargin;
- (void)setRightMargin:(double)margin;
- (double)topMargin;
- (void)setTopMargin:(double)margin;
- (double)bottomMargin;
- (void)setBottomMargin:(double)margin;
- (void)setScaleFactor:(float)scaleFactor;
- (void)setLayoutRTL:(BOOL)layoutRTL;
- (double)zoomFactor;
- (void)setZoomFactor:(double)zoomFactor;
- (BOOL)supportsGroups;
- (void)setSupportsGroups:(BOOL)supportsGroups;
- (long long)pagerControlVisibility;
- (void)setPagerControlVisibility:(long long)visibility;
- (BOOL)filtering;
- (void)setFiltering:(BOOL)filtering;
- (id)selectedItem;
- (void)setSelectedItem:(id)clientItem;
- (id)activeTextInputLayer;
- (void)layout;
- (void)invalidate;
- (void)cancelDrag:(BOOL)flag;
- (BOOL)handleTextInputKeyEvent:(id)event;
- (void)purgeItemContents:(BOOL)skipCurrent;
- (void)reloadItemContents:(BOOL)skipCurrent;
- (void)refreshDesktopLayers;
- (void)filterUsingItems:(id)items;
- (void)clearFilteredItems;
- (void)addPageItem:(id)pageItem;
- (void)insertPageItem:(id)pageItem atIndex:(unsigned long long)index;
- (void)movePageItem:(id)pageItem toIndex:(unsigned long long)index;
- (void)removePageItem:(id)pageItem;
- (id)pageItemAtIndex:(unsigned long long)index;
- (id)pageItemForPageClientItem:(id)clientItem;
- (BOOL)_validateGroupItem:(id)groupItem clientGroupItem:(id)clientGroupItem;
- (BOOL)_validatePageItem:(id)pageItem clientPageItem:(id)clientPageItem;
- (void)validateData;
- (BOOL)keyDown:(id)event;
- (BOOL)keyUp:(id)event;
- (BOOL)flagsChanged:(id)event;
- (BOOL)navigate:(long long)direction withEvent:(id)event;
- (unsigned long long)numberOfPagesForPager:(id)pager;
- (void)_loadItemsForGroupItem:(id)groupItem;
- (void)_loadItemsForPageItem:(id)pageItem;
- (id)makePageForPager:(id)pager atIndex:(unsigned long long)index;
- (id)pageItemsForPager:(id)pager;
- (void)layoutPage:(id)page forPager:(id)pager;
- (void)addPageForPager:(id)pager;
- (void)removePage:(id)page forPager:(id)pager;
- (void)_textEditingComplete:(id)notification;
- (void)insertEditLayerInsideLayer:(id)containerLayer ofLabelLayer:(id)labelLayer withString:(id)string forPager:(id)pager completionBlock:(id)completionBlock;
- (id)removeEditLayerInsideLayer:(id)containerLayer forPager:(id)pager;
- (void)replacePageItem:(id)oldPageItem withPageItem:(id)newPageItem;
- (void)willChangeToPageIndex:(unsigned long long)pageIndex;
- (void)didChangeToPageIndex:(unsigned long long)pageIndex;
- (void)performGridActionAtIndex:(unsigned long long)index withEvent:(id)event sender:(id)sender;
- (void)cancelGridActionWithEvent:(id)event sender:(id)sender;
- (void)showGroup:(id)group sender:(id)sender;
- (void)hideGroup:(id)group sender:(id)sender;
- (BOOL)canAcceptDropAtIndex:(unsigned long long)index withEvent:(id)event sender:(id)sender;
- (BOOL)performDropAtIndex:(unsigned long long)index withEvent:(id)event sender:(id)sender;
- (id)_pageItemForClientItem:(id)clientItem;
- (id)_groupItemForClientItem:(id)clientItem onPage:(id)pageItem;
- (id)itemForClientItem:(id)clientItem;
- (void)setValue:(id)value forKey:(id)key ofItem:(id)clientItem;
- (void)_insertItem:(id)clientItem atIndex:(unsigned long long)index ofParentItem:(id)clientParent;
- (void)addItem:(id)clientItem toParentItem:(id)clientParent;
- (void)insertItem:(id)clientItem atIndex:(unsigned long long)index ofParentItem:(id)clientParent;
- (void)removeItem:(id)clientItem animating:(BOOL)animating;
- (void)replaceItem:(id)oldClientItem withItem:(id)newClientItem refetchingContents:(BOOL)refetch;
- (void)confirmRemoveItem:(id)clientItem;
- (CGRect)globalBoundsOfIconForItem:(id)clientItem;
- (id)handler;
- (void)setHandler:(id)handler;
- (id)pager;
- (BOOL)visible;
- (float)scaleFactor;
- (id)eventHandler;
- (BOOL)layoutRTL;
@end
