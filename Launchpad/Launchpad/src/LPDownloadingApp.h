/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "LPItem.h"

@interface LPDownloadingApp : LPItem
{
@public
    NSString * _storeID; // +0x70 (@"NSString")
    NSString * _bundleID; // +0x78 (@"NSString")
    NSString * _categoryUTI; // +0x80 (@"NSString")
    NSString * _installPath; // +0x88 (@"NSString")
    NSString * _statusString; // +0x90 (@"NSString")
    CGRect _flyFromRect; // +0x98 ({CGRect="origin"{CGPoint="x"d"y"d}"size"{CGSize="width"d"height"d}})
    id _flyInImage; // +0xb8 (@)
    LPRunnable * _representedRunnable; // +0xc0 (@"LPRunnable")
    float _progress; // +0xc8 (f)
    double _progressTotalBytes; // +0xd0 (d)
    double _progressDownloadedBytes; // +0xd8 (d)
    long long _state; // +0xe0 (q)
    long long _action; // +0xe8 (q)
    unsigned int _isApplication:1; // +0xf0
    unsigned int _hasPostProcessing:1; // +0xf0
    NSString * _uniquePathIdentifier; // +0xf8 (@"NSString")
    BOOL _progressHasPostProcessing; // +0x100 (B)
    BOOL _isRestricted; // +0x101 (B)
    BOOL _isBeta; // +0x102 (B)
}
+ (id)storeIDForXPCMessage:(id)message;
+ (id)bundleIDForXPCMessage:(id)message;
- (id)initWithSQLStatement:(sqlite3_stmt *)stmt withColumn:(int *)col;
- (long long)storageType;
- (id)storageTable;
- (id)storageColumnForProperty:(id)property;
- (id)storageCreationProperties;
- (void)insertIntoStorage:(id)storage parent:(id)parent withOrder:(long long)order;
- (id)initWithInitialXPCMessage:(id)messageObj;
- (id)snapshotForStorage:(BOOL)forStorage deepCopy:(BOOL)deepCopy;
- (BOOL)pagesOnly;
- (BOOL)isEmpty;
- (BOOL)isDownloadingApp;
- (long long)progressState;
- (id)bundleIdentifier;
- (id)category;
- (id)likelyInstallPath;
- (BOOL)isGame;
- (void)setState:(long long)state;
- (void)setRepresentedRunnable:(id)runnable;
- (BOOL)isStoreApp;
- (BOOL)addedByUser;
- (id)excludeListName;
- (unsigned long long)countOfSynthesizedChildren;
- (id)objectInSynthesizedChildrenAtIndex:(unsigned long long)index;
- (void)insertObject:(id)obj inSynthesizedChildrenAtIndex:(unsigned long long)index;
- (void)removeObjectFromSynthesizedChildrenAtIndex:(unsigned long long)index;
- (id)children;
- (id)description;
- (void)processProgressXPCMessage:(id)messageObj;
- (void)retrieveImageOfLargeSize:(unsigned long long)largeSize andMiniSize:(unsigned long long)miniSize;
- (void)retrieveImageOfLargeSize:(unsigned long long)largeSize andMiniSize:(unsigned long long)miniSize completionBlock:(id)block;
- (BOOL)_loadImageAtPath:(id)path;
- (void)_updateStateFromXPCProductStatus:(id)messageObj;
- (id)storeID;
- (id)bundleID;
- (id)installPath;
- (id)categoryUTI;
- (id)representedRunnable;
- (long long)state;
- (float)progress;
- (void)setProgress:(float)progress;
- (double)progressTotalBytes;
- (double)progressDownloadedBytes;
- (BOOL)progressHasPostProcessing;
- (CGRect)flyFromRect;
- (id)flyFromImage;
- (long long)action;
- (id)statusString;
- (BOOL)isApplication;
- (BOOL)isRestricted;
- (void)setIsRestricted:(BOOL)isRestricted;
- (BOOL)isBeta;
@end
