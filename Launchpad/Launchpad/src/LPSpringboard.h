/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "Springboard.h"

@interface LPSpringboard : Springboard
{
@public
    WALayerKitWindow * _dragWindow; // +0x138 (@"WALayerKitWindow")
    NSMutableDictionary * _runningProcessLabels; // +0x140 (@"NSMutableDictionary")
    NSMutableDictionary * _pushLabels; // +0x148 (@"NSMutableDictionary")
    NSMapTable * _dragAcceptanceMap; // +0x150 (@"NSMapTable")
    dispatch_source_t _notificationTimer; // +0x158 (@"NSObject<OS_dispatch_source>")
    dispatch_source_t _animationTimer; // +0x160 (@"NSObject<OS_dispatch_source>")
    double _lastAnimateTime; // +0x168 (d)
    double _velocity; // +0x170 (d)
    double _startVisibility; // +0x178 (d)
    BOOL _allowBounce; // +0x180 (B)
    BOOL _animateShow; // +0x181 (B)
    BOOL _showLaunchpadGestureEnabled; // +0x182 (B)
    id _environment; // +0x188 (@"Environment")
    LPSpringboardConnection * _connection; // +0x190 (@"LPSpringboardConnection")
}
- (id)initWithEnvironment:(id)arg1;
- (void)dealloc;
- (void)activate;
- (BOOL)showsDock;
- (void)setVisible:(BOOL)arg1 slow:(BOOL)arg2 reason:(id)arg3;
- (id)rootLayerForDragging;
- (BOOL)filtersWithExcludeList;
- (void)setShowLaunchpadGestureEnabled:(BOOL)arg1;
- (void)observeValueForKeyPath:(id)arg1 ofObject:(id)arg2 change:(id)arg3 context:(void *)arg4;
- (void)importURLs:(id)arg1;
- (void)clearDragAcceptanceMap;
- (void)beginDragOfItem:(id)arg1 withEvent:(id)arg2 andLayer:(id)arg3;
- (void)endDragOfItem:(id)arg1 withEvent:(id)arg2 andLayer:(id)arg3;
- (BOOL)isStoreAppForThisLaunchpad:(id)arg1;
- (void)markAppAsLaunched:(id)arg1;
- (BOOL)fluidGestureStart:(id)arg1;
- (void)fluidGestureEnd:(id)arg1;
- (void)fluidGestureProgress:(id)arg1;
- (BOOL)isFluidGesturing;
- (void)_gestureEndedShow:(BOOL)arg1 velocity:(double)arg2;
- (double)_animateFluidToDone:(BOOL *)arg1;
- (void)_animateToVisibility:(float)arg1;
- (void)dockExtraSetBadgeLabel:(id)arg1 withContext:(id)arg2;
- (void)dockExtraSetCustomIconImage:(id)arg1 usesIconServices:(BOOL)arg2 withContext:(id)arg3;
- (void)setStatusLabel:(id)arg1 forProcessWithBundleIdentifier:(id)arg2;
- (void)setStatusLabel:(id)arg1 forRunningProcess:(LPProcessSerialNumber)arg2;
- (void)setStatusLabel:(id)arg1 forPushNotificationWithBundleID:(id)arg2;
- (void)_addAppDockExtra:(id)arg1;
- (void)_removeAppDockExtra:(id)arg1;
- (void)_appExtraPluginStateChanged:(id)arg1;
- (void)_launchRunnable:(id)arg1 withImageRect:(CGRect)arg2 withEvent:(id)arg3;
- (BOOL)handleRunnableOpen:(id)arg1 atURL:(id)arg2 fromFrame:(CGRect)arg3 toFrame:(CGRect *)arg4;
- (BOOL)registerObservationOfItem:(id)arg1;
- (BOOL)unregisterObservationOfItem:(id)arg1;
- (void)iconSizesChanged;
- (void)regionOrHiddenAppEligibilityChanged:(id)arg1;
- (id)zoomFactorsPrefKey;
- (void)bounceDockIcon;
- (void)initialSetupComplete;
- (void)_postChangedNotification;
- (id)debugDump;
- (BOOL)canAcceptDropForItem:(id)arg1 withEvent:(id)arg2 sender:(id)arg3;
- (BOOL)performDropForItem:(id)arg1 withEvent:(id)arg2 sender:(id)arg3;
- (void)uninstallRunnable:(id)arg1 withResult:(id)arg2;
- (BOOL)showLaunchpadGestureEnabled;
@end
