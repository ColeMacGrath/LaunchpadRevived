/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation ECPager

- (id)initWithPagerSource:(id)pagerSource layoutRTL:(BOOL)layoutRTL {
    self = [super init];
    if (self) {
        _pagerSource = pagerSource;
        _layoutRTL = layoutRTL;
        _layer = [[[self pagerLayerClass] alloc] initWithPager:self layoutRTL:layoutRTL];
        _pages = [[NSMutableArray alloc] initWithCapacity:0];
        _disableScrolling = NO;
    }
    return self;
}

- (unsigned long long)currentPageIndex {
    return [_layer currentPageIndex];
}

- (void)setCurrentPageIndex:(unsigned long long)index {
    [_layer setCurrentPageIndex:index];
}

- (double)leftPageMargin {
    return [_layer leftMargin];
}

- (void)setLeftPageMargin:(double)margin {
    [_layer setLeftMargin:margin];
}

- (double)rightPageMargin {
    return [_layer rightMargin];
}

- (void)setRightPageMargin:(double)margin {
    [_layer setRightMargin:margin];
}

- (double)topPageMargin {
    return [_layer topMargin];
}

- (void)setTopPageMargin:(double)margin {
    [_layer setTopMargin:margin];
}

- (double)bottomPageMargin {
    return [_layer bottomMargin];
}

- (void)setBottomPageMargin:(double)margin {
    [_layer setBottomMargin:margin];
}

- (Class)pagerLayerClass {
    return [ECPagerLayer class];
}

- (long long)pagerControlVisibility {
    return [_layer pagerControlVisibility];
}

- (void)setPagerControlVisibility:(long long)visibility {
    [_layer setPagerControlVisibility:visibility];
}

- (void)setLayoutRTL:(BOOL)layoutRTL {
    if (_layoutRTL == layoutRTL) {
        return;
    }
    _layoutRTL = layoutRTL;
    [_layer setLayoutRTL:layoutRTL];
}

- (void)layout {
    [_layer layout];
}

- (void)invalidate {
    BOOL changed = ECDisableActionsBegin();
    for (ECPage *page in _pages) {
        [[page layer] removeFromSuperlayer];
        [page setLayer:nil];
    }
    ECDisableActionsEnd(changed);
    [_pages removeAllObjects];
    [_layer invalidate];
}

- (void)willChangeToPageIndex:(unsigned long long)index {
}

- (void)didChangeToPageIndex:(unsigned long long)index {
}

- (BOOL)leftMouseDragged:(id)event in:(id)layer {
    return NO;
}

- (BOOL)navigate:(long long)direction withEvent:(id)event {
    id source = _pagerSource;
    unsigned long long numPages = [source numberOfPagesForPager:self];
    unsigned long long cur = [self currentPageIndex];
    long long delta = 0;
    if (direction == 3) {
        if (numPages == 0 || cur >= numPages - 1) {
            return NO;
        }
        delta = 1;
    } else if (direction == 2) {
        if (cur == 0) {
            return NO;
        }
        delta = -1;
    } else {
        return NO;
    }
    [self setCurrentPageIndex:(unsigned long long)((long long)[self currentPageIndex] + delta)];
    return YES;
}

- (id)layer {
    return _layer;
}

- (id)pagerSource {
    return _pagerSource;
}

- (void)setPagerSource:(id)pagerSource {
    _pagerSource = pagerSource;
}

- (id)pages {
    return _pages;
}

- (BOOL)disableScrolling {
    return _disableScrolling;
}

- (void)setDisableScrolling:(BOOL)disableScrolling {
    _disableScrolling = disableScrolling;
}

- (BOOL)layoutRTL {
    return _layoutRTL;
}

@end
