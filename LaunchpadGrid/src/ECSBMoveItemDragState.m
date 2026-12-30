/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@interface NSObject (ECSBMoveItemDragStateHandlerMethods)
- (void)cancelDragOfItem:(id)item andLayer:(id)layer;
- (void)endDragOfItem:(id)item withEvent:(id)event andLayer:(id)layer;
- (void)performChanges:(void (^)(void))block;
- (void)moveItem:(id)item toIndex:(unsigned long long)index onPage:(id)page;
- (void)removePage:(id)page fromGroup:(id)group;
- (void)removeItem:(id)item onPage:(id)page;
- (id)makeGroupUsingItem:(id)item1 withItem:(id)item2 atIndex:(unsigned long long)index onPage:(id)page;
- (id)pagesOfGroup:(id)group;
- (void)setValue:(id)value forKey:(id)key ofItem:(id)item;
- (void)dragOfItemCompleted;
@end

@implementation ECSBMoveItemDragState

- (long long)type
{
    return 3;
}

- (void)beginTransition
{
    _transitioning = 1;

    if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
        [CATransaction setAnimationDuration:5.0];
    } else {
        [CATransaction setAnimationDuration:0.4];
    }

    [_page moveItem:_item toIndex:_itemIndex];

    ECSBGridLayer *gridLayer = (ECSBGridLayer *)[_page layer];
    BOOL disabled = ECDisableActionsBegin();
    [gridLayer moveItemLayer:[_item itemLayer] toIndex:_itemIndex];
    ECDisableActionsEnd(disabled);

    [gridLayer layout];
    _transitioning = 0;
    _hasTransitioned = 1;
}

- (void)cancelDrag:(id)beginningState animateSlideBack:(BOOL)animateSlideBack
{
    [self cancelTimer];

    ECSBDragState *beginState = (ECSBDragState *)beginningState;
    ECSBPager *beginPager = [beginState pager];
    ECSBPage *beginPage = [beginState page];
    ECSBGroup *beginGroup = [beginState group];
    ECSBItem *beginItem = [beginState item];
    ECSBItemLayer *beginItemLayer = [beginItem itemLayer];
    ECSBPage *beginGroupPage = [beginState groupPage];

    ECSBPager *mainPager = [_dragCapture mainPager];
    id handler = [mainPager handler];

    ECSBPage *targetPageHolder = (beginPager == mainPager) ? beginPage : beginGroupPage;
    id pageClientItem = [[targetPageHolder item] clientItem];
    ECSBItem *targetItemObj = (beginPager == mainPager) ? [beginState item] : [beginGroup item];
    id itemClientItem = [targetItemObj clientItem];

    ECSBSpringboard *springboard = [[_dragCapture eventHandler] springboard];
    [springboard invalidate];

    BOOL disabled = ECDisableActionsBegin();
    ECSBPageItem *pageItem = [springboard pageItemForPageClientItem:pageClientItem];
    ECSBPage *page = [pageItem page];
    double scale = 1.0;

    ECSBGridLayer *gridLayer = nil;
    ECSBItem *reloadedItem = nil;
    ECSBItemLayer *reloadedItemLayer = nil;
    ECImageGridLayer *miniGridLayer = nil;

    if (page != nil) {
        gridLayer = [page gridLayer];
        reloadedItem = [page itemForClientItem:itemClientItem];
        if (reloadedItem != nil) {
            reloadedItemLayer = [reloadedItem itemLayer];
            if (beginPager == mainPager) {
                [reloadedItemLayer setOpacity:0.0f];
            } else if ([reloadedItemLayer isGroupItem]) {
                ECSBGroupItemLayer *groupItemLayer = (ECSBGroupItemLayer *)reloadedItemLayer;
                miniGridLayer = [groupItemLayer miniGridLayer];
                CALayer *firstMini = [miniGridLayer itemLayerAtIndex:0];
                CGRect miniFrame = [firstMini frame];
                CGRect groupFrame = [groupItemLayer frame];
                scale = (groupFrame.size.width != 0.0) ? (miniFrame.size.width / groupFrame.size.width) : 0.0;
            }
        }
    }
    ECDisableActionsEnd(disabled);

    [CATransaction begin];
    [CATransaction setCompletionBlock:^{
        BOOL d = ECDisableActionsBegin();
        [beginItemLayer removeFromSuperlayer];
        if (beginPager == mainPager) {
            [reloadedItemLayer setOpacity:1.0f];
        }
        if ([handler respondsToSelector:@selector(endDragOfItem:withEvent:andLayer:)]) {
            [handler endDragOfItem:[[reloadedItemLayer item] clientItem] withEvent:nil andLayer:reloadedItemLayer];
        }
        ECDisableActionsEnd(d);
    }];

    if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
        [CATransaction setAnimationDuration:5.0];
    }

    unsigned long long targetIdx = [gridLayer itemIndexForLayer:reloadedItemLayer];
    CGRect targetFrame = [gridLayer frameForItemIndex:targetIdx];
    [mainPager setCurrentPage:page];

    CALayer *rootLayer = _rootLayer;
    CALayer *itemsLayer = [gridLayer itemsLayer];
    CGRect convertedFrame = [rootLayer convertRect:targetFrame fromLayer:itemsLayer];
    [beginItemLayer setFrame:convertedFrame];
    [beginItemLayer setMagnified:NO];
    [beginItemLayer setDarkened:NO];

    if (beginPager != mainPager && [reloadedItemLayer isGroupItem]) {
        [beginItemLayer setOpacity:0.5f];
        [beginItemLayer setTransform:CATransform3DMakeScale(scale, scale, 1.0)];
    }

    if (animateSlideBack && [handler respondsToSelector:@selector(cancelDragOfItem:andLayer:)]) {
        [handler cancelDragOfItem:[reloadedItem clientItem] andLayer:reloadedItemLayer];
    }

    [CATransaction commit];
}

- (void)updateDataSource:(id)beginningState
{
    id handler = [_pager handler];
    if (handler == nil) {
        return;
    }

    void (^changesBlock)(void) = ^{
        ECSBPage *beginPage = [beginningState page];
        ECSBGroup *beginGroup = [beginningState group];
        ECSBPage *endPage = self->_page;
        ECSBGroup *endGroup = self->_group;
        ECSBItem *item = self->_item;
        ECSBContainerItem *itemParent = (ECSBContainerItem *)[item parent];
        ECSBContainerItem *beginPageItem = (ECSBContainerItem *)[beginPage item];
        ECSBPageItem *groupPageItem = (ECSBPageItem *)[self->_groupPage item];
        ECSBGroupItem *removedGroupItem = [self->_dragCapture removedGroupItem];
        id itemParentClientItem = [itemParent clientItem];
        __block unsigned long long itemIndex = [itemParent indexOfItem:item];
        NSMutableArray *groupPageItems = [groupPageItem items];

        BOOL shouldRemoveGroup = NO;
        ECSBGroupItem *beginGroupItem = nil;
        if (beginGroup != nil) {
            beginGroupItem = [beginGroup item];
            beginPageItem = (ECSBContainerItem *)[beginGroupItem parent];
            shouldRemoveGroup = [self->_dragCapture shouldRemoveGroup:beginGroupItem];
        } else if ([removedGroupItem clientItem] != nil) {
            beginGroupItem = removedGroupItem;
            beginPageItem = (ECSBContainerItem *)[beginGroupItem parent];
            shouldRemoveGroup = [self->_dragCapture shouldRemoveGroup:beginGroupItem];
        }

        ECSBGroupItem *endGroupItem = nil;
        ECSBItem *otherItem = nil;
        ECSBItem *draggedItemForGroup = nil;
        BOOL isPlaceholderGroup = NO;
        BOOL draggedItemIsFirst = NO;

        if (endGroup != nil) {
            endGroupItem = [endGroup item];
            NSArray *groupPages = [endGroupItem items];
            if ([groupPages count] == 1) {
                ECSBPageItem *firstPage = groupPages[0];
                NSArray *firstPageItems = [firstPage items];
                if ([firstPageItems count] == 2) {
                    draggedItemForGroup = item;
                    otherItem = firstPageItems[0];
                    if (otherItem == draggedItemForGroup) {
                        otherItem = firstPageItems[1];
                        draggedItemIsFirst = YES;
                    }
                }
            }
            isPlaceholderGroup = [endGroupItem isKindOfClass:[ECSBPlaceholderGroupItem class]];
        }

        void (^removeGroupBlock)(BOOL) = ^(BOOL moveToEndParent) {
            ECSBContainerItem *groupParent = (ECSBContainerItem *)[beginGroupItem parent];
            id groupParentClientItem = [groupParent clientItem];
            itemIndex = [groupParent indexOfItem:item];

            ECSBItem *lastItemInGroup = [self->_dragCapture lastItemInGroup];
            if (lastItemInGroup != nil && lastItemInGroup != item) {
                unsigned long long lastGroupIdx = [self->_dragCapture lastGroupIndex];
                unsigned long long moveIdx = lastGroupIdx + (itemIndex < lastGroupIdx ? 1 : 0);
                [handler moveItem:[lastItemInGroup clientItem] toIndex:moveIdx onPage:groupParentClientItem];
            }

            if (moveToEndParent && endGroupItem != nil) {
                ECSBContainerItem *curParent = (ECSBContainerItem *)[item parent];
                unsigned long long idx = [[curParent items] indexOfObject:item];
                [handler moveItem:[item clientItem] toIndex:idx onPage:[curParent clientItem]];
            } else {
                if (beginPageItem == itemParent) {
                    unsigned long long lastGroupIdx = [self->_dragCapture lastGroupIndex];
                    if (lastGroupIdx + 1 < itemIndex) {
                        itemIndex += 1;
                    }
                }
                unsigned long long maxCount = [itemParent numberOfItems];
                if (maxCount < itemIndex) {
                    itemIndex = maxCount;
                }
                [handler moveItem:[item clientItem] toIndex:itemIndex onPage:groupParentClientItem];
            }

            for (ECSBPageItem *pageItem in [beginGroupItem items]) {
                [handler removePage:[pageItem clientItem] fromGroup:[beginGroupItem clientItem]];
            }
            [handler removeItem:[beginGroupItem clientItem] onPage:[beginPageItem clientItem]];
        };

        ECSBGroupItem *(^makeGroupBlock)(void) = ^ECSBGroupItem *{
            id newClientGroup = [handler makeGroupUsingItem:[otherItem clientItem]
                                                   withItem:[draggedItemForGroup clientItem]
                                                    atIndex:[self->_dragCapture newGroupIndex]
                                                     onPage:[groupPageItem clientItem]];
            if (newClientGroup == nil) {
                return nil;
            }

            ECSBGroupItem *newGroupItem = [[ECSBGroupItem alloc] init];
            ECSBGroupItem *resultItem = nil;
            if (newGroupItem != nil) {
                NSArray *clientPages = [handler pagesOfGroup:newClientGroup];
                [newGroupItem setItems:[endGroupItem items]];
                [newGroupItem setClientItem:newClientGroup];
                [newGroupItem setGroupItemLayer:[endGroupItem groupItemLayer]];
                [newGroupItem setParent:groupPageItem];

                unsigned long long clientPageCount = [clientPages count];
                unsigned long long idx = 0;
                for (ECSBPageItem *gp in [newGroupItem items]) {
                    id clientPage = (idx < clientPageCount) ? clientPages[idx] : nil;
                    [gp setParent:newGroupItem];
                    [gp setClientItem:clientPage];
                    idx++;
                }

                [handler setValue:[(ECSBPlaceholderGroupItem *)endGroupItem title]
                           forKey:@"title"
                           ofItem:newClientGroup];

                unsigned long long replaceIdx = [groupPageItems indexOfObject:endGroupItem];
                groupPageItems[replaceIdx] = newGroupItem;
                [endGroup setItem:newGroupItem];
                resultItem = [endGroup item];

                if (draggedItemIsFirst) {
                    ECSBPageItem *firstPage = [[newGroupItem items] firstObject];
                    [handler moveItem:[draggedItemForGroup clientItem]
                              toIndex:itemIndex
                               onPage:[firstPage clientItem]];
                }

                [[newGroupItem groupItemLayer] setItem:newGroupItem];
            }

            [self->_dragCapture setMadeNewGroup:YES];
            return resultItem;
        };

        if ([itemParent isKindOfClass:[ECSBPlaceholderPageItem class]]) {
            itemParentClientItem = [self->_pager addClientPage];
            ECSBPageItem *realPageItem = [[ECSBPageItem alloc] init];
            if (realPageItem != nil) {
                [realPageItem setItems:[itemParent items]];
                [realPageItem setClientItem:itemParentClientItem];
                [endPage setItem:realPageItem];
                [realPageItem setPage:endPage];
                for (ECSBItem *child in [realPageItem items]) {
                    [child setParent:realPageItem];
                }
                [[self->_pager pagerSource] replacePageItem:itemParent withPageItem:realPageItem];
                itemParent = [endPage item];
            }
        }

        if (beginGroup == nil && endGroup != nil && [removedGroupItem clientItem] == nil) {
            if (!isPlaceholderGroup) {
                [handler moveItem:[item clientItem] toIndex:itemIndex onPage:[itemParent clientItem]];
            } else {
                (void)makeGroupBlock();
            }
        } else if (endGroup == nil) {
            if (beginGroup == nil && [removedGroupItem clientItem] == nil) {
                [handler moveItem:[item clientItem] toIndex:itemIndex onPage:itemParentClientItem];
            } else if (!shouldRemoveGroup) {
                [handler moveItem:[item clientItem] toIndex:itemIndex onPage:itemParentClientItem];
            } else {
                removeGroupBlock(YES);
            }
        } else {
            if (!shouldRemoveGroup) {
                if (!isPlaceholderGroup) {
                    [handler moveItem:[item clientItem] toIndex:itemIndex onPage:[itemParent clientItem]];
                } else {
                    (void)makeGroupBlock();
                }
            } else {
                removeGroupBlock(!isPlaceholderGroup);
                if (isPlaceholderGroup) {
                    (void)makeGroupBlock();
                }
            }
        }

        [self->_pager processOverflows];
    };

    if ([handler respondsToSelector:@selector(performChanges:)]) {
        [handler performChanges:changesBlock];
    } else {
        changesBlock();
    }
}

- (void)endDrag:(id)beginningState withEvent:(id)event
{
    [self cancelTimer];

    ECSBPager *pager = _pager;
    ECSBPage *page = _page;
    ECSBItem *item = _item;
    ECSBItemLayer *itemLayer = [item itemLayer];
    ECSBPager *mainPager = [_dragCapture mainPager];
    CALayer *rootLayer = _rootLayer;
    CAScrollLayer *scrollLayer = [[pager layer] scrollLayer];
    id handler = [pager handler];
    ECSBGridLayer *gridLayer = (ECSBGridLayer *)[page layer];

    [CATransaction flush];
    if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
        [CATransaction setAnimationDuration:5.0];
    }

    void (^dragCompleteBlock)(void) = ^{
        if ([handler respondsToSelector:@selector(dragOfItemCompleted)]) {
            if (![self->_dragCapture dragging]) {
                [handler dragOfItemCompleted];
            }
        }
    };

    void (^finishEndDragBlock)(void) = ^{
        [CATransaction begin];
        [CATransaction setCompletionBlock:^{
            BOOL d = ECDisableActionsBegin();
            CALayer *itemsLayer = [gridLayer itemsLayer];
            CGRect layerFrame = [itemLayer frame];
            CGRect converted = [itemsLayer convertRect:layerFrame fromLayer:rootLayer];
            if ([handler respondsToSelector:@selector(endDragOfItem:withEvent:andLayer:)]) {
                [handler endDragOfItem:[item clientItem] withEvent:event andLayer:itemLayer];
            }
            [itemLayer removeFromSuperlayer];
            [[gridLayer itemsLayer] addSublayer:itemLayer];
            [itemLayer setFrame:converted];
            ECDisableActionsEnd(d);
            [gridLayer layout];
            if ([pager deleting]) {
                [itemLayer setJittering:YES];
            }
        }];

        long long rows = [gridLayer rows];
        long long cols = [gridLayer columns];
        unsigned long long maxItems = (unsigned long long)(rows * cols);
        unsigned long long curIdx = [gridLayer itemIndexForLayer:itemLayer];

        if (curIdx >= maxItems) {
            CGPoint globalLoc = [(ECEvent *)event location];
            CGPoint winPt = [[(ECEvent *)event hitWindow] convertPointFromGlobal:globalLoc];
            CGPoint scrollPt = [scrollLayer convertPoint:winPt fromLayer:nil];

            ECSBBeginningDragState *beginDragState = (ECSBBeginningDragState *)beginningState;
            CGRect beginFrame = [beginDragState frame];
            CGPoint beginLoc = [beginDragState location];
            CGRect draggedFrame = CGRectMake(beginFrame.origin.x + (scrollPt.x - beginLoc.x),
                                             beginFrame.origin.y + (scrollPt.y - beginLoc.y),
                                             beginFrame.size.width,
                                             beginFrame.size.height);

            CGRect gridRect = [scrollLayer convertRect:draggedFrame toLayer:gridLayer];
            unsigned long long hitIdx = [gridLayer itemIndexWithFrame:gridRect
                                                  relativeToItemIndex:curIdx
                                                      usingHysteresis:YES];
            NSRange lockedRange = [gridLayer lockedRange];
            unsigned long long targetIdx = hitIdx;
            if (lockedRange.location != NSNotFound && hitIdx < NSMaxRange(lockedRange)) {
                targetIdx = NSMaxRange(lockedRange) + 1;
            }
            if (targetIdx >= maxItems) {
                targetIdx = maxItems - 1;
            }
            if (targetIdx != curIdx) {
                [page moveItem:item toIndex:targetIdx];
                [gridLayer moveItemLayer:itemLayer toIndex:targetIdx];
                self->_itemIndex = targetIdx;
            }
        }

        [gridLayer layout];
        [pager cleanupOverflowFromPage:page];
        [self updateDataSource:beginningState];
        [CATransaction commit];
    };

    if ([mainPager openingGroup]) {
        [mainPager addGroupOpenedBlock:^(ECSBGroup *g, ECSBPager *p) {
            finishEndDragBlock();
            dragCompleteBlock();
        }];
        [_dragCapture setShouldCallDragComplete:NO];
    } else if ([mainPager removingGroup]) {
        [mainPager addGroupClosedBlock:^(ECSBGroup *g, ECSBPager *p) {
            finishEndDragBlock();
            dragCompleteBlock();
        }];
        [_dragCapture setShouldCallDragComplete:NO];
    } else {
        finishEndDragBlock();
    }
}

- (id)targetItem
{
    return _targetItem;
}

- (void)setTargetItem:(id)targetItem
{
    _targetItem = targetItem;
}

- (unsigned long long)targetItemIndex
{
    return _targetItemIndex;
}

- (void)setTargetItemIndex:(unsigned long long)targetItemIndex
{
    _targetItemIndex = targetItemIndex;
}

@end
