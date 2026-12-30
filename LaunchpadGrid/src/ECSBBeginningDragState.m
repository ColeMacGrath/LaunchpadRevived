/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@interface NSObject (ECSBBeginningDragStateHandlerMethods)
- (void)endDragOfItem:(id)item withEvent:(id)event andLayer:(id)layer;
- (void)cancelDragOfItem:(id)item andLayer:(id)layer;
@end

@implementation ECSBBeginningDragState

- (id)initWithDragCapture:(id)dragCapture
                    pager:(id)pager
                     page:(id)page
                    group:(id)group
                     item:(id)item
                rootLayer:(id)rootLayer
{
    self = [super initWithDragCapture:dragCapture
                                pager:pager
                                 page:page
                                group:group
                                 item:item
                            rootLayer:rootLayer];
    if (self != nil) {
        _hasTransitioned = 1;
    }
    return self;
}

- (long long)type
{
    return 1;
}

- (void)_restoreItemLayer:(id)itemLayer
              toGridLayer:(id)gridLayer
              layerSource:(id)layerSource
         animateSlideBack:(BOOL)animateSlideBack
{
    ECSBPager *pager = _pager;
    CALayer *rootLayer = _rootLayer;
    id handler = [pager handler];

    [CATransaction begin];
    [CATransaction setCompletionBlock:^{
        BOOL disabled = ECDisableActionsBegin();
        CGRect layerFrame = [itemLayer frame];
        CALayer *itemsLayer = [gridLayer itemsLayer];
        CGRect convertedFrame = [itemsLayer convertRect:layerFrame fromLayer:rootLayer];
        [itemLayer setFrame:convertedFrame];
        [[gridLayer itemsLayer] addSublayer:itemLayer];
        [itemLayer setDisableLayout:NO];
        if ([handler respondsToSelector:@selector(endDragOfItem:withEvent:andLayer:)]) {
            [handler endDragOfItem:[[(ECSBItemLayer *)itemLayer item] clientItem] withEvent:nil andLayer:itemLayer];
        }
        ECDisableActionsEnd(disabled);
        if ([pager deleting]) {
            [itemLayer setJittering:YES];
        }
    }];

    [itemLayer setMagnified:NO];
    [itemLayer setDisableLayout:NO];
    [itemLayer setDarkened:NO];
    if (!animateSlideBack) {
        [itemLayer setDisableLayout:YES];
    }

    if (layerSource == nil) {
        [gridLayer layout];
    } else {
        [gridLayer layerSourceInvalidated:layerSource];
    }

    unsigned long long idx = [gridLayer itemIndexForLayer:itemLayer];
    CGRect targetFrame = [gridLayer frameForItemIndex:idx];
    if (!animateSlideBack) {
        BOOL disabled = ECDisableActionsBegin();
        CALayer *itemsLayer = [gridLayer itemsLayer];
        CGRect converted = [rootLayer convertRect:targetFrame fromLayer:itemsLayer];
        [itemLayer setFrame:converted];
        ECDisableActionsEnd(disabled);
    } else {
        CALayer *itemsLayer = [gridLayer itemsLayer];
        CGRect converted = [rootLayer convertRect:targetFrame fromLayer:itemsLayer];
        [itemLayer setFrame:converted];
    }

    [CATransaction commit];
}

- (void)cancelDrag:(id)beginningState animateSlideBack:(BOOL)animateSlideBack
{
    ECSBDragState *beginState = (ECSBDragState *)beginningState;
    ECSBPage *page = [beginState page];
    ECSBItem *item = [beginState item];
    ECSBItemLayer *itemLayer = [item itemLayer];
    if (itemLayer == nil) {
        NSLog(@"There was no item layer during the cancel of a drag.");
    } else {
        unsigned long long itemIndex = [beginningState itemIndex];
        ECSBGridLayer *gridLayer = (ECSBGridLayer *)[page layer];
        ECSBPager *mainPager = [_dragCapture mainPager];
        id handler = [mainPager handler];

        BOOL disabled = ECDisableActionsBegin();
        [page moveItem:item toIndex:itemIndex];
        [gridLayer moveItemLayer:itemLayer toIndex:itemIndex];
        ECDisableActionsEnd(disabled);

        [self _restoreItemLayer:itemLayer
                    toGridLayer:gridLayer
                    layerSource:page
               animateSlideBack:animateSlideBack];

        if (animateSlideBack) {
            if ([handler respondsToSelector:@selector(cancelDragOfItem:andLayer:)]) {
                [handler cancelDragOfItem:[item clientItem] andLayer:itemLayer];
            }
        }
    }
}

- (id)description
{
    return [NSString stringWithFormat:@"%@, location = (%f, %f), frame = (%f, %f - %f, %f)",
            [super description],
            _location.x,
            _location.y,
            _frame.origin.x,
            _frame.origin.y,
            _frame.size.width,
            _frame.size.height];
}

- (CGPoint)location
{
    return _location;
}

- (void)setLocation:(CGPoint)location
{
    _location = location;
}

- (CGRect)frame
{
    return _frame;
}

- (void)setFrame:(CGRect)frame
{
    _frame = frame;
}

@end
