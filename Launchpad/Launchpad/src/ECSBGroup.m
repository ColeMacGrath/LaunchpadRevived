/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation ECSBGroup

- (id)initWithPager:(id)pager
       forItemLayer:(id)itemLayer
           withItem:(id)item
        scaleFactor:(float)scaleFactor
          layoutRTL:(BOOL)layoutRTL {
    self = [super init];
    if (self) {
        _pager = pager;
        _itemLayer = itemLayer;
        _item = item;
        _layer = nil;
        _isNewGroup = NO;
        _scaleFactor = scaleFactor;
        _layoutRTL = layoutRTL;
        [_item setGroup:self];
    }
    return self;
}

- (void)setItem:(id)item {
    if (_item != item) {
        _item = item;
        [_item setGroup:self];
    }
}

- (void)setEditing:(BOOL)editing {
    if (_editing != editing) {
        _editing = editing;
        [_groupPager setEditing:editing];
        if (![[_layer labelEditLayer] isHidden]) {
            [self _showEditLayer:NO];
        }
    }
}

- (void)setDeleting:(BOOL)deleting {
    if (_deleting != deleting) {
        _deleting = deleting;
        [_groupPager setDeleting:deleting];
    }
}

- (BOOL)canBeRemoved {
    NSArray *pages = [_item items];
    NSUInteger pageCount = [pages count];
    if (pageCount == 0) {
        return YES;
    }
    if (pageCount == 1) {
        NSUInteger itemCount = [[pages[0] items] count];
        return itemCount <= ([self isNewGroup] ? 2 : 1);
    }
    return NO;
}

- (void)setScaleFactor:(float)scaleFactor {
    if (_scaleFactor != scaleFactor) {
        _scaleFactor = scaleFactor;
    }
}

- (void)_showEditLayer:(BOOL)show {
    ECSBLabelLayer *labelLayer = [_layer labelLayer];
    CALayer *labelEditLayer = [_layer labelEditLayer];
    NSString *title = [labelLayer string];
    BOOL disable = ECDisableActionsBegin();

    if (show && [labelEditLayer isHidden]) {
        id pagerSource = [_pager pagerSource];
        [pagerSource insertEditLayerInsideLayer:labelEditLayer
                                   ofLabelLayer:labelLayer
                                     withString:title
                                       forPager:_pager
                                completionBlock:^{
                                    BOOL dis = ECDisableActionsBegin();
                                    [labelLayer setHidden:YES];
                                    [labelEditLayer setHidden:NO];
                                    ECDisableActionsEnd(dis);
                                }];
    } else if (![labelEditLayer isHidden]) {
        id pagerSource = [_pager pagerSource];
        NSString *newTitle = [pagerSource removeEditLayerInsideLayer:labelEditLayer forPager:_pager];
        if (newTitle && [newTitle length] != 0) {
            ECSBGroupItemLayer *itemLayer = _itemLayer;
            ECSBItem *item = [itemLayer item];
            if (item) {
                id handler = [_pager handler];
                [handler setValue:newTitle forKey:@"title" ofItem:[item clientItem]];
                [(ECSBGridLayer *)[_page layer] layerSourceInvalidated:_page];
                [itemLayer layout];
                ECSBLabelLayer *grpLabel = [_layer labelLayer];
                [grpLabel setString:[[itemLayer labelLayer] string]];
                [_layer layout];
                [(CALayer *)[grpLabel textLayer] display];
            }
        }
        [labelLayer setHidden:NO];
        [labelEditLayer setHidden:YES];
    }

    ECDisableActionsEnd(disable);
}

- (void)addPageItem:(id)pageItem {
    [_item addItem:pageItem];
}

- (void)insertPageItem:(id)pageItem atIndex:(unsigned long long)index {
    [_item insertItem:pageItem atIndex:index];
}

- (void)movePageItem:(id)pageItem toIndex:(unsigned long long)index {
    [_item moveItem:pageItem toIndex:index];
}

- (void)removePageItem:(id)pageItem {
    [_item removeItem:pageItem];
}

- (id)pageItemAtIndex:(unsigned long long)index {
    NSArray *items = [_item items];
    if (items && index < [items count]) {
        return items[index];
    }
    return nil;
}

- (id)pageItemForPageClientItem:(id)clientItem {
    for (ECSBPageItem *pageItem in [_item items]) {
        if ([pageItem clientItem] == clientItem) {
            return pageItem;
        }
    }
    return nil;
}

- (id)itemForClientItem:(id)clientItem {
    return [_item itemForClientItem:clientItem];
}

- (void)layout {
    [_layer layout];
}

- (void)invalidate {
    [_layer invalidate];
}

- (void)cleanupOverflowFromPage:(id)page {
    if (_groupPager) {
        [_groupPager cleanupOverflowFromPage:page];
        return;
    }
    if ([_item numberOfItems] == 0) {
        return;
    }
    _overflowItems = nil;
    NSUInteger pageCount = [_item numberOfItems];
    ECSBPageItem *curPageItem = [_item itemAtIndex:0];
    NSUInteger pageIdx = 0;

    while (curPageItem != nil) {
        NSUInteger count = [curPageItem numberOfItems];
        if (count > _maxItemsPerPage) {
            if (pageIdx + 1 >= pageCount) {
                [self addPageForPager:nil];
                pageCount = [_item numberOfItems];
            }
            ECSBPageItem *nextPageItem = [_item itemAtIndex:pageIdx + 1];
            if (nextPageItem) {
                for (NSInteger i = (NSInteger)count - 1; i >= (NSInteger)_maxItemsPerPage; i--) {
                    ECSBItem *overflow = [curPageItem itemAtIndex:(NSUInteger)i];
                    if (overflow) {
                        [nextPageItem insertItem:overflow atIndex:0];
                        [curPageItem removeItem:overflow];
                        if (!_overflowItems) {
                            _overflowItems = [[NSMutableArray alloc] initWithCapacity:0];
                        }
                        if (_overflowItems) {
                            ECSBOverflowItem *oi = [[ECSBOverflowItem alloc] initWithItem:overflow onPageItem:nextPageItem];
                            if (oi) {
                                [_overflowItems addObject:oi];
                            }
                        }
                    }
                }
                curPageItem = nextPageItem;
            } else {
                break;
            }
        } else {
            if (count != _maxItemsPerPage || pageIdx + 1 >= pageCount) {
                break;
            }
            curPageItem = [_item itemAtIndex:pageIdx + 1];
        }
        pageIdx++;
    }
}

- (void)processOverflows {
    if (_groupPager) {
        [_groupPager processOverflows];
        return;
    }
    if (!_overflowItems) {
        return;
    }
    id handler = [_pager handler];
    for (ECSBOverflowItem *overflow in _overflowItems) {
        ECSBPageItem *pageItem = [overflow pageItem];
        ECSBItem *item = [overflow item];
        id clientPage = [pageItem clientItem];
        if ([pageItem isKindOfClass:[ECSBPlaceholderPageItem class]]) {
            clientPage = [handler addPageToGroup:[_item clientItem]];
            ECSBPageItem *realPageItem = [ECSBPageItem new];
            if (realPageItem) {
                [realPageItem setItems:[pageItem items]];
                [realPageItem setClientItem:clientPage];
                [self replacePageItem:pageItem withPageItem:realPageItem];
            }
        }
        if ([item clientItem]) {
            [handler moveItem:[item clientItem] toIndex:0 onPage:clientPage];
        }
    }
    _overflowItems = nil;
}

- (void)removeEmptyPages {
    if (_groupPager) {
        [_groupPager removeEmptyPages];
        return;
    }
    NSUInteger count = [_item numberOfItems];
    if (count == 0) {
        return;
    }
    id handler = [_pager handler];
    NSMutableArray *removedPages = nil;
    NSUInteger remaining = count;
    for (NSInteger i = (NSInteger)count - 1; i >= 0; i--) {
        ECSBPageItem *pageItem = [_item itemAtIndex:(NSUInteger)i];
        if (pageItem && remaining > 1 && [pageItem numberOfItems] == 0) {
            if (!removedPages) {
                removedPages = [NSMutableArray arrayWithCapacity:0];
            }
            [removedPages addObject:pageItem];
            [self removePageItem:pageItem];
            remaining--;
        }
    }
    if (removedPages) {
        void (^changes)(void) = ^{
            for (ECSBPageItem *pageItem in removedPages) {
                id clientPage = [pageItem clientItem];
                if (clientPage) {
                    [handler removePage:clientPage fromGroup:[_item clientItem]];
                }
            }
        };
        if ([handler respondsToSelector:@selector(performChanges:)]) {
            [handler performChanges:changes];
        } else {
            changes();
        }
    }
}

- (void)cleanupPageIndices {
    if (_groupPager) {
        [_groupPager cleanupPageIndices];
    }
}

- (void)purgeItemContents {
    BOOL disable = ECDisableActionsBegin();
    [_groupPager purgeItemContents:NO];
    ECDisableActionsEnd(disable);
}

- (void)reloadItemContents {
    BOOL disable = ECDisableActionsBegin();
    [_groupPager reloadItemContents:NO];
    ECDisableActionsEnd(disable);
}

- (unsigned long long)numberOfItemsForLayer:(id)layer {
    NSArray *pages = [_item items];
    if ([pages count] == 0) {
        return 0;
    }
    NSArray *firstItems = [pages[0] items];
    return firstItems ? [firstItems count] : 0;
}

- (id)makeLayerForLayer:(id)layer {
    if (![layer isKindOfClass:[ECImageGridLayer class]]) {
        return nil;
    }
    CALayer *sublayer = [CALayer new];
    [sublayer setContentsGravity:kCAGravityResizeAspect];
    if (gEyeCandyShowBorders) {
        [sublayer setBorderWidth:1.0];
        CGColorRef red = CGColorCreateGenericRGB(1.0, 0.0, 0.0, 1.0);
        [sublayer setBorderColor:red];
        CGColorRelease(red);
    }
    [sublayer setContentsScale:(double)_scaleFactor];
    return sublayer;
}

- (id)makeLayerForLayer:(id)layer atIndex:(unsigned long long)index {
    if ([layer isKindOfClass:[ECImageGridLayer class]]) {
        return nil;
    }
    NSArray *pages = [_item items];
    NSArray *firstItems = ([pages count] != 0) ? [pages[0] items] : nil;
    ECSBItem *item = firstItems[index];

    ECSBItemLayer *itemLayer = [[ECSBItemLayer alloc] initWithScaleFactor:_scaleFactor layoutRTL:_layoutRTL];
    [itemLayer setItem:item];
    [item setItemLayer:itemLayer];
    __weak ECSBPager *weakPager = _pager;
    [itemLayer setCloseboxActionBlock:^(id event, id targetItem) {
        [weakPager presentDeletionPanelForItem:targetItem withEvent:event];
    }];
    [itemLayer setScaleFactor:_scaleFactor];
    [itemLayer setEventDelegate:[_groupPager currentPage]];
    [itemLayer setVisible:[weakPager visible]];
    return itemLayer;
}

- (void)setContentInLayers:(id)layers
             withDataRange:(NSRange)dataRange
                  forLayer:(id)layer
          usingScaleFactor:(float)scaleFactor {
    NSNumber *scaleNum = @(scaleFactor);
    if (![layer isKindOfClass:[ECImageGridLayer class]]) {
        NSDictionary *info = @{ @"scaleFactor": scaleNum };
        NSUInteger idx = dataRange.location;
        for (ECSBItemLayer *itemLayer in layers) {
            [itemLayer setContentFromDataSource:self atIndex:idx withItemInfo:info];
            idx++;
        }
    } else {
        BOOL disable = ECDisableActionsBegin();
        NSUInteger idx = dataRange.location;
        for (CALayer *imgLayer in layers) {
            NSArray *pages = [_item items];
            NSArray *firstItems = ([pages count] != 0) ? [pages[0] items] : nil;
            ECSBItem *item = firstItems[idx];
            CGRect frame = imgLayer ? [imgLayer frame] : CGRectZero;
            int miniSize = (frame.size.height > 1.0) ? (int)frame.size.height : 32;
            NSDictionary *info = @{ @"miniIconSize": @(miniSize), @"scaleFactor": scaleNum };
            id handler = [_pager handler];
            id contents = [item valueForKey:@"miniIcon" withHandler:handler andInfo:info];
            [imgLayer setContents:contents];
            idx++;
        }
        ECDisableActionsEnd(disable);
    }
}

- (void)layerSourceInvalidated:(id)layerSource {
    BOOL disable = ECDisableActionsBegin();
    ECSBGroupItemLayer *itemLayer = _itemLayer;
    [itemLayer layout];
    ECDisableActionsEnd(disable);
}

- (unsigned long long)numberOfPagesForPager:(id)pager {
    return [[_item items] count];
}

- (id)makePageForPager:(id)pager atIndex:(unsigned long long)index {
    NSArray *pages = [_item items];
    id handler = [_pager handler];
    if (index >= [pages count]) {
        return nil;
    }
    ECSBPageItem *pageItem = pages[index];
    ECSBPage *page = [[ECSBPage alloc] initWithPager:_groupPager
                                            andLayer:nil
                                            forIndex:index
                                            withItem:pageItem
                                         scaleFactor:_scaleFactor
                                           layoutRTL:_layoutRTL];
    if (page) {
        [pageItem setPage:page];
        [page setHandler:handler];
        [page setScaleFactor:_scaleFactor];
        ECSBGridLayer *gridLayer = [[ECSBGridLayer alloc] initWithLayerSource:page
                                                                         rows:(NSInteger)[_layer numberOfRows]
                                                                      columns:(NSInteger)[_layer numberOfColumns]
                                                                  scaleFactor:_scaleFactor
                                                                    layoutRTL:_layoutRTL];
        if (gridLayer) {
            [page setLayer:gridLayer];
        }
    }
    return page;
}

- (id)pageItemsForPager:(id)pager {
    return [_item items];
}

- (void)layoutPage:(id)page forPager:(id)pager {
    if ([page isKindOfClass:[ECSBPage class]]) {
        [(ECSBGridLayer *)[page layer] layout];
    }
}

- (void)addPageForPager:(id)pager {
    ECSBPlaceholderPageItem *placeholder = [ECSBPlaceholderPageItem new];
    if (placeholder) {
        [_item addItem:placeholder];
    }
}

- (void)removePage:(id)page forPager:(id)pager {
    NSMutableArray *items = [_item items];
    NSUInteger idx = [page index];
    NSMutableArray *pagerPages = [_groupPager pages];
    if (idx < [pagerPages count]) {
        [pagerPages removeObjectAtIndex:idx];
    }
    if (idx < [items count]) {
        [items removeObjectAtIndex:idx];
    }
    [_groupPager cleanupPageIndices];
}

- (void)replacePageItem:(id)oldPageItem withPageItem:(id)newPageItem {
    NSMutableArray *items = [_item items];
    NSUInteger idx = [items indexOfObjectIdenticalTo:oldPageItem];
    if (idx != NSNotFound) {
        items[idx] = newPageItem;
        for (ECSBItem *child in [newPageItem items]) {
            [child setParent:newPageItem];
        }
    }
}

- (unsigned long long)numberOfGridItems {
    NSArray *pages = [_item items];
    if ([pages count] == 0) {
        return 0;
    }
    NSArray *firstItems = [pages[0] items];
    return firstItems ? [firstItems count] : 0;
}

- (id)gridValueForKey:(id)key atIndex:(unsigned long long)index withItemInfo:(id)itemInfo {
    NSArray *pages = [_item items];
    if ([pages count] == 0) {
        return nil;
    }
    NSArray *firstItems = [pages[0] items];
    if (!firstItems || index >= [firstItems count]) {
        return nil;
    }
    ECSBItem *item = firstItems[index];
    if (!item) {
        return nil;
    }
    id handler = [_page handler];
    return [item valueForKey:key withHandler:handler andInfo:itemInfo];
}

- (id)gridValueForKey:(id)key withInfo:(id)info {
    return nil;
}

- (void)invalidateGridCache {
}

- (BOOL)leftMouseDown:(id)event in:(id)layer {
    return ([_layer labelLayer] == layer);
}

- (BOOL)leftMouseUp:(id)event in:(id)layer {
    if ([_layer labelLayer] == layer) {
        BOOL disable = ECDisableActionsBegin();
        [self setEditing:YES];
        [self _showEditLayer:YES];
        ECDisableActionsEnd(disable);
    } else if (_layer == layer) {
        BOOL disable = ECDisableActionsBegin();
        [self setEditing:NO];
        [self _showEditLayer:NO];
        ECDisableActionsEnd(disable);
    }
    return NO;
}

- (BOOL)navigate:(long long)direction withEvent:(id)event {
    if (_groupPager) {
        return [_groupPager navigate:direction withEvent:event];
    }
    return NO;
}

- (id)item {
    return _item;
}

- (id)layer {
    return _layer;
}

- (void)setLayer:(id)layer {
    _layer = layer;
}

- (id)pager {
    return _pager;
}

- (id)itemLayer {
    return _itemLayer;
}

- (void)setItemLayer:(id)itemLayer {
    _itemLayer = itemLayer;
}

- (id)groupPager {
    return _groupPager;
}

- (void)setGroupPager:(id)groupPager {
    _groupPager = groupPager;
}

- (BOOL)editing {
    return _editing;
}

- (BOOL)deleting {
    return _deleting;
}

- (BOOL)isNewGroup {
    return _isNewGroup;
}

- (void)setIsNewGroup:(BOOL)isNewGroup {
    _isNewGroup = isNewGroup;
}

- (float)scaleFactor {
    return _scaleFactor;
}

- (id)page {
    return _page;
}

- (void)setPage:(id)page {
    _page = page;
}

- (unsigned long long)maxItemsPerPage {
    return _maxItemsPerPage;
}

- (void)setMaxItemsPerPage:(unsigned long long)maxItemsPerPage {
    _maxItemsPerPage = maxItemsPerPage;
}

- (BOOL)layoutRTL {
    return _layoutRTL;
}

- (void)setLayoutRTL:(BOOL)layoutRTL {
    _layoutRTL = layoutRTL;
}

@end
