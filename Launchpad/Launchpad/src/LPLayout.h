/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface LPLayout : NSObject
{
@public
    BOOL callAddedBlocks; // +0x8 (B)
    id _pageAdded; // +0x10 (@?)
    id _itemAdded; // +0x18 (@?)
    id _itemNotAdded; // +0x20 (@?)
    NSDictionary * _templateDictionary; // +0x28 (@"NSDictionary")
    LPLayoutExcludeList * _excludeList; // +0x30 (@"LPLayoutExcludeList")
    LPLayoutIncludeAsGameList * _includeAsGameList; // +0x38 (@"LPLayoutIncludeAsGameList")
    LPRoot * _rootPage; // +0x40 (@"LPRoot")
    NSMapTable * _rootPathsToDepth; // +0x48 (@"NSMapTable")
    NSMutableArray * _rootPaths; // +0x50 (@"NSMutableArray")
    unsigned long long _maxPerPage; // +0x58 (Q)
    unsigned long long _maxPerGroupPage; // +0x60 (Q)
    LPAppTree * _currentTree; // +0x68 (@"LPAppTree")
    id _itemMoved; // +0x70 (@?)
    id _itemRemoved; // +0x78 (@?)
}
+ (void)initialize;
+ (id)sortDescriptors;
- (id)initWithRootPage:(id)arg1 sources:(id)arg2 maxItemsPerPage:(unsigned long long)arg3 maxItemsPerGroup:(unsigned long long)arg4;
- (id)layoutKey;
- (unsigned long long)excludeListVersion;
- (unsigned long long)includeAsGameListVerison;
- (unsigned long long)curationVerison;
- (void)fixupItemsPerPageAndGroup;
- (void)_ensureSizeOfPagesOnRoot:(id)arg1 maxPerPage:(unsigned long long)arg2;
- (void)_applyExcludeList:(id)arg1;
- (void)_applyIncludeAsGameList:(id)arg1;
- (BOOL)_iterateCurateEntries:(id)arg1 entryBlock:(id)arg2;
- (void)_curateAppleApps:(unsigned long long)arg1;
- (BOOL)layoutForInitial:(id)arg1;
- (BOOL)layoutItemsToNextAvailableSpace:(id)arg1 withOptions:(unsigned long long)arg2;
- (id)groupForKind:(unsigned long long)arg1;
- (void)fixupLayoutWithExcludeListVersion:(unsigned long long)arg1 includeAsGameListVersion:(unsigned long long)arg2 curationVersion:(unsigned long long)arg3 itemExcluded:(id)arg4 itemIncludedAsGame:(id)arg5 changesMade:(id)arg6;
- (id)debugDump;
- (id)_itemsFilteringIgnoredItems:(id)arg1;
- (void)_addApp:(id)arg1 toTree:(id)arg2;
- (void)_addApps:(id)arg1 toTree:(id)arg2;
- (void)_processEntries:(id)arg1 intoParent:(id)arg2 withAppTree:(id)arg3;
- (void)_addAllFirstPageApplications:(id)arg1;
- (void)_insertCuratedItems:(id)arg1 fromTree:(id)arg2 intoGroup:(id)arg3;
- (void)_insertFirstPageApplications:(id)arg1;
- (void)_addAppleApplications:(id)arg1 withOptions:(unsigned long long)arg2;
- (void)_addBetaApplications:(id)arg1 withOptions:(unsigned long long)arg2;
- (void)_addGameApplications:(id)arg1 withOptions:(unsigned long long)arg2;
- (void)_addSubTree:(id)arg1 forPath:(id)arg2 withOptions:(unsigned long long)arg3;
- (void)_processTree:(id)arg1 forPath:(id)arg2 withOptions:(unsigned long long)arg3;
- (void)_layoutTree:(id)arg1 withOptions:(unsigned long long)arg2;
- (void)_moveUtilitiesToOthersFolder;
- (BOOL)_layoutItemsToNextAvailableSpace:(id)arg1 withOptions:(unsigned long long)arg2;
- (id)rootPage;
- (unsigned long long)maxPerPage;
- (unsigned long long)maxPerGroupPage;
- (id)pageAddedBlock;
- (void)setPageAddedBlock:(id)arg1;
- (id)itemAddedBlock;
- (void)setItemAddedBlock:(id)arg1;
- (id)itemNotAddedBlock;
- (void)setItemNotAddedBlock:(id)arg1;
- (id)itemMoved;
- (void)setItemMoved:(id)arg1;
- (id)itemRemoved;
- (void)setItemRemoved:(id)arg1;
@end
