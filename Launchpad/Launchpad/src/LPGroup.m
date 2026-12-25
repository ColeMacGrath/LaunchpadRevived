/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@protocol LPItemContainer <NSObject>
- (NSMutableArray *)children;
- (BOOL)pagesOnly;
- (BOOL)isEmpty;
@end

@protocol LPItemProgress <NSObject>
- (float)progress;
- (void)setProgress:(float)progress;
- (long long)progressState;
- (double)progressTotalBytes;
- (double)progressDownloadedBytes;
- (BOOL)progressHasPostProcessing;
@end

@interface LPGroup () <LPItemContainer, LPItemProgress>
@end

static int kLPGroupProgressKVOContext = 0;
static int kLPGroupStatusLabelKVOContext = 0;

static BOOL LPObjectConformsToProgress(id obj) {
    return [obj conformsToProtocol:@protocol(LPItemProgress)] ||
           [obj isKindOfClass:[LPDownloadingApp class]];
}

@implementation LPGroup

#pragma mark - LPStorage Category Methods

- (id)initWithSQLStatement:(sqlite3_stmt *)stmt withColumn:(int *)column {
    self = [super initWithSQLStatement:stmt withColumn:column];
    if (self) {
        int col = *column;
        *column = col + 1;
        const unsigned char *titleText = sqlite3_column_text(stmt, col);
        if (titleText != NULL) {
            _title = [[NSString alloc] initWithUTF8String:(const char *)titleText];
        }
        _effectiveProgress = -1.0f;
    }
    return self;
}

- (long long)storageType {
    return 2;
}

- (id)storageCreationProperties {
    static NSArray *sProperties = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sProperties = @[ @"title" ];
    });
    return sProperties;
}

- (id)storageTable {
    return @"groups";
}

- (void)insertIntoStorage:(id)storage parent:(id)parentUUID withOrder:(long long)order {
    [super insertIntoStorage:storage parent:parentUUID withOrder:order];
    NSInteger idx = 0;
    for (LPItem *child in [self storageChildren]) {
        [child insertIntoStorage:storage parent:[self uuid] withOrder:idx];
        idx++;
    }
}

#pragma mark - Lifecycle & Copying

- (id)init {
    return [self initGroupWithTitle:nil andChildren:nil];
}

- (id)initWithTitle:(id)title {
    [[NSAssertionHandler currentHandler] handleFailureInMethod:_cmd
                                                        object:self
                                                          file:@"LPGroup.m"
                                                    lineNumber:45
                                                   description:@"%s: should not be called on %@. Use initeGroupWithTitle:andChildren:",
                                                               "-[LPGroup initWithTitle:]",
                                                               [self class]];
    return nil;
}

- (id)initGroupWithTitle:(id)title andChildren:(id)children {
    self = [super initWithTitle:title];
    if (self) {
        _effectiveProgress = -1.0f;
        _effectiveProgressState = 0;
        _children = [[NSMutableArray alloc] initWithCapacity:0];
        if (children != nil) {
            [[self children] addObjectsFromArray:children];
        }
    }
    return self;
}

- (id)snapshotForStorage:(BOOL)forStorage deepCopy:(BOOL)deepCopy {
    LPGroup *copy = [super snapshotForStorage:forStorage deepCopy:deepCopy];
    if (deepCopy) {
        NSMutableArray *childrenCopy = [[NSMutableArray alloc] initWithCapacity:[_children count]];
        for (LPItem *child in _children) {
            LPItem *childCopy = [child snapshotForStorage:forStorage deepCopy:YES];
            [childCopy setParentContainer:self];
            [childrenCopy addObject:childCopy];
        }
        copy->_children = childrenCopy;
    }
    return copy;
}

- (void)dealloc {
    if (![self isSnapshot]) {
        for (LPItem *child in _children) {
            if (LPObjectConformsToProgress(child)) {
                [child removeObserver:self forKeyPath:@"progress"];
            }
            [child removeObserver:self forKeyPath:@"statusLabel"];
        }
    }
}

#pragma mark - Group State & Flags

- (BOOL)isGroup {
    return YES;
}

- (BOOL)pagesOnly {
    return YES;
}

- (BOOL)isEmpty {
    NSUInteger count = [[self children] count];
    if (count == 0) {
        return YES;
    }
    if (count == 1) {
        id firstChild = [self children][0];
        if ([firstChild isKindOfClass:[LPPage class]]) {
            return [firstChild isEmpty];
        }
        return NO;
    }
    return NO;
}

- (void)_setValue:(BOOL)value forFlag:(unsigned long long)flag {
    unsigned long long flags = [self flags];
    BOOL isSet = ((flags & flag) != 0);
    if (isSet == value) {
        return;
    }
    unsigned long long newFlags = value ? (flags | flag) : (flags & ~flag);
    [self setFlags:newFlags];
}

- (BOOL)userManipulated {
    // Dock.app binary at 0x10011bbe0 invokes [self flags] and returns NO (likely `([self flags] & 2) == 1` in original source)
    (void)[self flags];
    return NO;
}

- (void)setUserManipulated:(BOOL)userManipulated {
    [self _setValue:userManipulated forFlag:2];
}

- (BOOL)autoGenerated {
    return ([self flags] & 1) != 0;
}

- (void)setAutoGenerated:(BOOL)autoGenerated {
    [self _setValue:autoGenerated forFlag:1];
}

- (unsigned long long)kind {
    if (([self flags] & 8) != 0) {
        return 2;
    }
    return (([self flags] >> 2) & 1);
}

- (void)setKind:(unsigned long long)kind {
    BOOL flag8 = (kind == 2);
    BOOL flag4 = (kind == 1);
    [self _setValue:flag8 forFlag:8];
    [self _setValue:flag4 forFlag:4];
}

- (id)category {
    return nil;
}

#pragma mark - KVC Mutable Array Accessors

- (unsigned long long)countOfSynthesizedChildren {
    return [_children count];
}

- (id)objectInSynthesizedChildrenAtIndex:(unsigned long long)index {
    return _children[(NSUInteger)index];
}

- (void)insertObject:(id)object inSynthesizedChildrenAtIndex:(unsigned long long)index {
    id oldParent = [object parentContainer];

    os_log_t log = LPLogSpringboard();
    if (os_log_type_enabled(log, OS_LOG_TYPE_INFO)) {
        os_log_info(log, "INSERT: object: %@ into parent: %@ at index: %ld", object, self, (long)index);
    }

    if ([self pagesOnly] && ![object isKindOfClass:[LPPage class]]) {
        [[NSAssertionHandler currentHandler] handleFailureInMethod:_cmd
                                                            object:self
                                                              file:@"LPGroup.m"
                                                        lineNumber:246
                                                       description:@"not allowed to insert a %@ into this container",
                                                                   NSStringFromClass([object class])];
    }

    if (_children == nil) {
        _children = [[NSMutableArray alloc] initWithCapacity:0];
    }

    if (oldParent == self) {
        [_children removeObjectIdenticalTo:object];
        if ([_children count] < index) {
            index = [_children count];
        }
        [_children insertObject:object atIndex:(NSUInteger)index];
        [self reorderChild:object inStorageOrder:(long long)index];
    } else {
        [object setParentContainer:self];
        [_children insertObject:object atIndex:(NSUInteger)index];
        if (oldParent == nil) {
            [self insertNewChild:object intoStorageWithOrder:(long long)index];
        } else {
            [self reparentChild:object inStorageOrder:(long long)index];
        }

        if (LPObjectConformsToProgress(object)) {
            [object addObserver:self
                     forKeyPath:@"progress"
                        options:NSKeyValueObservingOptionInitial
                        context:&kLPGroupProgressKVOContext];
        }
        [object addObserver:self
                 forKeyPath:@"statusLabel"
                    options:NSKeyValueObservingOptionInitial
                    context:&kLPGroupStatusLabelKVOContext];

        if (oldParent != nil) {
            [[oldParent children] removeObject:object];
        }
    }
}

- (void)removeObjectFromSynthesizedChildrenAtIndex:(unsigned long long)index {
    if (index >= [_children count]) {
        return;
    }

    id child = _children[(NSUInteger)index];
    if (child == nil) {
        return;
    }

    os_log_t log = LPLogSpringboard();
    if (os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT)) {
        os_log(log, "REMOVE: %@ from parent: %@ atIndex: %lu", child, self, (unsigned long)index);
    }

    if (LPObjectConformsToProgress(child)) {
        [child removeObserver:self forKeyPath:@"progress"];
    }
    [child removeObserver:self forKeyPath:@"statusLabel"];

    [_children removeObjectAtIndex:(NSUInteger)index];

    double totalBytes = 0.0;
    double downloadedBytes = 0.0;
    long long progressState = 0;
    BOOL hasPostProcessing = NO;
    float newProgress = [self _recalculateEffectiveProgress:&totalBytes
                                            downloadedBytes:&downloadedBytes
                                              progressState:&progressState
                                          hasPostProcessing:&hasPostProcessing];
    if ([self progress] != newProgress) {
        [self setProgress:newProgress];
        _effectiveProgressState = progressState;
        _effectiveProgressTotalBytes = totalBytes;
        _effectiveProgressDownloadedBytes = downloadedBytes;
        if (hasPostProcessing) {
            _effectiveProgressHasPostProcessing = YES;
        }
    }

    [self setStatusLabel:[self _recalculateStatusLabel]];

    if ([_children count] == 0) {
        _children = nil;
    }

    if ([child parentContainer] == self) {
        if ([child isKindOfClass:[LPGroup class]] && ![child isEmpty]) {
            [[NSAssertionHandler currentHandler] handleFailureInMethod:_cmd
                                                                object:self
                                                                  file:@"LPGroup.m"
                                                            lineNumber:366
                                                           description:@"It is illegal to delete an item from a group that is not empty %@",
                                                                       [child children]];
        }
        [child setParentContainer:nil];
        [self deleteChildFromStorage:child];
    }
}

- (unsigned long long)countOfSynthesizedStorageChildren {
    return [_children count] - 1;
}

- (id)objectInSynthesizedStorageChildrenAtIndex:(unsigned long long)index {
    return _children[(NSUInteger)index];
}

- (id)children {
    return [self mutableArrayValueForKey:@"synthesizedChildren"];
}

- (id)storageChildren {
    return [self children];
}

#pragma mark - Descriptions

- (id)description {
    return [NSString stringWithFormat:@"<%@: %p %ld children>", [self class], self, (long)[_children count]];
}

- (void)_appendTreeDescriptionToString:(id)string atLevel:(long long)level {
    NSMutableString *indent = [NSMutableString string];
    for (long long i = 0; i < level; i++) {
        [indent appendString:@"\t"];
    }

    NSString *title = [self title];
    NSString *displayTitle = nil;
    if ([self isKindOfClass:[LPRoot class]]) {
        displayTitle = @"<Root>";
    } else if ([self isKindOfClass:[LPPage class]]) {
        if ([[self parentContainer] isKindOfClass:[LPRoot class]]) {
            displayTitle = @"<Page>";
        } else {
            displayTitle = @"<GroupPage>";
        }
    } else {
        displayTitle = title ?: @"<Unknown>";
    }

    [string appendFormat:@"%@/\t\t\t(%ld children)\n", displayTitle, (long)[_children count]];

    for (LPItem *child in _children) {
        [string appendString:indent];
        if ([child isKindOfClass:[LPGroup class]]) {
            [(LPGroup *)child _appendTreeDescriptionToString:string atLevel:(level + 1)];
        } else {
            [string appendFormat:@"%@\n", [child debugDescription]];
        }
    }
}

- (id)debugDescription {
    NSMutableString *str = [NSMutableString string];
    [self _appendTreeDescriptionToString:str atLevel:1];
    return str;
}

#pragma mark - Progress & Status Label Aggregation

- (float)_recalculateEffectiveProgress:(double *)outTotalBytes
                       downloadedBytes:(double *)outDownloadedBytes
                         progressState:(long long *)outProgressState
                     hasPostProcessing:(BOOL *)outHasPostProcessing {
    float effectiveProgress = -1.0f;
    *outProgressState = 0;

    NSUInteger activeCount = 0;
    NSInteger state1Count = 0;
    NSInteger state2Count = 0;
    NSInteger state3Count = 0;
    NSInteger state4Count = 0;
    NSInteger state5Count = 0;
    NSInteger state8Count = 0;

    for (id child in _children) {
        if (LPObjectConformsToProgress(child)) {
            id<LPItemProgress> progressChild = child;
            float childProgress = [progressChild progress];
            if (childProgress != -1.0f) {
                float p = [progressChild progress];
                *outTotalBytes += [progressChild progressTotalBytes];
                *outDownloadedBytes += [progressChild progressDownloadedBytes];
                if ([progressChild progressHasPostProcessing]) {
                    *outHasPostProcessing = [progressChild progressHasPostProcessing];
                }
                switch ([progressChild progressState]) {
                    case 1: state1Count++; break;
                    case 2: state2Count++; break;
                    case 3: state3Count++; break;
                    case 4: state4Count++; break;
                    case 5: state5Count++; break;
                    case 8: state8Count++; break;
                    default: break;
                }
                if (effectiveProgress == -1.0f) {
                    effectiveProgress = p;
                } else {
                    effectiveProgress += p;
                }
                activeCount++;
            }
        }
    }

    if (activeCount != 0) {
        if (state8Count != 0) {
            *outProgressState = 8;
        } else if (state2Count != 0) {
            *outProgressState = 2;
        } else if (state3Count != 0) {
            *outProgressState = 3;
        } else if (state4Count != 0) {
            *outProgressState = 4;
        } else if (state1Count != 0) {
            *outProgressState = 1;
        } else if (state5Count != 0) {
            *outProgressState = 5;
        }
        effectiveProgress = effectiveProgress / (float)activeCount;
    }

    return effectiveProgress;
}

- (id)_recalculateStatusLabel {
    NSUInteger total = 0;
    for (LPItem *child in [self children]) {
        ECStatusLabelDescription *label = [child statusLabel];
        if (label != nil) {
            NSString *str = [label string];
            NSInteger val = [str integerValue];
            if ([[@( (NSUInteger)val ) description] isEqualToString:str]) {
                total += (NSUInteger)val;
            }
        }
    }
    if (total == 0) {
        return nil;
    }
    return [[ECStatusLabelDescription alloc] initWithString:[@(total) description]
                                           normalizedBounds:CGRectMake(0.0, 0.0, 1.01, 1.02)
                                           normalizedCenter:CGPointMake(1.0, 1.0)];
}

- (void)observeValueForKeyPath:(id)keyPath ofObject:(id)object change:(id)change context:(void *)context {
    if (context == &kLPGroupProgressKVOContext) {
        if ([keyPath isEqualToString:@"progress"]) {
            double totalBytes = 0.0;
            double downloadedBytes = 0.0;
            long long progressState = 0;
            BOOL hasPostProcessing = NO;
            float newProgress = [self _recalculateEffectiveProgress:&totalBytes
                                                    downloadedBytes:&downloadedBytes
                                                      progressState:&progressState
                                                  hasPostProcessing:&hasPostProcessing];
            if (newProgress != [self progress]) {
                _effectiveProgressTotalBytes = totalBytes;
                _effectiveProgressDownloadedBytes = downloadedBytes;
                _effectiveProgressState = progressState;
                if (hasPostProcessing) {
                    _effectiveProgressHasPostProcessing = YES;
                }
                [self setProgress:newProgress];
            }
        }
    } else if (context == &kLPGroupStatusLabelKVOContext) {
        if ([keyPath isEqualToString:@"statusLabel"]) {
            ECStatusLabelDescription *newLabel = [self _recalculateStatusLabel];
            if ((newLabel == nil && _statusLabel != nil) || ![newLabel isEqual:_statusLabel]) {
                [self willChangeValueForKey:@"statusLabel"];
                _statusLabel = newLabel;
                [self didChangeValueForKey:@"statusLabel"];
            }
        }
    } else {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    }
}

#pragma mark - Traversal & Pagination

- (void)iterateChildren:(id)block {
    void (^visitor)(id item, BOOL *stop) = block;
    Class groupClass = [LPGroup class];
    for (id child in [self children]) {
        BOOL stop = NO;
        visitor(child, &stop);
        if (stop) {
            break;
        }
        if ([child isKindOfClass:groupClass]) {
            [(LPGroup *)child iterateChildren:block];
        }
    }
}

- (id)firstAvailablePageWithMaxCount:(unsigned long long)maxCount createIfNecessary:(BOOL)createIfNecessary {
    NSMutableArray *pages = [self children];
    LPPage *page = [pages firstObject];
    while (YES) {
        if (page != nil) {
            if ([[page children] count] < maxCount) {
                return page;
            }
            NSUInteger idx = [pages indexOfObjectIdenticalTo:page];
            if (idx != NSNotFound && (idx + 1) < [pages count]) {
                page = pages[idx + 1];
                continue;
            }
        }
        if (!createIfNecessary) {
            return nil;
        }
        page = [[LPPage alloc] initWithItems:nil];
        [pages addObject:page];
    }
}

#pragma mark - Status Label Overrides & Progress Accessors

- (void)setStatusLabel:(id)label forType:(long long)type {
    os_log_t log = LPLogSpringboard();
    if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
        os_log_error(log, "%{public}s shouldn't be called on groups.", "-[LPGroup setStatusLabel:forType:]");
    }
}

- (void)removeStatusLabelForType:(long long)type {
    os_log_t log = LPLogSpringboard();
    if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
        os_log_error(log, "%{public}s shouldn't be called on groups.", "-[LPGroup removeStatusLabelForType:]");
    }
}

- (id)statusLabel {
    return _statusLabel;
}

- (float)progress {
    return _effectiveProgress;
}

- (void)setProgress:(float)progress {
    _effectiveProgress = progress;
}

- (long long)progressState {
    return _effectiveProgressState;
}

- (double)progressTotalBytes {
    return _effectiveProgressTotalBytes;
}

- (double)progressDownloadedBytes {
    return _effectiveProgressDownloadedBytes;
}

- (BOOL)progressHasPostProcessing {
    return _effectiveProgressHasPostProcessing;
}

- (void)setStatusLabel:(id)statusLabel {
    _statusLabel = statusLabel;
}

@end
