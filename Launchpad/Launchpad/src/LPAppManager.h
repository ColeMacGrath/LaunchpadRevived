/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface LPAppManager : NSObject
{
@public
    LPStorage * _storage; // +0x8 (@"LPStorage")
    LPRoot * _lproot; // +0x10 (@"LPRoot")
    LPRoot * _lpversroot; // +0x18 (@"LPRoot")
    NSMutableArray * _rootWaitingBlocks; // +0x20 (@"NSMutableArray")
    NSMutableArray * _sources; // +0x28 (@"NSMutableArray")
    NSMutableDictionary * _sourcesByUUID; // +0x30 (@"NSMutableDictionary")
    NSMutableDictionary * _runnablesByBundleID; // +0x38 (@"NSMutableDictionary")
    NSMutableDictionary * _appsByUUID; // +0x40 (@"NSMutableDictionary")
    NSMutableDictionary * _stashedVersionApps; // +0x48 (@"NSMutableDictionary")
    NSMutableDictionary * _storeAppsByStoreID; // +0x50 (@"NSMutableDictionary")
    NSMutableSet * _appPathsBeingProcessed; // +0x58 (@"NSMutableSet")
    NSSet * _appVersionExceptions; // +0x60 (@"NSSet")
    ECLimitQueue * _scanningQueue; // +0x68 (@"ECLimitQueue")
    xpc_object_t _appstore_connection; // +0x70 (@"NSObject<OS_xpc_object>")
    AuthorizationRef _authorizationRef; // +0x78 (^{AuthorizationOpaqueRef=})
    unsigned int _scanIdentifier; // +0x80 (I)
    dispatch_source_t _rescanTimer; // +0x88 (@"NSObject<OS_dispatch_source>")
    ECScreenTimeController * _screenTimeController; // +0x90 (@"ECScreenTimeController")
    id _siriAppIconObserver; // +0x98 (@)
    BOOL _readOnly; // +0xa0 (B)
    BOOL _stillScanning; // +0xa1 (B)
    BOOL _addingSources; // +0xa2 (B)
    BOOL _invalidated; // +0xa3 (B)
}
+ (id)sharedManager;
- (void)_setupAppStoreXPCService;
- (void)_acceptStoreConnection:(id)connectionObj;
- (void)_pingStoreForUpdates;
- (void)_appStoreAppCancelledOrError:(id)app;
- (id)_appStoreUnknownAppThroughXPCInterface:(id)message;
- (void)_appStoreXPCSPurchaseInitialMessage:(id)conn dictionary:(id)dict;
- (void)_appStoreXPCSPurchaseUpdateMessage:(id)conn dictionary:(id)dict;
- (void)_appStoreXPCSPurchaseCompleteMessage:(id)conn dictionary:(id)dict;
- (void)_appStoreXPCCredentialsRequestedMessage:(id)conn dictionary:(id)dict;
- (id)initAtPath:(id)path readOnly:(BOOL)readOnly;
- (void)dealloc;
- (void)invalidate;
- (id)sources;
- (id)applicationSources;
- (BOOL)isStillScanning;
- (void)observeValueForKeyPath:(id)keyPath ofObject:(id)object change:(id)change context:(void *)context;
- (void)_addSource:(id)source;
- (void)_removeSource:(id)source;
- (void)forgetRunnable:(id)runnable;
- (void)regionOrHiddenAppEligibilityChanged:(id)newRegionCode;
- (BOOL)pathValidForApplications:(id)path;
- (void)roots:(id)block;
- (void)scanForApplicationsAtPath:(id)path fromSource:(id)source options:(unsigned long long)options completion:(id)completionObj;
- (void)notePathMissing:(id)path fromSource:(id)source completion:(id)completionObj;
- (void)checkMissingAliasesFromSource:(id)source completion:(id)completionObj;
- (id)appsMatchingBundleID:(id)bundleID;
- (void)_sendStoreXPCMessage:(id)messageObj;
- (BOOL)_addResumeAuthorizationToMessage:(id)messageObj;
- (void)pauseDownloadingApp:(id)app;
- (void)resumeDownloadingApp:(id)app;
- (void)cancelDownloadingApp:(id)app;
- (void)_processRootPages;
- (void)_processInitialSources:(id)existingSources;
- (void)_setupScreenTime;
- (void)_addSiriAppIconObserver;
- (void)_updateInfoForAppsWithBundleID:(id)bundleID;
- (id)_siriAppBundleIDs;
- (void)_updateSiriAppIcons;
- (void)_removeSiriAppIconObserver;
- (void)_matchRunnable:(id)targetRunnable withPath:(id)targetPath toRunnables:(id)candidates checked:(id)checked withURLS:(id)urlsByRunnable returnBlock:(id)blockObj;
- (void)_findExistingRunnableMatching:(id)runnable atPath:(id)path resolveURLs:(BOOL)resolveURLs withExisting:(id)blockObj;
- (id)_downloadingStoreAppMatchingApp:(id)app;
- (void)_cacheRunnable:(id)runnable;
- (void)_cacheStashedApp:(id)app;
- (void)_stashUnusedAppVersion:(id)app;
- (void)_swapRunnable:(id)existing withRunnable:(id)replacement stashExisting:(BOOL)stashExisting;
- (void)_bundleIDForRunnable:(id)runnable changedFrom:(id)oldBundleID to:(id)newBundleID;
- (void)_source:(id)source atURL:(id)urlObj withContext:(id)context;
- (void)_addNewRunnable:(id)runnable;
- (void)_checkForOlderAppsToReplace:(id)candidates withApp:(id)newApp version:(LPVersionNumber)newVersion context:(id)context;
- (void)_updateExistingRunnable:(id)existing withNewRunnable:(id)newRunnable context:(id)context;
- (void)_newRunnbleFound:(id)newApp withExistingRunnable:(id)existing;
- (void)_processScannedApplicationURL:(CFURLRef)cfURL unresolvedSymlinkPath:(id)unresolvedPath fromSource:(id)source isLink:(BOOL *)isLinkOut preventRecursion:(BOOL *)preventRecursionOut withContext:(id)context;
- (void)_scanForApplicationsAtPath:(id)path symlinkUnresolvedPath:(id)symlinkUnresolvedPath fromSource:(id)source linksFollowed:(id)linksFollowed recurse:(BOOL)recurse withContext:(id)context;
- (void)_checkRunnablePossibleMissingRunnable:(id)runnable withCompletion:(id)completion;
- (void)_checkForMissingApplicationsAtPath:(id)path withLatestScanIdentifier:(unsigned int)scanIdentifier withCompletion:(id)completion;
- (id)storage;
- (BOOL)sourcesStillScanning;
- (void)setSourcesStillScanning:(BOOL)stillScanning;
- (BOOL)readonly;
@end
