/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <objc/message.h>

static id _ECSBItemAtIndexInSender(NSUInteger index, id sender) {
    if ([sender isKindOfClass:[ECSBPage class]]) {
        NSArray *items = [[(ECSBPage *)sender item] items];
        if (index < [items count]) {
            return items[index];
        }
        return nil;
    }
    if ([sender isKindOfClass:[ECSBGroup class]]) {
        ECSBPage *curPage = [(ECSBGroupPager *)[(ECSBGroup *)sender groupPager] currentPage];
        NSArray *items = [[curPage item] items];
        if (index < [items count]) {
            return items[index];
        }
        return nil;
    }
    return nil;
}

@implementation ECSBSpringboard

+ (void)calculateIconSize:(unsigned long long *)iconSize
             miniIconSize:(unsigned long long *)miniIconSize
                forBounds:(CGRect)bounds
           andScaleFactor:(float)scaleFactor
          usingLeftMargin:(double)leftMargin
              rightMargin:(double)rightMargin
                topMargin:(double)topMargin
             bottomMargin:(double)bottomMargin
                zoomStyle:(long long)zoomStyle
               zoomFactor:(double)zoomFactor
         withNumberOfRows:(unsigned long long)rows
               andColumns:(unsigned long long)columns {
    [ECSBLayer calculateIconSize:iconSize
                    miniIconSize:miniIconSize
                       forBounds:bounds
                  andScaleFactor:scaleFactor
                 usingLeftMargin:leftMargin
                     rightMargin:rightMargin
                       topMargin:topMargin
                    bottomMargin:bottomMargin
                       zoomStyle:zoomStyle
                      zoomFactor:zoomFactor
                withNumberOfRows:rows
                      andColumns:columns];
}

- (id)initWithHandler:(id)handler
  numberOfRowsPerPage:(unsigned long long)rows
numberOfColumnsPerPage:(unsigned long long)columns
          scaleFactor:(float)scaleFactor
            layoutRTL:(BOOL)layoutRTL {
    self = [super init];
    if (self) {
        _scaleFactor = scaleFactor;
        _layoutRTL = layoutRTL;
        _handler = handler;
        _numberOfRowsPerPage = rows;
        _numberOfColumnsPerPage = columns;

        _eventHandler = [[ECSBEventHandler alloc] initWithSpringboard:self];
        _item = [ECSBSpringboardItem new];
        _pager = [[ECSBPager alloc] initWithPagerSource:self scaleFactor:_scaleFactor layoutRTL:layoutRTL];
        [_pager setSupportsGroups:YES];
        [_pager setGridActionHandler:self];
        [_pager setHandler:handler];
        [_pager setEventHandler:_eventHandler];

        ECSBLayer *sbLayer = (ECSBLayer *)[_pager layer];
        if (sbLayer) {
            [sbLayer setNumberOfRowsPerPage:rows];
            [sbLayer setNumberOfColumnsPerPage:columns];
            id containerWindow = [handler containerWindow];
            [[sbLayer searchTextInputLayer] setContainerWindow:containerWindow];
        }
        _visible = NO;
        _editCancelled = NO;
    }
    return self;
}

- (Class)pagerLayerClass {
    return [ECSBLayer class];
}

- (id)layer {
    return [_pager layer];
}

- (void)setVisible:(BOOL)visible {
    if (_visible == visible) {
        return;
    }
    _visible = visible;
    [_pager setVisible:visible];
    [_pager setSelectedItem:nil];
    [_pager setDraggedOverItem:nil];
    if (!visible) {
        [(ECSBLayer *)[self layer] cancelTimers];
    }
}

- (BOOL)editing {
    return [_pager editing];
}

- (void)setEditing:(BOOL)editing {
    [_pager setEditing:editing];
}

- (BOOL)deleting {
    return [_pager deleting];
}

- (void)setDeleting:(BOOL)deleting {
    [_pager setDeleting:deleting];
}

- (BOOL)groupShown {
    return [_pager groupShown];
}

- (void)setGroupShown:(BOOL)groupShown {
    [_pager setGroupShown:groupShown];
}

- (BOOL)dragging {
    return [_eventHandler dragging];
}

- (unsigned long long)currentPageIndex {
    return [_pager currentPageIndex];
}

- (void)setCurrentPageIndex:(unsigned long long)pageIndex {
    [_pager setCurrentPageIndex:pageIndex];
}

- (id)currentPage {
    NSArray *pages = [_pager pages];
    if (pages && [pages count] != 0) {
        NSUInteger idx = [_pager currentPageIndex];
        if (idx < [pages count]) {
            return pages[idx];
        }
    }
    return nil;
}

- (double)leftMargin {
    return [[_pager layer] leftMargin];
}

- (void)setLeftMargin:(double)margin {
    [[_pager layer] setLeftMargin:margin];
}

- (double)rightMargin {
    return [[_pager layer] rightMargin];
}

- (void)setRightMargin:(double)margin {
    [[_pager layer] setRightMargin:margin];
}

- (double)topMargin {
    return [[_pager layer] topMargin];
}

- (void)setTopMargin:(double)margin {
    [[_pager layer] setTopMargin:margin];
}

- (double)bottomMargin {
    return [[_pager layer] bottomMargin];
}

- (void)setBottomMargin:(double)margin {
    [[_pager layer] setBottomMargin:margin];
}

- (void)setScaleFactor:(float)scaleFactor {
    if (_scaleFactor == scaleFactor) {
        return;
    }
    _scaleFactor = scaleFactor;
    [_pager setScaleFactor:scaleFactor];
}

- (void)setLayoutRTL:(BOOL)layoutRTL {
    if (_layoutRTL == layoutRTL) {
        return;
    }
    _layoutRTL = layoutRTL;
    [_pager setLayoutRTL:layoutRTL];
}

- (double)zoomFactor {
    return [(ECSBLayer *)[self layer] zoomFactor];
}

- (void)setZoomFactor:(double)zoomFactor {
    [(ECSBLayer *)[self layer] setZoomFactor:zoomFactor];
}

- (BOOL)supportsGroups {
    return [_pager supportsGroups];
}

- (void)setSupportsGroups:(BOOL)supportsGroups {
    [_pager setSupportsGroups:supportsGroups];
}

- (long long)pagerControlVisibility {
    return [_pager pagerControlVisibility];
}

- (void)setPagerControlVisibility:(long long)visibility {
    [_pager setPagerControlVisibility:visibility];
}

- (BOOL)filtering {
    return [_pager isFiltering];
}

- (void)setFiltering:(BOOL)filtering {
    [_pager setFiltering:filtering];
}

- (id)selectedItem {
    return [[_pager selectedItem] clientItem];
}

- (void)setSelectedItem:(id)clientItem {
    [_pager setSelectedItem:[self itemForClientItem:clientItem]];
}

- (id)activeTextInputLayer {
    if (_textInputLayer && ([_textInputLayer hasFocus] || [_textInputLayer textFieldActive])) {
        return _textInputLayer;
    }
    ECTextInputLayer *searchLayer = [(ECSBLayer *)[self layer] searchTextInputLayer];
    if (searchLayer && ([searchLayer hasFocus] || [searchLayer textFieldActive])) {
        return searchLayer;
    }
    return nil;
}

- (void)layout {
    CALayer *pagerLayer = [_pager layer];
    CGRect bounds = pagerLayer ? [pagerLayer bounds] : CGRectZero;
    if (CGRectEqualToRect(bounds, CGRectZero) || (bounds.size.width > 1.0 && bounds.size.height > 1.0)) {
        [(ECSBLayer *)[_pager layer] layout];
    } else {
        os_log_error(OS_LOG_DEFAULT, "Layer bounds is too small to layout correctly (%f, %f) - (%f, %f).",
                     bounds.origin.x, bounds.origin.y, bounds.size.width, bounds.size.height);
    }
}

- (void)invalidate {
    BOOL disable = ECDisableActionsBegin();
    [_pager setSelectedItem:nil];
    if ([self groupShown]) {
        [self setGroupShown:NO];
    }
    NSArray *clientPages = [_handler valueForKey:@"items" ofItem:nil withInfo:nil];
    NSMutableArray *pageItems = nil;
    if (clientPages) {
        pageItems = [[NSMutableArray alloc] initWithCapacity:[clientPages count]];
        for (id clientPage in clientPages) {
            ECSBPageItem *pageItem = [ECSBPageItem new];
            if (pageItem) {
                [pageItem setParent:_item];
                [pageItem setClientItem:clientPage];
                [pageItems addObject:pageItem];
            }
        }
    }
    [_item setItems:pageItems];
    [_pager invalidate];
    ECDisableActionsEnd(disable);
}

- (void)cancelDrag:(BOOL)flag {
    if ([_eventHandler dragCapture]) {
        [[_eventHandler dragCapture] cancelDrag:flag];
        [_eventHandler setDragCapture:nil];
    }
}

- (BOOL)handleTextInputKeyEvent:(id)event {
    return [_textInputLayer handleKeyEvent:event];
}

- (void)purgeItemContents:(BOOL)skipCurrent {
    [_pager purgeItemContents:skipCurrent];
}

- (void)reloadItemContents:(BOOL)skipCurrent {
    [_pager reloadItemContents:skipCurrent];
}

- (void)refreshDesktopLayers {
}

- (void)filterUsingItems:(id)items {
    if (!_filtering) {
        _filtering = YES;
        [_pager setFiltering:YES];
        _filteredPageIndex = [_pager currentPageIndex];
        if ([_pager currentPageIndex] != 0) {
            BOOL disable = ECDisableActionsBegin();
            [_pager setCurrentPageIndex:0];
            ECDisableActionsEnd(disable);
        }
    }

    CALayer *noResultsLayer = [(ECSBLayer *)[self layer] noResultsLayer];
    if (items && [items count] != 0) {
        if ([noResultsLayer opacity] != 0.0f) {
            BOOL disable = ECDisableActionsBegin();
            [noResultsLayer setOpacity:0.0f];
            ECDisableActionsEnd(disable);
        }
    } else {
        [noResultsLayer setOpacity:1.0f];
    }

    [self invalidate];
    ECSBPage *curPage = [self currentPage];
    NSArray *pageItems = [[curPage item] items];
    if (pageItems && [pageItems count] != 0) {
        ECSBItem *first = pageItems[0];
        if (first) {
            [_pager setSelectedItem:first];
        }
    }
}

- (void)clearFilteredItems {
    if (_filtering) {
        _filtering = NO;
        [_pager setFiltering:NO];
        [_pager setDeleting:NO];
        BOOL disable = ECDisableActionsBegin();
        ECSBLayer *sbLayer = (ECSBLayer *)[self layer];
        [[sbLayer searchTextInputLayer] setStringValue:@""];
        [[sbLayer noResultsLayer] setOpacity:0.0f];
        ECDisableActionsEnd(disable);
    }
    [self invalidate];
    BOOL disable = ECDisableActionsBegin();
    [_pager setCurrentPageIndex:_filteredPageIndex];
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
    if (index < [items count]) {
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

- (BOOL)_validateGroupItem:(id)groupItem clientGroupItem:(id)clientGroupItem {
    if ([groupItem clientItem] != clientGroupItem) {
        NSLog(@"VALIDATION ERROR - Groups don't match, group:%@, client group:%@", groupItem, clientGroupItem);
        if (gValidateSpringboardData) abort();
        return NO;
    }

    NSArray *clientItems = [_handler valueForKey:@"items" ofItem:clientGroupItem withInfo:nil];
    NSArray *items = [groupItem items];
    NSUInteger clientCount = [clientItems count];
    NSUInteger itemCount = [items count];
    if (clientCount != itemCount) {
        NSLog(@"VALIDATION ERROR - Number of items don't match, on group:%@, clientGroup:%@, itemCount = %lu, client item count:%lu",
              groupItem, clientGroupItem, (unsigned long)itemCount, (unsigned long)clientCount);
        if (gValidateSpringboardData) abort();
        return NO;
    }

    NSUInteger ci = 0;
    for (NSUInteger i = 0; i < clientCount; i++, ci++) {
        ECSBItem *item = items[i];
        if ([item isKindOfClass:[ECSBPlaceholderItem class]]) {
            if (i == clientCount - 1) {
                return NO;
            }
            i++;
            item = items[i];
        }
        if (![[item parent] isKindOfClass:[NSObject class]]) {
            NSLog(@"VALIDATION ERROR - Parent of item:%@, on page:%@, clientPage:%@ is bad.", item, groupItem, clientGroupItem);
            if (gValidateSpringboardData) abort();
            return NO;
        }
        id clientItem = clientItems[ci];
        if ([item clientItem] != clientItem) {
            NSLog(@"VALIDATION ERROR - Items don't match, on group:%@, clientGroup = %@, item = %@, client item:%@",
                  groupItem, clientGroupItem, item, clientItem);
            if (gValidateSpringboardData) abort();
            return NO;
        }
        if ([item isKindOfClass:[ECSBPageItem class]] && ![self _validatePageItem:item clientPageItem:clientItem]) {
            return NO;
        }
    }
    return YES;
}

- (BOOL)_validatePageItem:(id)pageItem clientPageItem:(id)clientPageItem {
    if ([pageItem clientItem] != clientPageItem) {
        NSLog(@"VALIDATION ERROR - Pages don't match, page:%@, client page count:%@", pageItem, clientPageItem);
        if (gValidateSpringboardData) abort();
        return NO;
    }

    NSArray *clientItems = [_handler valueForKey:@"items" ofItem:clientPageItem withInfo:nil];
    NSArray *items = [pageItem items];
    NSUInteger clientCount = [clientItems count];
    NSUInteger itemCount = [items count];
    if (clientCount != itemCount) {
        NSLog(@"VALIDATION ERROR - Number of items don't match, on page:%@, clientPage:%@, itemCount = %lu, client item count:%lu",
              pageItem, clientPageItem, (unsigned long)itemCount, (unsigned long)clientCount);
        if (gValidateSpringboardData) abort();
        return NO;
    }

    NSUInteger ci = 0;
    for (NSUInteger i = 0; i < clientCount; i++, ci++) {
        ECSBItem *item = items[i];
        if ([item isKindOfClass:[ECSBPlaceholderItem class]]) {
            if (i == clientCount - 1) {
                return NO;
            }
            i++;
            item = items[i];
        }
        if (![[item parent] isKindOfClass:[NSObject class]]) {
            NSLog(@"VALIDATION ERROR - Parent of item:%@, on page:%@, clientPage:%@ is bad.", item, pageItem, clientPageItem);
            if (gValidateSpringboardData) abort();
            return NO;
        }
        id clientItem = clientItems[ci];
        if ([item clientItem] != clientItem) {
            NSLog(@"VALIDATION ERROR - Items don't match, on page:%@, clientPage = %@, item = %@, client item:%@",
                  pageItem, clientPageItem, item, clientItem);
            if (gValidateSpringboardData) abort();
            return NO;
        }
        if ([item isKindOfClass:[ECSBGroupItem class]] && ![self _validateGroupItem:item clientGroupItem:clientItem]) {
            return NO;
        }
    }
    return YES;
}

- (void)validateData {
    NSArray *clientPages = [_handler valueForKey:@"items" ofItem:nil withInfo:nil];
    NSArray *pages = [_item items];
    NSUInteger clientCount = [clientPages count];
    NSUInteger pageCount = [pages count];
    if (clientCount != pageCount) {
        NSLog(@"VALIDATION ERROR - Number of pages don't match, page count:%lu, client page count:%lu",
              (unsigned long)pageCount, (unsigned long)clientCount);
        if (gValidateSpringboardData) abort();
        return;
    }
    NSUInteger idx = 0;
    for (ECSBPageItem *pageItem in pages) {
        if (![self _validatePageItem:pageItem clientPageItem:clientPages[idx]]) {
            break;
        }
        idx++;
    }
}

- (BOOL)keyDown:(id)event {
    if (_textInputLayer != nil) {
        return NO;
    }
    if ([(ECSBLayer *)[self layer] keyDown:event]) {
        return YES;
    }
    return [_pager keyDown:event];
}

- (BOOL)keyUp:(id)event {
    if (_textInputLayer != nil) {
        return NO;
    }
    if ([(ECSBLayer *)[self layer] keyUp:event]) {
        return YES;
    }
    return [_pager keyUp:event];
}

- (BOOL)flagsChanged:(id)event {
    unsigned int flags = [event flags];
    if ((flags >> 19) & 1) {
        _optionKeyDown = YES;
        if (![_pager deleting]) {
            [_pager setDeleting:YES];
        }
    } else if (_optionKeyDown) {
        if ([_pager deleting]) {
            [_pager setDeleting:NO];
        }
        _optionKeyDown = NO;
    }
    return NO;
}

- (BOOL)navigate:(long long)direction withEvent:(id)event {
    ECTextInputLayer *searchLayer = [(ECSBLayer *)[self layer] searchTextInputLayer];
    if (_textInputLayer != nil || [searchLayer hasFocus]) {
        return NO;
    }
    ECSBPager *targetPager = [_pager groupShown] ? [[_pager shownGroup] groupPager] : _pager;
    return [targetPager navigate:direction withEvent:event];
}

- (unsigned long long)numberOfPagesForPager:(id)pager {
    return [[_item items] count];
}

- (void)_loadItemsForGroupItem:(id)groupItem {
    id clientGroup = [groupItem clientItem];
    if (!clientGroup) {
        return;
    }
    NSArray *clientPages = [_handler valueForKey:@"items" ofItem:clientGroup withInfo:nil];
    if (!clientPages) {
        return;
    }
    NSMutableArray *pageItems = [[NSMutableArray alloc] initWithCapacity:[clientPages count]];
    for (id clientPage in clientPages) {
        ECSBPageItem *pageItem = [ECSBPageItem new];
        if (pageItem) {
            [pageItem setClientItem:clientPage];
            [pageItem setParent:groupItem];
            [self _loadItemsForPageItem:pageItem];
            [pageItems addObject:pageItem];
        }
    }
    [groupItem setItems:pageItems];
}

- (void)_loadItemsForPageItem:(id)pageItem {
    id clientPage = [pageItem clientItem];
    if (!clientPage) {
        return;
    }
    NSArray *clientItems = [_handler valueForKey:@"items" ofItem:clientPage withInfo:nil];
    if (!clientItems) {
        return;
    }
    NSMutableArray *items = [[NSMutableArray alloc] initWithCapacity:[clientItems count]];
    for (id clientItem in clientItems) {
        NSString *kind = [_handler valueForKey:@"kind" ofItem:clientItem withInfo:nil];
        if ([kind isEqualToString:@"group"]) {
            ECSBGroupItem *groupItem = [ECSBGroupItem new];
            [groupItem setClientItem:clientItem];
            [groupItem setParent:pageItem];
            [self _loadItemsForGroupItem:groupItem];
            [items addObject:groupItem];
        } else {
            ECSBItem *item = [ECSBItem new];
            [item setClientItem:clientItem];
            [item setParent:pageItem];
            [items addObject:item];
        }
    }
    [pageItem setItems:items];
}

- (id)makePageForPager:(id)pager atIndex:(unsigned long long)index {
    NSArray *pageItems = [_item items];
    if (index >= [pageItems count]) {
        return nil;
    }
    ECSBPageItem *pageItem = pageItems[index];
    if (!pageItem) {
        return nil;
    }
    [self _loadItemsForPageItem:pageItem];
    ECSBPage *page = [[ECSBPage alloc] initWithPager:_pager
                                            andLayer:nil
                                            forIndex:index
                                            withItem:pageItem
                                         scaleFactor:_scaleFactor
                                           layoutRTL:_layoutRTL];
    if (page) {
        [pageItem setPage:page];
        [page setHandler:_handler];
        [page setScaleFactor:_scaleFactor];
        ECSBGridLayer *gridLayer = [[ECSBGridLayer alloc] initWithLayerSource:page
                                                                         rows:(NSInteger)_numberOfRowsPerPage
                                                                      columns:(NSInteger)_numberOfColumnsPerPage
                                                                  scaleFactor:_scaleFactor
                                                                    layoutRTL:_layoutRTL];
        if (gridLayer) {
            [gridLayer setCenterSingleRow:[_pager isFiltering]];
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
        [[_item items] addObject:placeholder];
    }
}

- (void)removePage:(id)page forPager:(id)pager {
    NSUInteger idx = [page index];
    NSMutableArray *pages = [_pager pages];
    if (idx < [pages count]) {
        [pages removeObjectAtIndex:idx];
    }
    NSMutableArray *items = [_item items];
    if (idx < [items count]) {
        [items removeObjectAtIndex:idx];
    }
    [_pager cleanupPageIndices];
}

- (void)_textEditingComplete:(id)notification {
    if ([notification object] == _textInputLayer) {
        [self setEditing:NO];
    }
}

- (void)insertEditLayerInsideLayer:(id)containerLayer
                      ofLabelLayer:(id)labelLayer
                        withString:(id)string
                          forPager:(id)pager
                   completionBlock:(id)completionBlock {
    BOOL useTextInput = LPDockPrefBool(@"springboard-edit-group-title", YES);
    CGRect frame = containerLayer ? [containerLayer frame] : CGRectZero;

    if (!useTextInput) {
        _labelEditLayer = [ECTextLayer new];
        CTFontRef font = CTFontCreateUIFontForLanguage((CTFontUIFontType)0x67, 14.0, NULL);
        [_labelEditLayer setFont:font];
        if (font) CFRelease(font);
        [_labelEditLayer setFontSize:18.0];
        CGColorRef fg = CGColorCreateGenericGray(0.0, 1.0);
        [_labelEditLayer setForegroundColor:fg];
        CGColorRelease(fg);
        CGColorRef bg = CGColorCreateGenericGray(1.0, 1.0);
        [_labelEditLayer setBackgroundColor:bg];
        CGColorRelease(bg);
        [_labelEditLayer setCornerRadius:(double)(int)frame.size.height * 0.5];
        [containerLayer addSublayer:_labelEditLayer];
        [_labelEditLayer setFrame:CGRectMake(0.0, 0.0, frame.size.width, frame.size.height)];
        [_labelEditLayer setString:string];
    } else {
        if (!_textInputLayer) {
            id containerWindow = [_handler containerWindow];
            _textInputLayer = [[ECTextInputLayer alloc] initWithCGSize:frame.size
                                                                  type:0
                                                           scaleFactor:_scaleFactor
                                                             layoutRTL:_layoutRTL
                                                       containerWindow:containerWindow];
            [[NSNotificationCenter defaultCenter] addObserver:self
                                                     selector:@selector(_textEditingComplete:)
                                                         name:@"ECTextInputLayerEditingCompleteNotification"
                                                       object:_textInputLayer];
        }
        [containerLayer addSublayer:_textInputLayer];
        CATextLayer *textLayer = [labelLayer textLayer];
        CFStringRef fullName = CTFontCopyFullName((CTFontRef)[textLayer font]);
        [_textInputLayer setFrame:CGRectMake(0.0, 0.0, frame.size.width, frame.size.height)];
        [_textInputLayer setFontSize:[textLayer fontSize]];
        [_textInputLayer setFont:[textLayer font]];
        [_textInputLayer setStringValue:string];
        [_textInputLayer setTextFieldActive:YES];
        CGColorRef fg = CGColorCreateGenericGray(1.0, 1.0);
        [_textInputLayer setForegroundColor:fg];
        CGColorRelease(fg);
        [_textInputLayer setHasFocus:YES];
        if (completionBlock) {
            void (^cb)(void) = [completionBlock copy];
            [_textInputLayer setVisibleBlock:^(BOOL visible) {
                if (visible) {
                    cb();
                }
            }];
        }
        _originalEditGroupTitle = [string copy];
        _editCancelled = NO;
        if (fullName) {
            CFRelease(fullName);
        }
    }
}

- (id)removeEditLayerInsideLayer:(id)containerLayer forPager:(id)pager {
    NSString *result = nil;
    if (_textInputLayer) {
        if (_editCancelled) {
            result = _originalEditGroupTitle;
        } else {
            result = [_textInputLayer stringValue];
        }
        _originalEditGroupTitle = nil;
        [_textInputLayer setVisibleBlock:nil];
        [_textInputLayer setHasFocus:NO];
        [[NSNotificationCenter defaultCenter] removeObserver:self
                                                        name:@"ECTextInputLayerEditingCompleteNotification"
                                                      object:_textInputLayer];
        [_textInputLayer removeFromSuperlayer];
        [_textInputLayer invalidate];
        _textInputLayer = nil;
    } else {
        result = [_labelEditLayer string];
        [_labelEditLayer removeFromSuperlayer];
        _labelEditLayer = nil;
    }
    return result;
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

- (void)willChangeToPageIndex:(unsigned long long)pageIndex {
}

- (void)didChangeToPageIndex:(unsigned long long)pageIndex {
}

- (void)performGridActionAtIndex:(unsigned long long)index withEvent:(id)event sender:(id)sender {
    ECSBItem *item = _ECSBItemAtIndexInSender(index, sender);
    if (item) {
        [_handler performActionForItem:[item clientItem] withEvent:event sender:self];
    }
}

- (void)cancelGridActionWithEvent:(id)event sender:(id)sender {
    if ([_handler respondsToSelector:@selector(cancelActionWithEvent:sender:)]) {
        [_handler cancelActionWithEvent:event sender:sender];
    }
}

- (void)showGroup:(id)group sender:(id)sender {
    CALayer *sbLayer = [self layer];
    if (!([gDockGlobals respondsToSelector:@selector(axReduceMotion)] &&
          ((BOOL (*)(id, SEL))objc_msgSend)(gDockGlobals, @selector(axReduceMotion)))) {
        [sbLayer setTransform:CATransform3DMakeScale(0.95, 0.95, 1.0)];
    }
    [sbLayer setOpacity:0.0f];
}

- (void)hideGroup:(id)group sender:(id)sender {
    CALayer *sbLayer = [self layer];
    if (!([gDockGlobals respondsToSelector:@selector(axReduceMotion)] &&
          ((BOOL (*)(id, SEL))objc_msgSend)(gDockGlobals, @selector(axReduceMotion)))) {
        [sbLayer setTransform:CATransform3DIdentity];
    }
    [sbLayer setOpacity:1.0f];
}

- (BOOL)canAcceptDropAtIndex:(unsigned long long)index withEvent:(id)event sender:(id)sender {
    if (![_handler respondsToSelector:@selector(canAcceptDropForItem:withEvent:sender:)]) {
        return NO;
    }
    ECSBItem *item = _ECSBItemAtIndexInSender(index, sender);
    if (!item) {
        return NO;
    }
    return [_handler canAcceptDropForItem:[item clientItem] withEvent:event sender:self];
}

- (BOOL)performDropAtIndex:(unsigned long long)index withEvent:(id)event sender:(id)sender {
    if (![_handler respondsToSelector:@selector(performDropForItem:withEvent:sender:)]) {
        return NO;
    }
    ECSBItem *item = _ECSBItemAtIndexInSender(index, sender);
    if (!item) {
        return NO;
    }
    return [_handler performDropForItem:[item clientItem] withEvent:event sender:self];
}

- (id)_pageItemForClientItem:(id)clientItem {
    for (ECSBPageItem *pageItem in [_item items]) {
        if ([pageItem clientItem] == clientItem) {
            return pageItem;
        }
    }
    return nil;
}

- (id)_groupItemForClientItem:(id)clientItem onPage:(id)pageItem {
    for (ECSBItem *item in [pageItem items]) {
        if ([item clientItem] == clientItem) {
            return item;
        }
    }
    return nil;
}

- (id)itemForClientItem:(id)clientItem {
    return [_item itemForClientItem:clientItem];
}

- (void)setValue:(id)value forKey:(id)key ofItem:(id)clientItem {
    ECSBItem *item = [self itemForClientItem:clientItem];
    if (!item) {
        return;
    }
    ECSBItemLayer *itemLayer = [item itemLayer];
    id grandParent = [[item parent] parent];
    if (grandParent && [grandParent isKindOfClass:[ECSBGroupItem class]]) {
        [[(ECSBGroupItem *)grandParent itemLayer] setValue:value forKey:key ofItem:item];
    }
    [itemLayer setValue:value forKey:key];
}

- (void)_insertItem:(id)clientItem atIndex:(unsigned long long)index ofParentItem:(id)clientParent {
    NSString *kind = [_handler valueForKey:@"kind" ofItem:clientItem withInfo:nil];
    NSString *parentKind = [_handler valueForKey:@"kind" ofItem:clientParent withInfo:nil];
    ECSBItem *parentItem = [self itemForClientItem:clientParent];

    if ([kind isEqualToString:@"page"]) {
        if (clientParent != nil) {
            if ([parentKind isEqualToString:@"group"] && [parentItem isKindOfClass:[ECSBGroupItem class]]) {
                ECSBGroupItem *groupItem = (ECSBGroupItem *)parentItem;
                ECSBGroup *group = [groupItem group];
                ECSBPageItem *pageItem = [ECSBPageItem new];
                if (pageItem) {
                    [pageItem setClientItem:clientItem];
                    [pageItem setParent:groupItem];
                    if (index == NSNotFound) {
                        [group addPageItem:pageItem];
                    } else {
                        [group insertPageItem:pageItem atIndex:index];
                    }
                    ECSBGroupPager *groupPager = [group groupPager];
                    if (groupPager) {
                        BOOL disable = ECDisableActionsBegin();
                        [(ECSBGroupLayer *)[groupPager layer] layout];
                        ECDisableActionsEnd(disable);
                    }
                }
            }
            return;
        }

        ECSBPageItem *pageItem = [ECSBPageItem new];
        if (pageItem) {
            [pageItem setClientItem:clientItem];
            [pageItem setParent:_item];
            if (index == NSNotFound) {
                [self addPageItem:pageItem];
            } else {
                [self insertPageItem:pageItem atIndex:index];
            }
            BOOL disable = ECDisableActionsBegin();
            [(ECSBLayer *)[_pager layer] layout];
            ECDisableActionsEnd(disable);
        }
        return;
    }

    if (![parentKind isEqualToString:@"page"] || ![parentItem isKindOfClass:[ECSBPageItem class]]) {
        return;
    }

    ECSBPageItem *pageItem = (ECSBPageItem *)parentItem;
    ECSBItem *newItem = nil;
    if ([kind isEqualToString:@"group"]) {
        ECSBGroupItem *groupItem = [ECSBGroupItem new];
        if (groupItem) {
            [groupItem setClientItem:clientItem];
            [groupItem setParent:pageItem];
            [self _loadItemsForGroupItem:groupItem];
            newItem = groupItem;
        }
    } else if ([kind isEqualToString:@"item"]) {
        ECSBItem *sbItem = [ECSBItem new];
        if (sbItem) {
            [sbItem setClientItem:clientItem];
            [sbItem setParent:pageItem];
            newItem = sbItem;
        }
    }

    if (!newItem) {
        return;
    }

    if (index == NSNotFound) {
        [pageItem addItem:newItem];
    } else {
        [pageItem insertItem:newItem atIndex:index];
    }

    ECSBPage *page = [pageItem page];
    if (page) {
        NSUInteger itemIdx = [pageItem indexOfItem:newItem];
        ECSBGridLayer *gridLayer = [page gridLayer];
        if (gridLayer) {
            CALayer *itemLayer = [page makeLayerForLayer:gridLayer atIndex:itemIdx];
            if (itemLayer) {
                BOOL disable = ECDisableActionsBegin();
                [gridLayer insertItemLayer:itemLayer atIndex:itemIdx];
                ECDisableActionsEnd(disable);
            }
            [CATransaction begin];
            [CATransaction setCompletionBlock:^{
                void (^changes)(void) = ^{
                    [_pager processOverflows];
                };
                if ([_handler respondsToSelector:@selector(performChanges:)]) {
                    [_handler performChanges:changes];
                } else {
                    changes();
                }
            }];
            if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
                [CATransaction setAnimationDuration:5.0];
            }
            [gridLayer layerSourceInvalidated:page forRange:NSMakeRange(itemIdx, 1)];
            [_pager cleanupOverflowFromPage:page];
            [CATransaction commit];
        }
    }

    id grandParent = [[pageItem parent] parent];
    if ([grandParent isKindOfClass:[ECSBGroupItem class]]) {
        ECSBGroupItem *groupItem = (ECSBGroupItem *)grandParent;
        ECSBGroupItemLayer *groupItemLayer = [groupItem groupItemLayer];
        if (groupItemLayer) {
            CALayer *miniGrid = [groupItemLayer miniGridLayer];
            ECSBGroup *group = [groupItem group];
            BOOL disable = ECDisableActionsBegin();
            [(ECImageGridLayer *)miniGrid layerSourceInvalidated:group];
            ECDisableActionsEnd(disable);
        }
    }
}

- (void)addItem:(id)clientItem toParentItem:(id)clientParent {
    [self _insertItem:clientItem atIndex:NSNotFound ofParentItem:clientParent];
}

- (void)insertItem:(id)clientItem atIndex:(unsigned long long)index ofParentItem:(id)clientParent {
    [self _insertItem:clientItem atIndex:index ofParentItem:clientParent];
}

- (void)removeItem:(id)clientItem animating:(BOOL)animating {
    ECSBItem *item = [self itemForClientItem:clientItem];
    if (!item) {
        return;
    }
    id parent = [item parent];
    if (!parent) {
        return;
    }

    if ([item isKindOfClass:[ECSBPageItem class]]) {
        ECSBPageItem *pageItem = (ECSBPageItem *)item;
        ECSBPage *page = [pageItem page];
        id grandParent = [parent parent];
        if ([grandParent isKindOfClass:[ECSBGroupItem class]]) {
            ECSBGroupItem *groupItem = (ECSBGroupItem *)grandParent;
            ECSBGroup *group = [groupItem group];
            if (group) {
                ECSBGroupPager *groupPager = [group groupPager];
                if (page && groupPager) {
                    [group removePage:page forPager:groupPager];
                    BOOL disable = ECDisableActionsBegin();
                    [(ECSBGroupLayer *)[groupPager layer] layout];
                    ECDisableActionsEnd(disable);
                } else {
                    [groupItem removeItem:pageItem];
                }
                [group removeEmptyPages];
            }
        } else if ([parent isKindOfClass:[ECSBSpringboardItem class]]) {
            if (page) {
                [self removePage:page forPager:_pager];
                BOOL disable = ECDisableActionsBegin();
                [(ECSBLayer *)[_pager layer] layout];
                ECDisableActionsEnd(disable);
            } else {
                [(ECSBSpringboardItem *)parent removeItem:pageItem];
            }
        }
        return;
    }

    if ([item isKindOfClass:[ECSBGroupItem class]]) {
        ECSBGroupItem *groupItem = (ECSBGroupItem *)item;
        ECSBPageItem *pageItem = [groupItem parent];
        ECSBPage *page = [pageItem page];
        if (page) {
            ECSBGridLayer *gridLayer = [page gridLayer];
            if (gridLayer) {
                ECSBItemLayer *itemLayer = [groupItem itemLayer];
                void (^removeBlock)(void) = ^{
                    [CATransaction begin];
                    [CATransaction setCompletionBlock:^{
                        [gridLayer removeItemLayer:itemLayer];
                        [pageItem removeItem:groupItem];
                        BOOL disable = ECDisableActionsBegin();
                        [itemLayer removeFromSuperlayer];
                        ECDisableActionsEnd(disable);
                        [gridLayer layout];
                    }];
                    CFTimeInterval dur = ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) ? 5.0 : 0.5;
                    CFTimeInterval prev = [CATransaction animationDuration];
                    [CATransaction setAnimationDuration:dur];
                    [itemLayer setItem:nil];
                    [groupItem setItemLayer:nil];
                    [groupItem setClientItem:nil];
                    [itemLayer setOpacity:0.0f];
                    [itemLayer setTransform:CATransform3DMakeScale(0.1, 0.1, 1.0)];
                    [CATransaction setAnimationDuration:prev];
                    [CATransaction commit];
                };
                if ([_pager groupShown] && [_pager shownGroup] == [groupItem group]) {
                    [_pager addGroupClosedBlock:^(ECSBGroup *g, ECSBPager *p) {
                        removeBlock();
                    }];
                    [_pager hideGroup];
                } else {
                    removeBlock();
                }
            }
        }
        return;
    }

    if ([parent isKindOfClass:[ECSBPageItem class]]) {
        ECSBPageItem *pageItem = (ECSBPageItem *)parent;
        ECSBPage *page = [pageItem page];
        if (page) {
            ECSBGridLayer *gridLayer = [page gridLayer];
            if (gridLayer) {
                ECSBItemLayer *itemLayer = [item itemLayer];
                void (^removeBlock)(void) = ^{
                    [CATransaction begin];
                    [CATransaction setCompletionBlock:^{
                        [gridLayer removeItemLayer:itemLayer];
                        [pageItem removeItem:item];
                        BOOL disable = ECDisableActionsBegin();
                        [itemLayer removeFromSuperlayer];
                        ECDisableActionsEnd(disable);
                        [gridLayer layout];
                    }];
                    CFTimeInterval dur = ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) ? 5.0 : 0.5;
                    CFTimeInterval prev = [CATransaction animationDuration];
                    [CATransaction setAnimationDuration:dur];
                    [itemLayer setItem:nil];
                    [item setItemLayer:nil];
                    [item setClientItem:nil];
                    [itemLayer setOpacity:0.0f];
                    [itemLayer setTransform:CATransform3DMakeScale(0.1, 0.1, 1.0)];
                    [CATransaction setAnimationDuration:prev];
                    [CATransaction commit];
                };

                id grandParent = [pageItem parent];
                if ([grandParent isKindOfClass:[ECSBGroupItem class]]) {
                    ECSBGroupItem *groupItem = (ECSBGroupItem *)grandParent;
                    if ([item isKindOfClass:[ECSBGroupItem class]] && [_pager groupShown] && [_pager shownGroup] == [groupItem group]) {
                        [_pager addGroupClosedBlock:^(ECSBGroup *g, ECSBPager *p) {
                            removeBlock();
                        }];
                        [_pager hideGroup];
                    } else {
                        removeBlock();
                    }
                    ECSBGroupItemLayer *groupItemLayer = [groupItem groupItemLayer];
                    if (groupItemLayer) {
                        ECImageGridLayer *miniGrid = [groupItemLayer miniGridLayer];
                        ECSBGroup *group = [groupItem group];
                        BOOL disable = ECDisableActionsBegin();
                        [miniGrid layerSourceInvalidated:group];
                        ECDisableActionsEnd(disable);
                    }
                } else {
                    removeBlock();
                }
                return;
            }
        }
        [pageItem removeItem:item];
    }
}

- (void)replaceItem:(id)oldClientItem withItem:(id)newClientItem refetchingContents:(BOOL)refetch {
    NSString *oldKind = [_handler valueForKey:@"kind" ofItem:oldClientItem withInfo:nil];
    NSString *newKind = [_handler valueForKey:@"kind" ofItem:newClientItem withInfo:nil];
    if (![oldKind isEqualToString:newKind] || ![oldKind isEqualToString:@"item"]) {
        return;
    }
    ECSBItem *item = [self itemForClientItem:oldClientItem];
    if (!item) {
        return;
    }
    [item setClientItem:newClientItem];
    if (!refetch) {
        return;
    }
    id parent = [item parent];
    if (!parent || ![parent isKindOfClass:[ECSBPageItem class]]) {
        return;
    }
    ECSBPageItem *pageItem = (ECSBPageItem *)parent;
    ECSBPage *page = [pageItem page];
    if (page) {
        ECSBGridLayer *gridLayer = [page gridLayer];
        if (gridLayer && [item itemLayer]) {
            NSUInteger idx = [gridLayer itemIndexForLayer:[item itemLayer]];
            [gridLayer layerSourceInvalidated:page forRange:NSMakeRange(idx, 1)];
        }
    }
    id grandParent = [pageItem parent];
    if ([grandParent isKindOfClass:[ECSBGroupItem class]]) {
        ECSBGroupItem *groupItem = (ECSBGroupItem *)grandParent;
        ECSBGroupItemLayer *groupItemLayer = [groupItem groupItemLayer];
        if (groupItemLayer) {
            ECImageGridLayer *miniGrid = [groupItemLayer miniGridLayer];
            ECSBGroup *group = [groupItem group];
            BOOL disable = ECDisableActionsBegin();
            [miniGrid layerSourceInvalidated:group];
            ECDisableActionsEnd(disable);
        }
    }
}

- (void)confirmRemoveItem:(id)clientItem {
    ECSBItem *item = [self itemForClientItem:clientItem];
    if (item) {
        [_pager presentDeletionPanelForItem:item withEvent:nil];
    }
}

- (CGRect)globalBoundsOfIconForItem:(id)clientItem {
    CGRect result = CGRectZero;
    ECSBItem *item = [self itemForClientItem:clientItem];
    if (item) {
        ECSBItemLayer *itemLayer = [item itemLayer];
        if (itemLayer) {
            CALayer *imageLayer = [itemLayer imageLayer];
            if (imageLayer) {
                CALayer *superlayer = [imageLayer superlayer];
                CGRect frame = [imageLayer frame];
                if (superlayer) {
                    result = [superlayer convertRect:frame toLayer:nil];
                }
            }
        }
    }
    return result;
}

- (id)handler {
    return _handler;
}

- (void)setHandler:(id)handler {
    _handler = handler;
}

- (id)pager {
    return _pager;
}

- (BOOL)visible {
    return _visible;
}

- (float)scaleFactor {
    return _scaleFactor;
}

- (id)eventHandler {
    return _eventHandler;
}

- (BOOL)layoutRTL {
    return _layoutRTL;
}

@end
