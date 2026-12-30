/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation ECSBChangePageDragState

- (long long)type
{
    return 2;
}

- (BOOL)isSimilarToState:(id)otherState
{
    if (![super isSimilarToState:otherState]) {
        return NO;
    }
    ECSBChangePageDragState *other = (ECSBChangePageDragState *)otherState;
    return (_fromPage == [other fromPage]);
}

- (void)beginTransition
{
    ECSBPager *pager = _pager;
    ECSBPage *page = _page;
    ECSBItem *item = _item;
    ECSBItemLayer *itemLayer = [item itemLayer];

    _fromPage = page;
    BOOL layoutRTL = [pager layoutRTL];
    unsigned long long fromIndex = [_fromPage index];
    unsigned long long targetIndex = fromIndex;
    unsigned long long pageCount = [[pager pages] count];
    unsigned long long itemCount = [[[page item] items] count];
    BOOL initialAddPage = NO;

    BOOL goingForward = layoutRTL ? (_value < 0) : (_value > 0);
    BOOL goingBackward = layoutRTL ? (_value > 0) : (_value < 0);
    if (goingBackward) {
        if ([pager currentPageIndex] != 0) {
            targetIndex = fromIndex - 1;
        }
    } else if (goingForward) {
        if ([pager currentPageIndex] + 1 < pageCount) {
            targetIndex = fromIndex + 1;
        } else if (itemCount > 1) {
            targetIndex = fromIndex + 1;
            initialAddPage = YES;
        }
    }

    if (targetIndex != [pager currentPageIndex]) {
        void (^changePageBlock)(unsigned long long, BOOL) = ^(unsigned long long nextPageIndex, BOOL addNewPage) {
            [self setTransitioning:YES];
            if (addNewPage) {
                [[pager pagerSource] addPageForPager:pager];
                BOOL disabled = ECDisableActionsBegin();
                [[pager layer] layout];
                ECDisableActionsEnd(disabled);
            }

            ECSBPage *oldPage = [self page];
            ECSBGridLayer *oldGridLayer = (ECSBGridLayer *)[oldPage layer];

            [pager setCurrentPageIndex:nextPageIndex];
            [self setPage:[pager currentPage]];
            [[self page] setDeleting:[pager deleting]];

            [oldPage removeItem:item];
            [[self page] addItem:item];

            [oldGridLayer removeItemLayer:itemLayer];
            [oldGridLayer layout];

            ECSBGridLayer *newGridLayer = (ECSBGridLayer *)[[self page] layer];
            BOOL disabled = ECDisableActionsBegin();
            [newGridLayer addItemLayer:itemLayer];
            ECDisableActionsEnd(disabled);
            [newGridLayer layout];

            ECSBPage *curSelfPage = [self page];
            [itemLayer setEventDelegate:curSelfPage];
            self->_itemIndex = [[[curSelfPage item] items] indexOfObject:item];

            [self setTransitioning:NO];
            [self setHasTransitioned:YES];
        };

        __block BOOL firstFire = YES;
        if (_timer != nil) {
            dispatch_source_cancel(_timer);
        }
        _timer = nil;

        BOOL shiftDownFirst = [ECModalEventController shiftKeyDown];
        BOOL shiftDownRepeat = [ECModalEventController shiftKeyDown];
        uint64_t interval = shiftDownRepeat ? 3750000000ULL : 750000000ULL;
        int64_t delta = shiftDownFirst ? 3500000000LL : 700000000LL;

        dispatch_source_t timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
        dispatch_source_set_event_handler(timer, ^{
            if (firstFire) {
                changePageBlock(targetIndex, initialAddPage);
                firstFire = NO;
                return;
            }

            unsigned long long curIdx = [pager currentPageIndex];
            unsigned long long nextIdx = curIdx;
            BOOL addPage = NO;
            long long val = self->_value;

            if (layoutRTL) {
                if (val >= 0) {
                    if (val != 0) {
                        nextIdx = ([pager currentPageIndex] == 0) ? curIdx : (curIdx - 1);
                    }
                    addPage = NO;
                } else {
                    unsigned long long pCount = [[pager pages] count];
                    if ([pager currentPageIndex] < pCount - 1) {
                        nextIdx = curIdx + 1;
                        addPage = NO;
                    } else {
                        ECSBPage *edgePage = [self page];
                        unsigned long long edgeItemCount = [[[edgePage item] items] count];
                        addPage = (edgeItemCount > 1);
                        nextIdx = curIdx + (addPage ? 1 : 0);
                    }
                }
            } else {
                if (val < 0) {
                    if ([pager currentPageIndex] != 0) {
                        nextIdx = curIdx - 1;
                        addPage = NO;
                    } else if (self->_value > 0) {
                        unsigned long long pCount = [[pager pages] count];
                        if ([pager currentPageIndex] < pCount - 1) {
                            nextIdx = curIdx + 1;
                            addPage = NO;
                        } else {
                            ECSBPage *edgePage = [self page];
                        unsigned long long edgeItemCount = [[[edgePage item] items] count];
                            addPage = (edgeItemCount > 1);
                            nextIdx = curIdx + (addPage ? 1 : 0);
                        }
                    } else {
                        addPage = NO;
                    }
                } else if (val > 0) {
                    unsigned long long pCount = [[pager pages] count];
                    if ([pager currentPageIndex] < pCount - 1) {
                        nextIdx = curIdx + 1;
                        addPage = NO;
                    } else {
                        ECSBPage *edgePage = [self page];
                        unsigned long long edgeItemCount = [[[edgePage item] items] count];
                        addPage = (edgeItemCount > 1);
                        nextIdx = curIdx + (addPage ? 1 : 0);
                    }
                } else {
                    addPage = NO;
                }
            }

            if (nextIdx != [pager currentPageIndex]) {
                changePageBlock(nextIdx, addPage);
            }
        });

        dispatch_time_t start = dispatch_time(DISPATCH_TIME_NOW, delta);
        dispatch_source_set_timer(timer, start, interval, 0);
        dispatch_resume(timer);
        _timer = timer;
    }
}

- (void)endTransition
{
    [super endTransition];
}

- (id)description
{
    return [NSString stringWithFormat:@"%@, _fromPage = %@, _value = %ld",
            [super description],
            _fromPage,
            (long)_value];
}

- (id)fromPage
{
    return _fromPage;
}

- (void)setFromPage:(id)fromPage
{
    _fromPage = fromPage;
}

- (long long)value
{
    return _value;
}

- (void)setValue:(long long)value
{
    _value = value;
}

@end
