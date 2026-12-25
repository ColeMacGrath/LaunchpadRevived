/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "LPPage.h"

@interface LPRoot : LPPage
- (long long)storageType;
- (void)setRawChildren:(id)children;
- (id)init;
- (id)initWithItems:(id)items;
- (BOOL)pagesOnly;
- (BOOL)isEmpty;
- (BOOL)isGroup;
- (BOOL)isRoot;
- (BOOL)isPage;
- (id)purgatory;
- (id)allPurgatoryItems;
- (void)addItemToPurgatory:(id)item;
- (void)purgePurgatory;
- (void)setShouldCacheIcons:(BOOL)shouldCacheIcons;
- (unsigned long long)countOfRootChildren;
- (id)objectInRootChildrenAtIndex:(unsigned long long)index;
- (void)insertObject:(id)object inRootChildrenAtIndex:(unsigned long long)index;
- (void)removeObjectFromRootChildrenAtIndex:(unsigned long long)index;
- (id)children;
- (id)storageChildren;
@end
