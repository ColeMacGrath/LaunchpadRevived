/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@interface NSObject (ECSBDragCaptureHandlerMethods)
- (void)searchTextCleared;
- (void)beginDragOfItem:(id)item withEvent:(id)event andLayer:(id)layer;
- (id)rootLayerForDragging;
- (void)didBeginDragOfItem:(id)item withEvent:(id)event andLayer:(id)layer;
- (BOOL)didDragItem:(id)item withEvent:(id)event andLayer:(id)layer;
- (BOOL)willEndDragOfItem:(id)item withEvent:(id)event andLayer:(id)layer;
- (void)didEndDragOfItem:(id)item withEvent:(id)event andLayer:(id)layer;
- (void)dragOfItemCompleted;
@end

@implementation ECSBDragCapture

- (id)initWithItemLayer:(id)itemLayer
               fromPage:(id)page
      usingEventHandler:(id)eventHandler
{
    self = [super init];
    if (self != nil) {
        _eventHandler = eventHandler;
        _modalEventHandler = [[ECModalEventController sharedController] currentHandler];
        _item = [(ECSBItemLayer *)itemLayer item];
        _itemLayer = itemLayer;

        _pager = [page pager];
        _pagerScrollLayer = [[_pager layer] scrollLayer];
        _pagerHandler = [_pager handler];

        _mainPager = [[eventHandler springboard] pager];
        _mainPagerScrollLayer = [[_mainPager layer] scrollLayer];
        _mainPagerHandler = [_mainPager handler];
        _rootLayer = [_mainPager layer];

        _beginningState = [[ECSBBeginningDragState alloc] initWithDragCapture:self
                                                                        pager:_pager
                                                                         page:page
                                                                        group:[_mainPager shownGroup]
                                                                         item:_item
                                                                    rootLayer:_rootLayer];
        [_beginningState setGroupPage:[_mainPager currentPage]];

        _stateStack = [[NSMutableArray alloc] initWithObjects:&_beginningState count:1];
        _imageFrame = [[_itemLayer imageLayer] frame];
    }
    return self;
}

- (void)dealloc
{
    if (_velocityTimer != nil) {
        dispatch_source_cancel(_velocityTimer);
    }
    if (_closeGroupTimer != nil) {
        dispatch_source_cancel(_closeGroupTimer);
    }
    if (_openGroupTimer != nil) {
        dispatch_source_cancel(_openGroupTimer);
    }
}

- (void)_switchToPager:(id)pager
{
    if (_pager != pager) {
        _pager = pager;
        _pagerHandler = [pager handler];
        _pagerScrollLayer = [[pager layer] scrollLayer];
    }
}

- (void)_cancelFiltering
{
    _removingFilter = 1;
    ECSBPager *pager = _pager;

    if ([[pager handler] respondsToSelector:@selector(searchTextCleared)]) {
        [CATransaction begin];
        [CATransaction setCompletionBlock:^{
            [CATransaction begin];
            [CATransaction setCompletionBlock:^{
                if (self->_itemLayer != nil) {
                    id targetClientItem = [self->_item clientItem];
                    ECSBItem *foundItem = nil;
                    ECSBPage *foundPage = nil;
                    ECSBGroup *foundGroup = nil;
                    unsigned long long foundIndex = NSNotFound;

                    for (ECSBPage *p in [pager pages]) {
                        NSArray *pageItems = [[p item] items];
                        unsigned long long idx = 0;
                        for (ECSBItem *candidate in pageItems) {
                            if ([candidate clientItem] == targetClientItem) {
                                foundItem = candidate;
                                foundPage = p;
                                foundIndex = idx;
                                break;
                            }
                            if ([candidate items] != nil) {
                                for (ECSBPageItem *groupPageItem in [candidate items]) {
                                    for (ECSBItem *groupChild in [groupPageItem items]) {
                                        if ([groupChild clientItem] == targetClientItem) {
                                            foundItem = groupChild;
                                            foundPage = p;
                                            foundGroup = [[(ECSBGroupItem *)candidate groupItemLayer] group];
                                            foundIndex = 0;
                                            break;
                                        }
                                    }
                                }
                            }
                            idx++;
                        }
                    }

                    if (foundItem != nil) {
                        ECSBItemLayer *oldFoundLayer = [foundItem itemLayer];
                        ECSBPage *curPage = [self->_pager currentPage];

                        self->_item = foundItem;
                        [self->_itemLayer setItem:foundItem];
                        [self->_item setItemLayer:self->_itemLayer];
                        [self->_itemLayer setEventDelegate:[self->_pager currentPage]];

                        [self->_beginningState setPage:foundPage];
                        [self->_beginningState setGroup:foundGroup];
                        [self->_beginningState setItem:self->_item];
                        [self->_beginningState setItemIndex:foundIndex];

                        if (foundGroup == nil) {
                            if (foundPage == curPage) {
                                if (foundPage != nil) {
                                    [foundPage removeItem:foundItem];
                                    [foundPage addItem:foundItem];
                                    ECSBGridLayer *gl = (ECSBGridLayer *)[foundPage layer];
                                    [gl removeItemLayer:oldFoundLayer];
                                    BOOL d = ECDisableActionsBegin();
                                    [gl addItemLayer:self->_itemLayer];
                                    ECDisableActionsEnd(d);
                                    [gl layout];
                                    BOOL d2 = ECDisableActionsBegin();
                                    [oldFoundLayer removeFromSuperlayer];
                                    ECDisableActionsEnd(d2);
                                }
                            } else {
                                [foundPage removeItem:foundItem];
                                [curPage addItem:foundItem];
                                ECSBGridLayer *oldGL = (ECSBGridLayer *)[foundPage layer];
                                [oldGL removeItemLayer:oldFoundLayer];
                                [oldGL layout];
                                ECSBGridLayer *curGL = (ECSBGridLayer *)[curPage layer];
                                BOOL d = ECDisableActionsBegin();
                                [curGL addItemLayer:oldFoundLayer];
                                ECDisableActionsEnd(d);
                                [curGL layout];
                                BOOL d2 = ECDisableActionsBegin();
                                [oldFoundLayer removeFromSuperlayer];
                                ECDisableActionsEnd(d2);
                            }
                        } else {
                            if (foundPage != curPage) {
                                [curPage addItem:foundItem];
                                ECSBGridLayer *curGL = (ECSBGridLayer *)[curPage layer];
                                BOOL d = ECDisableActionsBegin();
                                [curGL addItemLayer:self->_itemLayer];
                                ECDisableActionsEnd(d);
                                [curGL layout];
                            } else if (foundPage != nil) {
                                [foundPage addItem:foundItem];
                                ECSBGridLayer *gl = (ECSBGridLayer *)[foundPage layer];
                                BOOL d = ECDisableActionsBegin();
                                [gl addItemLayer:self->_itemLayer];
                                ECDisableActionsEnd(d);
                                [gl layout];
                            }
                        }
                    }

                    self->_removingFilter = 0;
                    if (self->_dragCanceledWhileFiltering) {
                        self->_dragCanceledWhileFiltering = 0;
                        [self cancelDrag:YES];
                    }
                }

                if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
                    [CATransaction setAnimationDuration:5.0];
                }
                [[[pager layer] scrollLayer] setOpacity:1.0f];
            }];

            [[pager handler] searchTextCleared];
            [CATransaction commit];
        }];

        if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
            [CATransaction setAnimationDuration:5.0];
        }
        [[[pager layer] scrollLayer] setOpacity:0.0f];
        [CATransaction commit];
    }
}

- (void)_beginDragOfItemLayerWithEvent:(id)event itemFrame:(CGRect)itemFrame
{
    [_itemLayer setMagnified:YES];
    if ([_mainPagerHandler respondsToSelector:@selector(beginDragOfItem:withEvent:andLayer:)]) {
        [_mainPagerHandler beginDragOfItem:[_item clientItem] withEvent:event andLayer:_itemLayer];
    }

    if ([_mainPagerHandler respondsToSelector:@selector(rootLayerForDragging)]) {
        _rootLayer = [_mainPagerHandler rootLayerForDragging];
        [_beginningState setRootLayer:_rootLayer];
    }

    BOOL disabled = ECDisableActionsBegin();
    [_itemLayer removeFromSuperlayer];
    [_rootLayer addSublayer:_itemLayer];
    CGRect converted = [_rootLayer convertRect:itemFrame fromLayer:_pagerScrollLayer];
    [_itemLayer setFrame:converted];
    if ([_pager deleting]) {
        [_itemLayer setJittering:NO];
    }
    ECDisableActionsEnd(disabled);

    if ([_mainPagerHandler respondsToSelector:@selector(didBeginDragOfItem:withEvent:andLayer:)]) {
        [_mainPagerHandler didBeginDragOfItem:[_item clientItem] withEvent:event andLayer:_itemLayer];
    }
}

- (void)_dragItemLayerWithEvent:(id)event itemFrame:(CGRect)itemFrame
{
    BOOL disabled = ECDisableActionsBegin();
    CGRect converted = [_rootLayer convertRect:itemFrame fromLayer:_pagerScrollLayer];
    [_itemLayer setFrame:converted];
    ECDisableActionsEnd(disabled);

    if ([_mainPagerHandler respondsToSelector:@selector(didDragItem:withEvent:andLayer:)]) {
        BOOL ext = [_mainPagerHandler didDragItem:[_item clientItem] withEvent:event andLayer:_itemLayer];
        _externalDrag = ext ? 1 : 0;
    }
}

- (void)_endDragOfItemLayerWithEvent:(id)event
{
    ECSBDragState *lastState = [_stateStack lastObject];
    id handler = [[lastState pager] handler];

    BOOL canceledByDelegate = NO;
    if (_dragStarted) {
        if ([handler respondsToSelector:@selector(willEndDragOfItem:withEvent:andLayer:)]) {
            if ([handler willEndDragOfItem:[_item clientItem] withEvent:event andLayer:_itemLayer]) {
                [self cancelDrag:NO];
                canceledByDelegate = YES;
            }
        }
    }

    if (!canceledByDelegate) {
        [lastState endDrag:_beginningState withEvent:event];
    }

    if (_dragStarted) {
        if ([handler respondsToSelector:@selector(didEndDragOfItem:withEvent:andLayer:)]) {
            [handler didEndDragOfItem:[_item clientItem] withEvent:event andLayer:_itemLayer];
        }
    }

    if (_shouldCallDragComplete) {
        if ([handler respondsToSelector:@selector(dragOfItemCompleted)]) {
            if (![self dragging]) {
                [handler dragOfItemCompleted];
            }
        }
    }

    if (_groupsToProcess != nil && [_groupsToProcess count] != 0) {
        for (ECSBGroup *group in _groupsToProcess) {
            [group removeEmptyPages];
        }
    }
}

- (id)_dragStateForEvent:(id)event itemFrame:(CGRect)itemFrame
{
    ECSBDragState *lastState = [_stateStack lastObject];
    ECSBPage *currentPage = [_pager currentPage];
    ECSBGridLayer *gridLayer = (ECSBGridLayer *)[currentPage layer];

    double midX = CGRectGetMidX(itemFrame);
    (void)CGRectGetMidY(itemFrame);
    CGRect gridFrame = [gridLayer frame];

    BOOL shouldCloseGroup = NO;
    BOOL removeWhenClosed = NO;

    if ([_mainPager groupShown]) {
        ECSBGroup *shownGroup = [_mainPager shownGroup];
        CALayer *backdropLayer = [[shownGroup layer] backdropLayer];
        CGRect draggedImageRect = CGRectMake(_imageFrame.origin.x + itemFrame.origin.x,
                                             _imageFrame.origin.y + itemFrame.origin.y,
                                             _imageFrame.size.width,
                                             _imageFrame.size.height);
        CGRect backdropRect = [_pagerScrollLayer convertRect:[backdropLayer frame]
                                                   fromLayer:[backdropLayer superlayer]];
        if (CGRectIntersectsRect(draggedImageRect, backdropRect)) {
            _didDragIntoGroup = 1;
            [_pager setRemovingGroup:NO];
            if ([lastState type] == 5 && ![lastState hasTransitioned]) {
                [lastState cancelTransition];
                [_stateStack removeLastObject];
                lastState = [_stateStack lastObject];
            }
            [self _switchToPager:[shownGroup groupPager]];
        } else if (_didDragIntoGroup) {
            removeWhenClosed = [shownGroup canBeRemoved];
            shouldCloseGroup = YES;
        }
    }

    ECSBChangePageDragState *changePageState = ([lastState type] == 2) ? (ECSBChangePageDragState *)lastState : nil;
    BOOL shouldChangePage = NO;
    long long pageDelta = 0;

    if (midX < CGRectGetMinX(gridFrame)) {
        if (changePageState == nil || [changePageState timer] == nil) {
            shouldChangePage = YES;
            pageDelta = -1;
        }
    } else if (midX > CGRectGetMaxX(gridFrame)) {
        if (changePageState == nil || [changePageState timer] == nil) {
            shouldChangePage = YES;
            pageDelta = 1;
        }
    } else {
        if (changePageState != nil && [changePageState timer] != nil) {
            [changePageState cancelTransition];
            if (![changePageState hasTransitioned]) {
                [_stateStack removeLastObject];
                lastState = [_stateStack lastObject];
            }
        }
    }

    ECSBDragState *newState = nil;

    if (shouldCloseGroup) {
        ECSBCloseGroupDragState *closeState = [[ECSBCloseGroupDragState alloc] initWithDragCapture:self
                                                                                             pager:_mainPager
                                                                                              page:[_mainPager currentPage]
                                                                                             group:[_mainPager shownGroup]
                                                                                              item:_item
                                                                                         rootLayer:_rootLayer];
        [closeState setRemoveWhenClosed:removeWhenClosed];
        [closeState setFinishedBlock:^(ECSBDragState *state) {
            [self _switchToPager:self->_mainPager];
            self->_didDragIntoGroup = 0;
            self->_canStartGroup = 1;
        }];
        newState = closeState;
    } else if (shouldChangePage) {
        BOOL allowChangePage = YES;
        if ([_pager isKindOfClass:[ECSBGroupPager class]]) {
            ECSBGroup *g = [(ECSBGroupPager *)_pager group];
            if ([[g item] clientItem] == nil) {
                allowChangePage = NO;
            }
        }
        if (allowChangePage) {
            ECSBChangePageDragState *cpState = [[ECSBChangePageDragState alloc] initWithDragCapture:self
                                                                                              pager:_pager
                                                                                               page:currentPage
                                                                                              group:nil
                                                                                               item:_item
                                                                                          rootLayer:_rootLayer];
            [cpState setValue:pageDelta];
            changePageState = cpState;
            newState = cpState;
        }
    }

    unsigned long long currentItemIndex = [gridLayer itemIndexForLayer:_itemLayer];
    CGRect gridItemFrame = [_pagerScrollLayer convertRect:itemFrame toLayer:gridLayer];
    unsigned long long hitIndex = [gridLayer itemIndexWithFrame:gridItemFrame
                                            relativeToItemIndex:currentItemIndex
                                                usingHysteresis:NO];
    NSRange lockedRange = [gridLayer lockedRange];
    unsigned long long targetIndex = hitIndex;
    if (lockedRange.location != NSNotFound && hitIndex < NSMaxRange(lockedRange)) {
        targetIndex = NSMaxRange(lockedRange) + 1;
    }

    if (newState != nil) {
        return newState;
    }

    BOOL checkMove = YES;
    if (targetIndex != currentItemIndex) {
        if ([lastState type] == 4) {
            ECSBOpenGroupDragState *openState = (ECSBOpenGroupDragState *)lastState;
            if (targetIndex != [openState targetItemIndex]) {
                if ([[openState targetItem] itemLayer] != nil && ![openState hasTransitioned]) {
                    [openState cancelTransition];
                    [_stateStack removeLastObject];
                    lastState = [_stateStack lastObject];
                    _canStartGroup = 1;
                }
            }
        } else if (_canStartGroup && ![_mainPager groupShown]) {
            ECSBItemLayer *targetLayer = [gridLayer itemLayerForIndex:targetIndex];
            if (targetLayer != nil && ![_itemLayer isGroupItem]) {
                CALayer *targetImageLayer = [targetLayer imageLayer];
                CGPoint itemCenter = CGPointMake(CGRectGetMidX(itemFrame), CGRectGetMidY(itemFrame));
                CGRect targetImageRect = [_pagerScrollLayer convertRect:[targetImageLayer frame]
                                                              fromLayer:targetLayer];
                if (CGRectContainsPoint(targetImageRect, itemCenter) && [_pager supportsGroups]) {
                    ECSBGroup *targetGroup = nil;
                    if ([targetLayer isGroupItem]) {
                        targetGroup = [(ECSBGroupItemLayer *)targetLayer group];
                    }
                    ECSBOpenGroupDragState *openState = [[ECSBOpenGroupDragState alloc] initWithDragCapture:self
                                                                                                      pager:_mainPager
                                                                                                       page:currentPage
                                                                                                      group:targetGroup
                                                                                                       item:_item
                                                                                                  rootLayer:_rootLayer];
                    [openState setItemIndex:currentItemIndex];
                    [openState setTargetItem:[targetLayer item]];
                    [openState setTargetItemIndex:targetIndex];
                    [openState setGroupPage:[_mainPager currentPage]];
                    [openState setFinishedBlock:^(ECSBDragState *state) {
                        [self _switchToPager:[[state group] groupPager]];
                    }];
                    newState = openState;
                    checkMove = NO;
                } else {
                    if ([lastState type] == 4 && ![lastState hasTransitioned]) {
                        [lastState cancelTransition];
                        [_stateStack removeLastObject];
                        lastState = [_stateStack lastObject];
                    }
                    [_mainPager setWillBeOpeningGroup:NO];
                    checkMove = YES;
                }
            }
        }
    }

    if (checkMove && newState == nil) {
        [_mainPager setWillBeOpeningGroup:NO];
        NSRange moveLockedRange = [gridLayer lockedRange];
        CGRect moveGridFrame = [_pagerScrollLayer convertRect:itemFrame toLayer:gridLayer];
        unsigned long long moveIndex = [gridLayer itemIndexWithFrame:moveGridFrame
                                                 relativeToItemIndex:currentItemIndex
                                                     usingHysteresis:YES];
        if (moveLockedRange.location != NSNotFound && moveIndex < NSMaxRange(moveLockedRange)) {
            moveIndex = NSMaxRange(moveLockedRange) + 1;
        }
        if (moveIndex != currentItemIndex) {
            ECSBMoveItemDragState *moveState = [[ECSBMoveItemDragState alloc] initWithDragCapture:self
                                                                                            pager:_pager
                                                                                             page:currentPage
                                                                                            group:[_mainPager shownGroup]
                                                                                             item:_item
                                                                                        rootLayer:_rootLayer];
            [moveState setGroupPage:[_mainPager currentPage]];
            [moveState setItemIndex:moveIndex];
            newState = moveState;
        }
    }

    return newState;
}

- (BOOL)_groupActionInProgress
{
    if ([_mainPager openingGroup]) {
        return YES;
    }
    if ([_mainPager closingGroup]) {
        return YES;
    }
    return [_mainPager removingGroup];
}

- (void)cancelDrag:(BOOL)animateSlideBack
{
    if (_removingFilter) {
        _dragCanceledWhileFiltering = 1;
        return;
    }

    ECSBDragState *lastState = [_stateStack lastObject];
    if (lastState != nil) {
        [lastState cancelDrag:_beginningState animateSlideBack:animateSlideBack];
    }
}

- (void)addGroupToProcess:(id)group
{
    if (_groupsToProcess == nil) {
        _groupsToProcess = [[NSMutableArray alloc] initWithCapacity:0];
    }
    [_groupsToProcess addObject:group];
}

- (BOOL)shouldRemoveGroup:(id)groupItem
{
    unsigned long long count = [_stateStack count];
    if (count == 0) {
        if (_removeWhenClosed) {
            return (_removedGroupItem == groupItem);
        }
        return NO;
    }

    Class closeClass = [ECSBCloseGroupDragState class];
    for (long long i = (long long)count - 1; i >= 0; i--) {
        ECSBDragState *state = _stateStack[(NSUInteger)i];
        if ([state isKindOfClass:closeClass]) {
            ECSBCloseGroupDragState *closeState = (ECSBCloseGroupDragState *)state;
            if ([closeState removeWhenClosed] && [closeState groupItem] == groupItem) {
                return YES;
            }
        }
    }
    return NO;
}

- (BOOL)leftMouseDown:(id)event in:(id)layer
{
    _dragStarted = 0;
    [[_beginningState pager] setSelectedItem:nil];

    CGPoint globalLoc = [(ECEvent *)event location];
    ECSBGridLayer *gridLayer = (ECSBGridLayer *)[[_beginningState page] layer];
    unsigned long long itemIndex = [gridLayer itemIndexForLayer:_itemLayer];
    [_beginningState setItemIndex:itemIndex];

    CGPoint winPt = [[event hitWindow] convertPointFromGlobal:globalLoc];
    CGPoint scrollPt = [_pagerScrollLayer convertPoint:winPt fromLayer:nil];
    [_beginningState setLocation:scrollPt];

    CGRect itemFrame = [_itemLayer frame];
    CGRect convertedFrame = [gridLayer convertRect:itemFrame toLayer:_pagerScrollLayer];
    [_beginningState setFrame:convertedFrame];

    _lastLocation = [_beginningState location];
    _lastTime = [event time];
    _lastGroupIndex = NSNotFound;
    _newGroupIndex = NSNotFound;

    _removingFilter = 0;
    _didDragIntoGroup = 0;
    _canStartGroup = 1;
    _madeNewGroup = 0;
    _shouldCallDragComplete = 1;
    _dragCanceledWhileFiltering = 0;

    return YES;
}

- (BOOL)leftMouseDragged:(id)event in:(id)layer
{
    CGPoint globalLoc = [(ECEvent *)event location];
    ECSBDragState *lastState = [_stateStack lastObject];
    CGPoint winPt = [[event hitWindow] convertPointFromGlobal:globalLoc];
    CGPoint scrollPt = [_pagerScrollLayer convertPoint:winPt fromLayer:nil];

    CGRect beginFrame = [_beginningState frame];
    CGPoint beginLoc = [_beginningState location];
    CGRect itemFrame = CGRectMake(beginFrame.origin.x + (scrollPt.x - beginLoc.x),
                                  beginFrame.origin.y + (scrollPt.y - beginLoc.y),
                                  beginFrame.size.width,
                                  beginFrame.size.height);

    if ([_pager restrictDragsToPager]) {
        CGRect bounds = [_pagerScrollLayer bounds];
        if (itemFrame.origin.y < bounds.origin.y) {
            itemFrame.origin.y = bounds.origin.y;
        } else if (itemFrame.origin.y + itemFrame.size.height > bounds.origin.y + bounds.size.height) {
            itemFrame.origin.y = (bounds.origin.y + bounds.size.height) - itemFrame.size.height;
        }
    }

    if (!_dragStarted && [_mainPager isFiltering]) {
        [self _cancelFiltering];
    }

    ECSBDragState *nextState = nil;
    if (!_dragStarted) {
        [self _beginDragOfItemLayerWithEvent:event itemFrame:itemFrame];
        _dragging = 1;
        _dragStarted = 1;
    } else {
        if (![self _groupActionInProgress] && ![lastState transitioning]) {
            nextState = [self _dragStateForEvent:event itemFrame:itemFrame];
        }
        [self _dragItemLayerWithEvent:event itemFrame:itemFrame];
    }

    if (![self _groupActionInProgress] && ![lastState transitioning]) {
        void (^applyStateBlock)(void) = ^{
            if (nextState == nil) {
                return;
            }
            if ([nextState isSimilarToState:lastState]) {
                [nextState cancelTransition];
                [self->_stateStack removeLastObject];
                [self->_stateStack addObject:nextState];
            } else if (nextState != lastState) {
                BOOL hadTransitioned = [lastState hasTransitioned];
                [lastState endTransition];
                if (!hadTransitioned) {
                    [self->_stateStack removeLastObject];
                }
                [self->_stateStack addObject:nextState];
            }
            [nextState beginTransition];
        };

        double dx = scrollPt.x - _lastLocation.x;
        double dy = scrollPt.y - _lastLocation.y;
        double dist = sqrt(dx * dx + dy * dy);
        unsigned long long dt = [event time] - _lastTime;
        double velocity = (dt != 0) ? ((dist / (double)dt) * 10000000.0) : 0.0;

        if (velocity >= 0.75) {
            if (_velocityTimer != nil) {
                dispatch_source_cancel(_velocityTimer);
            }
            _velocityTimer = nil;

            BOOL shiftDown = [ECModalEventController shiftKeyDown];
            dispatch_source_t timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
            dispatch_source_set_event_handler(timer, ^{
                if (self->_velocityTimer != nil) {
                    dispatch_source_cancel(self->_velocityTimer);
                }
                self->_velocityTimer = nil;
                applyStateBlock();
            });
            int64_t delta = shiftDown ? 750000000LL : 150000000LL;
            dispatch_time_t start = dispatch_time(DISPATCH_TIME_NOW, delta);
            dispatch_source_set_timer(timer, start, DISPATCH_TIME_FOREVER, 0);
            dispatch_resume(timer);
            _velocityTimer = timer;
        } else {
            if (_velocityTimer != nil) {
                dispatch_source_cancel(_velocityTimer);
            }
            _velocityTimer = nil;
            applyStateBlock();
        }
    }

    _lastLocation = scrollPt;
    _lastTime = [event time];
    return YES;
}

- (BOOL)leftMouseUp:(id)event in:(id)layer
{
    if (_velocityTimer != nil) {
        dispatch_source_cancel(_velocityTimer);
    }
    _velocityTimer = nil;

    _dragging = 0;

    ECSBDragState *lastState = [_stateStack lastObject];
    if (_dragStarted) {
        if (lastState == _beginningState && !_externalDrag) {
            [self cancelDrag:YES];
        } else if (lastState != nil) {
            [self _endDragOfItemLayerWithEvent:event];
        }
    }

    [_pager removeEmptyPages];
    _stateStack = nil;
    _beginningState = nil;

    return YES;
}

- (id)itemLayer
{
    return _itemLayer;
}

- (BOOL)dragging
{
    return _dragging != 0;
}

- (BOOL)dragCanceled
{
    return _dragCanceled != 0;
}

- (BOOL)fromInLockedRange
{
    return _fromInLockedRange != 0;
}

- (id)modalEventHandler
{
    return _modalEventHandler;
}

- (id)eventHandler
{
    return _eventHandler;
}

- (id)pager
{
    return _pager;
}

- (id)mainPager
{
    return _mainPager;
}

- (unsigned long long)lastGroupIndex
{
    return _lastGroupIndex;
}

- (void)setLastGroupIndex:(unsigned long long)lastGroupIndex
{
    _lastGroupIndex = lastGroupIndex;
}

- (unsigned long long)newGroupIndex
{
    return _newGroupIndex;
}

- (void)setNewGroupIndex:(unsigned long long)newGroupIndex
{
    _newGroupIndex = newGroupIndex;
}

- (id)minimizedItemLayer
{
    return _minimizedItemLayer;
}

- (void)setMinimizedItemLayer:(id)minimizedItemLayer
{
    _minimizedItemLayer = minimizedItemLayer;
}

- (id)removedGroupItem
{
    return _removedGroupItem;
}

- (void)setRemovedGroupItem:(id)removedGroupItem
{
    _removedGroupItem = removedGroupItem;
}

- (BOOL)removeWhenClosed
{
    return _removeWhenClosed != 0;
}

- (void)setRemoveWhenClosed:(BOOL)removeWhenClosed
{
    _removeWhenClosed = removeWhenClosed ? 1 : 0;
}

- (id)lastItemInGroup
{
    return _lastItemInGroup;
}

- (void)setLastItemInGroup:(id)lastItemInGroup
{
    _lastItemInGroup = lastItemInGroup;
}

- (BOOL)madeNewGroup
{
    return _madeNewGroup != 0;
}

- (void)setMadeNewGroup:(BOOL)madeNewGroup
{
    _madeNewGroup = madeNewGroup ? 1 : 0;
}

- (BOOL)shouldCallDragComplete
{
    return _shouldCallDragComplete != 0;
}

- (void)setShouldCallDragComplete:(BOOL)shouldCallDragComplete
{
    _shouldCallDragComplete = shouldCallDragComplete ? 1 : 0;
}

@end
