/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface LPStorage : NSObject
{
@public
    int _currentDBReference; // +0x8 (i)
    int _allowedDBReference; // +0xc (Ai)
    dispatch_queue_t _db_queue; // +0x10 (@"NSObject<OS_dispatch_queue>")
    sqlite3 * _db; // +0x18 (^{sqlite3=})
    LPStorageStatementCache * _statement_cache; // +0x20 (@"LPStorageStatementCache")
    NSString * _path; // +0x28 (@"NSString")
    NSString * _localization; // +0x30 (@"NSString")
    NSString * _regionCode; // +0x38 (@"NSString")
    NSString * _build; // +0x40 (@"NSString")
    NSMutableDictionary * _dbInfo; // +0x48 (@"NSMutableDictionary")
    LPStorageTransaction * _currentTransaction; // +0x50 (@"LPStorageTransaction")
    unsigned long long _launchpadRootID; // +0x58 (Q)
    unsigned long long _launchpadOldVersionRootID; // +0x60 (Q)
    LPRoot * _launchpadRootPage; // +0x68 (@"LPRoot")
    LPRoot * _launchpadOldVersionsPage; // +0x70 (@"LPRoot")
    NSMapTable * _categories; // +0x78 (@"NSMapTable")
    NSMutableSet * _appSources; // +0x80 (@"NSMutableSet")
    BOOL _loadingChildren; // +0x88 (B)
    BOOL _initalSetupComplete; // +0x89 (B)
    BOOL _invalidated; // +0x8a (B)
    BOOL _readOnly; // +0x8b (B)
    LPDatabaseException * _commitException; // +0x90 (@"LPDatabaseException")
}
+ (id)currentLocalization;
+ (id)currentRegionCode;
- (id)initWithPath:(id)path readOnly:(BOOL)readOnly retrievingExistingValues:(id)block;
- (void)dealloc;
- (void)invalidate;
- (void)addBlockToDatabaseQueue:(id)block;
- (id)beginTransaction;
- (void)commitTransaction:(id)uuid;
- (void)DEBUGsimulateDatabaseFailure:(BOOL)sync;
- (void)dropTransaction:(id)uuid;
- (void)_markComplete;
- (void)markInitialSetupComplete;
- (void)_updateLocalization:(id)localization;
- (void)updateLocalization;
- (void)_updateRegionCode:(id)regionCode;
- (void)updateRegionCode;
- (void)setDBInfoValue:(id)value forKey:(id)key;
- (void)registerAppSourceWithStorage:(id)source;
- (void)unregisterAppSourceWithStorage:(id)source;
- (BOOL)_recreateDatabaseWithReason:(id)reason;
- (id)_dbInfo:(sqlite3 *)db failure:(id *)outFailure;
- (BOOL)_upgradeDBFromCab:(sqlite3 *)db fromVersion:(long long)version;
- (BOOL)_moveGroupItemsToPageFromGroup:(long long)groupID db:(sqlite3 *)db;
- (BOOL)_upgradeGroupsToHavePages:(sqlite3 *)db;
- (BOOL)_upgradeDB:(sqlite3 *)db fromVersion:(long long)version;
- (BOOL)_deleteOldDatabaseAtPath:(id)path;
- (BOOL)_createDatabaseAtPath:(id)path failureReason:(id)failureReason;
- (void)_readAppSourcesFromDBForType:(long long)type;
- (void)_cleanupBadSources:(id)sources fromTable:(id)table;
- (void)_readAllCategories;
- (BOOL)_readInitalDatabaseStateFromPath:(id)path isInitial:(BOOL)isInitial;
- (BOOL)_addPagesToGroups;
- (id)_getDBInfoValueForKey:(id)key;
- (BOOL)_setDBInfoValue:(id)value forKey:(id)key existed:(BOOL)existed;
- (void)_removeDBInfoForKey:(id)key;
- (long long)_insertRowIntoTable:(id)table withProperties:(id)properties;
- (id)_dictionaryForItem:(id)item properties:(id)properties;
- (BOOL)_insertItem:(id)item properties:(id)properties itemID:(long long)itemID;
- (long long)_insertItem:(id)item intoParent:(id)parentUUID withOrder:(long long)order;
- (BOOL)_updateItem:(id)item withColumnValues:(id)columnValues;
- (BOOL)_updateItem:(id)item withItemProperties:(id)properties;
- (BOOL)_updateItem:(id)item order:(unsigned long long)order;
- (BOOL)_updateItem:(id)item parent:(id)parentUUID order:(unsigned long long)order;
- (BOOL)_updateFlagsForItem:(id)item;
- (void)_removeItem:(id)item;
- (id)_categoryIDForCategoryUTI:(id)uti;
- (void)_loadItemWithQuery:(id)query withClass:(Class)cls intoTable:(id)table;
- (void)_loadChildRelationshipsWithItems:(id)items;
- (void)_fixupOrderingIssues:(id)mapTable;
- (void)_readAllItemObjects;
- (void)_doDatabaseValidation;
- (void)_updateImageStorageForItem:(id)item;
/// Enqueue a change of icon style without touching the item, layout or folder tables.
- (void)useIconAppearance:(NSString *)key;
- (void)_updateCategoryStorageForItem:(id)item withCategory:(id)category;
- (void)_loadImage:(BOOL)big fromApp:(id)app withBlock:(id)block;
- (BOOL)_updateAppSource:(id)uuid properties:(id)properties inTable:(id)table;
- (BOOL)_removeAppSource:(id)uuid fromTable:(id)table;
- (sqlite3 *)database;
- (id)path;
- (BOOL)loadingChildren;
- (BOOL)readOnly;
- (id)localization;
- (id)regionCode;
- (id)build;
- (id)dbInfo;
- (id)commitException;
@end
