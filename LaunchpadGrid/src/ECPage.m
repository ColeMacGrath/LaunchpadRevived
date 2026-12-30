/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation ECPage

- (id)initWithPager:(id)pager andLayer:(id)layer forIndex:(unsigned long long)index withItems:(id)items {
    self = [super init];
    if (self) {
        _pager = pager;
        _index = index;
        _items = items;
        _layer = layer;
    }
    return self;
}

- (void)dealloc {
    BOOL changed = ECDisableActionsBegin();
    [_layer removeFromSuperlayer];
    ECDisableActionsEnd(changed);
}

- (unsigned long long)numberOfItems {
    return [_items count];
}

- (id)onIndicatorImage {
    return nil;
}

- (id)offIndicatorImage {
    return nil;
}

- (id)itemAtIndex:(unsigned long long)index {
    if (_items && index < [_items count]) {
        return _items[index];
    }
    return nil;
}

- (id)pager {
    return _pager;
}

- (unsigned long long)index {
    return _index;
}

- (void)setIndex:(unsigned long long)index {
    _index = index;
}

- (id)items {
    return _items;
}

- (void)setItems:(id)items {
    _items = items;
}

- (id)layer {
    return _layer;
}

- (void)setLayer:(id)layer {
    _layer = layer;
}

@end
