/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

static double _ECSBRealTimeStampFromEventRecordTime(unsigned long long eventTime)
{
    return (double)eventTime / 1000000000.0;
}

static BOOL _ECSBLayerIsDescendantOf(CALayer *layer, CALayer *ancestor)
{
    for (CALayer *cur = layer; cur != nil; cur = [cur superlayer]) {
        if (cur == ancestor) {
            return YES;
        }
    }
    return NO;
}

@implementation ECSBEventHandler

- (id)initWithSpringboard:(id)springboard
{
    self = [super init];
    if (self != nil) {
        _springBoard = springboard;
        _allowDeleting = 1;
        _allowDragging = 1;
    }
    return self;
}

- (void)dealloc
{
    [self cancelTimers];
}

- (BOOL)dragging
{
    if (_dragCapture != nil) {
        return [_dragCapture dragging];
    }
    return NO;
}

- (BOOL)leftMouseDown:(id)event inLayer:(id)layer ofPage:(id)page
{
    _didStartDeleting = 0;
    _hideShownGroup = 0;
    _didDrag = 0;
    _dragCanceled = 0;
    _isAnimatingGroup = 0;

    _startLocation = [(ECEvent *)event location];
    _startTime = [event time];

    if (![layer isKindOfClass:[ECSBItemLayer class]]) {
        return NO;
    }

    ECSBPager *mainPager = [_springBoard pager];
    ECSBPager *pagePager = [page pager];
    ECPagerLayer *pagePagerLayer = [pagePager layer];

    __weak ECSBItemLayer *weakItemLayer = (ECSBItemLayer *)layer;

    BOOL animatingGroup = ([mainPager openingGroup] ||
                           [mainPager closingGroup] ||
                           [mainPager removingGroup] ||
                           [mainPager makingGroup]);
    CALayer *hitLayer = [event hitLayer];
    CALayer *imageLayer = [weakItemLayer imageLayer];
    _isAnimatingGroup = animatingGroup ? 1 : 0;

    if (animatingGroup) {
        return (hitLayer == imageLayer);
    }

    BOOL handled = NO;
    if ([mainPager groupShown]) {
        [[ECModalEventController sharedController] addCompletionBlockOnMouseUp:^{
            [weakItemLayer setDarkened:NO];
        }];

        if (hitLayer == imageLayer && weakItemLayer == [mainPager shownGroupItemLayer]) {
            BOOL disabled = ECDisableActionsBegin();
            [weakItemLayer setDarkened:YES];
            ECDisableActionsEnd(disabled);
            _hideShownGroup = 1;
            handled = YES;
        } else {
            ECSBGroup *shownGroup = [mainPager shownGroup];
            ECSBGroupPager *groupPager = [shownGroup groupPager];
            ECSBPage *groupPage = [groupPager currentPage];
            ECSBGridLayer *groupGridLayer = (ECSBGridLayer *)[groupPage layer];
            unsigned long long idx = [groupGridLayer itemIndexForLayer:weakItemLayer];
            if (idx == NSNotFound) {
                _hideShownGroup = 1;
                handled = YES;
            } else if (hitLayer == imageLayer) {
                handled = NO;
            } else {
                handled = [pagePagerLayer leftMouseDown:event];
            }
        }
    }

    if (!handled && hitLayer == imageLayer) {
        [[ECModalEventController sharedController] addCompletionBlockOnMouseUp:^{
            if (self->_dragCapture != nil) {
                [weakItemLayer setMagnified:NO];
                [weakItemLayer setDisableLayout:NO];
                [weakItemLayer setJittering:[pagePager deleting]];
                [weakItemLayer setDarkened:NO];
                self->_dragCapture = nil;
            }
        }];

        BOOL disabled = ECDisableActionsBegin();
        [weakItemLayer setDarkened:YES];
        ECDisableActionsEnd(disabled);

        _didDrag = 0;
        [pagePager setEditing:YES];
        [weakItemLayer setDisableLayout:YES];

        if (_allowDragging) {
            _dragCapture = [[ECSBDragCapture alloc] initWithItemLayer:weakItemLayer
                                                             fromPage:page
                                                    usingEventHandler:self];
            [_dragCapture leftMouseDown:event in:layer];
        }

        if (_allowDeleting) {
            if (_deletingTimer != nil) {
                dispatch_source_cancel(_deletingTimer);
            }
            _deletingTimer = nil;

            BOOL shiftDown = [ECModalEventController shiftKeyDown];
            dispatch_source_t timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
            dispatch_source_set_event_handler(timer, ^{
                if (self->_deletingTimer != nil) {
                    dispatch_source_cancel(self->_deletingTimer);
                }
                self->_deletingTimer = nil;
                [mainPager setDeleting:![mainPager deleting]];
                [weakItemLayer setMagnified:YES];
                [weakItemLayer setDisableLayout:YES];
                [weakItemLayer setJittering:NO];
                self->_didStartDeleting = 1;
            });
            int64_t delta = shiftDown ? 5000000000LL : 1000000000LL;
            dispatch_time_t start = dispatch_time(DISPATCH_TIME_NOW, delta);
            dispatch_source_set_timer(timer, start, DISPATCH_TIME_FOREVER, 0);
            dispatch_resume(timer);
            _deletingTimer = timer;
        }

        handled = [pagePagerLayer leftMouseDown:event];
    }

    return handled;
}

- (BOOL)leftMouseDragged:(id)event inLayer:(id)layer ofPage:(id)page
{
    if (_hideShownGroup || _dragCanceled || _isAnimatingGroup) {
        return NO;
    }

    if (![layer isKindOfClass:[ECSBItemLayer class]]) {
        return NO;
    }

    ECSBPager *mainPager = [_springBoard pager];
    ECSBPager *pagePager = [page pager];
    ECPagerLayer *pagePagerLayer = [pagePager layer];
    ECSBItemLayer *itemLayer = (ECSBItemLayer *)layer;

    CGPoint loc = [(ECEvent *)event location];
    if (fabs(_startLocation.x - loc.x) < 3.0 && fabs(_startLocation.y - loc.y) < 3.0) {
        return NO;
    }

    if (![pagePager editing]) {
        [pagePager setEditing:YES];
        _didStartDeleting = 1;
    }

    CALayer *imageLayer = [itemLayer imageLayer];
    BOOL fallthroughToPager = NO;
    if ([mainPager groupShown]) {
        if ([event hitLayer] == imageLayer && [mainPager shownGroupItemLayer] == itemLayer) {
            fallthroughToPager = YES;
        }
    }

    if (!fallthroughToPager && [event hitLayer] == imageLayer) {
        if (_deletingTimer != nil) {
            dispatch_source_cancel(_deletingTimer);
        }
        _deletingTimer = nil;
        _didDrag = 1;

        if ([pagePager editing]) {
            if (!([mainPager makingGroup] && [mainPager lastNewGroupItemLayer] == itemLayer)) {
                return [_dragCapture leftMouseDragged:event in:itemLayer];
            }
        }
    }

    [itemLayer setDarkened:NO];
    return [pagePagerLayer leftMouseDragged:event];
}

- (BOOL)leftMouseUp:(id)event inLayer:(id)layer ofPage:(id)page
{
    if (_dragCanceled || _isAnimatingGroup) {
        return NO;
    }

    if (![layer isKindOfClass:[ECSBItemLayer class]]) {
        return NO;
    }

    ECSBPager *mainPager = [_springBoard pager];
    __weak ECSBPager *weakPagePager = [page pager];
    ECPagerLayer *pagePagerLayer = [weakPagePager layer];
    __weak ECSBItemLayer *weakItemLayer = (ECSBItemLayer *)layer;

    if (_hideShownGroup) {
        if ([event hitLayer] == [weakItemLayer imageLayer] &&
            weakItemLayer == [mainPager shownGroupItemLayer]) {
            BOOL disabled = ECDisableActionsBegin();
            [weakItemLayer setDarkened:NO];
            ECDisableActionsEnd(disabled);
        }
        BOOL wasEditing = [mainPager editing];
        BOOL wasDeleting = [mainPager deleting];
        [mainPager setGroupShown:NO];
        [[ECModalEventController sharedController] addCompletionBlockOnMouseUp:^{
            [mainPager setEditing:wasEditing];
            [mainPager setDeleting:wasDeleting];
        }];
        return YES;
    }

    if (!_didDrag && [event hitLayer] != [weakItemLayer imageLayer]) {
        if ([_dragCapture fromInLockedRange]) {
            return NO;
        }
        return [pagePagerLayer leftMouseUp:event];
    }

    BOOL disabled = ECDisableActionsBegin();
    [weakItemLayer setDarkened:NO];
    ECDisableActionsEnd(disabled);

    if (_deletingTimer != nil) {
        dispatch_source_cancel(_deletingTimer);
    }
    _deletingTimer = nil;

    if (!_didDrag && [weakItemLayer isGroupItem] && !_didStartDeleting) {
        ECSBGroupItemLayer *groupLayer = (ECSBGroupItemLayer *)weakItemLayer;
        if (![groupLayer groupShown]) {
            [weakItemLayer setDisableLayout:NO];
            BOOL del = [weakPagePager deleting];
            [mainPager setEditing:NO];
            [mainPager setDeleting:NO];
            [mainPager showGroupForItemLayer:groupLayer onPage:page];
            [mainPager setEditing:YES];
            [mainPager setDeleting:del];
            [[ECModalEventController sharedController] addCompletionBlockOnMouseUp:^{
                [weakItemLayer setJittering:NO];
            }];
        }
        return NO;
    }

    if (_didDrag) {
        [weakItemLayer setMagnified:NO];
        [weakItemLayer setDisableLayout:NO];
        return [_dragCapture leftMouseUp:event in:layer];
    }

    if ([weakItemLayer isGroupItem]) {
        ECSBGroupItemLayer *groupLayer = (ECSBGroupItemLayer *)weakItemLayer;
        double t0 = _ECSBRealTimeStampFromEventRecordTime(_startTime);
        double t1 = _ECSBRealTimeStampFromEventRecordTime([event time]);
        if (![groupLayer groupShown] && (t1 - t0) < 1.0) {
            [weakItemLayer setDisableLayout:NO];
            [mainPager showGroupForItemLayer:groupLayer onPage:page];
        }
        return NO;
    }

    if ([mainPager groupShown]) {
        ECSBGridLayer *pageLayer = (ECSBGridLayer *)[page layer];
        unsigned long long idx = [pageLayer itemIndexForLayer:weakItemLayer];
        if (idx != NSNotFound && !_didStartDeleting) {
            id gridActionHandler = [weakPagePager gridActionHandler];
            [gridActionHandler performGridActionAtIndex:idx
                                              withEvent:event
                                                 sender:[mainPager shownGroup]];
        }
        return YES;
    }

    ECSBGridLayer *pageLayer = (ECSBGridLayer *)[page layer];
    unsigned long long idx = [pageLayer itemIndexForLayer:layer];
    if ([weakItemLayer isGroupItem]) {
        ECSBGroupItemLayer *groupLayer = (ECSBGroupItemLayer *)weakItemLayer;
        if ([groupLayer groupShown]) {
            [mainPager hideGroup];
        } else {
            [mainPager showGroupForItemLayer:groupLayer onPage:page];
        }
    } else if (!_didStartDeleting) {
        id gridActionHandler = [weakPagePager gridActionHandler];
        [gridActionHandler performGridActionAtIndex:idx
                                          withEvent:event
                                             sender:page];
    }
    return YES;
}

- (BOOL)dragEntered:(id)event inLayer:(id)layer ofPage:(id)page
{
    ECSBPager *mainPager = [_springBoard pager];
    ECSBPager *pagePager = [page pager];

    if ([layer isKindOfClass:[ECSBGroupItemLayer class]]) {
        ECSBGroupItemLayer *groupItemLayer = (ECSBGroupItemLayer *)layer;
        if ([event hitLayer] != [groupItemLayer imageLayer]) {
            return NO;
        }

        ECSBGroup *shownGroup = [mainPager shownGroup];
        if ([mainPager groupShown] && shownGroup != [groupItemLayer group]) {
            return NO;
        }

        if ([mainPager closingGroup] || [mainPager openingGroup]) {
            return NO;
        }

        if (_springGroupTimer != nil) {
            dispatch_source_cancel(_springGroupTimer);
        }
        _springGroupTimer = nil;

        BOOL shiftDown = [ECModalEventController shiftKeyDown];
        dispatch_source_t timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
        dispatch_source_set_event_handler(timer, ^{
            if (self->_springGroupTimer != nil) {
                dispatch_source_cancel(self->_springGroupTimer);
            }
            self->_springGroupTimer = nil;

            if ([mainPager groupShown]) {
                [mainPager hideGroup];
                return;
            }

            CALayer *imgLayer = [groupItemLayer imageLayer];
            ECImageGridLayer *miniGridLayer = [groupItemLayer miniGridLayer];

            [CATransaction begin];
            [CATransaction setCompletionBlock:^{
                [mainPager showGroupForItemLayer:groupItemLayer onPage:page];
                BOOL d = ECDisableActionsBegin();
                [imgLayer setFilters:nil];
                [miniGridLayer setFilters:nil];
                ECDisableActionsEnd(d);
            }];

            CAFilter *filter = [CAFilter filterWithType:kCAFilterMultiplyColor];
            CGColorRef whiteColor = CGColorCreateGenericGray(1.0, 1.0);
            [filter setValue:(__bridge id)whiteColor forKey:@"inputColor"];
            CGColorRelease(whiteColor);

            NSArray *filters = @[filter];
            BOOL d = ECDisableActionsBegin();
            [imgLayer setFilters:filters];
            [miniGridLayer setFilters:filters];
            ECDisableActionsEnd(d);

            CABasicAnimation *anim = [CABasicAnimation animationWithKeyPath:@"filters.multiplyColor.inputColor"];
            CGColorRef fromColor = CGColorCreateGenericGray(1.0, 1.0);
            [anim setFromValue:(__bridge id)fromColor];
            CGColorRelease(fromColor);

            CGColorRef toColor = CGColorCreateGenericGray(0.4, 1.0);
            [anim setToValue:(__bridge id)toColor];
            CGColorRelease(toColor);

            [anim setRepeatCount:2.0f];
            [anim setAutoreverses:YES];
            [anim setDuration:[ECModalEventController shiftKeyDown] ? 0.55 : 0.11];
            [anim setBeginTime:[imgLayer convertTime:CACurrentMediaTime() fromLayer:nil]];

            [imgLayer addAnimation:anim forKey:@"multiplyColor"];
            [miniGridLayer addAnimation:anim forKey:@"multiplyColor"];
            [CATransaction commit];
        });
        int64_t delta = shiftDown ? 5000000000LL : 1000000000LL;
        dispatch_time_t start = dispatch_time(DISPATCH_TIME_NOW, delta);
        dispatch_source_set_timer(timer, start, DISPATCH_TIME_FOREVER, 0);
        dispatch_resume(timer);
        _springGroupTimer = timer;

        [mainPager setDraggedOverItem:[groupItemLayer item]];
        return YES;
    }

    if (![layer isKindOfClass:[ECSBItemLayer class]]) {
        return NO;
    }

    ECSBItemLayer *itemLayer = (ECSBItemLayer *)layer;
    ECSBGroup *shownGroup = [mainPager shownGroup];
    if (shownGroup != nil) {
        if (![[[shownGroup item] items] containsObject:[itemLayer item]]) {
            return NO;
        }
    }

    if ([event hitLayer] != [itemLayer imageLayer]) {
        return NO;
    }

    [[ECModalEventController sharedController] setLayerForCapture:[itemLayer imageLayer]];

    BOOL inGroup = [[[[itemLayer item] parent] parent] isKindOfClass:[ECSBGroupItem class]];
    ECSBGridLayer *pageLayer = (ECSBGridLayer *)[page layer];
    unsigned long long idx = [pageLayer itemIndexForLayer:itemLayer];
    id gridActionHandler = [pagePager gridActionHandler];

    BOOL accepted = NO;
    if ([gridActionHandler respondsToSelector:@selector(canAcceptDropAtIndex:withEvent:sender:)]) {
        id sender = inGroup ? (id)shownGroup : (id)page;
        if ([gridActionHandler canAcceptDropAtIndex:idx withEvent:event sender:sender]) {
            BOOL disabled = ECDisableActionsBegin();
            [itemLayer setDarkened:YES];
            ECDisableActionsEnd(disabled);
            accepted = YES;
        }
    }

    [mainPager setDraggedOverItem:[itemLayer item]];
    return accepted;
}

- (BOOL)dragMoved:(id)event inLayer:(id)layer ofPage:(id)page
{
    ECSBPager *mainPager = [_springBoard pager];
    ECSBPager *pagePager = [page pager];
    ECSBGroup *shownGroup = [mainPager shownGroup];

    if (shownGroup != nil) {
        CAScrollLayer *scrollLayer = [[mainPager layer] scrollLayer];
        CGPoint globalLoc = [(ECEvent *)event location];
        CGPoint winPt = [[event hitWindow] convertPointFromGlobal:globalLoc];
        CGPoint pt = [scrollLayer convertPoint:winPt fromLayer:nil];

        CALayer *groupLayer = [shownGroup layer];
        CGRect groupFrame = [scrollLayer convertRect:[groupLayer frame] fromLayer:[groupLayer superlayer]];

        if (CGRectContainsPoint(groupFrame, pt)) {
            _didDragIntoGroup = 1;
            if (_closeGroupTimer != nil) {
                dispatch_source_cancel(_closeGroupTimer);
            }
            _closeGroupTimer = nil;
        } else if (_didDragIntoGroup) {
            if (_closeGroupTimer != nil) {
                dispatch_source_cancel(_closeGroupTimer);
            }
            _closeGroupTimer = nil;

            BOOL shiftDown = [ECModalEventController shiftKeyDown];
            dispatch_source_t timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
            dispatch_source_set_event_handler(timer, ^{
                if (self->_closeGroupTimer != nil) {
                    dispatch_source_cancel(self->_closeGroupTimer);
                }
                self->_closeGroupTimer = nil;
                self->_didDragIntoGroup = 0;
                [pagePager hideGroup];
            });
            int64_t delta = shiftDown ? 250000000LL : 50000000LL;
            dispatch_time_t start = dispatch_time(DISPATCH_TIME_NOW, delta);
            dispatch_source_set_timer(timer, start, DISPATCH_TIME_FOREVER, 0);
            dispatch_resume(timer);
            _closeGroupTimer = timer;
        }
    }

    return YES;
}

- (BOOL)dragExited:(id)event inLayer:(id)layer ofPage:(id)page
{
    if (_springGroupTimer != nil) {
        dispatch_source_cancel(_springGroupTimer);
    }
    _springGroupTimer = nil;

    if (_closeGroupTimer != nil) {
        dispatch_source_cancel(_closeGroupTimer);
    }
    _closeGroupTimer = nil;

    ECSBPager *mainPager = [_springBoard pager];
    ECSBPager *pagePager = [page pager];
    ECSBItemLayer *draggedOverLayer = [[pagePager draggedOverItem] itemLayer];

    if (draggedOverLayer != nil && _ECSBLayerIsDescendantOf(layer, draggedOverLayer)) {
        if ([draggedOverLayer item] == [mainPager draggedOverItem] && ![draggedOverLayer isGroupItem]) {
            BOOL disabled = ECDisableActionsBegin();
            [draggedOverLayer setDarkened:NO];
            ECDisableActionsEnd(disabled);
        }
    }

    [mainPager setDraggedOverItem:nil];
    return YES;
}

- (BOOL)dragDropped:(id)event inLayer:(id)layer ofPage:(id)page
{
    if (_springGroupTimer != nil) {
        dispatch_source_cancel(_springGroupTimer);
    }
    _springGroupTimer = nil;

    ECSBPager *mainPager = [_springBoard pager];
    ECSBPager *pagePager = [page pager];

    BOOL dropped = NO;
    if ([layer isKindOfClass:[ECSBItemLayer class]]) {
        ECSBItemLayer *itemLayer = (ECSBItemLayer *)layer;
        ECSBGroup *shownGroup = [mainPager shownGroup];
        BOOL inGroup = [[[[itemLayer item] parent] parent] isKindOfClass:[ECSBGroupItem class]];
        ECSBGridLayer *pageLayer = (ECSBGridLayer *)[page layer];
        unsigned long long idx = [pageLayer itemIndexForLayer:itemLayer];
        id gridActionHandler = [pagePager gridActionHandler];

        if ([gridActionHandler respondsToSelector:@selector(performDropAtIndex:withEvent:sender:)]) {
            id sender = inGroup ? (id)shownGroup : (id)page;
            dropped = [gridActionHandler performDropAtIndex:idx withEvent:event sender:sender];
        }
    }

    [mainPager setDraggedOverItem:nil];
    return dropped;
}

- (BOOL)flagsChanged:(id)event inLayer:(id)layer ofPage:(id)page
{
    ECSBPager *mainPager = [_springBoard pager];
    unsigned long long flags = [event flags];
    [mainPager setDeleting:((flags >> 19) & 1) != 0];
    return YES;
}

- (void)cancelTimers
{
    if (_deletingTimer != nil) {
        dispatch_source_cancel(_deletingTimer);
    }
    if (_springGroupTimer != nil) {
        dispatch_source_cancel(_springGroupTimer);
    }
    if (_closeGroupTimer != nil) {
        dispatch_source_cancel(_closeGroupTimer);
    }
}

- (id)springboard
{
    return _springBoard;
}

- (BOOL)allowDragging
{
    return _allowDragging != 0;
}

- (void)setAllowDragging:(BOOL)allowDragging
{
    _allowDragging = allowDragging ? 1 : 0;
}

- (BOOL)allowDeleting
{
    return _allowDeleting != 0;
}

- (void)setAllowDeleting:(BOOL)allowDeleting
{
    _allowDeleting = allowDeleting ? 1 : 0;
}

- (id)dragCapture
{
    return _dragCapture;
}

- (void)setDragCapture:(id)dragCapture
{
    _dragCapture = dragCapture;
}

@end
