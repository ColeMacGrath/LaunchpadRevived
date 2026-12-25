/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation ECSBDragState

- (id)initWithDragCapture:(id)dragCapture
                    pager:(id)pager
                     page:(id)page
                    group:(id)group
                     item:(id)item
                rootLayer:(id)rootLayer
{
    self = [super init];
    if (self != nil) {
        _dragCapture = dragCapture;
        _pager = pager;
        _page = page;
        _group = group;
        _item = item;
        _rootLayer = rootLayer;
        _itemIndex = NSNotFound;
        _hasTransitioned = 0;
        _transitioning = 0;
    }
    return self;
}

- (void)dealloc
{
    if (_timer != nil) {
        dispatch_source_cancel(_timer);
    }
}

- (long long)type
{
    return 0;
}

- (BOOL)isSimilarToState:(id)otherState
{
    ECSBDragState *other = (ECSBDragState *)otherState;
    if ([self type] != [other type]) {
        return NO;
    }
    if (_pager != [other pager]) {
        return NO;
    }
    if (_page != [other page]) {
        return NO;
    }
    if (_group != [other group]) {
        return NO;
    }
    return (_item == [other item]);
}

- (void)beginTransition
{
}

- (void)endTransition
{
    [self cancelTimer];
}

- (void)cancelTransition
{
    [self cancelTimer];
}

- (void)transitionFinished
{
    if (_finishedBlock != nil) {
        void (^block)(ECSBDragState *) = _finishedBlock;
        block(self);
    }
}

- (void)updateDataSource:(id)beginningState
{
}

- (void)endDrag:(id)beginningState withEvent:(id)event
{
    [self cancelTimer];
}

- (void)cancelDrag:(id)beginningState animateSlideBack:(BOOL)animateSlideBack
{
}

- (void)cancelTimer
{
    if (_timer != nil) {
        dispatch_source_cancel(_timer);
    }
    _timer = nil;
}

- (id)description
{
    return [NSString stringWithFormat:@"%@: type = %ld, _pager = %@, _page = %@, _group = %@, _item = %@, _itemIndex = %lu, _transitioning = %d, _hasTransitioned = %d, _timer = %@",
            NSStringFromClass([self class]),
            (long)[self type],
            _pager,
            _page,
            _group,
            _item,
            (unsigned long)_itemIndex,
            (int)_transitioning,
            (int)_hasTransitioned,
            _timer];
}

- (id)dragCapture
{
    return _dragCapture;
}

- (void)setDragCapture:(id)dragCapture
{
    _dragCapture = dragCapture;
}

- (id)pager
{
    return _pager;
}

- (void)setPager:(id)pager
{
    _pager = pager;
}

- (id)page
{
    return _page;
}

- (void)setPage:(id)page
{
    _page = page;
}

- (id)groupPage
{
    return _groupPage;
}

- (void)setGroupPage:(id)groupPage
{
    _groupPage = groupPage;
}

- (id)group
{
    return _group;
}

- (void)setGroup:(id)group
{
    _group = group;
}

- (id)item
{
    return _item;
}

- (void)setItem:(id)item
{
    _item = item;
}

- (id)rootLayer
{
    return _rootLayer;
}

- (void)setRootLayer:(id)rootLayer
{
    _rootLayer = rootLayer;
}

- (unsigned long long)itemIndex
{
    return _itemIndex;
}

- (void)setItemIndex:(unsigned long long)itemIndex
{
    _itemIndex = itemIndex;
}

- (BOOL)hasTransitioned
{
    return _hasTransitioned != 0;
}

- (void)setHasTransitioned:(BOOL)hasTransitioned
{
    _hasTransitioned = hasTransitioned ? 1 : 0;
}

- (BOOL)transitioning
{
    return _transitioning != 0;
}

- (void)setTransitioning:(BOOL)transitioning
{
    _transitioning = transitioning ? 1 : 0;
}

- (id)timer
{
    return _timer;
}

- (id)finishedBlock
{
    return _finishedBlock;
}

- (void)setFinishedBlock:(id)finishedBlock
{
    _finishedBlock = [finishedBlock copy];
}

@end
