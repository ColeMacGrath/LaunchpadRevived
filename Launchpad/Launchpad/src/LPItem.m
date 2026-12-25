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

@implementation LPItem

#pragma mark - LPStorage Category Methods

- (id)initWithSQLStatement:(sqlite3_stmt *)stmt withColumn:(int *)column {
    self = [super init];
    if (self) {
        int col = *column;
        *column = col + 1;
        const unsigned char *uuidText = sqlite3_column_text(stmt, col);
        if (uuidText == NULL) {
            NSLog(@"ERROR: %s: %@ requires a uuid",
                  "-[LPItem(LPStorage) initWithSQLStatement:withColumn:]",
                  [self class]);
            return nil;
        }
        _uuid = [[NSString alloc] initWithUTF8String:(const char *)uuidText];

        col = *column;
        *column = col + 1;
        _flags = (unsigned long long)sqlite3_column_int64(stmt, col);
    }
    return self;
}

- (long long)storageType {
    return 0;
}

- (id)storageColumnForProperty:(id)property {
    static NSDictionary *sColumns = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sColumns = @{ @"title": @"title" };
    });
    return sColumns[property];
}

- (id)storageCreationProperties {
    return nil;
}

- (id)storageTable {
    return nil;
}

- (void)updateFlagsStorage {
    __weak LPStorage *weakStorage = [self storage];
    LPItem *snapshot = [self snapshotForStorage:YES deepCopy:NO];
    [weakStorage addBlockToDatabaseQueue:^{
        LPStorage *strongStorage = weakStorage;
        [strongStorage _updateFlagsForItem:snapshot];
    }];
}

- (void)insertIntoStorage:(id)storage parent:(id)parentUUID withOrder:(long long)order {
    long long itemID = [storage _insertItem:self intoParent:parentUUID withOrder:order];
    NSArray *properties = [self storageCreationProperties];
    [storage _insertItem:self properties:properties itemID:itemID];
}

- (void)updateTitleStorage {
    LPItem *snapshot = [self snapshotForStorage:YES deepCopy:NO];
    __weak LPStorage *weakStorage = [self storage];
    [weakStorage addBlockToDatabaseQueue:^{
        LPStorage *strongStorage = weakStorage;
        [strongStorage _updateItem:snapshot withItemProperties:@[@"title"]];
    }];
}

- (void)updateImageStorage {
    __weak LPStorage *weakStorage = [self storage];
    LPItem *snapshot = [self snapshotForStorage:YES deepCopy:NO];
    [weakStorage addBlockToDatabaseQueue:^{
        @autoreleasepool {
            LPStorage *strongStorage = weakStorage;
            [strongStorage _updateImageStorageForItem:snapshot];
        }
    }];
}

- (void)insertNewChild:(id)child intoStorageWithOrder:(long long)order {
    __weak LPStorage *weakStorage = [self storage];
    BOOL isContainer = [self conformsToProtocol:@protocol(LPItemContainer)] ||
                       [self isKindOfClass:[LPGroup class]] ||
                       [self isKindOfClass:[LPDownloadingApp class]];
    if (!isContainer) {
        [[NSAssertionHandler currentHandler] handleFailureInMethod:_cmd
                                                            object:self
                                                              file:@"LPStorage.m"
                                                        lineNumber:3160
                                                       description:@"%s: is illegal for items which are not LPItemContainer",
                                                                   "-[LPItem(LPStorage) insertNewChild:intoStorageWithOrder:]"];
    }
    LPStorage *storage = weakStorage;
    if (storage != nil && ![storage loadingChildren]) {
        LPItem *snapshot = [child snapshotForStorage:YES deepCopy:YES];
        NSString *parentUUID = [self uuid];
        [child setStorage:storage];
        [storage addBlockToDatabaseQueue:^{
            LPStorage *strongStorage = weakStorage;
            [snapshot insertIntoStorage:strongStorage parent:parentUUID withOrder:order];
        }];
    }
}

- (void)reorderChild:(id)child inStorageOrder:(long long)order {
    __weak LPStorage *weakStorage = [self storage];
    BOOL isContainer = [self conformsToProtocol:@protocol(LPItemContainer)] ||
                       [self isKindOfClass:[LPGroup class]] ||
                       [self isKindOfClass:[LPDownloadingApp class]];
    if (!isContainer) {
        [[NSAssertionHandler currentHandler] handleFailureInMethod:_cmd
                                                            object:self
                                                              file:@"LPStorage.m"
                                                        lineNumber:3181
                                                       description:@"%s: is illegal for items which are not LPItemContainer",
                                                                   "-[LPItem(LPStorage) reorderChild:inStorageOrder:]"];
    }
    LPStorage *storage = weakStorage;
    if (storage != nil) {
        LPItem *snapshot = [child snapshotForStorage:YES deepCopy:NO];
        [storage addBlockToDatabaseQueue:^{
            LPStorage *strongStorage = weakStorage;
            [strongStorage _updateItem:snapshot order:(unsigned long long)order];
        }];
    }
}

- (void)reparentChild:(id)child inStorageOrder:(long long)order {
    __weak LPStorage *weakStorage = [self storage];
    BOOL isContainer = [self conformsToProtocol:@protocol(LPItemContainer)] ||
                       [self isKindOfClass:[LPGroup class]] ||
                       [self isKindOfClass:[LPDownloadingApp class]];
    if (!isContainer) {
        [[NSAssertionHandler currentHandler] handleFailureInMethod:_cmd
                                                            object:self
                                                              file:@"LPStorage.m"
                                                        lineNumber:3199
                                                       description:@"%s: is illegal for items which are not LPItemContainer",
                                                                   "-[LPItem(LPStorage) reparentChild:inStorageOrder:]"];
    }
    LPStorage *storage = weakStorage;
    if (storage != nil) {
        LPItem *snapshot = [child snapshotForStorage:YES deepCopy:NO];
        NSString *parentUUID = [self uuid];
        [storage addBlockToDatabaseQueue:^{
            LPStorage *strongStorage = weakStorage;
            [strongStorage _updateItem:snapshot parent:parentUUID order:(unsigned long long)order];
        }];
    }
}

- (void)deleteChildFromStorage:(id)child {
    __weak LPStorage *weakStorage = [self storage];
    BOOL isContainer = [self conformsToProtocol:@protocol(LPItemContainer)] ||
                       [self isKindOfClass:[LPGroup class]] ||
                       [self isKindOfClass:[LPDownloadingApp class]];
    if (!isContainer) {
        [[NSAssertionHandler currentHandler] handleFailureInMethod:_cmd
                                                            object:self
                                                              file:@"LPStorage.m"
                                                        lineNumber:3218
                                                       description:@"%s: is illegal for items which are not LPItemContainer",
                                                                   "-[LPItem(LPStorage) deleteChildFromStorage:]"];
    }
    LPStorage *storage = weakStorage;
    if (storage != nil) {
        [child setStorage:nil];
        LPItem *snapshot = [child snapshotForStorage:YES deepCopy:NO];
        [storage addBlockToDatabaseQueue:^{
            LPStorage *strongStorage = weakStorage;
            [strongStorage _removeItem:snapshot];
        }];
    }
}

#pragma mark - Lifecycle & Copying

- (id)initWithTitle:(id)title {
    self = [super init];
    if (self) {
        _title = [title copy];
        _uuid = LPCreateUUIDString();
    }
    return self;
}

- (id)init {
    NSLog(@"%s unimplemented", "-[LPItem init]");
    return nil;
}

- (id)_initForCopy {
    return [super init];
}

- (id)snapshotForStorage:(BOOL)forStorage deepCopy:(BOOL)deepCopy {
    LPItem *copy = [[[self class] alloc] _initForCopy];
    copy->_title = _title;
    copy->_flags = _flags;
    if (forStorage) {
        copy->_icon = _icon;
        copy->_miniIcon = _miniIcon;
        copy->_uuid = _uuid;
    } else {
        copy->_uuid = LPCreateUUIDString();
    }
    if (!deepCopy) {
        copy->_isSparseCopy = YES;
    }
    copy->_isSnapshot = YES;
    return copy;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

#pragma mark - Type Queries & Hierarchy

- (BOOL)isGroup {
    return NO;
}

- (BOOL)isApp {
    return NO;
}

- (BOOL)isDownloadingApp {
    return NO;
}

- (BOOL)isRoot {
    return NO;
}

- (BOOL)isPage {
    return NO;
}

- (id)parentGroup {
    id parent = _parentContainer;
    if (parent != nil) {
        if ([parent isKindOfClass:[LPGroup class]] && ![parent isKindOfClass:[LPPage class]]) {
            return parent;
        }
    }
    return [parent parentGroup];
}

- (id)parentPage {
    id parent = _parentContainer;
    if (parent != nil && [parent isKindOfClass:[LPPage class]]) {
        return parent;
    }
    return [parent parentPage];
}

- (id)root {
    LPItem *current = self;
    LPItem *next = [current parentContainer];
    while (next != nil) {
        current = next;
        next = [current parentContainer];
    }
    if ([current isKindOfClass:[LPRoot class]]) {
        return current;
    }
    return nil;
}

#pragma mark - Properties & KVC

- (void)setTitle:(id)title {
    if (![_title isEqualToString:title]) {
        _title = [title copy];
        [self updateTitleStorage];
    }
}

- (void)setIcon:(id)icon {
    [self willChangeValueForKey:@"icon"];
    _icon = icon;
    [self didChangeValueForKey:@"icon"];
}

- (void)setMiniIcon:(id)miniIcon {
    [self willChangeValueForKey:@"miniIcon"];
    _miniIcon = miniIcon;
    [self didChangeValueForKey:@"miniIcon"];
}

- (id)valueForUndefinedKey:(id)key {
    if ([key isEqualToString:@"icon"]) {
        return [self icon];
    }
    if ([key isEqualToString:@"miniIcon"]) {
        return [self miniIcon];
    }
    return [super valueForUndefinedKey:key];
}

- (void)setFlags:(unsigned long long)flags {
    if (_flags == flags) {
        return;
    }
    _flags = flags;
    [self updateFlagsStorage];
}

- (id)iconForStorage {
    return [self icon];
}

- (id)miniIconForStorage {
    return [self miniIcon];
}

- (id)description {
    return [NSString stringWithFormat:@"<%@: %p>", [self class], self];
}

- (id)debugDescription {
    return [self description];
}

#pragma mark - Status Labels

- (void)_statusLabelEnableChanged:(id)notification {
    NSString *identifier = [[self statusLabelIdentifier] lowercaseString];
    if (identifier != nil) {
        if ([[notification object] isEqualToString:identifier]) {
            BOOL disabled = [ECStatusLabelDescription statusLabelsEnabledForIdentifier:identifier];
            if (_labelDisabled != disabled) {
                [self willChangeValueForKey:@"statusLabel"];
                _labelDisabled = disabled;
                [self didChangeValueForKey:@"statusLabel"];
            }
        }
    }
}

- (void)setStatusLabel:(id)label forType:(long long)type {
    NSString *identifier = [[self statusLabelIdentifier] lowercaseString];
    _labelDisabled = [ECStatusLabelDescription statusLabelsEnabledForIdentifier:identifier];
    [self willChangeValueForKey:@"statusLabel"];
    _labelsByType[type] = label;
    [self didChangeValueForKey:@"statusLabel"];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(_statusLabelEnableChanged:)
                                                 name:@"ECStatusLabelEnabledChangeNotification"
                                               object:nil];
}

- (id)statusLabelForType:(long long)type {
    if (type > 3) {
        [[NSAssertionHandler currentHandler] handleFailureInMethod:_cmd
                                                            object:self
                                                              file:@"LPItem.m"
                                                        lineNumber:277
                                                       description:@"Illegal status label set. %ld", (long)type];
    }
    return _labelsByType[type];
}

- (void)removeStatusLabelForType:(long long)type {
    [self willChangeValueForKey:@"statusLabel"];
    ECStatusLabelDescription *existing = _labelsByType[type];
    if (existing != nil) {
        _labelsByType[type] = nil;
    }
    [self didChangeValueForKey:@"statusLabel"];
}

- (id)statusLabel {
    if (!_labelDisabled) {
        for (NSInteger i = 0; i < 3; i++) {
            if (_labelsByType[i] != nil) {
                return _labelsByType[i];
            }
        }
    }
    return nil;
}

- (id)statusLabelIdentifier {
    return @"";
}

#pragma mark - Accessors

- (id)uuid {
    return _uuid;
}

- (void)setUuid:(id)uuid {
    _uuid = uuid;
}

- (unsigned long long)flags {
    return _flags;
}

- (BOOL)isGame {
    return _isGame;
}

- (BOOL)isSparseCopy {
    return _isSparseCopy;
}

- (BOOL)isSnapshot {
    return _isSnapshot;
}

- (id)title {
    return _title;
}

- (id)icon {
    return _icon;
}

- (id)miniIcon {
    return _miniIcon;
}

- (id)parentContainer {
    return _parentContainer;
}

- (void)setParentContainer:(id)parentContainer {
    _parentContainer = parentContainer;
}

- (id)storage {
    return _storage;
}

- (void)setStorage:(id)storage {
    _storage = storage;
}

- (BOOL)shouldCacheIcons {
    return _shouldCacheIcons;
}

- (void)setShouldCacheIcons:(BOOL)shouldCacheIcons {
    _shouldCacheIcons = shouldCacheIcons;
}

@end
