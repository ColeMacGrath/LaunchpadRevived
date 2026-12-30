/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "LPItem.h"

@interface LPRunnable : LPItem
{
@public
    NSData * _bookmarkData; // +0x70 (@"NSData")
    NSURL * _lastURL; // +0x78 (@"NSURL")
    char _hasMigratedLastURL; // +0x80 (c)
    LPVersionNumber _lastKnownVersion; // +0x81 ({LSVersionNumber="_opaque"[32C]})
    NSString * _categoryUTI; // +0xa8 (@"NSString")
    NSString * _storeID; // +0xb0 (@"NSString")
    NSString * _bundleID; // +0xb8 (@"NSString")
    double _modificationTime; // +0xc0 (d)
    unsigned int _lastScan; // +0xc8 (I)
    unsigned long long _largeIconSize; // +0xd0 (Q)
    unsigned long long _miniIconSize; // +0xd8 (Q)
    int _loadingCounter; // +0xe0 (Ai)
    int _customImageCounter; // +0xe4 (Ai)
    id _customBigIcon; // +0xe8 (@)
    id _customMiniIcon; // +0xf0 (@)
    unsigned int _loadingMini:1; // +0xf8
    unsigned int _reloadingFromDisk:1; // +0xf8
    unsigned int _loadingLarge:1; // +0xf8
    unsigned int _isRestricted:1; // +0xf8
    unsigned int _isBeta:1; // +0xf8
    BOOL _movedByUser; // +0xf9 (B)
    BOOL _isWebApp; // +0xfa (B)
    BOOL _isShortcutDroplet; // +0xfb (B)
}
+ (id)application_info_queue;
+ (void)initialize;
- (id)initWithSQLStatement:(sqlite3_stmt *)stmt withColumn:(int *)col;
- (void)insertIntoStorage:(id)storage parent:(id)parent withOrder:(long long)order;
- (void)updateBundleIdentifier;
- (void)updateBookmarkStorage;
- (void)updateStoreIDStorage;
- (void)updateModeTimeStorage;
- (void)updateImageStorage;
- (void)updateCategoryStorage;
- (void)loadImage:(BOOL)isLarge block:(id)block;
- (id)initWithURL:(id)url forScan:(unsigned int)scan;
- (id)snapshotForStorage:(BOOL)forStorage deepCopy:(BOOL)deepCopy;
- (void)dealloc;
- (BOOL)resolvesBookmarks;
- (id)category;
/// Discard images and cancel old callbacks. The next request supplies the correct pixel sizes.
- (void)invalidateIconAppearance;
- (id)iconForStorage;
- (id)icon;
- (void)setIcon:(id)icon;
- (id)miniIconForStorage;
- (id)miniIcon;
- (void)setMiniIcon:(id)miniIcon;
- (id)statusLabelIdentifier;
- (id)excludeListName;
- (BOOL)notFound;
- (void)setNotFound:(BOOL)notFound;
- (BOOL)deletable;
- (BOOL)uiElement;
- (BOOL)isStoreApp;
- (BOOL)isSymlink;
- (BOOL)isAlias;
- (BOOL)isGame;
- (void)setAddedByUser:(BOOL)addedByUser;
- (BOOL)addedByUser;
- (void)setRecentlyAdded:(BOOL)recentlyAdded;
- (BOOL)recentlyAdded;
- (void)setIsBeta:(BOOL)isBeta;
- (BOOL)isBeta;
- (BOOL)isWebApp;
- (BOOL)isShortcutDroplet;
- (id)description;
- (id)debugDescription;
- (void)setShouldCacheIcons:(BOOL)shouldCache;
- (void)resolveURLFromBookMark:(BOOL)updateBookmark url:(id)block;
- (void)resolveURLFromBookMark:(BOOL)updateBookmark updateVersion:(BOOL)updateVersion url:(id)block;
- (LPVersionNumber)versionFromInfoDictionary:(id)infoDict;
- (LPVersionNumber)versionFromAppURL:(id)url;
- (void)updateInfoFromRunnable:(id)otherObj;
- (void)updateStoreID:(id)storeID;
- (void)clearCustomIcon;
- (void)setCustomIcon:(id)icon;
- (void)retrieveImageOfLargeSize:(unsigned long long)largeSize andMiniSize:(unsigned long long)miniSize;
- (void)loadImagesFromURL:(id)url mini:(unsigned long long)miniSize large:(unsigned long long)largeSize images:(id)block;
- (void)_retrieveImageOfLargeSize:(unsigned long long)largeSize andMiniSize:(unsigned long long)miniSize force:(BOOL)force;
- (id)fileURLForDrag;
- (id)storeID;
- (id)lastURL;
- (id)bundleIdentifier;
- (double)modificationTime;
- (id)categoryUTI;
- (unsigned int)lastScan;
- (LPVersionNumber)lastKnownVersion;
- (id)bookmarkData;
- (BOOL)isRestricted;
- (void)setIsRestricted:(BOOL)isRestricted;
- (BOOL)movedByUser;
- (void)setMovedByUser:(BOOL)movedByUser;
- (void)setIsWebApp:(BOOL)isWebApp;
- (void)setIsShortcutDroplet:(BOOL)isShortcutDroplet;
@end
