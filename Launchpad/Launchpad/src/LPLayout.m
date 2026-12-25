/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@protocol LPLayoutItem <NSObject>
- (id)bundleIdentifier;
- (id)excludeListName;
- (BOOL)isStoreApp;
- (BOOL)addedByUser;
- (BOOL)isRestricted;
- (void)setIsRestricted:(BOOL)arg1;
@end

@interface LPRunnable (LPLayoutItemConformance) <LPLayoutItem>
@end
@implementation LPRunnable (LPLayoutItemConformance)
@end

@interface LPDownloadingApp (LPLayoutItemConformance) <LPLayoutItem>
@end
@implementation LPDownloadingApp (LPLayoutItemConformance)
@end

static NSDictionary *sLayoutDictionary = nil;
static NSArray *sSortDescriptors = nil;

static NSBundle *LPLayoutResourceBundle(void) {
    static NSBundle *bundle = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSBundle *mainBundle = [NSBundle mainBundle];
        if ([[mainBundle bundleIdentifier] isEqualToString:@"com.apple.dock"] ||
            [mainBundle pathForResource:@"LaunchPadLayout" ofType:@"plist"] != nil) {
            bundle = mainBundle;
        } else {
            bundle = [NSBundle bundleWithPath:@"/System/Library/CoreServices/Dock.app"];
            if (!bundle) {
                bundle = mainBundle;
            }
        }
    });
    return bundle;
}

@implementation LPLayout

+ (void)initialize {
    if (self == [LPLayout class]) {
        NSString *path = [LPLayoutResourceBundle() pathForResource:@"LaunchPadLayout" ofType:@"plist"];
        if (path) {
            sLayoutDictionary = [[NSDictionary alloc] initWithContentsOfFile:path];
        }
    }
}

+ (id)sortDescriptors {
    if (!sSortDescriptors) {
        NSSortDescriptor *descriptor = [NSSortDescriptor sortDescriptorWithKey:@"title"
                                                                     ascending:YES
                                                                    comparator:^NSComparisonResult(NSString *obj1, NSString *obj2) {
            CFIndex length = CFStringGetLength((__bridge CFStringRef)obj1);
            return (NSComparisonResult)CFStringCompareWithOptions(
                (__bridge CFStringRef)obj1,
                (__bridge CFStringRef)obj2,
                CFRangeMake(0, length),
                kCFCompareCaseInsensitive | kCFCompareLocalized | kCFCompareNumerically);
        }];
        sSortDescriptors = @[descriptor];
    }
    return sSortDescriptors;
}

- (id)initWithRootPage:(id)arg1
               sources:(id)arg2
       maxItemsPerPage:(unsigned long long)arg3
      maxItemsPerGroup:(unsigned long long)arg4 {
    self = [super init];
    if (self) {
        _rootPage = arg1;
        _maxPerPage = arg3;
        _maxPerGroupPage = arg4;
        _templateDictionary = sLayoutDictionary[[self layoutKey]];
        _excludeList = [[LPLayoutExcludeList alloc] initWithDictionary:_templateDictionary[@"exclude"]];
        _includeAsGameList = [[LPLayoutIncludeAsGameList alloc] initWithDictionary:_templateDictionary[@"includeAsGame"]];
        _rootPathsToDepth = [[NSMapTable alloc] initWithKeyOptions:NSPointerFunctionsStrongMemory
                                                      valueOptions:(NSPointerFunctionsOpaqueMemory | NSPointerFunctionsIntegerPersonality)
                                                          capacity:0];

        NSMutableArray *rootPaths = [NSMutableArray array];
        for (id source in (NSArray *)arg2) {
            if ([source isKindOfClass:[NSString class]]) {
                [rootPaths addObject:source];
                NSMapInsert(_rootPathsToDepth, (__bridge const void *)[rootPaths lastObject], (const void *)10000);
                if ([source isEqualToString:@"/Applications"]) {
                    [rootPaths addObject:@"/Applications/Utilities"];
                    NSMapInsert(_rootPathsToDepth, (__bridge const void *)[rootPaths lastObject], (const void *)10000);
                }
                if ([source isEqualToString:@"/System/Applications"]) {
                    [rootPaths addObject:@"/System/Applications/Utilities"];
                    NSMapInsert(_rootPathsToDepth, (__bridge const void *)[rootPaths lastObject], (const void *)10000);
                }
            }
        }
        _rootPaths = rootPaths;
        _currentTree = [LPAppTree new];

        Class appClass = [LPApp class];
        [_rootPage iterateChildren:^(id item, BOOL *stop) {
            if ([item isKindOfClass:appClass]) {
                [self _addApp:item toTree:self->_currentTree];
            }
        }];
    }
    return self;
}

- (id)layoutKey {
    return @"launchpad";
}

- (unsigned long long)excludeListVersion {
    return [_excludeList version];
}

- (unsigned long long)includeAsGameListVerison {
    return [_includeAsGameList version];
}

- (unsigned long long)curationVerison {
    return (unsigned long long)[_templateDictionary[@"layout"][@"version"] integerValue];
}

- (void)fixupItemsPerPageAndGroup {
    NSArray *pages = [[_rootPage children] copy];
    NSMutableDictionary *autoGeneratedGroupsByTitle = [NSMutableDictionary dictionary];

    for (LPPage *page in pages) {
        for (LPItem *item in [[page children] copy]) {
            if ([item isGroup]) {
                LPGroup *group = (LPGroup *)item;
                [self _ensureSizeOfPagesOnRoot:group maxPerPage:_maxPerGroupPage];
                if ([group autoGenerated]) {
                    NSString *title = [group title];
                    NSMutableArray *list = autoGeneratedGroupsByTitle[title];
                    if (!list) {
                        list = [NSMutableArray array];
                        autoGeneratedGroupsByTitle[title] = list;
                    }
                    [list addObject:group];
                }
            }
        }
    }

    for (NSMutableArray *groups in [autoGeneratedGroupsByTitle allValues]) {
        if ([groups count] > 1) {
            LPGroup *firstGroup = [groups firstObject];
            [groups removeObjectAtIndex:0];
            for (LPGroup *otherGroup in groups) {
                for (LPPage *otherPage in [[otherGroup children] copy]) {
                    for (LPItem *child in [[otherPage children] copy]) {
                        LPPage *destPage = [firstGroup firstAvailablePageWithMaxCount:_maxPerGroupPage createIfNecessary:NO];
                        if (!destPage) {
                            destPage = [[LPPage alloc] initWithItems:nil];
                            [[firstGroup children] addObject:destPage];
                            if (_pageAdded) {
                                ((void (^)(id, NSUInteger))_pageAdded)(destPage, [[firstGroup children] count] - 1);
                            }
                        }
                        [[destPage children] addObject:child];
                        if (_itemMoved) {
                            ((void (^)(id, NSUInteger))_itemMoved)(child, [[destPage children] count] - 1);
                        }
                    }
                }
                for (LPPage *otherPage in [[otherGroup children] copy]) {
                    [[otherGroup children] removeObjectIdenticalTo:otherPage];
                }
                [[[otherGroup parentContainer] children] removeObjectIdenticalTo:otherGroup];
                if (_itemRemoved) {
                    ((void (^)(id))_itemRemoved)(otherGroup);
                }
            }
        }
    }

    [self _ensureSizeOfPagesOnRoot:_rootPage maxPerPage:_maxPerPage];

    NSMutableArray *rootChildren = [_rootPage children];
    for (LPPage *page in [rootChildren copy]) {
        if ([rootChildren count] < 2) {
            break;
        }
        if ([[page children] count] == 0) {
            [rootChildren removeObject:page];
            if (_itemRemoved) {
                ((void (^)(id))_itemRemoved)(page);
            }
        }
    }
}

- (void)_ensureSizeOfPagesOnRoot:(id)arg1 maxPerPage:(unsigned long long)arg2 {
    LPGroup *root = arg1;
    NSArray *pages = [[root children] copy];
    for (LPPage *page in pages) {
        LPPage *currentPage = page;
        NSUInteger count = [[currentPage children] count];
        while (count > arg2) {
            NSUInteger pageIdx = [[root children] indexOfObjectIdenticalTo:currentPage];
            NSIndexSet *overflowIndexes = [NSIndexSet indexSetWithIndexesInRange:NSMakeRange(arg2, count - arg2)];
            NSArray *overflowItems = [[currentPage children] objectsAtIndexes:overflowIndexes];

            // If a following page already exists with room for the overflow items,
            // spill into its front instead of inserting a sparse 1-item page between pages.
            LPPage *nextPage = (pageIdx + 1 < [[root children] count]) ? [[root children] objectAtIndex:pageIdx + 1] : nil;
            if (nextPage && [[nextPage children] count] + [overflowItems count] <= arg2) {
                NSUInteger idx = 0;
                for (id item in overflowItems) {
                    [[nextPage children] insertObject:item atIndex:idx];
                    if (_itemMoved) {
                        ((void (^)(id, NSUInteger))_itemMoved)(item, idx);
                    }
                    idx++;
                }
                break;
            }

            LPPage *newPage = [[LPPage alloc] initWithItems:nil];
            [[root children] insertObject:newPage atIndex:pageIdx + 1];
            if (_pageAdded) {
                ((void (^)(id, NSUInteger))_pageAdded)(newPage, pageIdx + 1);
            }
            NSUInteger idx = 0;
            for (id item in overflowItems) {
                [[newPage children] addObject:item];
                if (_itemMoved) {
                    ((void (^)(id, NSUInteger))_itemMoved)(item, idx);
                }
                idx++;
            }
            currentPage = newPage;
            count = [[currentPage children] count];
        }
    }
}

- (void)_applyExcludeList:(id)arg1 {
    void (^itemExcludedBlock)(id) = arg1;
    Protocol *layoutItemProto = @protocol(LPLayoutItem);
    Class pageClass = [LPPage class];
    NSMutableSet *excludedItems = [NSMutableSet set];
    NSMutableSet *emptyGroups = [NSMutableSet set];
    NSMutableSet *emptyPages = [NSMutableSet set];

    [_rootPage iterateChildren:^(id item, BOOL *stop) {
        if ([item conformsToProtocol:layoutItemProto]) {
            if ([self->_excludeList itemExcluded:item]) {
                [excludedItems addObject:item];
            }
        }
    }];

    for (LPItem *item in excludedItems) {
        id parentContainer = [item parentContainer];
        itemExcludedBlock(item);
        if ([parentContainer isEmpty]) {
            if ([parentContainer isKindOfClass:pageClass]) {
                [emptyPages addObject:parentContainer];
            } else {
                [emptyGroups addObject:parentContainer];
            }
        }
    }

    for (LPGroup *group in emptyGroups) {
        LPPage *parentPage = [group parentPage];
        [[parentPage children] removeObject:group];
        if ([[parentPage children] count] == 0) {
            [emptyPages addObject:parentPage];
        }
    }

    for (LPPage *page in emptyPages) {
        if ([[_rootPage children] count] > 1) {
            [[_rootPage children] removeObject:page];
        }
    }
}

- (void)_applyIncludeAsGameList:(id)arg1 {
    void (^itemIncludedBlock)(id) = arg1;
    Protocol *layoutItemProto = @protocol(LPLayoutItem);
    NSMutableSet *includedItems = [NSMutableSet set];

    [_rootPage iterateChildren:^(id item, BOOL *stop) {
        if ([item conformsToProtocol:layoutItemProto]) {
            if ([self->_includeAsGameList itemIncluded:item]) {
                [includedItems addObject:item];
            }
        }
    }];

    for (id item in includedItems) {
        itemIncludedBlock(item);
    }
}

- (BOOL)_iterateCurateEntries:(id)arg1 entryBlock:(id)arg2 {
    BOOL (^entryBlock)(NSDictionary *, BOOL) = arg2;
    for (NSDictionary *entry in (NSArray *)arg1) {
        BOOL isGroup = [entry[@"type"] isEqualToString:@"group"];
        if (!entryBlock(entry, isGroup)) {
            return NO;
        }
        if (isGroup) {
            if (![self _iterateCurateEntries:entry[@"contents"] entryBlock:entryBlock]) {
                return NO;
            }
        }
    }
    return YES;
}

- (void)_curateAppleApps:(unsigned long long)arg1 {
    NSArray *rootPages = [_rootPage children];
    if ([rootPages count] == 0) {
        return;
    }
    LPPage *firstPage = rootPages[0];
    if (!firstPage) {
        return;
    }

    LPGroup *purgatory = [_rootPage purgatory];
    LPAppTree *curatedTree = [LPAppTree new];
    NSArray *mainPageEntries = _templateDictionary[@"layout"][@"mainPage"];
    NSMutableDictionary *groupAliasesByTitle = [NSMutableDictionary dictionary];
    NSMutableArray *purgatoryChildren = [purgatory children];

    void (^moveToPurgatory)(NSString *, NSSet *) = ^(NSString *bundleID, NSSet *allowedGroupTitles) {
        for (LPAppTreeApp *node in [self->_currentTree nodesForBundleIdentifier:bundleID]) {
            LPItem *app = [node app];
            id parentContainer = [app parentContainer];
            LPGroup *parentGroup = [app parentGroup];
            NSString *parentGroupTitle = [parentGroup title];
            if (parentContainer != purgatory) {
                BOOL shouldMove = NO;
                if (parentContainer != nil && [rootPages indexOfObjectIdenticalTo:parentContainer] != NSNotFound) {
                    shouldMove = YES;
                } else if (parentGroupTitle != nil && [allowedGroupTitles containsObject:parentGroupTitle]) {
                    shouldMove = YES;
                }
                if (shouldMove) {
                    [purgatoryChildren addObject:app];
                    [curatedTree addApp:app];
                    if (parentGroup && [parentGroup isEmpty]) {
                        [[[parentGroup parentPage] children] removeObject:parentGroup];
                    }
                }
            }
        }
    };

    [self _iterateCurateEntries:mainPageEntries entryBlock:^BOOL(NSDictionary *entry, BOOL isGroup) {
        NSString *bundleID = entry[@"bundleid"];
        if (bundleID) {
            moveToPurgatory(bundleID, nil);
        }
        if (isGroup) {
            NSString *title = entry[@"title"] ?: @"";
            NSString *localizedTitle = [[NSBundle mainBundle] localizedStringForKey:title value:@"" table:nil] ?: @"";
            NSString *alias = entry[@"alias"] ?: @"";
            NSString *localizedAlias = [[NSBundle mainBundle] localizedStringForKey:alias value:@"" table:nil] ?: @"";
            NSSet *titleSet = [NSSet setWithArray:@[localizedTitle, localizedAlias, title, alias]];
            groupAliasesByTitle[title] = titleSet;
            [self _iterateCurateEntries:entry[@"contents"] entryBlock:^BOOL(NSDictionary *subEntry, BOOL subIsGroup) {
                NSString *subBundleID = subEntry[@"bundleid"];
                if (subBundleID) {
                    moveToPurgatory(subBundleID, titleSet);
                }
                return YES;
            }];
        }
        return YES;
    }];

    [self _insertFirstPageApplications:curatedTree];
}

- (BOOL)layoutForInitial:(id)arg1 {
    LPAppTree *tree = [LPAppTree new];
    callAddedBlocks = NO;
    NSArray *filtered = [self _itemsFilteringIgnoredItems:arg1];
    [self _addApps:filtered toTree:_currentTree];
    [tree addApps:filtered];

    os_log_t log = LPLogSpringboard();
    if (os_log_type_enabled(log, OS_LOG_TYPE_DEBUG)) {
        os_log_debug(log, "Inital Layout made from apps:");
        os_log_debug(log, "%@", [tree treeDescription]);
    }

    [self _addAllFirstPageApplications:tree];
    [self _addBetaApplications:tree withOptions:0x20];
    [self _addGameApplications:tree withOptions:0x20];
    [self _addAppleApplications:tree withOptions:0x20];
    [self _layoutTree:tree withOptions:2];
    callAddedBlocks = YES;
    return YES;
}

- (BOOL)layoutItemsToNextAvailableSpace:(id)arg1 withOptions:(unsigned long long)arg2 {
    LPAppTree *tree = [LPAppTree new];
    callAddedBlocks = ((arg2 & 8) == 0);
    NSArray *filtered = arg1;
    if ((arg2 & 0x10) == 0) {
        filtered = [self _itemsFilteringIgnoredItems:arg1];
    }
    [self _addApps:filtered toTree:_currentTree];
    [tree addApps:filtered];

    os_log_t log = LPLogSpringboard();
    if (os_log_type_enabled(log, OS_LOG_TYPE_DEBUG)) {
        os_log_debug(log, "Add apps:");
        os_log_debug(log, "%@", [tree treeDescription]);
    }

    [self _addBetaApplications:tree withOptions:0x20];
    [self _addGameApplications:tree withOptions:0x20];
    [self _addAppleApplications:tree withOptions:0x20];
    [self _layoutTree:tree withOptions:arg2];

    NSMutableArray *groups = [NSMutableArray array];
    for (id item in filtered) {
        if ([item isGroup]) {
            [groups addObject:item];
        }
    }
    if ([groups count] != 0) {
        [self _layoutItemsToNextAvailableSpace:groups withOptions:0];
    }
    callAddedBlocks = YES;
    return YES;
}

- (id)groupForKind:(unsigned long long)arg1 {
    __block LPGroup *foundGroup = nil;
    Class groupClass = [LPGroup class];
    [_rootPage iterateChildren:^(id item, BOOL *stop) {
        if ([item isKindOfClass:groupClass]) {
            LPGroup *group = (LPGroup *)item;
            if ([group kind] == arg1) {
                foundGroup = group;
                if (stop) {
                    *stop = YES;
                }
            }
        }
    }];
    return foundGroup;
}

- (void)fixupLayoutWithExcludeListVersion:(unsigned long long)arg1
                 includeAsGameListVersion:(unsigned long long)arg2
                          curationVersion:(unsigned long long)arg3
                             itemExcluded:(id)arg4
                       itemIncludedAsGame:(id)arg5
                              changesMade:(id)arg6 {
    unsigned long long curExcludeVersion = [self excludeListVersion];
    if (arg1 < curExcludeVersion) {
        [self _applyExcludeList:arg4];
    }
    unsigned long long curGameVersion = [self includeAsGameListVerison];
    if (arg2 < curGameVersion) {
        [self _applyIncludeAsGameList:arg5];
    }
    if (arg3 == 1) {
        [self _curateAppleApps:1];
    }
    void (^changesMadeBlock)(BOOL, BOOL, BOOL) = arg6;
    if (changesMadeBlock) {
        changesMadeBlock(arg1 < curExcludeVersion, arg2 < curGameVersion, arg3 == 1);
    }
    [self fixupItemsPerPageAndGroup];
}

- (id)debugDump {
    return [_rootPage debugDescription];
}

- (id)_itemsFilteringIgnoredItems:(id)arg1 {
    Protocol *layoutItemProto = @protocol(LPLayoutItem);
    NSUInteger count = [arg1 count];
    NSMutableArray *kept = [NSMutableArray arrayWithCapacity:count];
    NSMutableArray *excluded = [NSMutableArray arrayWithCapacity:count];

    for (id item in (NSArray *)arg1) {
        if ([item conformsToProtocol:layoutItemProto] && [_excludeList itemExcluded:item]) {
            [excluded addObject:item];
        } else {
            [kept addObject:item];
        }
    }

    if (_itemNotAdded) {
        void (^notAddedBlock)(id) = _itemNotAdded;
        for (id item in excluded) {
            notAddedBlock(item);
        }
    }
    return kept;
}

- (void)_addApp:(id)arg1 toTree:(id)arg2 {
    LPAppTreeApp *node = [arg2 addApp:arg1];
    NSString *parentPath = [[node parent] path];
    unsigned long long depth = [node depth];
    for (NSString *rootPath in _rootPaths) {
        if ([parentPath hasPrefix:rootPath] &&
            (![rootPath isEqualToString:@"/Applications"] || ![parentPath hasPrefix:@"/Applications/Utilities"]) &&
            (![rootPath isEqualToString:@"/System/Applications"] || ![parentPath hasPrefix:@"/System/Applications/Utilities"])) {
            unsigned long long existingDepth = (unsigned long long)(uintptr_t)NSMapGet(_rootPathsToDepth, (__bridge const void *)rootPath);
            if (depth < existingDepth) {
                NSMapInsert(_rootPathsToDepth, (__bridge const void *)rootPath, (const void *)(uintptr_t)depth);
            }
            break;
        }
    }
}

- (void)_addApps:(id)arg1 toTree:(id)arg2 {
    Class groupClass = [LPGroup class];
    for (id item in (NSArray *)arg1) {
        if ([item isKindOfClass:groupClass]) {
            [self _addApps:[(LPGroup *)item children] toTree:arg2];
        } else {
            [self _addApp:item toTree:arg2];
        }
    }
}

- (void)_processEntries:(id)arg1 intoParent:(id)arg2 withAppTree:(id)arg3 {
    LPAppTree *tree = arg3;
    for (NSDictionary *entry in (NSArray *)arg1) {
        NSString *type = entry[@"type"];
        if ([type isEqualToString:@"group"]) {
            NSString *title = entry[@"title"];
            NSArray *contents = entry[@"contents"];
            if ([title length] != 0 && [arg2 isKindOfClass:[LPPage class]]) {
                if ([contents count] != 0) {
                    NSString *localizedTitle = [[NSBundle mainBundle] localizedStringForKey:title value:@"" table:nil];
                    LPGroup *group = [[LPGroup alloc] initGroupWithTitle:localizedTitle andChildren:nil];
                    LPPage *groupPage = [[LPPage alloc] initWithItems:nil];
                    [[arg2 children] addObject:group];
                    [[group children] addObject:groupPage];
                    [self _processEntries:contents intoParent:group withAppTree:tree];
                    [group setAutoGenerated:YES];
                }
            } else {
                NSLog(@"*********LaunchPadLayout.plist corrupt. Please file a bug.*******");
            }
        } else {
            BOOL pagesOnly = [arg2 pagesOnly];
            NSString *bundleID = entry[@"bundleid"];
            NSMutableArray *parentChildren = [arg2 children];
            NSArray *nodes = [[tree nodesForBundleIdentifier:bundleID] copy];
            for (LPAppTreeApp *node in nodes) {
                LPItem *app = [node app];
                if (pagesOnly) {
                    LPPage *page = [arg2 firstAvailablePageWithMaxCount:_maxPerGroupPage createIfNecessary:YES];
                    [[page children] addObject:app];
                } else {
                    [parentChildren addObject:app];
                }
                [tree removeApp:app];
            }
        }
    }
}

- (void)_addAllFirstPageApplications:(id)arg1 {
    NSArray *mainPageEntries = _templateDictionary[@"layout"][@"mainPage"];
    NSMutableArray *rootChildren = [_rootPage children];
    LPPage *firstPage = nil;
    if ([rootChildren count] != 0) {
        firstPage = rootChildren[0];
    }
    if (!firstPage) {
        firstPage = [[LPPage alloc] initWithItems:nil];
        [rootChildren addObject:firstPage];
    }
    [self _processEntries:mainPageEntries intoParent:firstPage withAppTree:arg1];
    [self fixupItemsPerPageAndGroup];

    for (int i = 0; i < 3; i++) {
        LPGroup *otherGroup = [[LPGroup alloc] initGroupWithTitle:@"Other" andChildren:nil];
        [[[_rootPage purgatory] children] addObject:otherGroup];
    }
}

- (void)_insertCuratedItems:(id)arg1 fromTree:(id)arg2 intoGroup:(id)arg3 {
    NSArray *entries = arg1;
    LPAppTree *tree = arg2;
    LPGroup *group = arg3;
    NSUInteger entryCount = [entries count];
    NSMutableDictionary *itemsByBundleID = [NSMutableDictionary dictionary];
    NSMutableDictionary *groupsByTitle = [NSMutableDictionary dictionary];
    Protocol *layoutItemProto = @protocol(LPLayoutItem);

    id (^findExistingItem)(NSDictionary *) = ^id(NSDictionary *entry) {
        if ([entry[@"type"] isEqualToString:@"group"]) {
            NSString *title = entry[@"title"];
            NSString *localizedTitle = [[NSBundle mainBundle] localizedStringForKey:title value:@"" table:nil];
            id existing = groupsByTitle[localizedTitle];
            if (!existing) {
                existing = groupsByTitle[title];
            }
            return existing;
        } else {
            NSString *bundleID = entry[@"bundleid"];
            if (!bundleID) {
                return nil;
            }
            return itemsByBundleID[bundleID];
        }
    };

    void (^insertItem)(id, NSInteger) = ^(id item, NSInteger index) {
        NSUInteger insertIdx = NSNotFound;
        if (index == 0) {
            insertIdx = 0;
        } else {
            NSUInteger forwardIdx = (NSUInteger)(index + 1);
            NSInteger backwardIdx = index - 1;
            BOOL canGoBack = (backwardIdx >= 0);
            BOOL canGoForward = (forwardIdx < entryCount);
            while (canGoBack || canGoForward) {
                if (canGoForward) {
                    id nextItem = findExistingItem(entries[forwardIdx]);
                    if (nextItem) {
                        NSUInteger pos = [[group children] indexOfObjectIdenticalTo:nextItem];
                        if (pos != NSNotFound) {
                            insertIdx = pos;
                            break;
                        }
                    }
                    forwardIdx++;
                }
                if (!canGoBack) {
                    insertIdx = 0;
                    break;
                }
                id prevItem = findExistingItem(entries[backwardIdx]);
                if (prevItem) {
                    NSUInteger pos = [[group children] indexOfObjectIdenticalTo:prevItem];
                    if (pos != NSNotFound) {
                        insertIdx = pos + 1;
                        break;
                    }
                }
                backwardIdx--;
                canGoBack = (backwardIdx >= 0);
                canGoForward = (forwardIdx < entryCount);
            }
        }

        if (insertIdx != NSNotFound) {
            [[group children] insertObject:item atIndex:insertIdx];
        } else {
            [[group children] addObject:item];
            insertIdx = [[group children] count] - 1;
        }

        if (self->_itemAdded) {
            ((void (^)(id, NSUInteger))self->_itemAdded)(item, insertIdx);
        }

        if ([item conformsToProtocol:layoutItemProto]) {
            NSString *bundleID = [item bundleIdentifier];
            if (bundleID) {
                itemsByBundleID[bundleID] = item;
            }
            [tree removeApp:item];
        }
    };

    [group iterateChildren:^(id item, BOOL *stop) {
        if ([item conformsToProtocol:layoutItemProto]) {
            NSString *bundleID = [item bundleIdentifier];
            if (bundleID && !itemsByBundleID[bundleID]) {
                itemsByBundleID[bundleID] = item;
            }
        } else if ([item isGroup]) {
            NSString *title = [item title];
            if (title && !groupsByTitle[title]) {
                groupsByTitle[title] = item;
            }
        }
    }];

    for (NSUInteger i = 0; i < entryCount; i++) {
        NSDictionary *entry = entries[i];
        if ([entry[@"type"] isEqualToString:@"group"]) {
            LPGroup *existingGroup = findExistingItem(entry);
            if (!existingGroup) {
                NSString *localizedTitle = [[NSBundle mainBundle] localizedStringForKey:entry[@"title"] value:@"" table:nil];
                existingGroup = [[LPGroup alloc] initGroupWithTitle:localizedTitle andChildren:nil];
                LPPage *firstPage = [[LPPage alloc] initWithItems:nil];
                [existingGroup setAutoGenerated:YES];
                insertItem(existingGroup, (NSInteger)i);
                groupsByTitle[[existingGroup title]] = existingGroup;
                [[existingGroup children] addObject:firstPage];
            }
            LPPage *targetPage = [[existingGroup children] firstObject];
            [self _insertCuratedItems:entry[@"contents"] fromTree:tree intoGroup:targetPage];
        } else {
            NSString *bundleID = entry[@"bundleid"];
            NSArray *nodes = [[tree nodesForBundleIdentifier:bundleID] copy];
            for (LPAppTreeApp *node in nodes) {
                insertItem([node app], (NSInteger)i);
            }
        }
    }
}

- (void)_insertFirstPageApplications:(id)arg1 {
    NSArray *mainPageEntries = _templateDictionary[@"layout"][@"mainPage"];
    NSArray *rootChildren = [_rootPage children];
    LPPage *firstPage = ([rootChildren count] != 0) ? rootChildren[0] : nil;
    [self _insertCuratedItems:mainPageEntries fromTree:arg1 intoGroup:firstPage];
    [self fixupItemsPerPageAndGroup];
}

- (void)_addAppleApplications:(id)arg1 withOptions:(unsigned long long)arg2 {
    LPAppTree *tree = arg1;
    NSMutableArray *itemsToLayout = [NSMutableArray array];
    NSMutableArray *groupPromises = [NSMutableArray arrayWithCapacity:0];

    void (^collectApps)(NSString *, BOOL, NSMutableArray *) = ^(NSString *path, BOOL appleOnly, NSMutableArray *dest) {
        [tree iterateAllAppsAtPath:path matching:^(LPAppTreeApp *node) {
            id app = [node app];
            NSString *lowerBundleID = [[app bundleIdentifier] lowercaseString];
            if (!appleOnly || [lowerBundleID hasPrefix:@"com.apple."]) {
                [dest addObject:app];
            }
        }];
    };

    _LPGroupPromise *(^makePromise)(NSString *, BOOL, NSString *) = ^_LPGroupPromise *(NSString *path, BOOL appleOnly, NSString *title) {
        NSMutableArray *found = [NSMutableArray array];
        collectApps(path, appleOnly, found);
        _LPGroupPromise *promise = nil;
        if ([found count] != 0) {
            promise = [[_LPGroupPromise alloc] initWithTitle:title kind:0];
            for (id app in found) {
                [[promise children] addObject:app];
                [tree removeApp:app];
            }
        }
        [[promise children] sortUsingDescriptors:[LPLayout sortDescriptors]];
        return promise;
    };

    NSString *serverTitle = [LPLayoutResourceBundle() localizedStringForKey:@"Server" value:@"" table:nil];
    _LPGroupPromise *serverPromise = makePromise(@"/Applications/Server", YES, serverTitle);
    if (serverPromise) {
        [groupPromises addObject:serverPromise];
    }

    _LPGroupPromise *appleInternalPromise = makePromise(@"/AppleInternal", NO, @"Apple Internal");
    if (appleInternalPromise) {
        [groupPromises addObject:appleInternalPromise];
    }

    [tree removeApps:itemsToLayout];
    [itemsToLayout sortUsingDescriptors:[LPLayout sortDescriptors]];
    [itemsToLayout addObjectsFromArray:groupPromises];
    if ([itemsToLayout count] != 0) {
        [self _layoutItemsToNextAvailableSpace:itemsToLayout withOptions:arg2];
    }
}

- (void)_addBetaApplications:(id)arg1 withOptions:(unsigned long long)arg2 {
    LPAppTree *tree = arg1;
    NSMutableArray *itemsToLayout = [NSMutableArray array];
    NSMutableArray *groupPromises = [NSMutableArray arrayWithCapacity:0];
    Class runnableClass = [LPRunnable class];
    Class downloadingAppClass = [LPDownloadingApp class];

    void (^collectBetaApps)(NSMutableArray *) = ^(NSMutableArray *dest) {
        [tree iterateAllAppsAtPath:@"/" matching:^(LPAppTreeApp *node) {
            id app = [node app];
            if ([app isKindOfClass:runnableClass]) {
                if (![(LPRunnable *)app notFound] && [(LPRunnable *)app isBeta]) {
                    [dest addObject:app];
                }
            } else if ([app isKindOfClass:downloadingAppClass]) {
                if ([(LPDownloadingApp *)app isBeta]) {
                    [dest addObject:app];
                }
            }
        }];
    };

    _LPGroupPromise *(^makePromise)(NSString *) = ^_LPGroupPromise *(NSString *title) {
        NSMutableArray *found = [NSMutableArray array];
        collectBetaApps(found);
        _LPGroupPromise *promise = nil;
        if ([found count] != 0) {
            promise = [[_LPGroupPromise alloc] initWithTitle:title kind:2];
            for (id app in found) {
                [[promise children] addObject:app];
                [tree removeApp:app];
            }
        }
        [[promise children] sortUsingDescriptors:[LPLayout sortDescriptors]];
        return promise;
    };

    NSString *title = [LPLayoutResourceBundle() localizedStringForKey:@"TestFlight" value:@"" table:nil];
    _LPGroupPromise *promise = makePromise(title);
    if (promise) {
        LPGroup *existingGroup = [self groupForKind:2];
        if (!existingGroup) {
            [_rootPage iterateChildren:^(id item, BOOL *stop) {
                if ([item isKindOfClass:runnableClass]) {
                    LPRunnable *runnable = (LPRunnable *)item;
                    if (![runnable notFound] && [runnable isBeta]) {
                        if ([runnable parentGroup] != existingGroup) {
                            [[promise children] insertObject:runnable atIndex:0];
                        }
                    }
                }
            }];
        }
        [groupPromises addObject:promise];
        [tree removeApps:itemsToLayout];
        [itemsToLayout sortUsingDescriptors:[LPLayout sortDescriptors]];
        [itemsToLayout addObjectsFromArray:groupPromises];
        if ([itemsToLayout count] != 0) {
            [self _layoutItemsToNextAvailableSpace:itemsToLayout withOptions:arg2];
        }
    }
}

- (void)_addGameApplications:(id)arg1 withOptions:(unsigned long long)arg2 {
    LPAppTree *tree = arg1;
    NSMutableArray *itemsToLayout = [NSMutableArray array];
    NSMutableArray *groupPromises = [NSMutableArray arrayWithCapacity:0];
    Class runnableClass = [LPRunnable class];
    Class downloadingAppClass = [LPDownloadingApp class];

    void (^collectGameApps)(NSMutableArray *) = ^(NSMutableArray *dest) {
        [tree iterateAllAppsAtPath:@"/" matching:^(LPAppTreeApp *node) {
            id app = [node app];
            if ([app isKindOfClass:runnableClass]) {
                if (![(LPRunnable *)app notFound]) {
                    if ([(LPRunnable *)app isGame] || [self->_includeAsGameList itemIncluded:app]) {
                        [dest addObject:app];
                    }
                }
            } else if ([app isKindOfClass:downloadingAppClass]) {
                if ([(LPDownloadingApp *)app isGame] || [self->_includeAsGameList itemIncluded:app]) {
                    [dest addObject:app];
                }
            }
        }];
    };

    _LPGroupPromise *(^makePromise)(NSString *) = ^_LPGroupPromise *(NSString *title) {
        NSMutableArray *found = [NSMutableArray array];
        collectGameApps(found);
        _LPGroupPromise *promise = nil;
        if ([found count] != 0) {
            promise = [[_LPGroupPromise alloc] initWithTitle:title kind:1];
            for (id app in found) {
                [[promise children] addObject:app];
                [tree removeApp:app];
            }
        }
        [[promise children] sortUsingDescriptors:[LPLayout sortDescriptors]];
        return promise;
    };

    NSString *title = [LPLayoutResourceBundle() localizedStringForKey:@"Games" value:@"" table:nil];
    _LPGroupPromise *promise = makePromise(title);
    if (promise) {
        LPGroup *existingGroup = [self groupForKind:1];
        if (!existingGroup) {
            [_rootPage iterateChildren:^(id item, BOOL *stop) {
                if ([item isKindOfClass:runnableClass]) {
                    LPRunnable *runnable = (LPRunnable *)item;
                    if (![runnable notFound] &&
                        ([runnable isGame] || [self->_includeAsGameList itemIncluded:runnable])) {
                        if ([runnable parentGroup] != existingGroup) {
                            [[promise children] insertObject:runnable atIndex:0];
                        }
                    }
                }
            }];
        }
        [groupPromises addObject:promise];
        [tree removeApps:itemsToLayout];
        [itemsToLayout sortUsingDescriptors:[LPLayout sortDescriptors]];
        [itemsToLayout addObjectsFromArray:groupPromises];
        if ([itemsToLayout count] != 0) {
            [self _layoutItemsToNextAvailableSpace:itemsToLayout withOptions:arg2];
        }
    }
}

- (void)_addSubTree:(id)arg1 forPath:(id)arg2 withOptions:(unsigned long long)arg3 {
    LPAppTree *subTree = arg1;
    NSString *path = arg2;

    BOOL excludeUtilities = NO;
    if ([path hasPrefix:@"/Applications"] && ![path hasPrefix:@"/Applications/Utilities"]) {
        excludeUtilities = YES;
    } else if ([path hasPrefix:@"/System/Applications"] && ![path hasPrefix:@"/System/Applications/Utilities"]) {
        excludeUtilities = YES;
    }

    unsigned long long rootDepth = (unsigned long long)(uintptr_t)NSMapGet(_rootPathsToDepth, (__bridge const void *)path);
    NSMutableArray *allNodes = [NSMutableArray arrayWithCapacity:0];
    NSMutableDictionary *deepAppsByFolder = [NSMutableDictionary dictionary];
    NSMutableDictionary *directSubfolderAppsByFolder = [NSMutableDictionary dictionary];

    [subTree iterateAllAppsAtPath:@"/" matching:^(LPAppTreeApp *node) {
        NSString *nodePath = [node path];
        if (([nodePath hasPrefix:@"/Applications/Utilities"] ||
             [nodePath hasPrefix:@"/System/Applications/Utilities"]) && excludeUtilities) {
            return;
        }
        [allNodes addObject:node];
    }];

    unsigned long long subFolderDepth = rootDepth + 1;
    unsigned long long layoutOptions = arg3 | 1;

    for (LPAppTreeApp *node in allNodes) {
        unsigned long long depth = [node depth];
        if (depth < subFolderDepth) {
            if ([path hasPrefix:@"/Applications/Utilities"] ||
                [path hasPrefix:@"/System/Applications/Utilities"]) {
                NSString *otherTitle = [LPLayoutResourceBundle() localizedStringForKey:@"Other" value:@"" table:nil];
                _LPGroupPromise *promise = [[_LPGroupPromise alloc] initWithTitle:otherTitle kind:0];
                [[promise children] addObject:[node app]];
                [self _layoutItemsToNextAvailableSpace:@[promise] withOptions:layoutOptions];
            } else {
                [self _layoutItemsToNextAvailableSpace:@[[node app]] withOptions:layoutOptions];
            }
            [subTree removeApp:[node app]];
        } else {
            LPAppTreeNode *folderNode = node;
            do {
                folderNode = [folderNode parent];
            } while ([folderNode depth] >= subFolderDepth);
            NSString *folderName = [folderNode localizedName];

            if (depth == subFolderDepth) {
                NSMutableArray *list = directSubfolderAppsByFolder[folderName];
                if (!list) {
                    list = [NSMutableArray array];
                    directSubfolderAppsByFolder[folderName] = list;
                }
                [list addObject:[node app]];
                [subTree removeApp:[node app]];
            } else {
                NSMutableArray *list = deepAppsByFolder[folderName];
                LPItem *app = [node app];
                if ([app isKindOfClass:[LPApp class]] && [(LPApp *)app uiElement]) {
                    if (_itemNotAdded) {
                        ((void (^)(id))_itemNotAdded)(app);
                    }
                } else {
                    if (!list) {
                        list = [NSMutableArray array];
                        deepAppsByFolder[folderName] = list;
                    }
                    [list addObject:app];
                }
                [subTree removeApp:app];
            }
        }
    }

    NSMutableSet *allFolderNames = [NSMutableSet set];
    [allFolderNames addObjectsFromArray:[deepAppsByFolder allKeys]];
    [allFolderNames addObjectsFromArray:[directSubfolderAppsByFolder allKeys]];
    NSArray *sortedFolderNames = [[allFolderNames allObjects] sortedArrayUsingSelector:@selector(compare:)];

    for (NSString *folderName in sortedFolderNames) {
        NSArray *directApps = directSubfolderAppsByFolder[folderName];
        NSArray *deepApps = deepAppsByFolder[folderName];
        NSMutableArray *toLayout = [NSMutableArray array];
        if ([directApps count] != 0) {
            [toLayout addObjectsFromArray:[directApps sortedArrayUsingDescriptors:[LPLayout sortDescriptors]]];
        }
        NSString *otherFmt = [LPLayoutResourceBundle() localizedStringForKey:@"%@ (Other)" value:@"" table:nil];
        NSString *otherFolderTitle = [NSString stringWithFormat:otherFmt, folderName];
        _LPGroupPromise *otherPromise = [[_LPGroupPromise alloc] initWithTitle:otherFolderTitle kind:0];
        if ([deepApps count] != 0) {
            [[otherPromise children] addObjectsFromArray:[deepApps sortedArrayUsingDescriptors:[LPLayout sortDescriptors]]];
            [toLayout addObject:otherPromise];
        }
        [self _layoutItemsToNextAvailableSpace:toLayout withOptions:layoutOptions];
    }
}

- (void)_processTree:(id)arg1 forPath:(id)arg2 withOptions:(unsigned long long)arg3 {
    LPAppTree *tree = arg1;
    LPAppTreeNode *subNode = [tree subNodeAtPath:arg2];
    NSMutableArray *remainingApps = [NSMutableArray array];

    for (LPAppTreeNode *child in [[subNode children] copy]) {
        NSString *childPath = [child path];
        LPAppTree *splitTree = [tree splitOutTreeAtPath:childPath];
        [self _addSubTree:splitTree forPath:arg2 withOptions:arg3];
        [splitTree iterateAllAppsAtPath:@"/" matching:^(LPAppTreeApp *appNode) {
            [remainingApps addObject:[appNode app]];
        }];
    }
    [tree addApps:remainingApps];
}

- (void)_layoutTree:(id)arg1 withOptions:(unsigned long long)arg2 {
    LPAppTree *tree = arg1;
    NSMutableArray *remainingApps = [NSMutableArray arrayWithCapacity:0];
    for (NSString *rootPath in _rootPaths) {
        [self _processTree:tree forPath:rootPath withOptions:arg2];
    }
    [tree iterateAllAppsAtPath:@"/" matching:^(LPAppTreeApp *appNode) {
        [remainingApps addObject:[appNode app]];
    }];
    [remainingApps sortUsingDescriptors:[LPLayout sortDescriptors]];
    if ([remainingApps count] != 0) {
        [self _layoutItemsToNextAvailableSpace:remainingApps withOptions:arg2];
    }
    os_log_t log = LPLogSpringboard();
    if (os_log_type_enabled(log, OS_LOG_TYPE_DEBUG)) {
        os_log_debug(log, "%@", [_rootPage debugDescription]);
    }
}

- (void)_moveUtilitiesToOthersFolder {
}

- (BOOL)_layoutItemsToNextAvailableSpace:(id)arg1 withOptions:(unsigned long long)arg2 {
    NSArray *items = arg1;
    NSUInteger itemCount = [items count];
    BOOL keepTogether = ((arg2 & 1) != 0) && (itemCount < _maxPerPage);
    NSMutableArray *rootPages = [_rootPage children];
    NSUInteger rootPageCount = [rootPages count];
    Class promiseClass = [_LPGroupPromise class];

    LPPage *currentPage = nil;
    NSUInteger pageIndex = 0;
    if ((arg2 & 2) == 0 && rootPageCount != 0) {
        pageIndex = 0;
        currentPage = rootPages[0];
    } else if ((arg2 & 2) != 0 && [rootPages count] >= 2) {
        pageIndex = 1;
        currentPage = rootPages[1];
    }

    if (keepTogether && currentPage != nil) {
        while (currentPage != nil) {
            if ([[currentPage children] count] + itemCount <= _maxPerPage) {
                break;
            }
            pageIndex++;
            if (pageIndex >= [rootPages count]) {
                currentPage = nil;
                break;
            }
            currentPage = rootPages[pageIndex];
        }
    }

    for (id item in items) {
        BOOL isPromise = [item isKindOfClass:promiseClass];
        if (isPromise) {
            _LPGroupPromise *promise = (_LPGroupPromise *)item;
            NSString *promiseTitle = [promise title];
            BOOL mergedIntoExisting = NO;
            for (LPPage *page in [_rootPage children]) {
                for (LPItem *child in [page children]) {
                    if ([child isGroup] && [[child title] isEqualToString:promiseTitle]) {
                        LPGroup *existingGroup = (LPGroup *)child;
                        [existingGroup setKind:[promise kind]];
                        for (id promiseChild in [promise children]) {
                            LPPage *groupPage = [existingGroup firstAvailablePageWithMaxCount:_maxPerGroupPage createIfNecessary:NO];
                            if (!groupPage) {
                                groupPage = [[LPPage alloc] initWithItems:nil];
                                [[existingGroup children] addObject:groupPage];
                                if (_pageAdded && callAddedBlocks) {
                                    ((void (^)(id, NSUInteger))_pageAdded)(groupPage, [[existingGroup children] count]);
                                }
                            }
                            NSMutableArray *groupPageChildren = [groupPage children];
                            [groupPageChildren addObject:promiseChild];
                            if (_itemAdded && callAddedBlocks) {
                                ((void (^)(id, NSUInteger))_itemAdded)(promiseChild, [groupPageChildren count]);
                            }
                        }
                        mergedIntoExisting = YES;
                    }
                }
            }
            if (mergedIntoExisting) {
                continue;
            }
        }

        while (!currentPage || [[currentPage children] count] >= _maxPerPage) {
            pageIndex++;
            if (pageIndex < [rootPages count]) {
                currentPage = rootPages[pageIndex];
            } else {
                currentPage = [[LPPage alloc] initWithItems:nil];
                [rootPages addObject:currentPage];
                if (_pageAdded && callAddedBlocks) {
                    ((void (^)(id, NSUInteger))_pageAdded)(currentPage, [rootPages count] - 1);
                }
            }
        }

        id addedItem = item;
        NSUInteger newCount = 0;
        if (isPromise) {
            _LPGroupPromise *promise = (_LPGroupPromise *)item;
            LPGroup *group = [[LPGroup alloc] initGroupWithTitle:[promise title] andChildren:nil];
            [group setAutoGenerated:YES];
            [group setKind:[promise kind]];
            [[currentPage children] addObject:group];
            for (id promiseChild in [promise children]) {
                LPPage *groupPage = [group firstAvailablePageWithMaxCount:_maxPerGroupPage createIfNecessary:YES];
                [[groupPage children] addObject:promiseChild];
            }
            newCount = [[currentPage children] count];
            addedItem = group;
        } else {
            [[currentPage children] addObject:item];
            newCount = [[currentPage children] count];
        }

        if (_itemAdded && callAddedBlocks) {
            ((void (^)(id, NSUInteger))_itemAdded)(addedItem, newCount - 1);
        }
    }

    return YES;
}

- (id)rootPage {
    return _rootPage;
}

- (unsigned long long)maxPerPage {
    return _maxPerPage;
}

- (unsigned long long)maxPerGroupPage {
    return _maxPerGroupPage;
}

- (id)pageAddedBlock {
    return _pageAdded;
}

- (void)setPageAddedBlock:(id)arg1 {
    _pageAdded = [arg1 copy];
}

- (id)itemAddedBlock {
    return _itemAdded;
}

- (void)setItemAddedBlock:(id)arg1 {
    _itemAdded = [arg1 copy];
}

- (id)itemNotAddedBlock {
    return _itemNotAdded;
}

- (void)setItemNotAddedBlock:(id)arg1 {
    _itemNotAdded = [arg1 copy];
}

- (id)itemMoved {
    return _itemMoved;
}

- (void)setItemMoved:(id)arg1 {
    _itemMoved = [arg1 copy];
}

- (id)itemRemoved {
    return _itemRemoved;
}

- (void)setItemRemoved:(id)arg1 {
    _itemRemoved = [arg1 copy];
}

@end
