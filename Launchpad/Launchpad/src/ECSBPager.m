/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <objc/message.h>

@implementation ECSBPager

- (id)initWithPagerSource:(id)pagerSource scaleFactor:(float)scaleFactor layoutRTL:(BOOL)layoutRTL {
    self = [super initWithPagerSource:pagerSource layoutRTL:layoutRTL];
    if (self) {
        _scaleFactor = scaleFactor;
        _layer = [[[self pagerLayerClass] alloc] initWithPager:self scaleFactor:_scaleFactor layoutRTL:layoutRTL];
        _pages = [[NSMutableArray alloc] initWithCapacity:0];
        _disableScrolling = NO;
        _handler = nil;
        _gridActionHandler = nil;
        _pageForShownGroup = nil;
        _shownGroupItemLayer = nil;
        _shownGroup = nil;
        _closingGroup = NO;
        _openingGroup = NO;
        _removingGroup = NO;
        _supportsGroups = YES;
        _visible = NO;
    }
    return self;
}

- (BOOL)editing {
    if ([self groupShown]) {
        return [_shownGroup editing];
    }
    return _editing;
}

- (void)setEditing:(BOOL)editing {
    if ([self groupShown]) {
        [_shownGroup setEditing:editing];
    } else if (_editing != editing) {
        _editing = editing;
        if (!editing) {
            if (![[self eventHandler] dragging]) {
                [self removeEmptyPages];
            }
        }
        for (id page in _pages) {
            if ([page isKindOfClass:[ECSBPage class]]) {
                [(ECSBPage *)page setEditing:editing];
            }
        }
    }
    id handler = _handler;
    SEL sel = editing ? @selector(didBeginEditing) : @selector(didEndEditing);
    if ([handler respondsToSelector:sel]) {
        ((void (*)(id, SEL))objc_msgSend)(handler, sel);
    }
}

- (BOOL)deleting {
    if ([self groupShown]) {
        return [_shownGroup deleting];
    }
    return _deleting;
}

- (void)setDeleting:(BOOL)deleting {
    if ([self groupShown]) {
        [_shownGroup setDeleting:deleting];
    } else if (_deleting != deleting) {
        _deleting = deleting;
        for (id page in _pages) {
            if ([page isKindOfClass:[ECSBPage class]]) {
                [(ECSBPage *)page setDeleting:deleting];
            }
        }
    }
    id handler = _handler;
    SEL sel = deleting ? @selector(didBeginDeleting) : @selector(didEndDeleting);
    if ([handler respondsToSelector:sel]) {
        ((void (*)(id, SEL))objc_msgSend)(handler, sel);
    }
}

- (BOOL)groupShown {
    return _pageForShownGroup != nil;
}

- (void)setGroupShown:(BOOL)groupShown {
    if (!groupShown && _pageForShownGroup != nil) {
        [self hideGroup];
    }
}

- (Class)pagerLayerClass {
    return [ECSBLayer class];
}

- (BOOL)makingGroup {
    return _lastNewGroupItemLayer != nil;
}

- (void)setVisible:(BOOL)visible {
    if (_visible == visible) {
        return;
    }
    _visible = visible;
    NSUInteger curPageIdx = [self currentPageIndex];
    NSUInteger pageIdx = 0;
    for (ECSBPage *page in _pages) {
        for (ECSBItem *item in [[page item] items]) {
            ECSBItemLayer *itemLayer = [item itemLayer];
            if (itemLayer) {
                [itemLayer setVisible:_visible];
            }
            if ([item isKindOfClass:[ECSBGroupItem class]]) {
                for (ECSBItem *child in [(ECSBGroupItem *)item items]) {
                    ECSBItemLayer *childLayer = [child itemLayer];
                    if (childLayer) {
                        [childLayer setVisible:_visible];
                    }
                }
            }
        }
        [page setRecentlyViewed:(pageIdx == curPageIdx)];
        pageIdx++;
    }
}

- (BOOL)canScroll {
    if (!_willBeOpeningGroup && !_openingGroup && !_closingGroup && _pageForShownGroup == nil) {
        ECSBEventHandler *eventHandler = _eventHandler;
        return [eventHandler dragCapture] == nil;
    }
    return NO;
}

- (void)setScaleFactor:(float)scaleFactor {
    if (_scaleFactor == scaleFactor) {
        return;
    }
    _scaleFactor = scaleFactor;
    ECSBLayer *sbLayer = (ECSBLayer *)_layer;
    [sbLayer setScaleFactor:_scaleFactor];
    for (ECSBPage *page in _pages) {
        [page setScaleFactor:scaleFactor];
    }
}

- (void)setLayoutRTL:(BOOL)layoutRTL {
    [super setLayoutRTL:layoutRTL];
    for (ECSBPage *page in _pages) {
        [page setLayoutRTL:layoutRTL];
    }
}

- (void)setSelectedItem:(id)selectedItem {
    if (_selectedItem == selectedItem) {
        return;
    }
    ECSBItem *oldItem = _selectedItem;
    id handler = _handler;
    if ([handler respondsToSelector:@selector(selectionWillChangeFromItem:toItem:inPager:)]) {
        [handler selectionWillChangeFromItem:[oldItem clientItem] toItem:[selectedItem clientItem] inPager:self];
    }
    [[_selectedItem itemLayer] setSelected:NO];
    _selectedItem = selectedItem;
    [[_selectedItem itemLayer] setSelected:YES];
    if ([handler respondsToSelector:@selector(selectionDidChangeFromItem:toItem:inPager:)]) {
        [handler selectionDidChangeFromItem:[oldItem clientItem] toItem:[_selectedItem clientItem] inPager:self];
    }
}

- (id)currentPage {
    NSUInteger idx = [self currentPageIndex];
    if (_pages && idx < [_pages count]) {
        return _pages[idx];
    }
    return nil;
}

- (void)setCurrentPage:(id)page {
    NSUInteger idx = [_pages indexOfObject:page];
    if (idx != NSNotFound) {
        [self setCurrentPageIndex:idx];
    }
}

- (void)showGroupForItemLayer:(id)itemLayer onPage:(id)page {
    [self showGroupForItemLayer:itemLayer onPage:page selectingFirstItem:NO];
}

- (void)showGroupForItemLayer:(id)itemLayer onPage:(id)page selectingFirstItem:(BOOL)selectingFirstItem {
    if (!_supportsGroups || !itemLayer || !page || _openingGroup) {
        return;
    }
    _openingGroup = YES;

    id handler = _handler;
    CALayer *rootLayer = nil;
    if ([handler respondsToSelector:@selector(rootLayerForGroups)]) {
        rootLayer = [handler rootLayerForGroups];
    } else {
        rootLayer = [_layer superlayer];
    }

    ECSBGridLayer *pageGrid = (ECSBGridLayer *)[page layer];
    NSUInteger itemIndex = [pageGrid itemIndexForLayer:itemLayer];
    [self setSelectedItem:nil];

    _pageForShownGroup = page;
    _shownGroupItemLayer = itemLayer;
    _shownGroup = [_shownGroupItemLayer group];
    [_shownGroup setPage:page];

    ECSBGroupPager *groupPager = [[ECSBGroupPager alloc] initWithGroup:_shownGroup layoutRTL:_layoutRTL];
    [groupPager setHandler:_handler];
    [groupPager setGridActionHandler:_gridActionHandler];
    [groupPager setEventHandler:_eventHandler];
    ECSBGroupLayer *groupLayer = (ECSBGroupLayer *)[groupPager layer];
    [groupLayer setEventDelegate:_shownGroup];
    [groupPager setVisible:YES];
    [_shownGroup setLayer:groupLayer];
    [_shownGroup setGroupPager:groupPager];

    ECSBLayer *sbLayer = (ECSBLayer *)_layer;
    CGRect sbFrame = sbLayer ? [sbLayer frame] : CGRectZero;
    [groupLayer setTopMargin:[sbLayer adjustedTopMargin]];
    [groupLayer setBottomMargin:[sbLayer adjustedBottomMargin]];
    double adjLeft = [sbLayer adjustedLeftMargin];
    [groupLayer setLeftMargin:(adjLeft < 90.0) ? 90.0 : adjLeft];
    double adjRight = [sbLayer adjustedRightMargin];
    [groupLayer setRightMargin:(adjRight < 90.0) ? 90.0 : adjRight];

    NSUInteger numRows = [groupLayer numberOfRows];
    double rowHeight = (double)[pageGrid rowHeight];
    double h = [groupLayer preferredHeightForRowHeight:rowHeight width:sbFrame.size.width];
    CGRect sbBounds = _layer ? [_layer bounds] : CGRectZero;

    double notchHeight = 0.0;
    if (numRows > 4) {
        id display = (gDockBar && [gDockBar respondsToSelector:@selector(display)])
            ? ((id (*)(id, SEL))objc_msgSend)(gDockBar, @selector(display))
            : nil;
        if (display && [display respondsToSelector:@selector(notchBounds)]) {
            CGRect notchBounds = [(LPStandaloneDisplay *)display notchBounds];
            notchHeight = notchBounds.size.height;
        }
    }

    double baseHeight = h - 30.0;
    double y = (double)(int)(((sbBounds.size.height - baseHeight) - notchHeight) * 0.5) + sbFrame.origin.y;
    if (y > 30.0) {
        y -= 30.0;
    } else {
        h = baseHeight;
        if (y < 10.0) {
            y = 10.0;
        }
    }

    ECSBGroupItemLayer *shownItemLayer = _shownGroupItemLayer;
    BOOL prevDisableLayout = [shownItemLayer disableLayout];
    [shownItemLayer setDisableLayout:NO];

    BOOL disable = ECDisableActionsBegin();
    CALayer *ctrlLayer = [_layer controlLayer];
    _controlLayerWasHidden = [ctrlLayer isHidden];
    [ctrlLayer setHidden:YES];
    [shownItemLayer setOpacity:0.0f];
    [[shownItemLayer labelLayer] setHidden:YES];
    [[shownItemLayer progressLabelLayer] setHidden:YES];
    [rootLayer addSublayer:groupLayer];
    [groupLayer setFrame:CGRectMake(sbFrame.origin.x, y, sbFrame.size.width, h)];
    [groupLayer prepareForAnimatedShow];
    ECDisableActionsEnd(disable);

    [CATransaction flush];
    if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
        [CATransaction setAnimationDuration:5.0];
    }

    [CATransaction begin];
    [CATransaction setCompletionBlock:^{
        _openingGroup = NO;
        _willBeOpeningGroup = NO;
        [shownItemLayer setDisableLayout:prevDisableLayout];
        if (_groupOpenedBlocks) {
            NSArray *blocks = _groupOpenedBlocks;
            for (void (^block)(ECSBGroup *, ECSBPager *) in blocks) {
                block(_shownGroup, self);
            }
            _groupOpenedBlocks = nil;
        }
    }];

    if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
        [CATransaction setAnimationDuration:5.0];
    }
    [shownItemLayer setGroupShown:YES];
    [groupLayer animatedShow];
    [_gridActionHandler showGroup:_shownGroup sender:self];

    if ([handler respondsToSelector:@selector(groupShownForItem:atIndex:)]) {
        [handler groupShownForItem:[[shownItemLayer item] clientItem] atIndex:itemIndex];
    }
    [CATransaction commit];

    if (selectingFirstItem) {
        [self _scheduleFirstItemToBeSelectedWhenGroupOpened];
    }
}

- (void)hideGroup {
    if (!_supportsGroups || _closingGroup) {
        return;
    }
    _closingGroup = YES;

    ECSBGridLayer *pageGrid = (ECSBGridLayer *)[_pageForShownGroup layer];
    if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
        [CATransaction setAnimationDuration:5.0];
    }

    [_shownGroupItemLayer setDisableLayout:NO];
    [_shownGroupItemLayer setGroupShown:NO];

    ECSBGroupItemLayer *itemLayer = _shownGroupItemLayer;
    NSUInteger itemIndex = [pageGrid itemIndexForLayer:itemLayer];
    ECSBGroup *group = _shownGroup;
    ECSBPage *page = _pageForShownGroup;
    ECSBGroupLayer *groupLayer = [group layer];

    if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
        [CATransaction setAnimationDuration:5.0];
    }

    BOOL disable = ECDisableActionsBegin();
    if ([group editing]) {
        [group setEditing:NO];
    }
    if ([group deleting]) {
        [group setDeleting:NO];
    }
    ECDisableActionsEnd(disable);

    [CATransaction begin];
    [CATransaction setCompletionBlock:^{
        if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
            [CATransaction setAnimationDuration:5.0];
        }
        [CATransaction begin];
        [CATransaction setCompletionBlock:^{
            _closingGroup = NO;
            for (ECSBItem *item in [[group item] items]) {
                [item setItemLayer:nil];
            }
            [[group layer] removeFromSuperlayer];
            [group setLayer:nil];
            [group setGroupPager:nil];
            [[_layer controlLayer] setHidden:_controlLayerWasHidden];

            BOOL dis = ECDisableActionsBegin();
            [itemLayer setOpacity:1.0f];
            [[itemLayer labelLayer] setHidden:NO];
            [[itemLayer progressLabelLayer] setHidden:NO];
            [[itemLayer labelLayer] setOpacity:1.0f];
            [[itemLayer progressLabelLayer] setOpacity:1.0f];
            [itemLayer setDisableLayout:NO];
            [pageGrid _layoutItemLayers];
            ECDisableActionsEnd(dis);

            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 250000000LL), dispatch_get_main_queue(), ^{
                if ([pageGrid placeholderIndex] != NSNotFound) {
                    [pageGrid setPlaceholderIndex:NSNotFound];
                    if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
                        [CATransaction setAnimationDuration:5.0];
                    }
                    [pageGrid layerSourceInvalidated:page];
                }
                if (_groupClosedBlocks) {
                    NSArray *blocks = _groupClosedBlocks;
                    for (void (^block)(ECSBGroup *, ECSBPager *) in blocks) {
                        block(group, self);
                    }
                    _groupClosedBlocks = nil;
                }
                if (_shownGroup != group) {
                    [group setPage:nil];
                }
            });
        }];

        if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
            [CATransaction setAnimationDuration:5.0];
        }
        [self setSelectedItem:nil];
        [_gridActionHandler hideGroup:group sender:self];
        [groupLayer animatedHide];
        id handler = _handler;
        if ([handler respondsToSelector:@selector(groupHiddenForItem:atIndex:)]) {
            [handler groupHiddenForItem:[[itemLayer item] clientItem] atIndex:itemIndex];
        }
        [itemLayer scrollMiniGridToTop];
        [CATransaction commit];
    }];

    [groupLayer prepareForAnimatedHide];
    [CATransaction commit];

    _pageForShownGroup = nil;
    _shownGroupItemLayer = nil;
    _shownGroup = nil;
}

- (void)addGroupOpenedBlock:(id)block {
    if (!_groupOpenedBlocks) {
        _groupOpenedBlocks = [[NSMutableArray alloc] initWithCapacity:1];
        if (!_groupOpenedBlocks) {
            return;
        }
    }
    [_groupOpenedBlocks addObject:[block copy]];
}

- (void)addGroupClosedBlock:(id)block {
    if (!_groupClosedBlocks) {
        _groupClosedBlocks = [[NSMutableArray alloc] initWithCapacity:1];
        if (!_groupClosedBlocks) {
            return;
        }
    }
    [_groupClosedBlocks addObject:[block copy]];
}

- (id)addClientPage {
    id handler = _handler;
    return [handler addPage];
}

- (void)removeClientPage:(id)clientPage {
    id handler = _handler;
    [handler removePage:clientPage];
}

- (void)cleanupOverflowFromPage:(id)page {
    if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
        [CATransaction setAnimationDuration:5.0];
    }
    _overflowItems = nil;
    ECSBPage *curPage = page;
    if (!curPage) {
        return;
    }

    ECSBGridLayer *curGrid = (ECSBGridLayer *)[curPage layer];
    NSUInteger numItems = [curGrid numberOfItems];
    NSUInteger maxItems = (NSUInteger)([curGrid rows] * [curGrid columns]);

    while (numItems > maxItems) {
        NSUInteger pageCount = [[self pages] count];
        NSUInteger curIdx = [curPage index];
        if (curIdx + 1 >= pageCount) {
            [[self pagerSource] addPageForPager:self];
            [[self layer] layout];
        }
        ECSBPage *nextPage = [self pages][curIdx + 1];
        if (nextPage) {
            ECSBGridLayer *nextGrid = (ECSBGridLayer *)[nextPage layer];
            if (nextGrid) {
                NSArray *items = [[curPage item] items];
                for (NSInteger i = (NSInteger)numItems - 1; i >= (NSInteger)maxItems; i--) {
                    ECSBItem *item = items[(NSUInteger)i];
                    ECSBItemLayer *itemLayer = [curGrid itemLayerForIndex:(NSUInteger)i];
                    if (item) {
                        BOOL disable = ECDisableActionsBegin();
                        [curGrid removeItemLayer:itemLayer];
                        [itemLayer removeFromSuperlayer];
                        [nextPage insertItem:item atIndex:0];
                        [curPage removeItem:item];
                        [nextGrid insertItemLayer:itemLayer atIndex:0];
                        ECDisableActionsEnd(disable);

                        [itemLayer setEventDelegate:nextPage];
                        if (!_overflowItems) {
                            _overflowItems = [[NSMutableArray alloc] initWithCapacity:0];
                        }
                        if (_overflowItems) {
                            ECSBOverflowItem *oi = [[ECSBOverflowItem alloc] initWithItem:item onPageItem:[nextPage item]];
                            if (oi) {
                                [_overflowItems addObject:oi];
                            }
                        }
                    }
                }
                [curGrid layout];
                [nextGrid layout];
            }
            curPage = nextPage;
        }
        curGrid = (ECSBGridLayer *)[curPage layer];
        numItems = [curGrid numberOfItems];
        maxItems = (NSUInteger)([curGrid rows] * [curGrid columns]);
    }
}

- (void)processOverflows {
    if (!_overflowItems) {
        return;
    }
    for (ECSBOverflowItem *overflow in _overflowItems) {
        ECSBItem *item = [overflow item];
        ECSBPageItem *pageItem = [overflow pageItem];
        ECSBPage *page = [pageItem page];
        id clientPage = [pageItem clientItem];
        if ([pageItem isKindOfClass:[ECSBPlaceholderPageItem class]]) {
            clientPage = [self addClientPage];
            ECSBPageItem *realPageItem = [ECSBPageItem new];
            if (realPageItem) {
                [realPageItem setItems:[pageItem items]];
                [realPageItem setClientItem:clientPage];
                id pagerSource = _pagerSource;
                [pagerSource replacePageItem:pageItem withPageItem:realPageItem];
                [page setItem:realPageItem];
                [realPageItem setPage:page];
            }
        }
        if ([item clientItem]) {
            id handler = _handler;
            [handler moveItem:[item clientItem] toIndex:0 onPage:clientPage];
        }
    }
    _overflowItems = nil;
}

- (void)removeEmptyPages {
    NSUInteger count = [_pages count];
    if (count == 0) {
        return;
    }
    NSMutableArray *removedPages = nil;
    BOOL didRemove = NO;
    NSUInteger remaining = count;
    for (NSInteger i = (NSInteger)count - 1; i >= 0; i--) {
        ECSBPage *page = _pages[(NSUInteger)i];
        if (page) {
            NSUInteger itemCount = [[[page item] items] count];
            if (itemCount == 0 && remaining > 1) {
                if (!removedPages) {
                    removedPages = [NSMutableArray arrayWithCapacity:0];
                }
                [removedPages addObject:page];
                id pagerSource = _pagerSource;
                [pagerSource removePage:page forPager:self];
                didRemove = YES;
                remaining--;
            }
        }
    }
    if (didRemove) {
        [_layer layout];
        if ([self currentPageIndex] >= remaining) {
            [self setCurrentPageIndex:remaining - 1];
        }
        void (^changes)(void) = ^{
            for (ECSBPage *page in removedPages) {
                id clientPage = [[page item] clientItem];
                if (clientPage) {
                    [self removeClientPage:clientPage];
                }
            }
        };
        id handler = _handler;
        if ([handler respondsToSelector:@selector(performChanges:)]) {
            [handler performChanges:changes];
        } else {
            changes();
        }
    }
}

- (void)cleanupPageIndices {
    NSUInteger idx = 0;
    for (ECSBPage *page in _pages) {
        [page setIndex:idx];
        idx++;
    }
    NSUInteger count = [_pages count];
    if ([self currentPageIndex] >= count) {
        [self setCurrentPageIndex:count - 1];
    }
}

- (void)presentDeletionPanelForItem:(id)item withEvent:(id)event {
    id handler = _handler;
    if (handler && [handler respondsToSelector:@selector(shouldPresentAlertPanelForAction:ofItem:withEvent:)]) {
        if (![handler shouldPresentAlertPanelForAction:@"remove" ofItem:[item clientItem] withEvent:event]) {
            if (handler && [item clientItem] && [handler respondsToSelector:@selector(performRemoveActionForItem:withEvent:sender:)]) {
                [handler performRemoveActionForItem:[item clientItem] withEvent:event sender:self];
            }
            return;
        }
    }

    CALayer *rootLayer = nil;
    if ([handler respondsToSelector:@selector(rootLayerForAlertPanel)]) {
        rootLayer = [handler rootLayerForAlertPanel];
    } else {
        rootLayer = [_layer superlayer];
    }

    if (!rootLayer || _alertPanel != nil || ![handler respondsToSelector:@selector(alertPanelInfoForAction:ofItem:)]) {
        NSLog(@"The alert panel was not presented, likely do to _handler being nil: %@", handler);
        return;
    }

    NSDictionary *info = [handler alertPanelInfoForAction:@"remove" ofItem:[item clientItem]];
    if (!info) {
        NSLog(@"The alert panel was not presented, likely do to _handler being nil: %@", handler);
        return;
    }

    NSString *title = info[@"titleKey"];
    NSString *message = info[@"messageKey"];
    NSString *cancelTitle = info[@"cancelKey"];
    NSString *actionTitle = info[@"actionKey"];
    id icon = info[@"iconKey"];
    id containerWindow = [handler containerWindow];

    _alertPanel = [[ECAlertPanel alloc] initWithTitle:title
                                              message:message
                                                 icon:icon
                                             delegate:self
                                    cancelButtonTitle:cancelTitle
                                    actionButtonTitle:actionTitle
                                          scaleFactor:_scaleFactor
                                      containerWindow:containerWindow];
    _deletionItem = item;
    _deletionEvent = event;
    [_alertPanel showRelativeToLayer:[[item itemLayer] imageLayer] inRootLayer:rootLayer];
}

- (void)purgeItemContents:(BOOL)skipCurrentPage {
    NSUInteger curIdx = [self currentPageIndex];
    ECSBPage *curPage = (curIdx < [_pages count]) ? _pages[curIdx] : nil;
    for (id page in _pages) {
        if ([page isKindOfClass:[ECSBPage class]] && !(skipCurrentPage && page == curPage)) {
            [(ECSBPage *)page purgeItemContents];
        }
    }
}

- (void)reloadItemContents:(BOOL)skipCurrentPage {
    NSUInteger curIdx = [self currentPageIndex];
    ECSBPage *curPage = (curIdx < [_pages count]) ? _pages[curIdx] : nil;
    for (id page in _pages) {
        if ([page isKindOfClass:[ECSBPage class]] && !(skipCurrentPage && page == curPage)) {
            [(ECSBPage *)page reloadItemContents];
        }
    }
}

- (BOOL)performAction:(id)event {
    if (_selectedItem == nil) {
        if ([self groupShown]) {
            ECSBGroup *group = [self shownGroup];
            ECSBGroupPager *groupPager = [group groupPager];
            if (groupPager) {
                return [groupPager keyDown:event];
            }
        }
        return NO;
    }
    if ([_selectedItem isKindOfClass:[ECSBGroupItem class]]) {
        NSUInteger curIdx = [self currentPageIndex];
        ECSBPage *curPage = (curIdx < [_pages count]) ? _pages[curIdx] : nil;
        [self showGroupForItemLayer:[_selectedItem itemLayer] onPage:curPage selectingFirstItem:YES];
        return YES;
    }
    id handler = _handler;
    [handler performActionForItem:[_selectedItem clientItem] withEvent:event sender:self];
    [gDockGlobals setSpringboardHackToIgnoreNextKeyUp:YES];
    return NO;
}

- (void)willChangeToPageIndex:(unsigned long long)pageIndex {
    [self setSelectedItem:nil];
    id pagerSource = _pagerSource;
    if ([pagerSource respondsToSelector:@selector(willChangeToPageIndex:)]) {
        [pagerSource willChangeToPageIndex:pageIndex];
    }
    ECSBPage *page = _pages[pageIndex];
    id handler = _handler;
    if ([handler respondsToSelector:@selector(willChangeToPage:)]) {
        [handler willChangeToPage:[[page item] clientItem]];
    }
}

- (void)didChangeToPageIndex:(unsigned long long)pageIndex {
    id pagerSource = _pagerSource;
    if ([pagerSource respondsToSelector:@selector(didChangeToPageIndex:)]) {
        [pagerSource didChangeToPageIndex:pageIndex];
    }
    ECSBPage *page = _pages[pageIndex];
    id handler = _handler;
    if ([handler respondsToSelector:@selector(didChangeToPage:)]) {
        [handler didChangeToPage:[[page item] clientItem]];
    }
}

- (BOOL)keyDown:(id)event {
    if (_alertPanel && [_alertPanel keyDown:event]) {
        return YES;
    }
    short keyData = [event keyData];
    if (keyData == 13 || keyData == 3) {
        return [self performAction:event];
    }
    return NO;
}

- (BOOL)keyUp:(id)event {
    return NO;
}

- (void)_scheduleFirstItemToBeSelectedWhenGroupOpened {
    [self addGroupOpenedBlock:^(ECSBGroup *group, ECSBPager *pager) {
        (void)pager;
        NSArray *pages = [[group item] items];
        if (pages && [pages count] != 0) {
            ECSBPageItem *firstPage = pages[0];
            NSArray *items = [firstPage items];
            if (items && [items count] != 0) {
                ECSBItem *firstItem = items[0];
                if (firstItem) {
                    [[group groupPager] setSelectedItem:firstItem];
                }
            }
        }
    }];
}

- (BOOL)navigate:(long long)direction withEvent:(id)event {
    if ([_eventHandler dragging]) {
        return NO;
    }
    BOOL rtl = _layoutRTL;
    NSUInteger numPages = [_pagerSource numberOfPagesForPager:self];
    NSUInteger curPageIdx = [self currentPageIndex];
    ECSBPage *curPage = (curPageIdx < [_pages count]) ? _pages[curPageIdx] : nil;

    BOOL (^prevPage)(void) = ^BOOL {
        if (![self canScroll] || curPageIdx == 0) {
            return NO;
        }
        BOOL hadSelection = (_selectedItem != nil);
        [self setCurrentPageIndex:[self currentPageIndex] - 1];
        if (hadSelection) {
            NSUInteger newIdx = [self currentPageIndex];
            ECSBPage *newPage = (newIdx < [_pages count]) ? _pages[newIdx] : nil;
            NSArray *items = [[newPage item] items];
            if (items && [items count] != 0) {
                ECSBItem *first = items[0];
                if (first) {
                    [self setSelectedItem:first];
                }
            }
        }
        return YES;
    };

    BOOL (^cmdPrevPage)(void) = ^BOOL {
        if ([event commandKeyDown]) {
            return prevPage();
        }
        return NO;
    };

    BOOL (^nextPage)(void) = ^BOOL {
        if (![self canScroll] || numPages == 0 || curPageIdx >= numPages - 1) {
            return NO;
        }
        BOOL hadSelection = (_selectedItem != nil);
        [self setCurrentPageIndex:[self currentPageIndex] + 1];
        if (hadSelection) {
            NSUInteger newIdx = [self currentPageIndex];
            ECSBPage *newPage = (newIdx < [_pages count]) ? _pages[newIdx] : nil;
            NSArray *items = [[newPage item] items];
            if (items && [items count] != 0) {
                ECSBItem *first = items[0];
                if (first) {
                    [self setSelectedItem:first];
                }
            }
            return YES;
        }
        return NO;
    };

    BOOL (^cmdNextPage)(void) = ^BOOL {
        if ([event commandKeyDown]) {
            return nextPage();
        }
        return NO;
    };

    BOOL (^pageNavBlock)(void) = nil;
    switch (direction) {
        case 1:
            if (_selectedItem != nil && [event commandKeyDown] && [_selectedItem isKindOfClass:[ECSBGroupItem class]]) {
                [self showGroupForItemLayer:[_selectedItem itemLayer] onPage:curPage selectingFirstItem:YES];
                return YES;
            }
            break;
        case 2:
            pageNavBlock = rtl ? cmdNextPage : cmdPrevPage;
            break;
        case 3:
            pageNavBlock = rtl ? cmdPrevPage : cmdNextPage;
            break;
        case 4:
            pageNavBlock = rtl ? prevPage : nextPage;
            break;
        case 5:
            pageNavBlock = rtl ? nextPage : prevPage;
            break;
        default:
            break;
    }

    if (pageNavBlock && pageNavBlock()) {
        return YES;
    }

    if (_selectedItem == nil) {
        if (_shownGroup != nil) {
            return [_shownGroup navigate:direction withEvent:event];
        }
        if (curPage != nil) {
            return [curPage navigate:direction withEvent:event];
        }
        return NO;
    }

    id parent = [_selectedItem parent];
    if ([parent isKindOfClass:[ECSBPageItem class]]) {
        return [[(ECSBPageItem *)parent page] navigate:direction withEvent:event];
    }
    id grandParent = [parent parent];
    if ([grandParent isKindOfClass:[ECSBGroupItem class]]) {
        ECSBGroup *group = [[(ECSBGroupItem *)grandParent groupItemLayer] group];
        return [group navigate:direction withEvent:event];
    }
    return NO;
}

- (void)alertPanel:(id)alertPanel clickedButtonIndex:(long long)buttonIndex {
    _alertPanel = nil;
    if (buttonIndex == 1 && [_deletionItem clientItem] != nil) {
        id handler = _handler;
        [handler performRemoveActionForItem:[_deletionItem clientItem] withEvent:_deletionEvent sender:self];
    }
    _deletionItem = nil;
    _deletionEvent = nil;
}

- (void)alertPanelCancel:(id)alertPanel {
    _alertPanel = nil;
    _deletionItem = nil;
    _deletionEvent = nil;
}

- (void)willPresentAlertPanel:(id)alertPanel {
    if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
        [CATransaction setAnimationDuration:5.0];
    }
}

- (void)didPresentAlertPanel:(id)alertPanel {
}

- (void)alertPanel:(id)alertPanel willDismissWithButtonIndex:(long long)buttonIndex {
    [CATransaction setCompletionBlock:^{
        BOOL disable = ECDisableActionsBegin();
        ECDisableActionsEnd(disable);
    }];
}

- (void)alertPanel:(id)alertPanel didDismissWithButtonIndex:(long long)buttonIndex {
}

- (id)layerForCenteringOfAlertPanel:(id)alertPanel {
    return _layer;
}

- (void)gridDataSourceInvalidatedForPageAtIndex:(unsigned long long)pageIndex {
    if (pageIndex < [_pages count]) {
        ECSBPage *page = _pages[pageIndex];
        if ([page layer]) {
            [page gridDataSourceInvalidated];
        }
    }
}

- (void)gridDataSourceInvalidatedAtRange:(NSRange)range forPageAtIndex:(unsigned long long)pageIndex {
    if (pageIndex < [_pages count]) {
        ECSBPage *page = _pages[pageIndex];
        if ([page layer]) {
            [page gridDataSourceInvalidatedAtRange:range];
        }
    }
}

- (void)setGridValue:(id)value
              forKey:(id)key
             atIndex:(unsigned long long)index
      forPageAtIndex:(unsigned long long)pageIndex {
    if (pageIndex < [_pages count]) {
        ECSBPage *page = _pages[pageIndex];
        if ([page layer]) {
            [page setGridValue:value forKey:key atIndex:index];
        }
    }
}

- (id)handler {
    return _handler;
}

- (void)setHandler:(id)handler {
    _handler = handler;
}

- (id)gridActionHandler {
    return _gridActionHandler;
}

- (void)setGridActionHandler:(id)gridActionHandler {
    _gridActionHandler = gridActionHandler;
}

- (BOOL)openingGroup {
    return _openingGroup;
}

- (BOOL)closingGroup {
    return _closingGroup;
}

- (BOOL)removingGroup {
    return _removingGroup;
}

- (void)setRemovingGroup:(BOOL)removingGroup {
    _removingGroup = removingGroup;
}

- (BOOL)willBeOpeningGroup {
    return _willBeOpeningGroup;
}

- (void)setWillBeOpeningGroup:(BOOL)willBeOpeningGroup {
    _willBeOpeningGroup = willBeOpeningGroup;
}

- (id)shownGroup {
    return _shownGroup;
}

- (id)shownGroupItemLayer {
    return _shownGroupItemLayer;
}

- (id)lastNewGroupItemLayer {
    return _lastNewGroupItemLayer;
}

- (void)setLastNewGroupItemLayer:(id)lastNewGroupItemLayer {
    _lastNewGroupItemLayer = lastNewGroupItemLayer;
}

- (BOOL)supportsGroups {
    return _supportsGroups;
}

- (void)setSupportsGroups:(BOOL)supportsGroups {
    _supportsGroups = supportsGroups;
}

- (BOOL)restrictDragsToPager {
    return _restrictDragsToPager;
}

- (BOOL)visible {
    return _visible;
}

- (float)scaleFactor {
    return _scaleFactor;
}

- (BOOL)isFiltering {
    return _filtering;
}

- (void)setFiltering:(BOOL)filtering {
    _filtering = filtering;
}

- (id)selectedItem {
    return _selectedItem;
}

- (id)draggedOverItem {
    return _draggedOverItem;
}

- (void)setDraggedOverItem:(id)draggedOverItem {
    _draggedOverItem = draggedOverItem;
}

- (id)eventHandler {
    return _eventHandler;
}

- (void)setEventHandler:(id)eventHandler {
    _eventHandler = eventHandler;
}

@end
