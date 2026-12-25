/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@interface NSObject (ECSBOpenGroupDragStateHandlerMethods)
- (void)endDragOfItem:(id)item withEvent:(id)event andLayer:(id)layer;
@end

static void _ECSBOpenGroupDispatchAfter(double seconds, dispatch_block_t block)
{
    dispatch_time_t when = dispatch_time(DISPATCH_TIME_NOW, (int64_t)(seconds * 1000000000.0));
    dispatch_after(when, dispatch_get_main_queue(), block);
}

@implementation ECSBOpenGroupDragState

- (long long)type
{
    return 4;
}

- (void)_minimizeLayer:(id)itemLayer
      toGroupItemLayer:(id)groupItemLayer
      atMiniImageLayer:(id)miniImageLayer
{
    [_dragCapture setMinimizedItemLayer:itemLayer];
    CALayer *imageLayer = [itemLayer imageLayer];
    if (imageLayer == nil) {
        return;
    }

    CGRect imageFrame = [imageLayer frame];
    CGRect miniFrame = [miniImageLayer frame];
    double targetWidth = miniFrame.size.width;
    double scale = (imageFrame.size.width != 0.0) ? (targetWidth / imageFrame.size.width) : 0.0;

    [CATransaction begin];
    [CATransaction setCompletionBlock:^{
        BOOL disabled = ECDisableActionsBegin();
        [miniImageLayer setOpacity:1.0f];
        [imageLayer removeFromSuperlayer];
        ECDisableActionsEnd(disabled);
        [groupItemLayer scrollMiniGridToAvailableSpace];
        [groupItemLayer setStatusVisible:YES];
        [self->_dragCapture setMinimizedItemLayer:nil];
    }];

    [imageLayer setTransform:CATransform3DMakeScale(scale, scale, 1.0)];
    [imageLayer setShadowOpacity:0.0f];

    CALayer *miniLayer = (CALayer *)miniImageLayer;
    CGPoint miniPos = [[miniLayer superlayer] convertPoint:[miniLayer position]
                                                   toLayer:[imageLayer superlayer]];
    [imageLayer setPosition:miniPos];
    [CATransaction commit];
}

- (void)_beginOpenGroupTransition
{
    ECSBPager *pager = _pager;
    ECSBPage *page = _page;
    ECSBItem *item = _item;
    ECSBItem *targetItem = _targetItem;
    ECSBItemLayer *itemLayer = [item itemLayer];
    ECSBGridLayer *gridLayer = [page gridLayer];
    CALayer *rootLayer = _rootLayer;
    unsigned long long itemIndex = _itemIndex;

    ECSBGroupItemLayer *targetGroupLayer = (ECSBGroupItemLayer *)[targetItem itemLayer];
    [_pager setLastNewGroupItemLayer:targetGroupLayer];
    [targetGroupLayer setHighlighted:NO];

    [[itemLayer labelLayer] setOpacity:1.0f];
    [itemLayer setMagnified:YES];
    if ([pager deleting]) {
        [itemLayer setJittering:YES];
        [itemLayer setCloseboxVisible:YES];
    }

    [gridLayer removeItemLayer:itemLayer];
    [page removeItem:item];
    [page setPlaceholderIndex:itemIndex];
    [gridLayer layout];

    [pager addGroupOpenedBlock:^(ECSBGroup *openedGroup, ECSBPager *openedPager) {
        ECSBGroupPager *groupPager = [openedGroup groupPager];
        ECSBPage *groupCurrentPage = [groupPager currentPage];
        ECSBGridLayer *groupGridLayer = [groupCurrentPage gridLayer];
        if (groupGridLayer != nil) {
            BOOL d = ECDisableActionsBegin();
            [groupCurrentPage addItem:item];
            [groupGridLayer addItemLayer:itemLayer];
            ECDisableActionsEnd(d);
        }
        [groupGridLayer layout];
        [itemLayer setEventDelegate:groupCurrentPage];
        [openedPager setLastNewGroupItemLayer:nil];
        self->_hasTransitioned = 1;
        [self transitionFinished];
    }];

    BOOL deleting = [pager deleting];
    [pager setDeleting:NO];
    [pager setEditing:NO];
    [pager showGroupForItemLayer:targetGroupLayer onPage:page];
    [pager setEditing:YES];
    [pager setDeleting:deleting];

    BOOL disabled = ECDisableActionsBegin();
    [rootLayer addSublayer:itemLayer];
    ECDisableActionsEnd(disabled);
}

- (void)_beginNewGroupTransition
{
    ECSBPager *pager = _pager;
    ECSBPage *page = _page;
    ECSBItem *item = _item;
    ECSBItem *targetItem = _targetItem;
    ECSBItemLayer *itemLayer = [item itemLayer];
    ECSBItemLayer *targetItemLayer = [targetItem itemLayer];
    ECSBGridLayer *gridLayer = [page gridLayer];
    CALayer *rootLayer = _rootLayer;
    unsigned long long itemIndex = _itemIndex;
    unsigned long long targetItemIndex = _targetItemIndex;
    float scaleFactor = [page scaleFactor];

    [targetItemLayer setHighlighted:NO];
    [[itemLayer labelLayer] setOpacity:1.0f];
    [itemLayer setMagnified:YES];
    if ([pager deleting]) {
        [itemLayer setJittering:YES];
        [itemLayer setCloseboxVisible:YES];
    }

    ECSBGroupItem *newGroupItem = [page convertItemToGroupAtIndex:targetItemIndex];
    [page removeItem:item];
    [_dragCapture setNewGroupIndex:[[page item] indexOfItem:newGroupItem]];

    BOOL layoutRTL = [pager layoutRTL];
    ECSBGroupItemLayer *groupItemLayer = [[ECSBGroupItemLayer alloc] initWithScaleFactor:scaleFactor
                                                                               layoutRTL:layoutRTL];
    if (groupItemLayer != nil) {
        [pager setLastNewGroupItemLayer:groupItemLayer];
        ECSBGroup *newGroup = [[ECSBGroup alloc] initWithPager:pager
                                                  forItemLayer:groupItemLayer
                                                      withItem:newGroupItem
                                                   scaleFactor:scaleFactor
                                                     layoutRTL:layoutRTL];
        [groupItemLayer setGroup:newGroup];
        [groupItemLayer setItem:newGroupItem];
        [newGroupItem setItemLayer:groupItemLayer];
        [newGroup setScaleFactor:scaleFactor];
        [groupItemLayer setScaleFactor:scaleFactor];
        [groupItemLayer setEventDelegate:page];
        [newGroup setMaxItemsPerPage:(unsigned long long)([gridLayer rows] * [gridLayer columns])];

        BOOL disabled = ECDisableActionsBegin();
        [gridLayer insertItemLayer:groupItemLayer atIndex:targetItemIndex];
        [gridLayer removeItemLayer:targetItemLayer];
        [groupItemLayer setContentFromDataSource:page atIndex:targetItemIndex withItemInfo:nil];
        [groupItemLayer setFrame:[targetItemLayer frame]];
        ECDisableActionsEnd(disabled);

        [[groupItemLayer group] layerSourceInvalidated:[groupItemLayer group]];
        if ([pager deleting]) {
            [groupItemLayer setJittering:YES];
        }

        CALayer *targetImageLayer = [targetItemLayer imageLayer];
        if (targetImageLayer != nil) {
            ECImageGridLayer *miniGridLayer = [groupItemLayer miniGridLayer];
            CALayer *lastMiniLayer = [miniGridLayer itemLayerAtIndex:[miniGridLayer numberOfItems] - 1];
            CGRect convertedImageFrame = [[targetImageLayer superlayer] convertRect:[targetImageLayer frame]
                                                                            toLayer:groupItemLayer];

            BOOL d = ECDisableActionsBegin();
            [groupItemLayer addSublayer:targetImageLayer];
            [targetImageLayer setFrame:convertedImageFrame];
            [lastMiniLayer setOpacity:0.0f];
            ECDisableActionsEnd(d);

            [CATransaction flush];
            if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
                [CATransaction setAnimationDuration:5.0];
            }
            [self _minimizeLayer:targetItemLayer
                toGroupItemLayer:groupItemLayer
                atMiniImageLayer:lastMiniLayer];
        }

        BOOL d2 = ECDisableActionsBegin();
        [gridLayer removeItemLayer:itemLayer];
        [page setPlaceholderIndex:itemIndex];
        [targetItemLayer removeFromSuperlayer];
        ECDisableActionsEnd(d2);

        [gridLayer layerSourceInvalidated:page];

        [pager addGroupOpenedBlock:^(ECSBGroup *openedGroup, ECSBPager *openedPager) {
            ECSBGroupPager *groupPager = [openedGroup groupPager];
            ECSBPage *groupCurrentPage = [groupPager currentPage];
            ECSBGridLayer *groupGridLayer = [groupCurrentPage gridLayer];

            BOOL d3 = ECDisableActionsBegin();
            [groupCurrentPage addItem:item];
            [groupGridLayer addItemLayer:itemLayer];
            self->_itemIndex = [[groupCurrentPage item] numberOfItems] - 1;
            ECDisableActionsEnd(d3);

            [groupGridLayer layout];
            [itemLayer setEventDelegate:groupCurrentPage];
            [openedGroup setIsNewGroup:YES];
            self->_group = openedGroup;
            self->_page = groupCurrentPage;
            self->_groupPage = [openedPager currentPage];
            [openedPager setLastNewGroupItemLayer:nil];
            self->_hasTransitioned = 1;
            [self transitionFinished];
        }];

        BOOL deleting = [pager deleting];
        [pager setDeleting:NO];
        [pager showGroupForItemLayer:groupItemLayer onPage:page];
        [pager setDeleting:deleting];

        BOOL d4 = ECDisableActionsBegin();
        [rootLayer addSublayer:itemLayer];
        ECDisableActionsEnd(d4);
    }
}

- (void)beginTransition
{
    ECSBPager *pager = _pager;
    ECSBItem *targetItem = _targetItem;
    ECSBItemLayer *targetItemLayer = [targetItem itemLayer];
    ECSBItemLayer *dragItemLayer = [_item itemLayer];

    _transitioning = 1;
    [pager setWillBeOpeningGroup:YES];

    if (_timer != nil) {
        dispatch_source_cancel(_timer);
    }
    _timer = nil;

    BOOL shiftDown = [ECModalEventController shiftKeyDown];
    dispatch_source_t timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
    dispatch_source_set_event_handler(timer, ^{
        if (self->_timer != nil) {
            dispatch_source_cancel(self->_timer);
        }
        self->_timer = nil;
        [targetItemLayer setMagnified:NO];
        [targetItemLayer setDarkened:NO];
        if ([targetItemLayer isGroupItem]) {
            [self _beginOpenGroupTransition];
        } else {
            [self _beginNewGroupTransition];
        }
        self->_targetItemIndex = NSNotFound;
        self->_targetItem = nil;
    });
    int64_t delta = shiftDown ? 5000000000LL : 1000000000LL;
    dispatch_time_t start = dispatch_time(DISPATCH_TIME_NOW, delta);
    dispatch_source_set_timer(timer, start, DISPATCH_TIME_FOREVER, 0);
    dispatch_resume(timer);
    _timer = timer;

    [targetItemLayer setDarkenedForDrop:YES];
    [[targetItemLayer labelLayer] setOpacity:0.0f];
    if ([pager deleting]) {
        [targetItemLayer setJittering:NO];
        [targetItemLayer setCloseboxVisible:NO];
    }

    [dragItemLayer setMagnified:NO];
    [[dragItemLayer labelLayer] setOpacity:0.0f];
    if ([pager deleting]) {
        [dragItemLayer setJittering:NO];
        [dragItemLayer setCloseboxVisible:NO];
    }

    [targetItemLayer setHighlighted:YES];
    _transitioning = 0;
}

- (void)endTransition
{
    [self cancelTransition];
}

- (void)cancelTransition
{
    [super cancelTransition];

    ECSBPager *pager = _pager;
    ECSBItem *targetItem = _targetItem;
    ECSBItemLayer *targetItemLayer = [targetItem itemLayer];
    ECSBItemLayer *dragItemLayer = [_item itemLayer];

    [targetItemLayer setDarkenedForDrop:NO];
    [[targetItemLayer labelLayer] setOpacity:1.0f];
    [pager setWillBeOpeningGroup:NO];
    if ([pager deleting]) {
        [targetItemLayer setJittering:YES];
        [targetItemLayer setCloseboxVisible:YES];
    }

    [dragItemLayer setMagnified:YES];
    [[dragItemLayer labelLayer] setOpacity:1.0f];
    if ([pager deleting]) {
        [dragItemLayer setJittering:YES];
        [dragItemLayer setCloseboxVisible:YES];
    }

    [targetItemLayer setHighlighted:NO];
}

- (void)endDrag:(id)beginningState withEvent:(id)event
{
    void (^superEndDragBlock)(void) = ^{
        ECSBPager *capPager = [self->_dragCapture pager];
        if ([capPager isKindOfClass:[ECSBGroupPager class]]) {
            ECSBGroupPager *groupPager = (ECSBGroupPager *)capPager;
            ECSBGroup *group = [groupPager group];
            self->_pager = groupPager;
            self->_group = group;
            ECSBGroupItem *groupItem = [group item];
            if ([groupItem numberOfItems] != 0) {
                ECSBPageItem *firstPageItem = [groupItem itemAtIndex:0];
                self->_page = [firstPageItem page];
                self->_itemIndex = [firstPageItem numberOfItems] - 1;
            }
        }
        [super endDrag:beginningState withEvent:event];
    };

    ECSBPager *mainPager = [_dragCapture mainPager];
    if ([mainPager openingGroup]) {
        [mainPager addGroupOpenedBlock:^(ECSBGroup *g, ECSBPager *p) {
            superEndDragBlock();
        }];
        return;
    }
    if ([mainPager removingGroup]) {
        [mainPager addGroupClosedBlock:^(ECSBGroup *g, ECSBPager *p) {
            superEndDragBlock();
        }];
        return;
    }

    if (_hasTransitioned) {
        superEndDragBlock();
        return;
    }

    if (_targetItemIndex == NSNotFound) {
        return;
    }

    [self cancelTimer];

    ECSBPager *pager = _pager;
    ECSBPage *page = _page;
    ECSBItem *item = _item;
    ECSBItemLayer *itemLayer = [item itemLayer];
    ECSBGridLayer *gridLayer = (ECSBGridLayer *)[page layer];
    ECSBItem *targetItem = _targetItem;
    ECSBItemLayer *targetItemLayer = [targetItem itemLayer];
    unsigned long long targetIdx = _targetItemIndex;
    id handler = [pager handler];

    if ([targetItemLayer isGroupItem]) {
        ECSBGroup *group = _group;
        ECSBGroupItemLayer *groupItemLayer = (ECSBGroupItemLayer *)targetItemLayer;

        [pager setWillBeOpeningGroup:NO];
        [groupItemLayer setStatusVisible:NO];
        [page addItem:item toGroupAtIndex:targetIdx];
        [gridLayer removeItemLayer:itemLayer];
        [group layerSourceInvalidated:group];
        [groupItemLayer setMagnified:NO];
        [groupItemLayer setDarkened:NO];

        CALayer *dragImageLayer = [itemLayer imageLayer];
        if (dragImageLayer != nil) {
            ECImageGridLayer *miniGridLayer = [groupItemLayer miniGridLayer];
            CALayer *lastMini = [miniGridLayer itemLayerAtIndex:[miniGridLayer numberOfItems] - 1];
            CGRect convertedFrame = [[dragImageLayer superlayer] convertRect:[dragImageLayer frame]
                                                                     toLayer:groupItemLayer];

            BOOL disabled = ECDisableActionsBegin();
            [groupItemLayer addSublayer:dragImageLayer];
            [dragImageLayer setFrame:convertedFrame];
            [lastMini setOpacity:0.0f];
            ECDisableActionsEnd(disabled);

            [CATransaction flush];
            if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
                [CATransaction setAnimationDuration:5.0];
            }
            [self _minimizeLayer:itemLayer
                toGroupItemLayer:groupItemLayer
                atMiniImageLayer:lastMini];
        }

        [groupItemLayer setHighlighted:NO];
        if ([pager deleting]) {
            [groupItemLayer setJittering:YES];
        }
        [[groupItemLayer labelLayer] setOpacity:1.0f];

        BOOL disabled = ECDisableActionsBegin();
        if ([handler respondsToSelector:@selector(endDragOfItem:withEvent:andLayer:)]) {
            [handler endDragOfItem:[item clientItem] withEvent:event andLayer:itemLayer];
        }
        [itemLayer removeFromSuperlayer];
        ECDisableActionsEnd(disabled);

        [gridLayer layerSourceInvalidated:page];
        [group cleanupOverflowFromPage:nil];
        [group processOverflows];
        [self updateDataSource:beginningState];
    } else {
        float scaleFactor = [page scaleFactor];
        [targetItemLayer setHighlighted:NO];
        unsigned long long draggedLayerIndex = [gridLayer itemIndexForLayer:itemLayer];
        _itemIndex = _targetItemIndex;

        ECSBGroupItem *newGroupItem = [page addItem:item toItemAtIndex:_targetItemIndex];
        BOOL layoutRTL = [pager layoutRTL];
        ECSBGroupItemLayer *groupItemLayer = [[ECSBGroupItemLayer alloc] initWithScaleFactor:scaleFactor
                                                                                   layoutRTL:layoutRTL];
        if (groupItemLayer != nil) {
            [pager setLastNewGroupItemLayer:groupItemLayer];
            ECSBGroup *newGroup = [[ECSBGroup alloc] initWithPager:pager
                                                      forItemLayer:groupItemLayer
                                                          withItem:newGroupItem
                                                       scaleFactor:scaleFactor
                                                         layoutRTL:layoutRTL];
            [groupItemLayer setGroup:newGroup];
            [groupItemLayer setItem:newGroupItem];
            [newGroupItem setItemLayer:groupItemLayer];
            [newGroup setScaleFactor:scaleFactor];
            [groupItemLayer setScaleFactor:scaleFactor];
            [groupItemLayer setEventDelegate:page];
            [newGroup setMaxItemsPerPage:(unsigned long long)([gridLayer rows] * [gridLayer columns])];

            BOOL disabled = ECDisableActionsBegin();
            [gridLayer insertItemLayer:groupItemLayer atIndex:_targetItemIndex];
            [groupItemLayer setContentFromDataSource:page atIndex:_targetItemIndex withItemInfo:nil];
            [groupItemLayer setFrame:[targetItemLayer frame]];
            ECDisableActionsEnd(disabled);

            [[groupItemLayer group] layerSourceInvalidated:[groupItemLayer group]];
            if ([pager deleting]) {
                [groupItemLayer setJittering:YES];
            }

            [targetItemLayer setMagnified:NO];
            [targetItemLayer setDarkened:NO];

            CALayer *dragImageLayer = [itemLayer imageLayer];
            CALayer *targetImageLayer = [targetItemLayer imageLayer];
            if (dragImageLayer != nil && targetImageLayer != nil) {
                ECImageGridLayer *miniGridLayer = [groupItemLayer miniGridLayer];
                unsigned long long miniCount = [miniGridLayer numberOfItems];
                CALayer *lastMini = [miniGridLayer itemLayerAtIndex:miniCount - 1];
                CALayer *prevMini = [miniGridLayer itemLayerAtIndex:miniCount - 2];

                CGRect convertedDragFrame = [[dragImageLayer superlayer] convertRect:[dragImageLayer frame]
                                                                             toLayer:groupItemLayer];
                CGRect convertedTargetFrame = [[targetImageLayer superlayer] convertRect:[targetImageLayer frame]
                                                                                 toLayer:groupItemLayer];

                BOOL d = ECDisableActionsBegin();
                [groupItemLayer addSublayer:targetImageLayer];
                [groupItemLayer addSublayer:dragImageLayer];
                [dragImageLayer setFrame:convertedDragFrame];
                [targetImageLayer setFrame:convertedTargetFrame];
                [lastMini setOpacity:0.0f];
                [prevMini setOpacity:0.0f];
                ECDisableActionsEnd(d);

                [CATransaction flush];
                if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
                    [CATransaction setAnimationDuration:5.0];
                }

                [self _minimizeLayer:targetItemLayer
                    toGroupItemLayer:groupItemLayer
                    atMiniImageLayer:prevMini];

                _ECSBOpenGroupDispatchAfter(0.1, ^{
                    if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
                        [CATransaction setAnimationDuration:5.0];
                    }
                    [self _minimizeLayer:itemLayer
                        toGroupItemLayer:groupItemLayer
                        atMiniImageLayer:lastMini];
                });
            }
        }

        BOOL disabled = ECDisableActionsBegin();
        if ([handler respondsToSelector:@selector(endDragOfItem:withEvent:andLayer:)]) {
            [handler endDragOfItem:[item clientItem] withEvent:event andLayer:itemLayer];
        }
        [gridLayer removeItemLayer:itemLayer];
        [gridLayer removeItemLayer:targetItemLayer];
        [itemLayer removeFromSuperlayer];
        [targetItemLayer removeFromSuperlayer];
        [page setPlaceholderIndex:draggedLayerIndex];
        ECDisableActionsEnd(disabled);

        if (draggedLayerIndex < _itemIndex) {
            _itemIndex -= 1;
        }

        [CATransaction begin];
        [CATransaction setCompletionBlock:^{
            if (![pager groupShown]) {
                [pager setWillBeOpeningGroup:YES];
                dispatch_time_t when = dispatch_time(DISPATCH_TIME_NOW, 750000000LL);
                dispatch_after(when, dispatch_get_main_queue(), ^{
                    [pager addGroupOpenedBlock:^(ECSBGroup *openedGroup, ECSBPager *openedPager) {
                        [openedGroup setIsNewGroup:YES];
                        self->_group = openedGroup;
                        [openedPager setLastNewGroupItemLayer:nil];
                    }];
                    BOOL del = [pager deleting];
                    [pager setDeleting:NO];
                    [pager setEditing:NO];
                    [pager showGroupForItemLayer:groupItemLayer onPage:page];
                    [pager setEditing:YES];
                    [pager setDeleting:del];

                    if (self->_group != nil) {
                        ECSBGridLayer *pageLayer = (ECSBGridLayer *)[page layer];
                        [[groupItemLayer group] layerSourceInvalidated:[groupItemLayer group]];
                        BOOL d3 = ECDisableActionsBegin();
                        unsigned long long grpIdx = [pageLayer itemIndexForLayer:groupItemLayer];
                        [pageLayer layerSourceInvalidated:page forRange:NSMakeRange(grpIdx, 1)];
                        ECDisableActionsEnd(d3);
                    }
                });
            }
        }];

        [gridLayer layerSourceInvalidated:page];
        _group = [groupItemLayer group];
        [_dragCapture setNewGroupIndex:_itemIndex];
        [self updateDataSource:beginningState];
        [_dragCapture setMadeNewGroup:NO];
        [CATransaction commit];
    }
}

@end
