/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation ECSBPage

- (id)initWithPager:(id)pager
           andLayer:(id)layer
           forIndex:(unsigned long long)index
           withItem:(id)item
        scaleFactor:(float)scaleFactor
          layoutRTL:(BOOL)layoutRTL {
    self = [super initWithPager:pager andLayer:layer forIndex:index withItems:nil];
    if (self) {
        _item = item;
        _dragCanceled = NO;
        _recentlyViewed = NO;
        _scaleFactor = scaleFactor;
        _layoutRTL = layoutRTL;
    }
    return self;
}

- (void)dealloc {
    [self cancelTimers];
}

- (void)setEditing:(BOOL)editing {
    if (_editing != editing) {
        _editing = editing;
    }
}

- (void)setDeleting:(BOOL)deleting {
    if (_deleting == deleting) {
        return;
    }
    _deleting = deleting;
    ECSBGridLayer *gridLayer = (ECSBGridLayer *)_layer;
    if (gridLayer) {
        NSUInteger count = [gridLayer numberOfItems];
        for (NSUInteger i = 0; i < count; i++) {
            ECSBItemLayer *itemLayer = [gridLayer itemLayerForIndex:i];
            if (itemLayer) {
                ECSBItem *item = [itemLayer item];
                id val = [item valueForKey:@"deletable" withHandler:_handler andInfo:nil];
                [itemLayer setDeletable:[val boolValue]];
                [itemLayer setJittering:deleting];
                [itemLayer setCloseboxVisible:deleting];
            }
        }
    }
}

- (id)gridLayer {
    return _layer;
}

- (void)setPlaceholderIndex:(unsigned long long)placeholderIndex {
    [(ECSBGridLayer *)_layer setPlaceholderIndex:placeholderIndex];
}

- (unsigned long long)placeholderIndex {
    return [(ECSBGridLayer *)_layer placeholderIndex];
}

- (void)setScaleFactor:(float)scaleFactor {
    if (_scaleFactor == scaleFactor) {
        return;
    }
    _scaleFactor = scaleFactor;
    ECSBGridLayer *gridLayer = (ECSBGridLayer *)_layer;
    if (gridLayer) {
        NSUInteger count = [gridLayer numberOfItems];
        for (NSUInteger i = 0; i < count; i++) {
            ECSBItemLayer *itemLayer = [gridLayer itemLayerForIndex:i];
            if (itemLayer) {
                [itemLayer setScaleFactor:_scaleFactor];
                if ([itemLayer isGroupItem]) {
                    [[(ECSBGroupItemLayer *)itemLayer group] setScaleFactor:_scaleFactor];
                }
            }
            count = [gridLayer numberOfItems];
        }
    }
}

- (void)setLayoutRTL:(BOOL)layoutRTL {
    if (_layoutRTL == layoutRTL) {
        return;
    }
    _layoutRTL = layoutRTL;
    ECSBGridLayer *gridLayer = (ECSBGridLayer *)_layer;
    if (gridLayer) {
        [gridLayer setLayoutRTL:_layoutRTL];
        NSUInteger count = [gridLayer numberOfItems];
        for (NSUInteger i = 0; i < count; i++) {
            ECSBItemLayer *itemLayer = [gridLayer itemLayerForIndex:i];
            if (itemLayer) {
                [itemLayer setLayoutRTL:_layoutRTL];
                if ([itemLayer isGroupItem]) {
                    [[(ECSBGroupItemLayer *)itemLayer group] setLayoutRTL:_layoutRTL];
                }
            }
            count = [gridLayer numberOfItems];
        }
    }
}

- (void)addItem:(id)item {
    [_item addItem:item];
}

- (void)insertItem:(id)item atIndex:(unsigned long long)index {
    [_item insertItem:item atIndex:index];
}

- (void)moveItem:(id)item toIndex:(unsigned long long)index {
    [_item moveItem:item toIndex:index];
}

- (void)removeItem:(id)item {
    [_item removeItem:item];
}

- (void)addItem:(id)item toGroupAtIndex:(unsigned long long)index {
    ECSBGridLayer *gridLayer = (ECSBGridLayer *)_layer;
    ECSBGroupItemLayer *itemLayer = [gridLayer itemLayerForIndex:index];
    ECSBGroup *group = [itemLayer group];
    if (group) {
        [item setItemLayer:nil];
        ECSBGroupItem *groupItem = [group item];
        NSMutableArray *pages = [groupItem items];
        if ([pages count] != 0) {
            ECSBPageItem *lastPage = [pages lastObject];
            NSMutableArray *pageItems = [lastPage items];
            if (pageItems) {
                [pageItems addObject:item];
                [[_item items] removeObject:item];
            }
            [item setParent:lastPage];
        }
    }
}

- (id)addItem:(id)item toItemAtIndex:(unsigned long long)index {
    ECSBPlaceholderGroupItem *groupItem = [ECSBPlaceholderGroupItem new];
    if (groupItem) {
        NSMutableArray *items = [_item items];
        ECSBItem *targetItem = items[index];
        if (targetItem) {
            [targetItem setItemLayer:nil];
            NSString *name = [_handler nameForGroupUsingItem:[targetItem clientItem] withItem:[item clientItem]];
            [groupItem setTitle:name ?: @"Untitled"];
            [items insertObject:groupItem atIndex:index];
            NSMutableArray *groupPages = [groupItem items];
            if (groupPages) {
                ECSBPageItem *pageItem = [ECSBPageItem new];
                [pageItem setParent:groupItem];
                [groupPages addObject:pageItem];
                NSMutableArray *pageItems = [pageItem items];
                if (pageItems) {
                    [pageItems addObject:targetItem];
                    [pageItems addObject:item];
                    [items removeObjectIdenticalTo:targetItem];
                    [items removeObjectIdenticalTo:item];
                }
                [item setParent:pageItem];
                [targetItem setParent:pageItem];
            }
        }
    }
    return groupItem;
}

- (id)convertItemToGroupAtIndex:(unsigned long long)index {
    ECSBPlaceholderGroupItem *groupItem = [ECSBPlaceholderGroupItem new];
    if (groupItem) {
        NSMutableArray *items = [_item items];
        ECSBItem *targetItem = items[index];
        if (targetItem) {
            [targetItem setItemLayer:nil];
            NSString *name = [_handler nameForGroupUsingItem:[targetItem clientItem] withItem:nil];
            [groupItem setTitle:name ?: @"Untitled"];
            [items insertObject:groupItem atIndex:index];
            NSMutableArray *groupPages = [groupItem items];
            if (groupPages) {
                ECSBPageItem *pageItem = [ECSBPageItem new];
                [pageItem setParent:groupItem];
                [groupPages addObject:pageItem];
                [[pageItem items] addObject:targetItem];
                [targetItem setParent:pageItem];
            }
            [items removeObjectIdenticalTo:targetItem];
        }
    }
    return groupItem;
}

- (id)itemAtIndex:(unsigned long long)index {
    NSArray *items = [_item items];
    if (items && index < [items count]) {
        return items[index];
    }
    return nil;
}

- (id)itemForClientItem:(id)clientItem {
    return [_item itemForClientItem:clientItem];
}

- (void)purgeItemContents {
    [(ECSBGridLayer *)_layer purgeItemContents];
}

- (void)reloadItemContents {
    [(ECSBGridLayer *)_layer reloadItemContentsWithDataSource:self];
}

- (void)cancelTimers {
    ECSBPager *pager = (ECSBPager *)_pager;
    [[pager eventHandler] cancelTimers];
}

- (unsigned long long)numberOfItemsForLayer:(id)layer {
    NSArray *items = [_item items];
    return items ? [items count] : 0;
}

- (id)makeLayerForLayer:(id)layer atIndex:(unsigned long long)index {
    NSArray *items = [_item items];
    ECSBItem *item = nil;
    ECSBItemLayer *itemLayer = nil;
    if (index < [items count]) {
        item = items[index];
        NSString *kind = [_handler valueForKey:@"kind" ofItem:[item clientItem] withInfo:nil];
        if ([kind isEqualToString:@"group"]) {
            ECSBGroupItemLayer *groupItemLayer = [[ECSBGroupItemLayer alloc] initWithScaleFactor:_scaleFactor
                                                                                       layoutRTL:_layoutRTL];
            [groupItemLayer setItem:item];
            [item setItemLayer:groupItemLayer];
            ECSBPager *pager = (ECSBPager *)_pager;
            ECSBGroup *group = [[ECSBGroup alloc] initWithPager:pager
                                                   forItemLayer:groupItemLayer
                                                       withItem:item
                                                    scaleFactor:_scaleFactor
                                                      layoutRTL:_layoutRTL];
            [group setScaleFactor:_scaleFactor];
            ECSBGridLayer *gridLayer = (ECSBGridLayer *)_layer;
            [group setMaxItemsPerPage:(NSUInteger)([gridLayer rows] * [gridLayer columns])];
            [groupItemLayer setGroup:group];
            itemLayer = groupItemLayer;
        }
    }
    if (!itemLayer) {
        itemLayer = [[ECSBItemLayer alloc] initWithScaleFactor:_scaleFactor layoutRTL:_layoutRTL];
        [itemLayer setItem:item];
        [item setItemLayer:itemLayer];
        __weak ECSBPager *weakPager = (ECSBPager *)_pager;
        [itemLayer setCloseboxActionBlock:^(id event, id targetItem) {
            [weakPager presentDeletionPanelForItem:targetItem withEvent:event];
        }];
        [itemLayer setVisible:[weakPager visible]];
    }
    [itemLayer setScaleFactor:_scaleFactor];
    [itemLayer setEventDelegate:self];
    return itemLayer;
}

- (void)setContentInLayers:(id)layers
             withDataRange:(NSRange)dataRange
                  forLayer:(id)layer
          usingScaleFactor:(float)scaleFactor {
    NSUInteger idx = dataRange.location;
    for (ECSBItemLayer *itemLayer in layers) {
        NSDictionary *info = @{ @"scaleFactor": @(scaleFactor) };
        [itemLayer setContentFromDataSource:self atIndex:idx withItemInfo:info];
        idx++;
    }
}

- (unsigned long long)numberOfGridItems {
    NSArray *items = [_item items];
    return items ? [items count] : 0;
}

- (id)gridValueForKey:(id)key atIndex:(unsigned long long)index withItemInfo:(id)itemInfo {
    NSArray *items = [_item items];
    if (items && index < [items count]) {
        ECSBItem *item = items[index];
        return [item valueForKey:key withHandler:_handler andInfo:itemInfo];
    }
    return nil;
}

- (id)gridValueForKey:(id)key withInfo:(id)info {
    return nil;
}

- (void)invalidateGridCache {
}

- (void)gridDataSourceInvalidated {
    ECSBGridLayer *gridLayer = (ECSBGridLayer *)_layer;
    if (gridLayer) {
        NSUInteger count = [gridLayer numberOfItems];
        for (NSUInteger i = 0; i < count; i++) {
            ECSBItemLayer *itemLayer = [gridLayer itemLayerForIndex:i];
            if (itemLayer) {
                [itemLayer setContentFromDataSource:self atIndex:i withItemInfo:nil];
            }
        }
    }
}

- (void)gridDataSourceInvalidatedAtRange:(NSRange)range {
    ECSBGridLayer *gridLayer = (ECSBGridLayer *)_layer;
    if (gridLayer) {
        NSUInteger count = [gridLayer numberOfItems];
        NSUInteger end = NSMaxRange(range);
        if (end < count) {
            end = count;
        }
        for (NSUInteger i = range.location; i < end; i++) {
            ECSBItemLayer *itemLayer = [gridLayer itemLayerForIndex:i];
            if (itemLayer) {
                [itemLayer setContentFromDataSource:self atIndex:i withItemInfo:nil];
            }
        }
    }
}

- (void)setGridValue:(id)value forKey:(id)key atIndex:(unsigned long long)index {
    ECSBGridLayer *gridLayer = (ECSBGridLayer *)_layer;
    if (gridLayer && index < [gridLayer numberOfItems]) {
        ECSBItemLayer *itemLayer = [gridLayer itemLayerForIndex:index];
        if (itemLayer) {
            [itemLayer setValue:value forKey:key];
        }
    }
}

- (BOOL)leftMouseDown:(id)event in:(id)layer {
    ECSBPager *pager = (ECSBPager *)_pager;
    return [[pager eventHandler] leftMouseDown:event inLayer:layer ofPage:self];
}

- (BOOL)leftMouseDragged:(id)event in:(id)layer {
    ECSBPager *pager = (ECSBPager *)_pager;
    return [[pager eventHandler] leftMouseDragged:event inLayer:layer ofPage:self];
}

- (BOOL)leftMouseUp:(id)event in:(id)layer {
    ECSBPager *pager = (ECSBPager *)_pager;
    return [[pager eventHandler] leftMouseUp:event inLayer:layer ofPage:self];
}

- (BOOL)dragEntered:(id)event in:(id)layer {
    ECSBPager *pager = (ECSBPager *)_pager;
    return [[pager eventHandler] dragEntered:event inLayer:layer ofPage:self];
}

- (BOOL)dragMoved:(id)event in:(id)layer {
    ECSBPager *pager = (ECSBPager *)_pager;
    return [[pager eventHandler] dragMoved:event inLayer:layer ofPage:self];
}

- (BOOL)dragExited:(id)event in:(id)layer {
    ECSBPager *pager = (ECSBPager *)_pager;
    return [[pager eventHandler] dragExited:event inLayer:layer ofPage:self];
}

- (BOOL)dragDropped:(id)event in:(id)layer {
    ECSBPager *pager = (ECSBPager *)_pager;
    return [[pager eventHandler] dragDropped:event inLayer:layer ofPage:self];
}

- (BOOL)flagsChanged:(id)event in:(id)layer {
    ECSBPager *pager = (ECSBPager *)_pager;
    return [[pager eventHandler] flagsChanged:event inLayer:layer ofPage:self];
}

- (BOOL)navigate:(long long)direction withEvent:(id)event {
    __block BOOL handled = NO;
    ECSBPager *pager = (ECSBPager *)_pager;
    ECSBItem *selectedItem = [pager selectedItem];
    ECSBGridLayer *gridLayer = (ECSBGridLayer *)_layer;
    NSArray *items = [_item items];
    NSUInteger count = [items count];
    BOOL rtl = [self layoutRTL];

    void (^movePrev)(void) = ^{
        if (!selectedItem) {
            if (items && count != 0) {
                [pager setSelectedItem:[items lastObject]];
                handled = YES;
            }
        } else if (items && count != 0) {
            NSUInteger idx = [items indexOfObjectIdenticalTo:selectedItem];
            if (idx != 0 && idx != NSNotFound) {
                [pager setSelectedItem:items[idx - 1]];
                handled = YES;
            }
        }
    };

    void (^moveNext)(void) = ^{
        if (!selectedItem) {
            if (items && count != 0) {
                [pager setSelectedItem:items[0]];
                handled = YES;
            }
        } else if (items && count != 0) {
            NSUInteger idx = [items indexOfObjectIdenticalTo:selectedItem];
            if (idx != NSNotFound && idx < count - 1) {
                [pager setSelectedItem:items[idx + 1]];
                handled = YES;
            }
        }
    };

    switch (direction) {
        case 0: // Up
            if (!selectedItem) {
                if (items && count != 0) {
                    [pager setSelectedItem:[items lastObject]];
                    handled = YES;
                }
            } else if (items && count != 0) {
                NSUInteger idx = [items indexOfObjectIdenticalTo:selectedItem];
                if (idx != NSNotFound) {
                    NSInteger target = (NSInteger)idx - (NSInteger)[gridLayer columns];
                    if (target >= 0) {
                        [pager setSelectedItem:items[(NSUInteger)target]];
                        handled = YES;
                    }
                }
            }
            break;
        case 1: // Down
            if (!selectedItem) {
                if (items && count != 0) {
                    [pager setSelectedItem:items[0]];
                    handled = YES;
                }
            } else if (items && count != 0) {
                NSUInteger idx = [items indexOfObjectIdenticalTo:selectedItem];
                if (idx != NSNotFound) {
                    NSUInteger target = idx + (NSUInteger)[gridLayer columns];
                    if (target < count) {
                        [pager setSelectedItem:items[target]];
                        handled = YES;
                    }
                }
            }
            break;
        case 2: // Left
            if (rtl) {
                moveNext();
            } else {
                movePrev();
            }
            break;
        case 3: // Right
            if (rtl) {
                movePrev();
            } else {
                moveNext();
            }
            break;
        default:
            break;
    }

    return handled;
}

- (id)handler {
    return _handler;
}

- (void)setHandler:(id)handler {
    _handler = handler;
}

- (id)item {
    return _item;
}

- (void)setItem:(id)item {
    _item = item;
}

- (BOOL)editing {
    return _editing;
}

- (BOOL)deleting {
    return _deleting;
}

- (BOOL)dragCanceled {
    return _dragCanceled;
}

- (void)setDragCanceled:(BOOL)dragCanceled {
    _dragCanceled = dragCanceled;
}

- (float)scaleFactor {
    return _scaleFactor;
}

- (BOOL)recentlyViewed {
    return _recentlyViewed;
}

- (void)setRecentlyViewed:(BOOL)recentlyViewed {
    _recentlyViewed = recentlyViewed;
}

- (BOOL)layoutRTL {
    return _layoutRTL;
}

@end
