/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import "LPUninstallHelperClient.h"
#import <dlfcn.h>

@protocol LPDockTileBridge <NSObject>
- (void)setProgress:(float)progress;
- (void)setSecondaryLabel:(NSString *)label;
@end

@protocol LPGestureEventBridge <NSObject>
- (long long)gesture;
- (BOOL)canceled;
- (float)intendedProgress;
- (float)velocity;
- (BOOL)movedEnough;
@end

@interface NSObject (LPSpringboardPrivateBridge)
- (BOOL)showsDock;
- (BOOL)axReduceMotion;
- (id)visibilityController;
- (void)setOverrideShowType:(long long)type;
- (void)removeOverrideShowType:(long long)type;
- (void)forceDockHiddenWithReason:(NSString *)reason;
- (void)removeForceDockHiddenWithReason:(NSString *)reason;
- (id)currentSpaceForDisplay:(unsigned int)displayID;
- (NSString *)uuid;
- (BOOL)windowManagerIsShowingDesktop;
- (BOOL)windowManagerIsShowingAllWindows;
- (unsigned long long)currentDragContents;
- (void)closeIfNecessaryAndDoWorkAfter:(void (^)(void))work;
- (void)exitAndDoWork:(void (^)(void))work;
- (id)appsDockletTile;
- (void)accessingLockedEventQueue:(void (^)(id queue))block;
- (void)addBounceForTile:(id)tile;
- (id)animationThread;
- (void)wakeup;
- (id)customIcon;
- (id)applicationUninstaller;
- (void)uninstallBundleAtURL:(NSURL *)url handler:(void (^)(BOOL))handler;
+ (id)sharedExtraManager;
- (id)dockExtraForEnvironment:(id)env url:(NSURL *)url context:(id)ctx delegate:(id)delegate;
- (void)discardExtra:(id)extra;
@end

static NSString *LPFormatDownloadBytes(double totalBytes, double downloadedBytes, NSString *format) {
    NSByteCountFormatter *formatter = [[NSByteCountFormatter alloc] init];
    formatter.countStyle = NSByteCountFormatterCountStyleFile;
    formatter.zeroPadsFractionDigits = YES;
    NSString *dlStr = [formatter stringFromByteCount:(long long)downloadedBytes];
    NSString *totStr = [formatter stringFromByteCount:(long long)totalBytes];
    return [NSString stringWithFormat:format, dlStr, totStr];
}

typedef OSStatus (*LPCoreDragGetPasteboardFn)(void *drag, PasteboardRef *outPasteboard);
typedef void (*LPLSOpenPasteboardFn)(PasteboardRef pasteboard, CFURLRef appURL, CFDictionaryRef options, void (^completion)(void));

@implementation LPSpringboard

- (id)initWithEnvironment:(id)arg1 {
    if ((self = [super init])) {
        _environment = arg1;
        _runningProcessLabels = [[NSMutableDictionary alloc] initWithCapacity:0];
        _pushLabels = [[NSMutableDictionary alloc] initWithCapacity:0];
        BOOL gesturePref = LPDockPrefBool(@"showLaunchpadGestureEnabled", YES);
        _showLaunchpadGestureEnabled = gesturePref && !LPIsSpotlightPlusEnabled();
        _visibility = 0.0f;
        _connection = [[LPSpringboardConnection alloc] initWithSpringboard:self];
    }
    // Observe day rollover & system wake so Calendar's live date icon always stays current!
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(refreshLiveCalendarIcons)
                                                 name:NSCalendarDayChangedNotification
                                               object:nil];
    [[[NSWorkspace sharedWorkspace] notificationCenter] addObserver:self
                                                           selector:@selector(refreshLiveCalendarIcons)
                                                               name:NSWorkspaceDidWakeNotification
                                                             object:nil];

    return self;
}

- (void)dealloc {
    if (_purgeItemsTimer) {
        dispatch_source_cancel(_purgeItemsTimer);
        _purgeItemsTimer = nil;
    }
    if (_notificationTimer) {
        dispatch_source_cancel(_notificationTimer);
        _notificationTimer = nil;
    }
    if (_animationTimer) {
        dispatch_source_cancel(_animationTimer);
        _animationTimer = nil;
    }
}

- (void)activate {
    [super activate];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(_appExtraPluginStateChanged:)
                                                 name:LPAppDockPluginChangedNotification
                                               object:nil];
    if (_showLaunchpadGestureEnabled) {
        [gGestures addHandler:self forGesture:6];
    }
    [_connection activate];
}

- (BOOL)showsDock {
    return YES;
}

- (void)setVisible:(BOOL)arg1 slow:(BOOL)arg2 reason:(id)arg3 {
    if (gSpaces && [gSpaces respondsToSelector:@selector(anySwitchingOccurring)] && [gSpaces anySwitchingOccurring]) {
        return;
    }
    if (gGestures && [gGestures respondsToSelector:@selector(isFluidGesturing)] && [gGestures isFluidGesturing]) {
        return;
    }
    if ([self visible] == arg1) {
        return;
    }

    if (_animationTimer) {
        dispatch_source_cancel(_animationTimer);
        _animationTimer = nil;
    }

    float targetVisibility;
    if (!arg1) {
        if (_showLaunchpadGestureEnabled) {
            [gGestures removeHandler:self forGesture:5];
        }
        [CATransaction begin];
        [CATransaction setCompletionBlock:^{
            if ([self visible]) return;
            if (gDockBar && [gDockBar respondsToSelector:@selector(visibilityController)]) {
                [[gDockBar visibilityController] removeOverrideShowType:1];
                if ([self groupShown] && self->_forcedDockHidden) {
                    [[gDockBar visibilityController] removeForceDockHiddenWithReason:@"LaunchPad Show Group"];
                    self->_forcedDockHidden = 0;
                }
            }
            [self orderWindowOn:NO];
        }];
        targetVisibility = 0.0f;
    } else {
        if (gProcessUIModeManager && [gProcessUIModeManager respondsToSelector:@selector(processSwitchEnabled)] &&
            ![gProcessUIModeManager processSwitchEnabled]) {
            return;
        }
        if (gDockGlobals) {
            if ([gDockGlobals respondsToSelector:@selector(inAcceleratedTwoUp)] && [gDockGlobals inAcceleratedTwoUp]) return;
            if ([gDockGlobals respondsToSelector:@selector(reorderingTilesInFullscreen)] && [gDockGlobals reorderingTilesInFullscreen]) return;
        }

        [_window setFrame:[self totalScreenBounds]];
        [self orderWindowOn:YES];

        BOOL needDesktopUpdate = (_desktopStale != 0);
        if (!needDesktopUpdate) {
            if (gSpaces && [gSpaces respondsToSelector:@selector(currentSpaceForDisplay:)]) {
                id space = [gSpaces currentSpaceForDisplay:[self display]];
                NSString *curUUID = [space uuid];
                if (![_desktopLastUUID isEqualToString:curUUID]) {
                    needDesktopUpdate = YES;
                }
            }
        }
        if (needDesktopUpdate) {
            [self updateDesktopImages];
        }

        if ([self showsDock] && gDockBar && [gDockBar respondsToSelector:@selector(visibilityController)]) {
            [[gDockBar visibilityController] setOverrideShowType:1];
            if ([self groupShown]) {
                [[gDockBar visibilityController] forceDockHiddenWithReason:@"LaunchPad Show Group"];
                _forcedDockHidden = 1;
            }
        }

        if (_showLaunchpadGestureEnabled) {
            [gGestures addHandler:self forGesture:5];
        }
        targetVisibility = 1.0f;
    }

    [super setVisible:arg1 slow:arg2 reason:arg3];
    _visibility = targetVisibility;

    if (!arg1) {
        [CATransaction commit];
    }
}

- (id)rootLayerForDragging {
    if (_dragWindow) {
        return [_dragWindow layer];
    }
    return [[self containerWindow] layer];
}

- (BOOL)filtersWithExcludeList {
    return YES;
}

- (void)setShowLaunchpadGestureEnabled:(BOOL)arg1 {
    if (!arg1) {
        if (!_showLaunchpadGestureEnabled) return;
        _showLaunchpadGestureEnabled = NO;
        [gGestures removeHandler:self forGesture:6];
    } else {
        BOOL enabled = !LPIsSpotlightPlusEnabled();
        if (_showLaunchpadGestureEnabled == enabled) return;
        _showLaunchpadGestureEnabled = enabled;
        if (enabled) {
            [gGestures addHandler:self forGesture:6];
        } else {
            [gGestures removeHandler:self forGesture:6];
        }
    }
}

- (void)observeValueForKeyPath:(id)arg1 ofObject:(id)arg2 change:(id)arg3 context:(void *)arg4 {
    if (arg2 != _rootPage || ![arg1 isEqualToString:@"progress"]) {
        [super observeValueForKeyPath:arg1 ofObject:arg2 change:arg3 context:arg4];
        return;
    }

    id<LPDockTileBridge> dockTile = nil;
    if (gDockBar && [gDockBar respondsToSelector:@selector(appsDockletTile)]) {
        dockTile = [gDockBar appsDockletTile];
    }
    if (!dockTile) return;

    float prog = [_rootPage progress];
    long long state = [_rootPage progressState];
    double totalBytes = [_rootPage progressTotalBytes];
    double dlBytes = [_rootPage progressDownloadedBytes];
    BOOL hasPost = [_rootPage progressHasPostProcessing];

    if ([dockTile respondsToSelector:@selector(setProgress:)]) {
        [dockTile setProgress:prog];
    }

    NSBundle *bundle = [NSBundle mainBundle];
    NSString *secondaryLabel = nil;
    switch (state) {
        case 1:
            secondaryLabel = [bundle localizedStringForKey:(hasPost ? @"APP_STORE_TITLE_STATUS_LOADING" : @"APP_STORE_TITLE_STATUS_WAITING")
                                                     value:@""
                                                     table:nil];
            break;
        case 2:
        case 8: {
            NSString *fmt = [bundle localizedStringForKey:@"Loading - %@ of %@" value:@"" table:nil];
            secondaryLabel = LPFormatDownloadBytes(totalBytes, dlBytes, fmt);
            break;
        }
        case 3:
            secondaryLabel = [bundle localizedStringForKey:(hasPost ? @"APP_STORE_TITLE_STATUS_LOADING" : @"APP_STORE_TITLE_STATUS_WAITING_TO_INSTALL")
                                                     value:@""
                                                     table:nil];
            break;
        case 4:
            secondaryLabel = [bundle localizedStringForKey:(hasPost ? @"APP_STORE_TITLE_STATUS_LOADING" : @"APP_STORE_TITLE_STATUS_INSTALLING")
                                                     value:@""
                                                     table:nil];
            break;
        case 5:
            secondaryLabel = [bundle localizedStringForKey:@"APP_STORE_TITLE_STATUS_PAUSED" value:@"" table:nil];
            break;
        default:
            break;
    }
    if ([dockTile respondsToSelector:@selector(setSecondaryLabel:)]) {
        [dockTile setSecondaryLabel:secondaryLabel];
    }
}

- (void)importURLs:(id)arg1 {
    if (![arg1 isKindOfClass:[NSArray class]]) return;
    BOOL importedAny = NO;
    NSFileManager *fm = [NSFileManager defaultManager];
    for (id obj in (NSArray *)arg1) {
        NSURL *url = [obj isKindOfClass:[NSURL class]] ? (NSURL *)obj :
                     ([obj isKindOfClass:[NSString class]] ? [NSURL fileURLWithPath:(NSString *)obj] : nil);
        NSString *path = [url path];
        if (!path.length) continue;
        BOOL isDir = NO;
        if (![fm fileExistsAtPath:path isDirectory:&isDir]) continue;
        BOOL isApp = [[[path pathExtension] lowercaseString] isEqualToString:@"app"];
        if (isApp) {
            // Exact real Apple Dock LPSpringboard::importURLs: options = 0x12 (isUserAdded | singleItem)
            [_appManager scanForApplicationsAtPath:path fromSource:nil options:0x12 completion:nil];
            importedAny = YES;
        } else if (isDir) {
            // Dropped folder: recursively scan all .app bundles inside and add them to database!
            // options = 0x11 (isUserAdded | recurse)
            [_appManager scanForApplicationsAtPath:path fromSource:nil options:0x11 completion:nil];
            importedAny = YES;
        }
    }
    if (importedAny) {
        [self bounceDockIcon];
    }
}

- (void)clearDragAcceptanceMap {
    _dragAcceptanceMap = nil;
}

- (void)beginDragOfItem:(id)arg1 withEvent:(id)arg2 andLayer:(id)arg3 {
    (void)arg1; (void)arg2; (void)arg3;
    if (_dragWindow) {
        NSLog(@"ERROR: _dragWindow should be nil at this point");
        return;
    }
    CGRect bounds = [self totalScreenBounds];
    unsigned int conn = (gDockGlobals && [gDockGlobals respondsToSelector:@selector(dockConnection)])
        ? [gDockGlobals dockConnection] : 0;
    unsigned int disp = [self display];
    _dragWindow = [[WALayerKitWindow alloc] initWithFrame:bounds
                                               connection:conn
                                                  display:disp
                                                     tags:0
                                                    level:500];
    [_dragWindow setFrame:bounds];
    [_dragWindow orderImmediate:1 otherWindow:0 with:NULL];
}

- (void)endDragOfItem:(id)arg1 withEvent:(id)arg2 andLayer:(id)arg3 {
    (void)arg1; (void)arg2; (void)arg3;
    if (!_dragWindow) {
        NSLog(@"ERROR: _dragWindow should not be nil at this point");
        return;
    }
    [_dragWindow orderImmediate:0 otherWindow:0 with:NULL];
    _dragWindow = nil;
}

- (BOOL)isStoreAppForThisLaunchpad:(id)arg1 {
    return [arg1 isApplication];
}

- (void)markAppAsLaunched:(id)arg1 {
    NSArray *apps = [_appManager appsMatchingBundleID:arg1];
    for (LPRunnable *app in apps) {
        [app setRecentlyAdded:NO];
    }
}

- (BOOL)fluidGestureStart:(id)arg1 {
    if (!_visible) {
        if (gExpose) {
            if ([gExpose respondsToSelector:@selector(windowManagerIsShowingDesktop)] && [gExpose windowManagerIsShowingDesktop]) return NO;
            if ([gExpose respondsToSelector:@selector(windowManagerIsShowingAllWindows)] && [gExpose windowManagerIsShowingAllWindows]) return NO;
        }
    }
    if (gProcessUIModeManager && [gProcessUIModeManager respondsToSelector:@selector(processSwitchEnabled)] &&
        ![gProcessUIModeManager processSwitchEnabled]) {
        return NO;
    }
    if (gDockGlobals) {
        if ([gDockGlobals respondsToSelector:@selector(inAcceleratedTwoUp)] && [gDockGlobals inAcceleratedTwoUp]) return NO;
        if ([gDockGlobals respondsToSelector:@selector(reorderingTilesInFullscreen)] && [gDockGlobals reorderingTilesInFullscreen]) return NO;
    }
    if (!_visible && gSpaces && [gSpaces respondsToSelector:@selector(anySwitchingOccurring)] && [gSpaces anySwitchingOccurring]) {
        return NO;
    }
    if ([_springboard dragging]) return NO;
    if (!_visible && gDragController && [gDragController respondsToSelector:@selector(currentDragContents)] &&
        ([gDragController currentDragContents] & 0x10) != 0) {
        return NO;
    }

    // Cancel any in-flight settle timer cleanly so a new pinch can seamlessly take over
    // instead of rejecting fluidGestureStart and leaving Launchpad stuck midway!
    if (_animationTimer != nil) {
        dispatch_source_cancel(_animationTimer);
        _animationTimer = nil;
    }

    _gesturing = NO;
    id<LPGestureEventBridge> gestureEvent = (id<LPGestureEventBridge>)arg1;
    _gestureType = [gestureEvent gesture];

    if (_gestureType == 6) {
        if (![self visible] || _visibility < 0.99f) {
            BOOL wasVisible = [self visible];
            if (_purgeItemsTimer) {
                dispatch_source_cancel(_purgeItemsTimer);
                _purgeItemsTimer = nil;
            }
            [self _setVisible:YES reason:@"fluid collapse gesture start"];
            [_springboard setVisible:YES];
            if (!wasVisible) {
                _visibility = 0.0f;
            }
            _gesturing = YES;
            [self processPendingUpdates];
            if (gNotificationCenter && [gNotificationCenter respondsToSelector:@selector(closeIfNecessaryAndDoWorkAfter:)]) {
                [gNotificationCenter closeIfNecessaryAndDoWorkAfter:nil];
            }

            void (^enterWork)(void) = ^{
                BOOL disabled = ECDisableActionsBegin();
                [self->_layer removeAllAnimations];
                [[self->_springboard layer] removeAllAnimations];
                [self->_window setFrame:[self totalScreenBounds]];
                BOOL needDesktopUpdate = (self->_desktopStale != 0);
                if (!needDesktopUpdate && gSpaces && [gSpaces respondsToSelector:@selector(currentSpaceForDisplay:)]) {
                    id space = [gSpaces currentSpaceForDisplay:[self display]];
                    if (![self->_desktopLastUUID isEqualToString:[space uuid]]) {
                        needDesktopUpdate = YES;
                    }
                }
                if (needDesktopUpdate) {
                    [self updateDesktopImages];
                }
                if ([self showsDock] && gDockBar && [gDockBar respondsToSelector:@selector(visibilityController)]) {
                    [[gDockBar visibilityController] setOverrideShowType:1];
                    if ([self groupShown]) {
                        [[gDockBar visibilityController] forceDockHiddenWithReason:@"LaunchPad Show Group"];
                        self->_forcedDockHidden = 1;
                    }
                }
                [self->_rootPage setShouldCacheIcons:YES];
                [self checkAndUpdateIfDisplayChanged];
                [self->_springboard setZoomFactor:[self getZoomFactorFromPrefs]];
                [self->_springboard reloadItemContents:NO];
                // Prepare enter state (opacity=0, scale=1.05, menuBarCover=0) BEFORE ordering
                // the window on screen so the very first composited frame starts at 1.05 and
                // strictly zooms DOWN (1.05 -> 1.0) without ever flashing/zooming UP first!
                if (!wasVisible) {
                    [self prepareForEnterAnimation];
                } else {
                    [self layout];
                }
                [self _animateToVisibility:self->_visibility];
                [CATransaction flush];
                [self orderWindowOn:YES];
                ECDisableActionsEnd(disabled);
                [CATransaction flush];
            };

            if (gExpose && [gExpose respondsToSelector:@selector(exitAndDoWork:)]) {
                [gExpose exitAndDoWork:enterWork];
            } else {
                enterWork();
            }
        }
    } else if (_gestureType == 5 && [self visible]) {
        ECAlertPanel *panel = [ECAlertPanel activeAlertPanel];
        if (panel) {
            [panel dismiss];
        }
        if (_purgeItemsTimer) {
            dispatch_source_cancel(_purgeItemsTimer);
            _purgeItemsTimer = nil;
        }
        BOOL disabled = ECDisableActionsBegin();
        [_layer removeAllAnimations];
        [[_springboard layer] removeAllAnimations];
        ECDisableActionsEnd(disabled);
        _gesturing = YES;
    }

    return _gesturing;
}

- (void)fluidGestureEnd:(id)arg1 {
    if (!_gesturing) return;
    _gesturing = NO;

    id<LPGestureEventBridge> gestureEvent = (id<LPGestureEventBridge>)arg1;
    BOOL canceled = [gestureEvent canceled];
    float intended = [gestureEvent intendedProgress];
    BOOL movedEnough = [gestureEvent respondsToSelector:@selector(movedEnough)] ? [gestureEvent movedEnough] : YES;

    if (_gestureType == 6) {
        if (!canceled && intended >= 0.0f && movedEnough) {
            if (_showLaunchpadGestureEnabled) {
                [gGestures addHandler:self forGesture:5];
            }
            _axGenerationCount += 1;
            [self _gestureEndedShow:YES velocity:(double)[gestureEvent velocity]];
        } else {
            if (_showLaunchpadGestureEnabled) {
                [gGestures removeHandler:self forGesture:5];
            }
            if ([self showsDock] && gDockBar && [gDockBar respondsToSelector:@selector(visibilityController)]) {
                [[gDockBar visibilityController] removeOverrideShowType:1];
            }
            if ([self groupShown] && _forcedDockHidden) {
                if (gDockBar && [gDockBar respondsToSelector:@selector(visibilityController)]) {
                    [[gDockBar visibilityController] removeForceDockHiddenWithReason:@"LaunchPad Show Group"];
                }
                _forcedDockHidden = 0;
            }
            [self cleanupBeforeExitAnimation];
            [self _gestureEndedShow:NO velocity:(double)[gestureEvent velocity]];
            [self purgeItemContentsLater];
            _resumedDownloadingApp = 0;
        }
    } else if (_gestureType == 5) {
        if (!canceled && intended <= 0.0f && movedEnough) {
            if (_showLaunchpadGestureEnabled) {
                [gGestures removeHandler:self forGesture:5];
            }
            [self cleanupBeforeExitAnimation];
            [self _gestureEndedShow:NO velocity:(double)[gestureEvent velocity]];
            if (gDockBar && [gDockBar respondsToSelector:@selector(visibilityController)]) {
                [[gDockBar visibilityController] removeOverrideShowType:1];
                if ([self groupShown] && _forcedDockHidden) {
                    [[gDockBar visibilityController] removeForceDockHiddenWithReason:@"LaunchPad Show Group"];
                    _forcedDockHidden = 0;
                }
            }
            [self purgeItemContentsLater];
            _resumedDownloadingApp = 0;
            _axGenerationCount += 1;
        } else {
            [self _gestureEndedShow:YES velocity:(double)[gestureEvent velocity]];
        }
    }
}

- (void)fluidGestureProgress:(id)arg1 {
    if (!_gesturing || ![self visible]) return;
    id<LPGestureEventBridge> gestureEvent = (id<LPGestureEventBridge>)arg1;
    float p = 0.0f;
    if (_gestureType == 6) {
        p = [gestureEvent intendedProgress];
    } else if (_gestureType == 5) {
        p = [gestureEvent intendedProgress] + 1.0f;
    } else {
        return;
    }
    if (p > 1.0f) p = 1.0f;
    if (p < 0.0f) p = 0.0f;
    [self setVisibility:p];
    [self _animateToVisibility:_visibility];
}

- (BOOL)isFluidGesturing {
    return _gesturing;
}

- (void)_gestureEndedShow:(BOOL)arg1 velocity:(double)arg2 {
    if (_animationTimer != nil) {
        dispatch_source_cancel(_animationTimer);
        _animationTimer = nil;
    }

    _velocity = arg2;
    if (arg1 && _velocity < 0.0) {
        _velocity = 0.0;
    } else if (!arg1 && _velocity > 0.0) {
        _velocity = 0.0;
    }
    if (_visibility <= 0.0f || _visibility > 1.0f) {
        _velocity = _velocity * 0.25;
    }
    _animateShow = arg1;
    _allowBounce = NO;
    _startVisibility = (double)_visibility;
    _lastAnimateTime = CACurrentMediaTime() - (1.0 / 60.0);
    double gestureEndStartTime = CACurrentMediaTime();

    dispatch_source_t timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
    dispatch_source_set_event_handler(timer, ^{
        BOOL done = NO;
        double nextVis = [self _animateFluidToDone:&done];
        if (!done && (CACurrentMediaTime() - gestureEndStartTime) > 0.75) {
            done = YES;
            nextVis = self->_animateShow ? 1.0 : 0.0;
        }
        self->_visibility = (float)nextVis;
        [self _animateToVisibility:self->_visibility];

        if (done) {
            if (self->_animationTimer) {
                dispatch_source_cancel(self->_animationTimer);
                self->_animationTimer = nil;
            }
            BOOL disabled = ECDisableActionsBegin();
            CALayer *sbLayer = [self->_springboard layer];
            if (self->_animateShow) {
                [self _setVisible:YES reason:@"show gesture end animation timer"];
                [self->_springboard setVisible:YES];
                self->_visibility = 1.0f;
                [self _animateToVisibility:1.0f];
                if (![self->_springboard groupShown]) {
                    [sbLayer setTransform:CATransform3DIdentity];
                } else {
                    CALayer *groupLayer = [[[self->_springboard pager] shownGroup] layer];
                    if (groupLayer) {
                        [groupLayer setTransform:CATransform3DIdentity];
                        [sbLayer setTransform:CATransform3DMakeScale(0.95, 0.95, 1.0)];
                    }
                }
            } else {
                [self cleanupAfterExitAnimation];
                self->_resumedDownloadingApp = 0;
                [self _setVisible:NO reason:@"hide gesture end animation timer"];
                [self->_springboard setVisible:NO];
                self->_visibility = 0.0f;
                [self _animateToVisibility:0.0f];
                [self orderWindowOn:NO];
            }
            ECDisableActionsEnd(disabled);
        }
        [CATransaction flush];
    });
    dispatch_source_set_timer(timer, dispatch_time(DISPATCH_TIME_NOW, 0), 16666666ULL, 0);
    dispatch_resume(timer);
    _animationTimer = timer;
}

- (double)_animateFluidToDone:(BOOL *)arg1 {
    double now = CACurrentMediaTime();
    double dt = now - _lastAnimateTime;
    uint32_t steps = (dt > 0.0) ? (uint32_t)(dt * 60.0) : 0;
    if (arg1) *arg1 = NO;
    _lastAnimateTime = ((double)steps / 60.0) + (now - dt);

    double vis = (double)_visibility;
    if (steps != 0) {
        double target = _animateShow ? 1.0 : 0.0;
        BOOL allowBounce = _allowBounce;
        double vel = _velocity;

        for (uint32_t i = 0; i < steps; i++) {
            vel = (target - vis) + (target - vis) + vel * 0.695;
            _velocity = vel;
            vis = vel / 60.0 + vis;

            if (!allowBounce &&
                ((_startVisibility <= target && target < vis) ||
                 (target <= _startVisibility && vis < target))) {
                _velocity = 0.0;
                if (arg1) *arg1 = YES;
                return target;
            }

            if (vis < 0.0) {
                double overshoot = 0.0 - vis;
                vel = overshoot * 0.8 + vel * 0.85;
                _velocity = vel;
                if (fabs(vel) < 0.01 && overshoot < 1e-5) {
                    _velocity = 0.0;
                    if (arg1) *arg1 = YES;
                    return 0.0;
                }
            } else if (vis > 1.0) {
                double overshoot = vis - 1.0;
                vel = overshoot * -0.8 + vel * 0.85;
                _velocity = vel;
                if (fabs(vel) < 0.01 && overshoot < 1e-5) {
                    _velocity = 0.0;
                    if (arg1) *arg1 = YES;
                    return target;
                }
            } else if (fabs(vel) < 0.01) {
                if (fabs(vis - target) < 1e-5) {
                    _velocity = 0.0;
                    if (arg1) *arg1 = YES;
                    return target;
                }
            }
        }
    }
    return vis;
}

- (void)_animateToVisibility:(float)arg1 {
    double clamped = 0.0;
    if (arg1 >= 0.0f) {
        clamped = (arg1 <= 1.0f) ? (double)arg1 : 1.0;
    }

    BOOL disabled = ECDisableActionsBegin();
    BOOL reduceMotion = (gDockGlobals && [gDockGlobals respondsToSelector:@selector(axReduceMotion)])
        ? [gDockGlobals axReduceMotion]
        : [[NSWorkspace sharedWorkspace] accessibilityDisplayShouldReduceMotion];

    if (!reduceMotion) {
        double scale = (double)arg1 * -0.04999995231628418 + 1.0499999523162842;
        CATransform3D t = CATransform3DMakeScale(scale, scale, 1.0);
        CALayer *sbLayer = [_springboard layer];
        if (![_springboard groupShown]) {
            [sbLayer setTransform:t];
        } else {
            CALayer *groupLayer = [[[_springboard pager] shownGroup] layer];
            if (groupLayer) {
                [groupLayer setTransform:t];
            }
        }
    }

    [_layer setOpacity:(float)clamped];
    if ([_window respondsToSelector:@selector(setMenuBarCoverOpacity:animated:duration:timingFunction:)]) {
        [(id)_window setMenuBarCoverOpacity:(float)clamped animated:NO duration:0.0 timingFunction:nil];
    }
    ECDisableActionsEnd(disabled);

    double savedDur = ECGetAnimationDuration();
    ECSetAnimationDuration(0.0);
    [WAWindow setSafeApertureOverride:(1.0 - clamped) force:0];
    if (savedDur != 0.0) {
        ECSetAnimationDuration(savedDur);
    }
}

- (void)dockExtraSetBadgeLabel:(id)arg1 withContext:(id)arg2 {
    if (arg1) {
        [arg2 setStatusLabel:arg1 forType:1];
    } else {
        [arg2 removeStatusLabelForType:1];
    }
}

- (void)dockExtraSetCustomIconImage:(id)arg1 usesIconServices:(BOOL)arg2 withContext:(id)arg3 {
    (void)arg2;
    if (arg1) {
        [arg3 setCustomIcon:arg1];
    } else {
        [arg3 clearCustomIcon];
    }
}

- (void)setStatusLabel:(id)arg1 forProcessWithBundleIdentifier:(id)arg2 {
    if (!arg2) return;
    NSArray *apps = [_appManager appsMatchingBundleID:arg2];
    for (LPItem *app in apps) {
        id existingPush = [app statusLabelForType:2];
        [app setStatusLabel:arg1 forType:0];
        if (existingPush) {
            [app setStatusLabel:arg1 forType:2];
        }
    }
}

- (void)setStatusLabel:(id)arg1 forRunningProcess:(LPProcessSerialNumber)arg2 {
    // Map ProcessSerialNumber to bundle identifier via NSRunningApplication if available
    NSString *bundleID = nil;
    (void)arg2;
    if (_runningProcessLabels) {
        if (bundleID) {
            if (arg1) {
                _runningProcessLabels[bundleID] = arg1;
            } else {
                [_runningProcessLabels removeObjectForKey:bundleID];
            }
        }
    } else {
        [self setStatusLabel:arg1 forProcessWithBundleIdentifier:bundleID];
    }
}

- (void)setStatusLabel:(id)arg1 forPushNotificationWithBundleID:(id)arg2 {
    if (_pushLabels && arg2) {
        if (arg1) {
            _pushLabels[arg2] = arg1;
        } else {
            [_pushLabels removeObjectForKey:arg2];
        }
    }
    NSArray *apps = [_appManager appsMatchingBundleID:arg2];
    for (LPItem *app in apps) {
        [app setStatusLabel:arg1 forType:2];
    }
}

- (void)refreshLiveCalendarIcons {
    extern id LPAppCopyLiveCalendarIconForSize(size_t size);
    NSUInteger size = _iconSize > 0 ? (NSUInteger)_iconSize : 256;
    NSArray *calApps = [_appManager appsMatchingBundleID:@"com.apple.iCal"];
    if (calApps.count == 0) return;
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        id liveIcon = LPAppCopyLiveCalendarIconForSize(size);
        if (!liveIcon) return;
        dispatch_async(dispatch_get_main_queue(), ^{
            for (LPApp *app in calApps) {
                if ([app isKindOfClass:[LPApp class]]) {
                    [app setCustomIcon:liveIcon];
                }
            }
        });
    });
}

- (void)_addAppDockExtra:(id)arg1 {
    // Live Calendar.app Dock tile icon (CalendarUIKit CUIKIcon) works natively in standalone mode!
    if ([arg1 isKindOfClass:[LPApp class]] &&
        [[[(LPApp *)arg1 bundleIdentifier] lowercaseString] isEqualToString:@"com.apple.ical"]) {
        extern id LPAppCopyLiveCalendarIconForSize(size_t size);
        NSUInteger size = _iconSize > 0 ? (NSUInteger)_iconSize : 256;
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            id liveIcon = LPAppCopyLiveCalendarIconForSize(size);
            if (!liveIcon) return;
            dispatch_async(dispatch_get_main_queue(), ^{
                if ([self->_observedItems containsObject:arg1]) {
                    [arg1 setCustomIcon:liveIcon];
                }
            });
        });
    }

    static BOOL sIgnoreExtras = NO;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sIgnoreExtras = LPDockPrefBool(@"ignore-launchpad-extras", NO);
    });
    if (sIgnoreExtras) return;

    Class extraMgrClass = NSClassFromString(@"DockExtraManager");
    if (!extraMgrClass) return;

    [arg1 resolveURLFromBookMark:YES url:^(NSURL *url) {
        if (!url || ![self->_observedItems containsObject:arg1]) return;
        id mgr = [extraMgrClass sharedExtraManager];
        if (!mgr || ![mgr respondsToSelector:@selector(dockExtraForEnvironment:url:context:delegate:)]) return;
        id extra = [mgr dockExtraForEnvironment:self->_environment url:url context:arg1 delegate:self];
        if (extra) {
            if (!self->_itemToExtra) {
                self->_itemToExtra = [NSMapTable mapTableWithKeyOptions:(NSMapTableWeakMemory | NSMapTableObjectPointerPersonality)
                                                           valueOptions:NSMapTableStrongMemory];
            }
            [self->_itemToExtra setObject:extra forKey:arg1];
        }
    }];
}

- (void)_removeAppDockExtra:(id)arg1 {
    id extra = [_itemToExtra objectForKey:arg1];
    if (!extra) return;
    [arg1 clearCustomIcon];
    [arg1 removeStatusLabelForType:1];
    Class extraMgrClass = NSClassFromString(@"DockExtraManager");
    if (extraMgrClass && [extraMgrClass respondsToSelector:@selector(sharedExtraManager)]) {
        id mgr = [extraMgrClass sharedExtraManager];
        if ([mgr respondsToSelector:@selector(discardExtra:)]) {
            [mgr discardExtra:extra];
        }
    }
    [_itemToExtra removeObjectForKey:arg1];
    if ([_itemToExtra count] == 0) {
        _itemToExtra = nil;
    }
}

- (void)_appExtraPluginStateChanged:(id)arg1 {
    id obj = [arg1 object];
    if ([_observedItems containsObject:obj]) {
        if ([obj hasExtraPlugin]) {
            [self _addAppDockExtra:obj];
        } else {
            [self _removeAppDockExtra:obj];
        }
    }
}

- (void)_launchRunnable:(id)arg1 withImageRect:(CGRect)arg2 withEvent:(id)arg3 {
    (void)arg3;
    LPRunnable *runnable = arg1;
    if (!runnable) return;

    id icon = [runnable icon];
    if (icon) {
        BOOL reduceMotion = (gDockGlobals && [gDockGlobals respondsToSelector:@selector(axReduceMotion)])
            ? [gDockGlobals axReduceMotion]
            : [[NSWorkspace sharedWorkspace] accessibilityDisplayShouldReduceMotion];
        if (!reduceMotion) {
            WALayerKitWindow *win = [self containerWindow];
            CGRect localToFrame = win ? [win convertRectFromGlobal:CGRectZero] : CGRectZero;
            [self performOpenAnimationForRunnable:runnable withImage:icon atFrame:arg2 toFrame:localToFrame];
        }
    }

    [self dismissForReason:7];

    [runnable resolveURLFromBookMark:YES url:^(NSURL *url) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self _refreshItem:runnable property:@"notFound"];
            if (url && ![runnable notFound]) {
                CGRect toFrame = CGRectZero;
                if ([self handleRunnableOpen:runnable atURL:url fromFrame:arg2 toFrame:&toFrame]) {
                    [runnable setRecentlyAdded:NO];
                    [self->_springboard setValue:@NO forKey:@"recentlyAdded" ofItem:runnable];
                }
            }
        });
    }];
}

- (BOOL)handleRunnableOpen:(id)arg1 atURL:(id)arg2 fromFrame:(CGRect)arg3 toFrame:(CGRect *)arg4 {
    (void)arg1; (void)arg3; (void)arg4;
    NSURL *url = arg2;
    if (!url) return NO;

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSWorkspaceOpenConfiguration *config = [NSWorkspaceOpenConfiguration configuration];
        config.activates = YES;
        [[NSWorkspace sharedWorkspace] openApplicationAtURL:url
                                              configuration:config
                                          completionHandler:^(NSRunningApplication *app, NSError *error) {
                                              if (error) {
                                                  dispatch_async(dispatch_get_main_queue(), ^{
                                                      [[NSWorkspace sharedWorkspace] openURL:url];
                                                  });
                                              }
                                              (void)app;
                                          }];
    });
    return YES;
}

- (BOOL)registerObservationOfItem:(id)arg1 {
    BOOL registered = [super registerObservationOfItem:arg1];
    if (registered && [arg1 isKindOfClass:[LPApp class]]) {
        LPApp *app = arg1;
        if ([app hasExtraPlugin]) {
            [self _addAppDockExtra:app];
        }
    }
    return registered;
}

- (BOOL)unregisterObservationOfItem:(id)arg1 {
    BOOL unregistered = [super unregisterObservationOfItem:arg1];
    if (unregistered && [arg1 isKindOfClass:[LPApp class]]) {
        [self _removeAppDockExtra:arg1];
    }
    return unregistered;
}

- (void)iconSizesChanged {
    if ([_itemToExtra count] == 0) return;
    NSArray *keys = NSAllMapTableKeys(_itemToExtra);
    for (LPRunnable *item in keys) {
        id extra = [_itemToExtra objectForKey:item];
        id customIcon = [extra respondsToSelector:@selector(customIcon)] ? [extra customIcon] : nil;
        if (customIcon) {
            [item retrieveImageOfLargeSize:_iconSize andMiniSize:_miniIconSize];
            [item setCustomIcon:customIcon];
        }
    }
}

- (void)regionOrHiddenAppEligibilityChanged:(id)arg1 {
    [_appManager regionOrHiddenAppEligibilityChanged:arg1];
}

- (id)zoomFactorsPrefKey {
    return @"lp-ec-zoom-factors";
}

- (void)bounceDockIcon {
    id tile = nil;
    if (gDockBar && [gDockBar respondsToSelector:@selector(appsDockletTile)]) {
        tile = [gDockBar appsDockletTile];
    }
    if (!tile) return;
    if ([gDockBar respondsToSelector:@selector(accessingLockedEventQueue:)]) {
        [gDockBar accessingLockedEventQueue:^(id queue) {
            if ([queue respondsToSelector:@selector(addBounceForTile:)]) {
                [queue addBounceForTile:tile];
            }
        }];
    }
    if ([gDockBar respondsToSelector:@selector(animationThread)]) {
        id thread = [gDockBar animationThread];
        if ([thread respondsToSelector:@selector(wakeup)]) {
            [thread wakeup];
        }
    }
}

- (void)initialSetupComplete {
    NSDictionary *runningCopy = [_runningProcessLabels copy];
    NSDictionary *pushCopy = [_pushLabels copy];
    _runningProcessLabels = nil;
    _pushLabels = nil;

    [runningCopy enumerateKeysAndObjectsUsingBlock:^(id key, id obj, BOOL *stop) {
        (void)stop;
        [self setStatusLabel:obj forProcessWithBundleIdentifier:key];
    }];
    [pushCopy enumerateKeysAndObjectsUsingBlock:^(id key, id obj, BOOL *stop) {
        (void)stop;
        [self setStatusLabel:obj forPushNotificationWithBundleID:key];
    }];
}

- (void)_postChangedNotification {
    if (_notificationTimer) {
        dispatch_source_cancel(_notificationTimer);
        _notificationTimer = nil;
    }
    dispatch_source_t timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
    dispatch_source_set_event_handler(timer, ^{
        if (self->_notificationTimer) {
            dispatch_source_cancel(self->_notificationTimer);
            self->_notificationTimer = nil;
        }
        NSNotification *note = [NSNotification notificationWithName:@"com.apple.launchpad.changed" object:nil];
        [[NSDistributedNotificationCenter defaultCenter] postNotification:note];
    });
    dispatch_source_set_timer(timer, dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), NSEC_PER_SEC, 0);
    dispatch_resume(timer);
    _notificationTimer = timer;
}

- (id)debugDump {
    NSMutableString *str = [NSMutableString stringWithString:[super debugDump]];
    [str appendFormat:@"allowBounce: %s\nanimateShow: %s\nshowLaunchpadGestureEnabled: %s\n",
        _allowBounce ? "true" : "false",
        _animateShow ? "true" : "false",
        _showLaunchpadGestureEnabled ? "true" : "false"];
    return str;
}

- (BOOL)canAcceptDropForItem:(id)arg1 withEvent:(id)arg2 sender:(id)arg3 {
    (void)arg3;
    if (![arg1 isKindOfClass:[LPRunnable class]]) return NO;

    SpringboardDragCacheItem *cacheItem = [_dragAcceptanceMap objectForKey:arg1];
    if (!cacheItem) {
        cacheItem = [[SpringboardDragCacheItem alloc] initWithRunnable:arg1
                                                                  drag:[arg2 drag]
                                                       forceAcceptance:[arg2 commandKeyDown]];
        if (cacheItem) {
            if (!_dragAcceptanceMap) {
                _dragAcceptanceMap = [[NSMapTable alloc] initWithKeyOptions:NSMapTableStrongMemory
                                                               valueOptions:NSMapTableStrongMemory
                                                                   capacity:0];
            }
            [_dragAcceptanceMap setObject:cacheItem forKey:arg1];
        }
    } else if ([arg2 commandKeyDown]) {
        [cacheItem setAccepts:YES];
    }
    return [cacheItem accepts];
}

- (BOOL)performDropForItem:(id)arg1 withEvent:(id)arg2 sender:(id)arg3 {
    (void)arg3;
    BOOL handled = NO;
    if ([arg1 isKindOfClass:[LPRunnable class]]) {
        SpringboardDragCacheItem *cacheItem = [_dragAcceptanceMap objectForKey:arg1];
        if (cacheItem) {
            static LPCoreDragGetPasteboardFn sCoreDragGetPasteboard = NULL;
            static LPLSOpenPasteboardFn sLSOpenPasteboard = NULL;
            static dispatch_once_t onceToken;
            dispatch_once(&onceToken, ^{
                sCoreDragGetPasteboard = (LPCoreDragGetPasteboardFn)dlsym(RTLD_DEFAULT, "CoreDragGetPasteboard");
                sLSOpenPasteboard = (LPLSOpenPasteboardFn)dlsym(RTLD_DEFAULT, "_LSOpenContentsOfPasteboardWithCompletionHandler");
            });
            PasteboardRef pasteboard = NULL;
            if (sCoreDragGetPasteboard && sCoreDragGetPasteboard([arg2 drag], &pasteboard) == 0 && pasteboard != NULL) {
                NSURL *fileURL = [cacheItem fileURL];
                if (fileURL) {
                    handled = YES;
                    if (sLSOpenPasteboard) {
                        NSDictionary *opts = @{
                            @"AllowLoginUI": @YES,
                            @"AllowErrorUI": @YES,
                            @"AlwaysOpenPasteboardContents": @YES,
                            @"PreferRunningInstance": @2
                        };
                        sLSOpenPasteboard(pasteboard, (__bridge CFURLRef)fileURL, (__bridge CFDictionaryRef)opts, NULL);
                    }
                }
                [self dismissForReason:8];
            }
        }
    }
    _dragAcceptanceMap = nil;
    return handled;
}

- (void)uninstallRunnable:(id)arg1 withResult:(id)arg2 {
    LPRunnable *runnable = arg1;
    void (^resultBlock)(BOOL) = (void (^)(BOOL))arg2;

    [runnable resolveURLFromBookMark:NO url:^(NSURL *url) {
        if (url && ![runnable notFound]) {
            if (self->_environment && [self->_environment respondsToSelector:@selector(applicationUninstaller)]) {
                id uninstaller = [self->_environment applicationUninstaller];
                if (uninstaller && [uninstaller respondsToSelector:@selector(uninstallBundleAtURL:handler:)]) {
                    [uninstaller uninstallBundleAtURL:url handler:resultBlock];
                    return;
                }
            }
            // Standalone mode: first try moving the app bundle cleanly to Trash via NSFileManager
            // (succeeds immediately with zero prompts for web apps and user-owned apps). For root-owned
            // Mac App Store bundles in /Applications, use our one-time-authorized SMJobBless helper
            // (com.mac.launchpad.uninstall-helper) so administrator approval is requested at most once.
            dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
                NSFileManager *fm = [NSFileManager defaultManager];
                NSError *err = nil;
                BOOL trashed = [fm trashItemAtURL:url resultingItemURL:nil error:&err];
                if (trashed) {
                    dispatch_async(dispatch_get_main_queue(), ^{
                        if (resultBlock) resultBlock(YES);
                    });
                    return;
                }
                os_log_info(LPLogSpringboard(), "Direct trash failed for %{public}@ (%{public}@); requesting uninstall helper.", url.path, err);
                [LPUninstallHelperClient trashAppAtPath:url.path completion:^(BOOL succeeded, NSString * _Nullable errorMessage) {
                    if (!succeeded && errorMessage.length > 0) {
                        os_log_info(LPLogSpringboard(), "Uninstall helper failed for %{public}@: %{public}@", url.path, errorMessage);
                    }
                    void (^restoreLaunchpadFocus)(void) = ^{
                        if ([self visible]) {
                            [NSApp activateIgnoringOtherApps:YES];
                            id win = [self containerWindow];
                            if ([win respondsToSelector:@selector(nsWindow)]) {
                                NSWindow *nsWin = [win performSelector:@selector(nsWindow)];
                                [nsWin makeKeyAndOrderFront:nil];
                            }
                        }
                    };
                    restoreLaunchpadFocus();
                    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.08 * NSEC_PER_SEC)), dispatch_get_main_queue(), restoreLaunchpadFocus);
                    if (resultBlock) resultBlock(succeeded);
                }];
            });
        } else {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (resultBlock) resultBlock(YES);
            });
        }
    }];
}

- (BOOL)showLaunchpadGestureEnabled {
    return _showLaunchpadGestureEnabled;
}

@end
