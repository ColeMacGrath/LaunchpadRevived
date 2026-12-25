/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface LPItem : NSObject
{
@public
    NSString * _title; // +0x8 (@"NSString")
    id _icon; // +0x10 (@)
    id _miniIcon; // +0x18 (@)
    BOOL _shouldCacheIcons; // +0x20 (B)
    NSString * _uuid; // +0x28 (@"NSString")
    unsigned long long _flags; // +0x30 (Q)
    BOOL _isSparseCopy; // +0x38 (B)
    BOOL _isSnapshot; // +0x39 (B)
    ECStatusLabelDescription * _labelsByType[3]; // +0x40
    BOOL _labelDisabled; // +0x58 (B)
    __weak LPStorage * _storage; // +0x60 (@"LPStorage")
    __weak id _parentContainer; // +0x68 (@)
    BOOL _isGame; // +0x70 (B)
}
- (id)initWithSQLStatement:(sqlite3_stmt *)stmt withColumn:(int *)column;
- (long long)storageType;
- (id)storageColumnForProperty:(id)property;
- (id)storageCreationProperties;
- (id)storageTable;
- (void)updateFlagsStorage;
- (void)insertIntoStorage:(id)storage parent:(id)parentUUID withOrder:(long long)order;
- (void)updateTitleStorage;
- (void)updateImageStorage;
- (void)insertNewChild:(id)child intoStorageWithOrder:(long long)order;
- (void)reorderChild:(id)child inStorageOrder:(long long)order;
- (void)reparentChild:(id)child inStorageOrder:(long long)order;
- (void)deleteChildFromStorage:(id)child;
- (id)initWithTitle:(id)title;
- (id)init;
- (id)_initForCopy;
- (id)snapshotForStorage:(BOOL)forStorage deepCopy:(BOOL)deepCopy;
- (void)dealloc;
- (BOOL)isGroup;
- (BOOL)isApp;
- (BOOL)isDownloadingApp;
- (BOOL)isRoot;
- (BOOL)isPage;
- (id)parentGroup;
- (id)parentPage;
- (id)root;
- (void)setTitle:(id)title;
- (void)setIcon:(id)icon;
- (void)setMiniIcon:(id)miniIcon;
- (id)valueForUndefinedKey:(id)key;
- (void)setFlags:(unsigned long long)flags;
- (id)iconForStorage;
- (id)miniIconForStorage;
- (id)description;
- (id)debugDescription;
- (void)_statusLabelEnableChanged:(id)notification;
- (void)setStatusLabel:(id)label forType:(long long)type;
- (id)statusLabelForType:(long long)type;
- (void)removeStatusLabelForType:(long long)type;
- (id)statusLabel;
- (id)statusLabelIdentifier;
- (id)uuid;
- (void)setUuid:(id)uuid;
- (unsigned long long)flags;
- (BOOL)isGame;
- (BOOL)isSparseCopy;
- (BOOL)isSnapshot;
- (id)title;
- (id)icon;
- (id)miniIcon;
- (id)parentContainer;
- (void)setParentContainer:(id)parentContainer;
- (id)storage;
- (void)setStorage:(id)storage;
- (BOOL)shouldCacheIcons;
- (void)setShouldCacheIcons:(BOOL)shouldCacheIcons;
@end
