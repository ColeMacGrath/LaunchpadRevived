/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation LPRoot

- (long long)storageType {
    return 1;
}

- (void)setRawChildren:(id)children {
    [[super children] setArray:children];
}

- (id)init {
    LPPage *purgatoryPage = [[LPPage alloc] initWithItems:nil];
    self = [super initGroupWithTitle:nil andChildren:nil];
    [[super children] insertObject:purgatoryPage atIndex:0];
    return self;
}

- (id)initWithItems:(id)items {
    [[NSAssertionHandler currentHandler] handleFailureInMethod:_cmd
                                                        object:self
                                                          file:@"LPRoot.m"
                                                    lineNumber:33
                                                   description:@"This method must not be called on a LPRoot class"];
    return nil;
}

- (BOOL)pagesOnly {
    return YES;
}

- (BOOL)isEmpty {
    return [[self children] count] == 0;
}

- (BOOL)isGroup {
    return NO;
}

- (BOOL)isRoot {
    return YES;
}

- (BOOL)isPage {
    return NO;
}

- (id)purgatory {
    NSMutableArray *rawChildren = [super children];
    if ([rawChildren count] == 0) {
        LPPage *purgatoryPage = [[LPPage alloc] initWithItems:nil];
        [rawChildren insertObject:purgatoryPage atIndex:0];
        return purgatoryPage;
    }
    return rawChildren[0];
}

- (id)allPurgatoryItems {
    NSArray *purgatoryChildren = [[self purgatory] children];
    if (purgatoryChildren == nil) {
        return nil;
    }
    return [NSArray arrayWithArray:purgatoryChildren];
}

- (void)addItemToPurgatory:(id)item {
    if ([item parentPage] != [self purgatory]) {
        [[[self purgatory] children] addObject:item];
    }
}

- (void)purgePurgatory {
    [[[self purgatory] children] removeAllObjects];
}

- (void)setShouldCacheIcons:(BOOL)shouldCacheIcons {
    if (_shouldCacheIcons != shouldCacheIcons) {
        _shouldCacheIcons = shouldCacheIcons;
        [self iterateChildren:^(LPItem *child, BOOL *stop) {
            [child setShouldCacheIcons:shouldCacheIcons];
        }];
    }
}

- (unsigned long long)countOfRootChildren {
    NSUInteger count = [[super children] count];
    return (count == 0) ? 0 : (count - 1);
}

- (id)objectInRootChildrenAtIndex:(unsigned long long)index {
    NSMutableArray *rawChildren = [super children];
    if (index + 1 < [rawChildren count]) {
        return rawChildren[index + 1];
    }
    return nil;
}

- (void)insertObject:(id)object inRootChildrenAtIndex:(unsigned long long)index {
    [[super children] insertObject:object atIndex:(index + 1)];
}

- (void)removeObjectFromRootChildrenAtIndex:(unsigned long long)index {
    NSMutableArray *rawChildren = [super children];
    if (index + 1 < [rawChildren count]) {
        [rawChildren removeObjectAtIndex:(index + 1)];
    }
}

- (id)children {
    return [self mutableArrayValueForKey:@"rootChildren"];
}

- (id)storageChildren {
    return [super children];
}

@end
