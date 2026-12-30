/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation ECSBCloseGroupDragState

- (long long)type
{
    return 5;
}

- (void)beginTransition
{
    ECSBPager *pager = _pager;
    ECSBPage *page = _page;
    ECSBGroup *group = _group;
    ECSBGroupPager *groupPager = [group groupPager];
    ECSBPage *groupCurrentPage = [groupPager currentPage];
    ECSBItem *item = _item;
    ECSBItemLayer *itemLayer = [item itemLayer];

    _groupItem = [group item];

    if (_removeWhenClosed) {
        [pager setRemovingGroup:YES];
    }

    _transitioning = 1;

    ECSBGridLayer *groupGridLayer = [groupCurrentPage gridLayer];
    ECSBGridLayer *pageGridLayer = [page gridLayer];
    ECSBGroupItemLayer *groupItemLayer = [group itemLayer];
    unsigned long long groupItemIndex = [pageGridLayer itemIndexForLayer:groupItemLayer];
    ECSBGroupItem *groupItemOnPage = [page itemAtIndex:groupItemIndex];

    ECSBItemLayer *lastItemLayer = nil;
    ECSBItem *lastItem = nil;
    if (groupItemIndex != NSNotFound && _removeWhenClosed) {
        if ([groupItemOnPage numberOfItems] != 0) {
            ECSBPageItem *firstPageItem = [groupItemOnPage itemAtIndex:0];
            if ([firstPageItem numberOfItems] > 1) {
                unsigned long long draggedIdx = [groupGridLayer itemIndexForLayer:itemLayer];
                unsigned long long otherIdx = (draggedIdx == 0) ? 1 : 0;
                lastItemLayer = [groupGridLayer itemLayerForIndex:otherIdx];
                lastItem = [firstPageItem itemAtIndex:otherIdx];
            }
        }
    }

    [groupCurrentPage removeItem:item];

    if (!_removeWhenClosed) {
        [group layerSourceInvalidated:group];
        BOOL disabled = ECDisableActionsBegin();
        if (groupItemIndex != NSNotFound) {
            [pageGridLayer layerSourceInvalidated:page forRange:NSMakeRange(groupItemIndex, 1)];
        }
        ECDisableActionsEnd(disabled);
    }

    BOOL disabled = ECDisableActionsBegin();
    [groupGridLayer removeItemLayer:itemLayer];
    ECDisableActionsEnd(disabled);

    if (_removeWhenClosed) {
        ECImageGridLayer *miniGridLayer = [groupItemLayer miniGridLayer];
        CALayer *miniItemLayer = [miniGridLayer itemLayerAtIndex:0];
        CGRect miniFrame = [miniItemLayer frame];
        CGRect groupFrame = [groupItemLayer frame];
        CGPoint groupPosition = [groupItemLayer position];
        double scale = (groupFrame.size.width != 0.0) ? (miniFrame.size.width / groupFrame.size.width) : 0.0;

        [_dragCapture setRemovedGroupItem:groupItemOnPage];
        [_dragCapture setRemoveWhenClosed:_removeWhenClosed];

        [pager addGroupClosedBlock:^(ECSBGroup *closedGroup, ECSBPager *closedPager) {
            if (groupItemIndex != NSNotFound && groupItemOnPage != nil) {
                BOOL d = ECDisableActionsBegin();
                [[groupItemLayer labelLayer] setOpacity:0.0f];

                if (lastItem == nil) {
                    [self->_dragCapture setLastItemInGroup:nil];
                    unsigned long long idx = [pageGridLayer itemIndexForLayer:groupItemLayer];
                    [self->_dragCapture setLastGroupIndex:idx];
                } else {
                    [self->_dragCapture setLastItemInGroup:lastItem];
                    [self->_dragCapture setLastGroupIndex:groupItemIndex];

                    NSMutableArray *closedItems = [[closedGroup item] items];
                    if (closedItems != nil && [closedItems count] != 0) {
                        [closedItems removeObject:lastItem];
                        [groupGridLayer removeItemLayer:lastItemLayer];
                    }
                    [lastItemLayer removeFromSuperlayer];
                    [page insertItem:lastItem atIndex:groupItemIndex];
                    [pageGridLayer insertItemLayer:lastItemLayer atIndex:groupItemIndex];
                    [lastItemLayer setEventDelegate:page];

                    CGPoint miniPos = [[miniItemLayer superlayer] convertPoint:[miniItemLayer position]
                                                                       toLayer:[lastItemLayer superlayer]];
                    miniPos.x += 1.0;
                    miniPos.y -= 1.0;
                    [lastItemLayer setTransform:CATransform3DMakeScale(scale, scale, 1.0)];
                    [lastItemLayer setPosition:miniPos];
                }

                [page removeItem:groupItemOnPage];
                [pageGridLayer removeItemLayer:groupItemLayer];
                ECDisableActionsEnd(d);
                [CATransaction flush];

                if (lastItem != nil) {
                    if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
                        [CATransaction setAnimationDuration:5.0];
                    }
                    [lastItemLayer setTransform:CATransform3DIdentity];
                    [lastItemLayer setPosition:groupPosition];
                    [[lastItemLayer labelLayer] setOpacity:1.0f];
                    if ([closedPager deleting]) {
                        [lastItemLayer setJittering:YES];
                        [lastItemLayer setCloseboxVisible:YES];
                    }
                }

                [CATransaction begin];
                [CATransaction setCompletionBlock:^{
                    BOOL d2 = ECDisableActionsBegin();
                    [groupItemLayer removeFromSuperlayer];
                    ECDisableActionsEnd(d2);
                }];
                if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
                    [CATransaction setAnimationDuration:5.0];
                }
                [groupItemLayer setOpacity:0.0f];
                [groupItemLayer setTransform:CATransform3DMakeScale(0.1, 0.1, 1.0)];
                [pageGridLayer layerSourceInvalidated:page];
                [CATransaction commit];
            }

            [self->_pager setRemovingGroup:NO];
        }];
    } else {
        [_dragCapture addGroupToProcess:group];
    }

    BOOL deleting = [groupPager deleting];
    [pager setGroupShown:NO];
    [pager setEditing:YES];
    [pager setDeleting:deleting];

    unsigned long long numItems = [pageGridLayer numberOfItems];
    long long rows = [pageGridLayer rows];
    long long cols = [pageGridLayer columns];
    if (numItems < (unsigned long long)(rows * cols)) {
        BOOL d = ECDisableActionsBegin();
        [page addItem:item];
        [pageGridLayer addItemLayer:itemLayer];
        ECDisableActionsEnd(d);
        [self setItemIndex:[[page item] indexOfItem:item]];
    } else {
        unsigned long long insertIdx = (unsigned long long)(rows * cols) - 1;
        BOOL d = ECDisableActionsBegin();
        [page insertItem:item atIndex:insertIdx];
        [pageGridLayer insertItemLayer:itemLayer atIndex:insertIdx];
        ECDisableActionsEnd(d);
        [self setItemIndex:insertIdx];
    }

    [itemLayer setEventDelegate:page];

    if (_removeWhenClosed) {
        _group = nil;
    } else {
        [pageGridLayer layerSourceInvalidated:page];
    }

    [self setTransitioning:NO];
    [self setHasTransitioned:YES];
    [self transitionFinished];
}

- (void)endTransition
{
    [super endTransition];
}

- (BOOL)removeWhenClosed
{
    return _removeWhenClosed;
}

- (void)setRemoveWhenClosed:(BOOL)removeWhenClosed
{
    _removeWhenClosed = removeWhenClosed;
}

- (id)groupItem
{
    return _groupItem;
}

@end
