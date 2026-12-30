/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <dlfcn.h>
#import <time.h>

static void LPSetSystemMenuBarAlpha(float alpha) {}
static void LPResetSystemMenuBarAlpha(void) {}
// Custom borderless fullscreen NSWindow + NSView that hosts Springboard's root CALayer
// and bridges every AppKit NSEvent directly into Dock's original ECEvent / ECModalEventController / Springboard pipeline!

@interface LPFullscreenOverlayView : NSView <NSDraggingDestination, NSDraggingSource>
@property (nonatomic, weak) WALayerKitWindow *waWindow;
@end

@interface LPFullscreenOverlayWindow : NSWindow
@property (nonatomic, weak) WALayerKitWindow *waWindow;
@property (nonatomic, assign) BOOL isDragOverlay;

@end

@interface NSObject (LPAppDelegateCmdQReset)
- (void)resetCmdQGuard;
@end

@interface WALayerKitWindow (PrivateHost)
- (void)_dispatchAppKitEvent:(NSEvent *)nsEvent;
- (void)_setInternalWID:(unsigned int)w;
- (void)_setInternalFrame:(CGRect)f;
- (BOOL)_isExternalDockDragDeletable;
- (void)_handleExternalDockDragMoved;
- (void)_handleExternalDockDragEndedWithOperation:(NSDragOperation)operation;
@end

@implementation LPFullscreenOverlayWindow
// Workspace activation and loss of key status dismiss the overlay without polling windows.
- (BOOL)canBecomeKeyWindow {
    return !self.isDragOverlay;
}

- (BOOL)canBecomeMainWindow {
    return !self.isDragOverlay;
}

- (void)sendEvent:(NSEvent *)event {
    NSEventType t = event.type;
    if (t == NSEventTypeKeyDown ||
        t == NSEventTypeKeyUp ||
        t == NSEventTypeFlagsChanged) {
        // Any non-Cmd+Q key press resets the double-Cmd+Q guard so quitting requires two consecutive Cmd+Q presses
        if (t == NSEventTypeKeyDown) {
            id del = [NSApp delegate];
            if ([del respondsToSelector:@selector(resetCmdQGuard)]) {
                [del resetCmdQGuard];
            }
        }
        if (t == NSEventTypeKeyDown && event.keyCode == 49 && (event.modifierFlags & NSEventModifierFlagCommand)) { [super sendEvent:event]; return; }
        // Dispatch directly to Launchpad without calling [super sendEvent:] so AppKit never beeps on unhandled keystrokes
        [self.waWindow _dispatchAppKitEvent:event];
        return;
    }
    [super sendEvent:event];
    if (t == NSEventTypeLeftMouseDown ||
        t == NSEventTypeLeftMouseUp ||
        t == NSEventTypeLeftMouseDragged ||
        t == NSEventTypeRightMouseDown ||
        t == NSEventTypeRightMouseUp ||
        t == NSEventTypeRightMouseDragged ||
        t == NSEventTypeMouseMoved ||
        t == NSEventTypeScrollWheel ||
        t == NSEventTypeBeginGesture ||
        t == NSEventTypeEndGesture ||
        t == NSEventTypeGesture) {
        [self.waWindow _dispatchAppKitEvent:event];
    }
}

@end

@implementation LPFullscreenOverlayView

- (instancetype)initWithFrame:(NSRect)frameRect {
    if ((self = [super initWithFrame:frameRect])) {
        [self registerForDraggedTypes:@[NSPasteboardTypeFileURL]];
    }
    return self;
}

- (BOOL)acceptsFirstResponder {
    return YES;
}

- (BOOL)acceptsFirstMouse:(NSEvent *)event {
    return YES;
}

- (BOOL)wantsUpdateLayer {
    return NO;
}

// Implement mouse/scroll responder methods so macOS touch-to-mouse emulation
// (NSIsTouchNative = false on touch displays / Sidecar) recognizes this view as
// mouse-interactive and forwards emulated taps, drags, and scrolls here.
- (void)mouseDown:(NSEvent *)event {
    [self.waWindow _dispatchAppKitEvent:event];
}

- (void)mouseDragged:(NSEvent *)event {
    [self.waWindow _dispatchAppKitEvent:event];
}

- (void)mouseUp:(NSEvent *)event {
    [self.waWindow _dispatchAppKitEvent:event];
}

- (void)rightMouseDown:(NSEvent *)event {
    [self.waWindow _dispatchAppKitEvent:event];
}

- (void)rightMouseDragged:(NSEvent *)event {
    [self.waWindow _dispatchAppKitEvent:event];
}

- (void)rightMouseUp:(NSEvent *)event {
    [self.waWindow _dispatchAppKitEvent:event];
}

- (void)scrollWheel:(NSEvent *)event {
    [self.waWindow _dispatchAppKitEvent:event];
}

- (NSArray<NSURL *> *)_importableURLsFromDraggingInfo:(id<NSDraggingInfo>)sender {
    NSPasteboard *pb = [sender draggingPasteboard];
    NSArray<NSURL *> *urls = [pb readObjectsForClasses:@[[NSURL class]]
                                               options:@{NSPasteboardURLReadingFileURLsOnlyKey: @YES}];
    if (urls.count == 0) return nil;
    NSMutableArray<NSURL *> *valid = [NSMutableArray array];
    NSFileManager *fm = [NSFileManager defaultManager];
    for (NSURL *u in urls) {
        NSString *p = u.path;
        if (!p.length) continue;
        BOOL isDir = NO;
        if (![fm fileExistsAtPath:p isDirectory:&isDir]) continue;
        BOOL isApp = [[[p pathExtension] lowercaseString] isEqualToString:@"app"];
        if (isApp || isDir) {
            [valid addObject:u];
        }
    }
    return valid.count > 0 ? valid : nil;
}

- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)sender {
    if ([sender draggingSource] == self) return NSDragOperationNone;
    return ([self _importableURLsFromDraggingInfo:sender].count > 0) ? NSDragOperationCopy : NSDragOperationNone;
}

- (NSDragOperation)draggingUpdated:(id<NSDraggingInfo>)sender {
    if ([sender draggingSource] == self) return NSDragOperationNone;
    return ([self _importableURLsFromDraggingInfo:sender].count > 0) ? NSDragOperationCopy : NSDragOperationNone;
}

- (BOOL)prepareForDragOperation:(id<NSDraggingInfo>)sender {
    if ([sender draggingSource] == self) return NO;
    return ([self _importableURLsFromDraggingInfo:sender].count > 0);
}

- (BOOL)performDragOperation:(id<NSDraggingInfo>)sender {
    if ([sender draggingSource] == self) return NO;
    NSArray<NSURL *> *urls = [self _importableURLsFromDraggingInfo:sender];
    if (urls.count == 0) return NO;
    if (gActiveSpringboard && [gActiveSpringboard respondsToSelector:@selector(importURLs:)]) {
        [gActiveSpringboard performSelector:@selector(importURLs:) withObject:urls];
        return YES;
    }
    return NO;
}

- (NSDragOperation)draggingSession:(NSDraggingSession *)session sourceOperationMaskForDraggingContext:(NSDraggingContext)context {
    (void)session;
    if (context == NSDraggingContextWithinApplication) {
        return NSDragOperationPrivate;
    }
    BOOL deletable = self.waWindow ? [self.waWindow _isExternalDockDragDeletable] : NO;
    return deletable ? (NSDragOperationPrivate | NSDragOperationDelete) : NSDragOperationPrivate;
}

- (void)draggingSession:(NSDraggingSession *)session movedToPoint:(NSPoint)screenPoint {
    (void)session;
    (void)screenPoint;
    [self.waWindow _handleExternalDockDragMoved];
}

- (void)draggingSession:(NSDraggingSession *)session endedAtPoint:(NSPoint)screenPoint operation:(NSDragOperation)operation {
    (void)session;
    (void)screenPoint;
    [self.waWindow _handleExternalDockDragEndedWithOperation:operation];
}

@end

static CGPoint LPCurrentMouseLocationCGS(void) {
    NSPoint appKitPt = [NSEvent mouseLocation];
    CGFloat primaryH = 0.0;
    NSArray<NSScreen *> *screens = [NSScreen screens];
    if (screens.count > 0) {
        primaryH = screens[0].frame.size.height;
    } else {
        primaryH = CGDisplayBounds(CGMainDisplayID()).size.height;
    }
    return CGPointMake(appKitPt.x, primaryH - appKitPt.y);
}

static CGRect CGSGlobalToAppKitRect(CGRect cgRect) {
    // Primary display height for AppKit (bottom-left origin) <-> CGS (top-left origin) conversion
    CGFloat primaryH = 0.0;
    NSArray<NSScreen *> *screens = [NSScreen screens];
    if (screens.count > 0) {
        primaryH = screens[0].frame.size.height;
    } else {
        primaryH = CGDisplayBounds(CGMainDisplayID()).size.height;
    }
    return CGRectMake(cgRect.origin.x,
                      primaryH - (cgRect.origin.y + cgRect.size.height),
                      cgRect.size.width,
                      cgRect.size.height);
}

@implementation WALayerKitWindow {
    LPFullscreenOverlayWindow *_nsWindow;
    LPFullscreenOverlayView *_hostView;
    NSVisualEffectView *_liveBackground;
    CALayer *_rootLayer;
    float _scaleFactorValue;
    CGDirectDisplayID _displayID;
    int _windowLevel;
    BOOL _isDragOverlay;
    BOOL _orderedOn;
    BOOL _ownsMenuBarAlpha;
    float _currentMenuBarAlpha;
    dispatch_source_t _menuBarAnimTimer;
    __weak NSEvent *_lastDispatchedEvent;
    NSEvent *_lastMouseEvent;
    BOOL _inEventDispatch;
    NSDraggingSession *_activeExternalDragSession;
    BOOL _externalDragDeletable;
    NSDragOperation _lastExternalDragOperation;
    NSURL *_pendingExternalDragURL;
    BOOL _pendingExternalDragDeletable;
}

- (id)layer {
    return _rootLayer;
}

- (NSWindow *)nsWindow {
    return _nsWindow;
}

- (id)init {
    CGRect bounds = CGDisplayBounds(CGMainDisplayID());
    return [self initWithFrame:bounds connection:0 display:CGMainDisplayID() scaleFactor:LPDisplayScaleFactor(CGMainDisplayID()) tags:0 level:20];
}

- (id)initWithLocal:(unsigned int)arg1 frame:(CGRect)arg2 connection:(unsigned int)arg3 {
    return [self initWithFrame:arg2 connection:arg3 display:CGMainDisplayID() scaleFactor:LPDisplayScaleFactor(CGMainDisplayID()) tags:0 level:20];
}

- (id)initWithFrame:(CGRect)arg1 connection:(unsigned int)arg2 display:(unsigned int)arg3 tags:(unsigned long long)arg4 level:(int)arg5 {
    float scale = LPDisplayScaleFactor(arg3 ? arg3 : CGMainDisplayID());
    return [self initWithFrame:arg1 connection:arg2 display:arg3 scaleFactor:scale tags:arg4 level:arg5];
}

- (id)initWithFrame:(CGRect)arg1 connection:(unsigned int)arg2 display:(unsigned int)arg3 scaleFactor:(float)arg4 tags:(unsigned long long)arg5 level:(int)arg6 {
    if ((self = [super initWithLocal:0 frame:arg1 connection:arg2])) {
        _displayID = arg3 ? arg3 : CGMainDisplayID();
        _scaleFactorValue = (arg4 > 0.0f) ? arg4 : LPDisplayScaleFactor(_displayID);
        _windowLevel = arg6;
        _isDragOverlay = (arg6 > kCGDockWindowLevel);
        _orderedOn = NO;
        _liveBackground.alphaValue = 0;

        CGRect appKitFrame = CGSGlobalToAppKitRect(arg1);
        _nsWindow = [[LPFullscreenOverlayWindow alloc] initWithContentRect:NSRectFromCGRect(appKitFrame)
                                                                 styleMask:NSWindowStyleMaskBorderless
                                                                   backing:NSBackingStoreBuffered
                                                                     defer:NO];
        _nsWindow.waWindow = self;
        _nsWindow.isDragOverlay = _isDragOverlay;
        _nsWindow.animationBehavior = NSWindowAnimationBehaviorNone;
        _nsWindow.opaque = NO;
        _nsWindow.backgroundColor = [NSColor clearColor];
        _nsWindow.hasShadow = NO;
        _nsWindow.ignoresMouseEvents = _isDragOverlay;
        _nsWindow.acceptsMouseMovedEvents = !_isDragOverlay;
        _nsWindow.releasedWhenClosed = NO;
        // Main Launchpad window sits strictly BELOW the real macOS Dock (kCGDockWindowLevel = 20)
        // so the Dock stays visible and interactive on top of Launchpad.
        // The high-level drag window (_dragWindow, level 500) floats ABOVE the Dock while
        // ignoring mouse events so CoreDrag/AppKit delivers drag events straight to the Dock!
        _nsWindow.level = _isDragOverlay ? (NSWindowLevel)arg6 : (NSWindowLevel)(kCGDockWindowLevel - 1);
        // Let Mission Control hide the grid and leave it on its original Space during a swipe.
        // Only an icon being dragged should follow the pointer across Spaces.
        NSWindowCollectionBehavior behavior = NSWindowCollectionBehaviorFullScreenAuxiliary |
                                              NSWindowCollectionBehaviorIgnoresCycle;
        if (_isDragOverlay) {
            behavior |= NSWindowCollectionBehaviorCanJoinAllSpaces | NSWindowCollectionBehaviorStationary;
        } else {
            behavior |= NSWindowCollectionBehaviorMoveToActiveSpace | NSWindowCollectionBehaviorTransient |
                        NSWindowCollectionBehaviorCanJoinAllApplications;
        }
        _nsWindow.collectionBehavior = behavior;

        _hostView = [[LPFullscreenOverlayView alloc] initWithFrame:NSMakeRect(0, 0, arg1.size.width, arg1.size.height)];
        _hostView.waWindow = self;
        _hostView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
        if (_isDragOverlay) {
            [_hostView unregisterDraggedTypes];
        }

        _rootLayer = [CALayer layer];
        _rootLayer.frame = CGRectMake(0, 0, arg1.size.width, arg1.size.height);
        _rootLayer.bounds = CGRectMake(0, 0, arg1.size.width, arg1.size.height);
        _rootLayer.contentsScale = _scaleFactorValue;
        _rootLayer.masksToBounds = YES;
        self->layer = _rootLayer;

        _hostView.layer = _rootLayer;
        _hostView.wantsLayer = YES;
        if (_isDragOverlay) {
            _nsWindow.contentView = _hostView;
        } else {
            NSView *stack = [[NSView alloc] initWithFrame:_hostView.frame];
            _liveBackground = [[NSVisualEffectView alloc] initWithFrame:stack.bounds];
            _liveBackground.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
            _liveBackground.material = NSVisualEffectMaterialHUDWindow;
            _liveBackground.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
            _liveBackground.blendingMode = NSVisualEffectBlendingModeBehindWindow;
            _liveBackground.state = NSVisualEffectStateActive;
            _liveBackground.alphaValue = 0;
            [stack addSubview:_liveBackground];
            [stack addSubview:_hostView];
            _nsWindow.contentView = stack;
        }
        _currentMenuBarAlpha = 1.0f;

        [self _setInternalWID:(unsigned int)_nsWindow.windowNumber];
        [self _setInternalFrame:arg1];
    }
    return self;
}

- (void)_cancelMenuBarAnimTimer {
    if (_menuBarAnimTimer) {
        dispatch_source_cancel(_menuBarAnimTimer);
        _menuBarAnimTimer = nil;
    }
}

- (void)_syncMenuBarCoverWallpaper {}
// Use the launcher's existing transition callbacks to drive the backdrop only.
- (void)setMenuBarCoverOpacity:(float)opacity animated:(BOOL)animated
                     duration:(double)duration timingFunction:(CAMediaTimingFunction *)timing {
    if (!_liveBackground) return;
    _ownsMenuBarAlpha=YES;
    CGFloat amount=MIN(1.0,MAX(0.0,opacity));
    if (animated && duration>0.01) {
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *ctx) {
            ctx.duration=duration;
            if(timing) ctx.timingFunction=timing;
            self->_liveBackground.animator.alphaValue=amount;
        } completionHandler:nil];
    } else {
        [_liveBackground.layer removeAnimationForKey:@"opacity"];
        _liveBackground.alphaValue=amount;
    }
}

- (void)dealloc {
    [self _cancelMenuBarAnimTimer];
    BOOL resetMenuBar = _ownsMenuBarAlpha;
    LPFullscreenOverlayWindow *win = _nsWindow;
    _nsWindow = nil;
    if (win) {
        void (^cleanup)(void) = ^{
            if (resetMenuBar) {
                LPResetSystemMenuBarAlpha();
            }
            [win orderOut:nil];
            [win close];
        };
        if ([NSThread isMainThread]) cleanup();
        else dispatch_async(dispatch_get_main_queue(), cleanup);
    }
}

- (void)setFrame:(CGRect)arg1 {
    [self _setInternalFrame:arg1];
    CGRect appKitFrame = CGSGlobalToAppKitRect(arg1);
    [_nsWindow setFrame:NSRectFromCGRect(appKitFrame) display:YES];
    _hostView.frame = NSMakeRect(0, 0, arg1.size.width, arg1.size.height);
    BOOL disabled = ECDisableActionsBegin();
    _rootLayer.frame = CGRectMake(0, 0, arg1.size.width, arg1.size.height);
    _rootLayer.bounds = CGRectMake(0, 0, arg1.size.width, arg1.size.height);
    ECDisableActionsEnd(disabled);
}

- (void)setFrame:(CGRect)arg1 with:(void *)arg2 {
    [self setFrame:arg1];
}

- (void)setSystemFrame:(CGRect)arg1 {
    [self setFrame:arg1];
}

- (void)setSystemAlpha:(float)arg1 {
    [super setSystemAlpha:arg1];
    _nsWindow.alphaValue = arg1;
}

- (void)order:(int)arg1 otherWindow:(unsigned int)arg2 {
    // CGSWindowOrderingMode: kCGSOrderOut = 0, kCGSOrderAbove = 1, kCGSOrderBelow = -1
    if (arg1 == 0) {
        _orderedOn = NO;
        _liveBackground.alphaValue = 0;
        if (!_isDragOverlay) {
            [self _cancelMenuBarAnimTimer];

            _currentMenuBarAlpha = 1.0f;
            if (_ownsMenuBarAlpha) {
                LPResetSystemMenuBarAlpha();
                id del = [NSApp delegate];
                if ([del respondsToSelector:@selector(resetCmdQGuard)]) {
                    [del resetCmdQGuard];
                }
            }
        }
        [_nsWindow orderOut:nil];
    } else {
        _orderedOn = YES;
        if (_isDragOverlay) {
            [_nsWindow orderFrontRegardless];
        } else {
            [NSApp activateIgnoringOtherApps:YES];
            [_nsWindow makeKeyAndOrderFront:nil];
            [_nsWindow makeFirstResponder:_hostView];
        }
        [self _setInternalWID:(unsigned int)_nsWindow.windowNumber];
    }
}

- (void)setColorSpace:(CGColorSpaceRef)arg1 {
    if (arg1) {
        NSColorSpace *cs = [[NSColorSpace alloc] initWithCGColorSpace:arg1];
        if (cs) _nsWindow.colorSpace = cs;
    }
}

- (CGRect)convertRectFromGlobal:(CGRect)arg1 {
    // Global CGS top-left -> window layer bottom-left
    CGRect wf = [self frame];
    CGFloat localX = arg1.origin.x - wf.origin.x;
    CGFloat localY = wf.size.height - ((arg1.origin.y - wf.origin.y) + arg1.size.height);
    return CGRectMake(localX, localY, arg1.size.width, arg1.size.height);
}

- (CGPoint)convertPointFromGlobal:(CGPoint)arg1 {
    CGRect wf = [self frame];
    return CGPointMake(arg1.x - wf.origin.x,
                       wf.size.height - (arg1.y - wf.origin.y));
}

- (CGPoint)convertPointToGlobal:(CGPoint)arg1 {
    CGRect wf = [self frame];
    return CGPointMake(wf.origin.x + arg1.x,
                       wf.origin.y + (wf.size.height - arg1.y));
}

- (CGRect)convertRectToGlobal:(CGRect)arg1 {
    CGRect wf = [self frame];
    CGFloat globalX = wf.origin.x + arg1.origin.x;
    CGFloat globalY = wf.origin.y + (wf.size.height - (arg1.origin.y + arg1.size.height));
    return CGRectMake(globalX, globalY, arg1.size.width, arg1.size.height);
}

- (void)updateResolutionForScaleFactor:(float)arg1 with:(void *)arg2 {
    if (arg1 > 0.0f) {
        _scaleFactorValue = arg1;
        _rootLayer.contentsScale = arg1;
    }
}

- (CGEventRef)_createSyntheticCGEventFromNSEvent:(NSEvent *)nsEvent CF_RETURNS_RETAINED {
    NSEventType t = nsEvent.type;
    NSPoint winPt = nsEvent.locationInWindow;
    CGPoint globalPt = [self convertPointToGlobal:CGPointMake(winPt.x, winPt.y)];

    CGEventType cgType = kCGEventNull;
    CGMouseButton button = kCGMouseButtonLeft;
    switch (t) {
        case NSEventTypeLeftMouseDown:     cgType = kCGEventLeftMouseDown;     button = kCGMouseButtonLeft;  break;
        case NSEventTypeLeftMouseUp:       cgType = kCGEventLeftMouseUp;       button = kCGMouseButtonLeft;  break;
        case NSEventTypeLeftMouseDragged:  cgType = kCGEventLeftMouseDragged;  button = kCGMouseButtonLeft;  break;
        case NSEventTypeRightMouseDown:    cgType = kCGEventRightMouseDown;    button = kCGMouseButtonRight; break;
        case NSEventTypeRightMouseUp:      cgType = kCGEventRightMouseUp;      button = kCGMouseButtonRight; break;
        case NSEventTypeRightMouseDragged: cgType = kCGEventRightMouseDragged; button = kCGMouseButtonRight; break;
        case NSEventTypeMouseMoved:        cgType = kCGEventMouseMoved;        button = kCGMouseButtonLeft;  break;
        case NSEventTypeScrollWheel: {
            CGScrollEventUnit unit = nsEvent.hasPreciseScrollingDeltas ? kCGScrollEventUnitPixel : kCGScrollEventUnitLine;
            CGEventRef scrollEv = CGEventCreateScrollWheelEvent2(NULL,
                                                                 unit,
                                                                 2,
                                                                 (int32_t)llround(nsEvent.scrollingDeltaY),
                                                                 (int32_t)llround(nsEvent.scrollingDeltaX),
                                                                 0);
            if (scrollEv) {
                CGEventSetLocation(scrollEv, globalPt);
                CGEventSetFlags(scrollEv, (CGEventFlags)nsEvent.modifierFlags);
                if (nsEvent.hasPreciseScrollingDeltas) {
                    // Populate exact 16.16 fixed-point deltas so ECEvent::deltaX * 2.0 matches
                    // scrollingDeltaX 1:1 without integer quantization or 1/10th pixel scaling.
                    CGEventSetIntegerValueField(scrollEv, kCGScrollWheelEventFixedPtDeltaAxis1,
                                                (int64_t)llround(nsEvent.scrollingDeltaY * 0.5 * 65536.0));
                    CGEventSetIntegerValueField(scrollEv, kCGScrollWheelEventFixedPtDeltaAxis2,
                                                (int64_t)llround(nsEvent.scrollingDeltaX * 0.5 * 65536.0));
                }
                CGEventSetIntegerValueField(scrollEv, kCGScrollWheelEventScrollPhase, (int64_t)nsEvent.phase);
                CGEventSetIntegerValueField(scrollEv, kCGScrollWheelEventMomentumPhase, (int64_t)nsEvent.momentumPhase);
                if (nsEvent.timestamp > 0.0) {
                    CGEventSetTimestamp(scrollEv, (uint64_t)(nsEvent.timestamp * 1e9));
                }
            }
            return scrollEv;
        }
        default:
            return NULL;
    }

    CGEventRef mouseEv = CGEventCreateMouseEvent(NULL, cgType, globalPt, button);
    if (mouseEv) {
        CGEventSetFlags(mouseEv, (CGEventFlags)nsEvent.modifierFlags);
        if (t == NSEventTypeLeftMouseDown || t == NSEventTypeLeftMouseUp ||
            t == NSEventTypeRightMouseDown || t == NSEventTypeRightMouseUp) {
            CGEventSetIntegerValueField(mouseEv, kCGMouseEventClickState, MAX(1, (int64_t)nsEvent.clickCount));
        }
        if (nsEvent.timestamp > 0.0) {
            CGEventSetTimestamp(mouseEv, (uint64_t)(nsEvent.timestamp * 1e9));
        }
    }
    return mouseEv;
}

- (BOOL)_startExternalDockDragNowWithURL:(NSURL *)url deletable:(BOOL)deletable event:(NSEvent *)dragEvent {
    if (_isDragOverlay || !url || !url.isFileURL || !_hostView) return NO;
    if (_activeExternalDragSession != nil) return YES;
    if (!dragEvent || dragEvent.window != _nsWindow) return NO;

    NSPasteboardItem *pbItem = [[NSPasteboardItem alloc] init];
    [pbItem setString:url.absoluteString forType:NSPasteboardTypeFileURL];
    NSDraggingItem *dragItem = [[NSDraggingItem alloc] initWithPasteboardWriter:pbItem];
    // Our authentic Dock ECSBItemLayer is already floating at level 500 in _dragWindow,
    // so keep the AppKit drag image empty (nil) to avoid drawing a duplicate icon.
    [dragItem setDraggingFrame:NSMakeRect(0.0, 0.0, 1.0, 1.0) contents:nil];

    _externalDragDeletable = deletable;
    _lastExternalDragOperation = NSDragOperationNone;

    NSDraggingSession *session = [_hostView beginDraggingSessionWithItems:@[dragItem]
                                                                    event:dragEvent
                                                                   source:_hostView];
    if (!session) return NO;
    session.draggingFormation = NSDraggingFormationNone;
    session.animatesToStartingPositionsOnCancelOrFail = NO;
    _activeExternalDragSession = session;
    return YES;
}

- (BOOL)beginExternalDockDragForURL:(NSURL *)url deletable:(BOOL)deletable {
    if (_isDragOverlay || !url || !url.isFileURL || !_hostView) return NO;
    if (_activeExternalDragSession != nil) return YES;
    NSEvent *dragEvent = _lastMouseEvent;
    if (!dragEvent || dragEvent.window != _nsWindow) return NO;
    if (_inEventDispatch) {
        // Defer until the current ECModalEventController dispatch finishes (same NSEvent & turn)
        // so NSDraggingSession never re-enters ECSBDragCapture::leftMouseDragged:.
        _pendingExternalDragURL = url;
        _pendingExternalDragDeletable = deletable;
        return YES;
    }
    return [self _startExternalDockDragNowWithURL:url deletable:deletable event:dragEvent];
}

- (BOOL)isExternalDockDragActive {
    return (_activeExternalDragSession != nil || _pendingExternalDragURL != nil);
}

- (NSDragOperation)lastExternalDockDragOperation {
    return _lastExternalDragOperation;
}

- (void)resetExternalDockDragState {
    _externalDragDeletable = NO;
    _lastExternalDragOperation = NSDragOperationNone;
    _pendingExternalDragURL = nil;
    _pendingExternalDragDeletable = NO;
    if (!_activeExternalDragSession) {
        _lastMouseEvent = nil;
    }
}

- (BOOL)_isExternalDockDragDeletable {
    return _externalDragDeletable;
}

- (void)_dispatchSyntheticMouseType:(CGEventType)cgType globalPoint:(CGPoint)globalPt {
    Springboard *sb = gActiveSpringboard;
    if (!sb || ![sb visible]) return;

    CGEventRef cgEv = CGEventCreateMouseEvent(NULL, cgType, globalPt, kCGMouseButtonLeft);
    if (!cgEv) return;
    CGEventSetFlags(cgEv, CGEventSourceFlagsState(kCGEventSourceStateCombinedSessionState));
    CGEventSetTimestamp(cgEv, clock_gettime_nsec_np(CLOCK_UPTIME_RAW));

    CGPoint layerPt = [self convertPointFromGlobal:globalPt];
    CALayer *modalLayer = [sb modalEventLayer] ?: _rootLayer;
    CGPoint ptInModal = [_rootLayer convertPoint:layerPt toLayer:modalLayer];
    CALayer *hitLayer = [modalLayer hitTest:ptInModal] ?: modalLayer;

    BOOL prevInDispatch = _inEventDispatch;
    _inEventDispatch = YES;
    ECModalEventController *modal = [ECModalEventController sharedController];
    if (modal && [modal currentHandler] != nil) {
        __autoreleasing id winArr[1] = { self };
        __autoreleasing id layerArr[1] = { modalLayer };
        [modal handleEvent:(__bridge id)cgEv windows:winArr topLayers:layerArr windowCount:1];
    } else {
        ECEvent *ecEvent = [[ECEvent alloc] initWithEvent:(__bridge id)cgEv
                                                 hitLayer:hitLayer
                                                hitWindow:self
                                                  session:nil];
        if (ecEvent) {
            [sb handleEvent:ecEvent];
            [sb modalEventProcessed];
            [ecEvent invalidate];
        }
    }
    _inEventDispatch = prevInDispatch;
    CFRelease(cgEv);
}

- (void)_handleExternalDockDragMoved {
    if (!_activeExternalDragSession) return;
    CGPoint cgsPt = LPCurrentMouseLocationCGS();
    if (_inEventDispatch) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (self->_activeExternalDragSession) {
                [self _dispatchSyntheticMouseType:kCGEventLeftMouseDragged globalPoint:cgsPt];
            }
        });
        return;
    }
    [self _dispatchSyntheticMouseType:kCGEventLeftMouseDragged globalPoint:cgsPt];
}

- (void)_handleExternalDockDragEndedWithOperation:(NSDragOperation)operation {
    _activeExternalDragSession = nil;
    _lastMouseEvent = nil;
    _lastExternalDragOperation = operation;
    CGPoint cgsPt = LPCurrentMouseLocationCGS();
    if (_inEventDispatch) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self _dispatchSyntheticMouseType:kCGEventLeftMouseUp globalPoint:cgsPt];
        });
        return;
    }
    [self _dispatchSyntheticMouseType:kCGEventLeftMouseUp globalPoint:cgsPt];
}

- (void)_dispatchAppKitEvent:(NSEvent *)nsEvent {
    if (!nsEvent || nsEvent == _lastDispatchedEvent) return;
    _lastDispatchedEvent = nsEvent;

    NSEventType evType = nsEvent.type;
    if (_activeExternalDragSession != nil &&
        (evType == NSEventTypeLeftMouseDragged || evType == NSEventTypeLeftMouseUp)) {
        // Active NSDraggingSession drives drag moves and completion via NSDraggingSource callbacks.
        return;
    }
    if (evType == NSEventTypeLeftMouseDown || evType == NSEventTypeLeftMouseDragged) {
        _lastMouseEvent = nsEvent;
    } else if (evType == NSEventTypeLeftMouseUp) {
        _lastMouseEvent = nil;
    }

    Springboard *sb = gActiveSpringboard;
    if (!sb || ![sb visible]) return;

    CGEventRef cgEv = [nsEvent CGEvent];
    CGEventRef syntheticEv = NULL;
    if (!cgEv) {
        // Touch-emulated AppKit mouse/scroll events (ProLED XDR / Sidecar) have no backing HID CGEvent;
        // synthesize a matching CGEvent so Dock's ECModalEventController handles them identically.
        syntheticEv = [self _createSyntheticCGEventFromNSEvent:nsEvent];
        cgEv = syntheticEv;
    }
    if (!cgEv) return;

    // Hit-test into Springboard's modalEventLayer / rootLayer using window-local coordinates (bottom-left)
    NSPoint winPt = nsEvent.locationInWindow;
    CGPoint layerPt = CGPointMake(winPt.x, winPt.y);

    CALayer *modalLayer = [sb modalEventLayer] ?: _rootLayer;
    CGPoint ptInModal = [_rootLayer convertPoint:layerPt toLayer:modalLayer];
    CALayer *hitLayer = [modalLayer hitTest:ptInModal] ?: modalLayer;

    BOOL prevInDispatch = _inEventDispatch;
    _inEventDispatch = YES;

    // Route directly through Dock's real ECModalEventController pipeline!
    ECModalEventController *modal = [ECModalEventController sharedController];
    if (modal && [modal currentHandler] != nil) {
        __autoreleasing id winArr[1] = { self };
        __autoreleasing id layerArr[1] = { modalLayer };
        [modal handleEvent:(__bridge id)cgEv windows:winArr topLayers:layerArr windowCount:1];
    } else {
        ECEvent *ecEvent = [[ECEvent alloc] initWithEvent:(__bridge id)cgEv
                                                 hitLayer:hitLayer
                                                hitWindow:self
                                                  session:nil];
        if (ecEvent) {
            [sb handleEvent:ecEvent];
            [sb modalEventProcessed];
            [ecEvent invalidate];
        }
    }
    _inEventDispatch = prevInDispatch;
    if (syntheticEv) CFRelease(syntheticEv);

    if (!prevInDispatch && _pendingExternalDragURL != nil) {
        NSURL *pendingURL = _pendingExternalDragURL;
        BOOL pendingDeletable = _pendingExternalDragDeletable;
        _pendingExternalDragURL = nil;
        _pendingExternalDragDeletable = NO;
        [self _startExternalDockDragNowWithURL:pendingURL deletable:pendingDeletable event:nsEvent];
    }
}

@end
