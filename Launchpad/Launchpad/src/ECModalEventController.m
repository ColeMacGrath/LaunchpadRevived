/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <objc/message.h>
#import <dlfcn.h>

@interface NSObject (ECModalEventControllerPrivate)
- (BOOL)coreDragIsDragging;
- (void)setInternalDragCanceled:(BOOL)canceled;
- (LPProcessSerialNumber)currentDragProcess;
- (BOOL)handlesModalDragEvents;
- (CALayer *)modalEventLayer;
- (void)modalEventProcessed;
- (BOOL)inXCTestMode;
- (id)window;
- (CGPoint)convertPointFromGlobal:(CGPoint)point;
- (CGRect)frame;
@end

// Private CGS/CPS/MSH/CoreDrag function pointers resolved dynamically via dlsym
typedef BOOL (*EC_CGSInputModifierKeyState_fn)(int cid, int key);
typedef int (*EC_CGSNewConnection_fn)(void *attr, unsigned int *cid);
typedef int (*EC_CGSGetEventPort_fn)(unsigned int cid, mach_port_t *port);
typedef CFRunLoopSourceRef (*EC_MSHCreateMachServerSource_fn)(CFAllocatorRef alloc, CFIndex order, void (*callback)(void *), int flags, mach_port_t port, void *info);
typedef int (*EC_CGSSetBackgroundEventMask_fn)(unsigned int cid, uint32_t mask);
typedef int (*EC_CGSSetGestureEventSubmask_fn)(unsigned int cid, uint64_t submask);
typedef int (*EC_CPSModifyConnectionNotifications_fn)(unsigned int cid, uint32_t mask, int a, int b);
typedef int (*EC_CPSStealKeyFocusOnConnection_fn)(unsigned int cid, uint32_t flags);
typedef int (*EC_CPSReleaseKeyFocusOnConnection_fn)(unsigned int cid);
typedef int (*EC_CGSReleaseConnection_fn)(unsigned int cid);
typedef CGEventRef (*EC_CGEventCreateNextEvent_fn)(unsigned int cid);
typedef CGPoint (*EC_CGSCurrentInputPointerPosition_fn)(void);
typedef void *(*EC_CoreDragGetCurrentDrag_fn)(void);
typedef int (*EC_CoreDragCancelDrag_fn)(void *drag);
typedef int (*EC_CoreDragGetSpringLoadingAttributes_fn)(void *drag, uint32_t *outAttrs);
typedef int (*EC_CoreDragEnableSpringLoading_fn)(void *drag, int enable, uint32_t flags);
typedef int (*EC_CPSGetCurrentProcess_fn)(LPProcessSerialNumber *psn);
typedef BOOL (*EC_CPSEqualProcess_fn)(const LPProcessSerialNumber *psn1, const LPProcessSerialNumber *psn2);
typedef void (*EC_CGEventPostToPSN_fn)(const LPProcessSerialNumber *psn, CGEventRef event);

static ECModalEventController *sSharedController = nil;
static CGPoint sLastMouseDownLocation = {0.0, 0.0};

static BOOL ECModalModifierKeyState(int key) {
    static EC_CGSInputModifierKeyState_fn fn = NULL;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        fn = (EC_CGSInputModifierKeyState_fn)dlsym(RTLD_DEFAULT, "CGSInputModifierKeyState");
    });
    if (fn) {
        return fn(0, key);
    }
    CGEventFlags flags = CGEventSourceFlagsState(kCGEventSourceStateCombinedSessionState);
    switch (key) {
        case 1: return (flags & kCGEventFlagMaskShift) != 0;
        case 2: return (flags & kCGEventFlagMaskControl) != 0;
        case 3: return (flags & kCGEventFlagMaskAlternate) != 0;
        case 4: return (flags & kCGEventFlagMaskCommand) != 0;
        default: return NO;
    }
}

static CGPoint ECCurrentGlobalPointerPosition(void) {
    static EC_CGSCurrentInputPointerPosition_fn fn = NULL;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        fn = (EC_CGSCurrentInputPointerPosition_fn)dlsym(RTLD_DEFAULT, "CGSCurrentInputPointerPosition");
    });
    if (fn) {
        return fn();
    }
    NSPoint pt = [NSEvent mouseLocation];
    NSScreen *primary = [NSScreen screens].firstObject;
    if (primary) {
        return CGPointMake(pt.x, NSMaxY(primary.frame) - pt.y);
    }
    return CGPointMake(pt.x, pt.y);
}

static void ECModalEventMachCallback(void *info) {
    [sSharedController _handleEvents:info];
}

static void ECForwardDragEvent(CGEventRef cgEvent) {
    if (!cgEvent) return;
    if (![gDragController coreDragIsDragging]) return;
    CGEventType type = CGEventGetType(cgEvent);
    if ((type & 0xfffffffbU) == 2) {
        static EC_CPSGetCurrentProcess_fn getCurProc = NULL;
        static EC_CPSEqualProcess_fn eqProc = NULL;
        static EC_CGEventPostToPSN_fn postToPSN = NULL;
        static dispatch_once_t onceToken;
        dispatch_once(&onceToken, ^{
            getCurProc = (EC_CPSGetCurrentProcess_fn)dlsym(RTLD_DEFAULT, "_CPSGetCurrentProcess");
            eqProc = (EC_CPSEqualProcess_fn)dlsym(RTLD_DEFAULT, "_CPSEqualProcess");
            postToPSN = (EC_CGEventPostToPSN_fn)dlsym(RTLD_DEFAULT, "CGEventPostToPSN");
        });
        if (!getCurProc || !eqProc || !postToPSN) return;
        LPProcessSerialNumber curPSN = {0, 0};
        getCurProc(&curPSN);
        LPProcessSerialNumber dragPSN = [gDragController currentDragProcess];
        if (!eqProc(&curPSN, &dragPSN)) {
            CGEventSourceRef source = CGEventCreateSourceFromEvent(cgEvent);
            CGPoint loc = CGEventGetLocation(cgEvent);
            CGEventRef mouseEv = CGEventCreateMouseEvent(source, type, loc, kCGMouseButtonLeft);
            if (source) CFRelease(source);
            if (mouseEv) {
                CGEventSetFlags(mouseEv, CGEventGetFlags(cgEvent));
                postToPSN(&dragPSN, mouseEv);
                CFRelease(mouseEv);
            }
        }
    }
}

static CALayer *ECHitTestWindows(CGPoint globalPoint,
                                 id const *windows,
                                 id const *topLayers,
                                 unsigned int windowCount,
                                 CGPoint *outWinPoint,
                                 id __autoreleasing *outWindow,
                                 id __autoreleasing *outTopLayer) {
    if (windowCount == 0) return nil;

    if (windowCount == 1) {
        id win = windows[0];
        CGPoint winPt = win ? [win convertPointFromGlobal:globalPoint] : globalPoint;
        CALayer *topLayer = topLayers[0];
        CALayer *superlayer = [topLayer superlayer];
        CGPoint layerPt = superlayer ? [superlayer convertPoint:winPt fromLayer:nil] : winPt;
        CALayer *hit = [topLayer hitTest:layerPt];
        if (outWindow) *outWindow = win;
        if (outWinPoint) *outWinPoint = winPt;
        if (outTopLayer) *outTopLayer = topLayer;
        return hit;
    }

    for (unsigned int i = 0; i < windowCount; i++) {
        id win = windows[i];
        CGRect frame = win ? [win frame] : CGRectZero;
        if (CGRectContainsPoint(frame, globalPoint)) {
            CALayer *topLayer = topLayers[i];
            CGPoint winPt = [win convertPointFromGlobal:globalPoint];
            CALayer *superlayer = [topLayer superlayer];
            CGPoint layerPt = superlayer ? [superlayer convertPoint:winPt fromLayer:nil] : winPt;
            CALayer *hit = [topLayer hitTest:layerPt];
            if (hit != nil) {
                if (outWindow) *outWindow = win;
                if (outWinPoint) *outWinPoint = winPt;
                if (outTopLayer) *outTopLayer = topLayer;
                return hit;
            }
        }
    }
    return nil;
}

@implementation ECModalEventController

+ (id)sharedController {
    if (sSharedController == nil) {
        sSharedController = [[ECModalEventController alloc] init];
    }
    return sSharedController;
}

+ (BOOL)shiftKeyDown {
    return ECModalModifierKeyState(1);
}

+ (BOOL)optionKeyDown {
    return ECModalModifierKeyState(3);
}

+ (unsigned long long)modifierKeyState {
    unsigned long long state = 0;
    if (ECModalModifierKeyState(1)) state |= 0x20000ULL;
    if (ECModalModifierKeyState(3)) state |= 0x80000ULL;
    if (ECModalModifierKeyState(2)) state |= 0x40000ULL;
    if (ECModalModifierKeyState(4)) state |= 0x100000ULL;
    return state;
}

- (id)init {
    self = [super init];
    if (self) {
        _eventHandlers = [[NSMutableArray alloc] initWithCapacity:0];
    }
    return self;
}

- (void)setSuppressDraggedEnterExits:(BOOL)suppress {
    ECModalEventControllerHandler *top = [_eventHandlers lastObject];
    [top setSuppressDraggedEnterExits:suppress];
}

- (BOOL)suppressDraggedEnterExits {
    ECModalEventControllerHandler *top = [_eventHandlers lastObject];
    return [top suppressDraggedEnterExits];
}

- (id)currentHandler {
    ECModalEventControllerHandler *top = [_eventHandlers lastObject];
    return [top handler];
}

- (BOOL)coreDragging {
    return [gDragController coreDragIsDragging] ? YES : NO;
}

- (void)addHandler:(id)handler externalEventSource:(BOOL)externalEventSource usingMouseHysteresis:(BOOL)usingMouseHysteresis {
    if (!externalEventSource && _cid == 0) {
        static EC_CGSNewConnection_fn newConn = NULL;
        static EC_CGSGetEventPort_fn getEventPort = NULL;
        static EC_MSHCreateMachServerSource_fn createMachSource = NULL;
        static EC_CGSSetBackgroundEventMask_fn setBgMask = NULL;
        static EC_CGSSetGestureEventSubmask_fn setGestureMask = NULL;
        static EC_CPSModifyConnectionNotifications_fn modifyNotifs = NULL;
        static EC_CPSStealKeyFocusOnConnection_fn stealKeyFocus = NULL;
        static dispatch_once_t onceToken;
        dispatch_once(&onceToken, ^{
            newConn = (EC_CGSNewConnection_fn)dlsym(RTLD_DEFAULT, "CGSNewConnection");
            getEventPort = (EC_CGSGetEventPort_fn)dlsym(RTLD_DEFAULT, "CGSGetEventPort");
            createMachSource = (EC_MSHCreateMachServerSource_fn)dlsym(RTLD_DEFAULT, "MSHCreateMachServerSource");
            setBgMask = (EC_CGSSetBackgroundEventMask_fn)dlsym(RTLD_DEFAULT, "CGSSetBackgroundEventMask");
            setGestureMask = (EC_CGSSetGestureEventSubmask_fn)dlsym(RTLD_DEFAULT, "CGSSetGestureEventSubmask");
            modifyNotifs = (EC_CPSModifyConnectionNotifications_fn)dlsym(RTLD_DEFAULT, "CPSModifyConnectionNotifications");
            stealKeyFocus = (EC_CPSStealKeyFocusOnConnection_fn)dlsym(RTLD_DEFAULT, "CPSStealKeyFocusOnConnection");
        });
        if (newConn && getEventPort && createMachSource) {
            newConn(NULL, &_cid);
            mach_port_t port = MACH_PORT_NULL;
            if (_cid != 0 && getEventPort(_cid, &port) == 0) {
                _source = createMachSource(NULL, 0, ECModalEventMachCallback, 1, port, NULL);
                if (_source != NULL) {
                    CFRunLoopAddSource(CFRunLoopGetCurrent(), _source, kCFRunLoopDefaultMode);
                    if (setBgMask) setBgMask(_cid, 0xffc01cfeU);
                    if (setGestureMask) setGestureMask(_cid, 0xffffffffffffffffULL);
                    if (modifyNotifs) modifyNotifs(_cid, 0xd000U, 0, 0);
                    if (stealKeyFocus) stealKeyFocus(_cid, 0x480U);
                }
            }
        }
    }

    ECModalEventControllerHandler *previous = [_eventHandlers lastObject];
    ECModalEventControllerHandler *entry = [[ECModalEventControllerHandler alloc] initWithHandler:handler usingMouseHysteresis:usingMouseHysteresis];
    [_eventHandlers addObject:entry];

    if (previous != nil) {
        id prevHandler = [previous handler];
        if ([prevHandler respondsToSelector:@selector(lostKeyFocus:)]) {
            ((void (*)(id, SEL, id))objc_msgSend)(prevHandler, @selector(lostKeyFocus:), nil);
        }
        [previous performMouseUpBlocksWithEvent:nil];
        [previous setMouseDownCapture:nil];
        [previous setMouseDownHitLayer:nil];
        [previous setMouseMovedCapture:nil];
        [previous exitEnterCaptures];
    }
}

- (void)removeHandler:(id)handler {
    NSUInteger index = 0;
    ECModalEventControllerHandler *found = nil;
    for (ECModalEventControllerHandler *entry in _eventHandlers) {
        if ([entry handler] == handler) {
            found = entry;
            break;
        }
        index++;
    }
    if (!found) return;

    [_eventHandlers removeObjectAtIndex:index];
    NSUInteger remaining = [_eventHandlers count];
    if (remaining == 0 && _cid != 0) {
        if (_source != NULL) {
            CFRunLoopSourceInvalidate(_source);
            CFRelease(_source);
            _source = NULL;
        }
        static EC_CPSReleaseKeyFocusOnConnection_fn releaseFocus = NULL;
        static EC_CGSSetBackgroundEventMask_fn setBgMask = NULL;
        static EC_CGSReleaseConnection_fn releaseConn = NULL;
        static dispatch_once_t onceToken;
        dispatch_once(&onceToken, ^{
            releaseFocus = (EC_CPSReleaseKeyFocusOnConnection_fn)dlsym(RTLD_DEFAULT, "CPSReleaseKeyFocusOnConnection");
            setBgMask = (EC_CGSSetBackgroundEventMask_fn)dlsym(RTLD_DEFAULT, "CGSSetBackgroundEventMask");
            releaseConn = (EC_CGSReleaseConnection_fn)dlsym(RTLD_DEFAULT, "CGSReleaseConnection");
        });
        if (releaseFocus) releaseFocus(_cid);
        if (setBgMask) setBgMask(_cid, 0);
        if (releaseConn) releaseConn(_cid);
        _cid = 0;
    }

    if (remaining == index) {
        [found setMouseDownCapture:nil];
        [found setMouseDownHitLayer:nil];
        [found setMouseMovedCapture:nil];
        [found exitEnterCaptures];
        [found performMouseUpBlocksWithEvent:nil];
    }
}

- (void)setLayerForCapture:(id)layer {
    ECModalEventControllerHandler *top = [_eventHandlers lastObject];
    [top setCaptureLayer:layer];
}

- (void)addCompletionBlockOnMouseUp:(id)block {
    ECModalEventControllerHandler *top = [_eventHandlers lastObject];
    [top addCompletionBlockOnMouseUp:block];
}

- (id)observeEvent:(long long)eventType atStage:(unsigned long long)stage usingSession:(id)session withBlock:(id)block {
    for (ECModalEventControllerHandler *entry in _eventHandlers) {
        if ([entry handler] == session) {
            return [entry observeEvent:eventType atStage:stage usingSession:session withBlock:block];
        }
    }
    return nil;
}

- (void)removeObserver:(id)observer forSession:(id)session {
    for (ECModalEventControllerHandler *entry in _eventHandlers) {
        if ([entry handler] == session) {
            [entry removeObserver:observer];
            return;
        }
    }
}

- (void)test:(id *)arg1 count:(unsigned int)arg2 {
    (void)arg1;
    (void)arg2;
}

- (void)handleEvent:(id)event windows:(id *)windows topLayers:(id *)topLayers windowCount:(unsigned long long)windowCount {
    CGEventRef cgEvent = (__bridge CGEventRef)event;
    ECModalEventControllerHandler *controllerHandler = [_eventHandlers lastObject];
    id modalHandler = [controllerHandler handler];

    if (modalHandler == nil || (_dragging && ![modalHandler handlesModalDragEvents])) {
        if (_dragging && cgEvent != NULL) {
            ECEvent *ecEvent = [[ECEvent alloc] initWithEvent:event hitLayer:nil hitWindow:nil session:modalHandler];
            CGEventType evType = CGEventGetType(cgEvent);
            if (evType == kCGEventLeftMouseDragged) {
                ECForwardDragEvent(cgEvent);
            } else if (evType == kCGEventKeyDown) {
                unsigned short ch = [ecEvent charCode];
                if ((ch == '.' && [ecEvent commandKeyDown]) || ch == 0x1b) {
                    [gDragController setInternalDragCanceled:YES];
                    static EC_CoreDragGetCurrentDrag_fn getCurDrag = NULL;
                    static EC_CoreDragCancelDrag_fn cancelDrag = NULL;
                    static dispatch_once_t onceToken;
                    dispatch_once(&onceToken, ^{
                        getCurDrag = (EC_CoreDragGetCurrentDrag_fn)dlsym(RTLD_DEFAULT, "CoreDragGetCurrentDrag");
                        cancelDrag = (EC_CoreDragCancelDrag_fn)dlsym(RTLD_DEFAULT, "CoreDragCancelDrag");
                    });
                    if (getCurDrag && cancelDrag) {
                        cancelDrag(getCurDrag());
                    }
                }
            }
        }
        if ([modalHandler respondsToSelector:@selector(modalEventProcessed)]) {
            [modalHandler modalEventProcessed];
        }
        [CATransaction flush];
        return;
    }

    CALayer *modalLayer = [modalHandler modalEventLayer];
    id fallbackTopLayer = modalLayer;
    id const *effectiveTopLayers = topLayers;
    if (windowCount == 1 && (topLayers == NULL || topLayers[0] == nil)) {
        effectiveTopLayers = &fallbackTopLayer;
    }

    CGEventType evType = cgEvent ? CGEventGetType(cgEvent) : kCGEventNull;
    ECEvent *ecEvent = nil;
    CALayer *hitLayer = nil;
    id hitWindow = nil;
    id hitTopLayer = modalLayer;
    CGPoint winPoint = CGPointZero;

    switch (evType) {
        case kCGEventLeftMouseDown: { // 1
            if ([controllerHandler mouseDownCapture] == nil) {
                CGPoint loc = CGEventGetLocation(cgEvent);
                hitWindow = nil;
                hitTopLayer = modalLayer;
                hitLayer = ECHitTestWindows(loc, windows, effectiveTopLayers, (unsigned int)windowCount, &winPoint, &hitWindow, &hitTopLayer);
                ecEvent = [[ECEvent alloc] initWithEvent:event hitLayer:hitLayer hitWindow:hitWindow session:modalHandler];
                [controllerHandler setMouseDownHitLayer:hitLayer];
                [controllerHandler handlePreEventObservers:ecEvent];
                ECModalEventCapture *capture = [self _dispatchAction:@selector(leftMouseDown:)
                                                      delegateAction:@selector(leftMouseDown:in:)
                                                            forEvent:ecEvent
                                                    withEventCapture:nil
                                                            topLayer:hitTopLayer
                                                        hitTestLayer:hitLayer
                                                             handler:modalHandler];
                [controllerHandler setMouseDownCapture:capture];
                sLastMouseDownLocation = loc;
            }
            [controllerHandler setLastStage:0];
            break;
        }
        case kCGEventLeftMouseUp: { // 2
            ECModalEventCapture *capture = [controllerHandler mouseDownCapture];
            if (capture == nil || [capture eventType] == kCGEventLeftMouseDown) {
                CGPoint loc = CGEventGetLocation(cgEvent);
                hitWindow = nil;
                hitTopLayer = modalLayer;
                hitLayer = ECHitTestWindows(loc, windows, effectiveTopLayers, (unsigned int)windowCount, &winPoint, &hitWindow, &hitTopLayer);
                ecEvent = [[ECEvent alloc] initWithEvent:event hitLayer:hitLayer hitWindow:hitWindow session:modalHandler];
                if ([controllerHandler mouseWasDragged]) {
                    [controllerHandler mouseMovedAtPoint:winPoint withEvent:ecEvent inLayer:hitLayer topLayer:hitTopLayer handler:modalHandler window:hitWindow];
                    [controllerHandler setMouseWasDragged:NO];
                }
                [controllerHandler handlePreEventObservers:ecEvent];
                (void)[self _dispatchAction:@selector(leftMouseUp:)
                             delegateAction:@selector(leftMouseUp:in:)
                                   forEvent:ecEvent
                           withEventCapture:capture
                                   topLayer:hitTopLayer
                               hitTestLayer:hitLayer
                                    handler:modalHandler];
                [controllerHandler setMouseDownCapture:nil];
                [controllerHandler setMouseDownHitLayer:nil];
                [controllerHandler performMouseUpBlocksWithEvent:ecEvent];
            }
            [controllerHandler setLastStage:0];
            break;
        }
        case kCGEventRightMouseDown: { // 3
            if ([controllerHandler mouseDownCapture] == nil) {
                CGPoint loc = CGEventGetLocation(cgEvent);
                hitWindow = nil;
                hitTopLayer = modalLayer;
                hitLayer = ECHitTestWindows(loc, windows, effectiveTopLayers, (unsigned int)windowCount, &winPoint, &hitWindow, &hitTopLayer);
                ecEvent = [[ECEvent alloc] initWithEvent:event hitLayer:hitLayer hitWindow:hitWindow session:modalHandler];
                [controllerHandler setMouseDownHitLayer:hitLayer];
                [controllerHandler handlePreEventObservers:ecEvent];
                ECModalEventCapture *capture = [self _dispatchAction:@selector(rightMouseDown:)
                                                      delegateAction:@selector(rightMouseDown:in:)
                                                            forEvent:ecEvent
                                                    withEventCapture:nil
                                                            topLayer:hitTopLayer
                                                        hitTestLayer:hitLayer
                                                             handler:modalHandler];
                [controllerHandler setMouseDownCapture:capture];
            }
            break;
        }
        case kCGEventRightMouseUp: { // 4
            ECModalEventCapture *capture = [controllerHandler mouseDownCapture];
            if (capture == nil || [capture eventType] == kCGEventRightMouseDown) {
                CGPoint loc = CGEventGetLocation(cgEvent);
                hitWindow = nil;
                hitTopLayer = modalLayer;
                hitLayer = ECHitTestWindows(loc, windows, effectiveTopLayers, (unsigned int)windowCount, &winPoint, &hitWindow, &hitTopLayer);
                ecEvent = [[ECEvent alloc] initWithEvent:event hitLayer:hitLayer hitWindow:hitWindow session:modalHandler];
                [controllerHandler handlePreEventObservers:ecEvent];
                (void)[self _dispatchAction:@selector(rightMouseUp:)
                             delegateAction:@selector(rightMouseUp:in:)
                                   forEvent:ecEvent
                           withEventCapture:capture
                                   topLayer:hitTopLayer
                               hitTestLayer:hitLayer
                                    handler:modalHandler];
                [controllerHandler setMouseDownCapture:nil];
                [controllerHandler setMouseDownHitLayer:nil];
            }
            break;
        }
        case kCGEventMouseMoved: { // 5
            CGPoint loc = CGEventGetLocation(cgEvent);
            hitWindow = nil;
            hitTopLayer = modalLayer;
            hitLayer = ECHitTestWindows(loc, windows, effectiveTopLayers, (unsigned int)windowCount, &winPoint, &hitWindow, &hitTopLayer);
            ecEvent = [[ECEvent alloc] initWithEvent:event hitLayer:hitLayer hitWindow:hitWindow session:modalHandler];
            [controllerHandler mouseMovedAtPoint:winPoint withEvent:ecEvent inLayer:hitLayer topLayer:hitTopLayer handler:modalHandler window:hitWindow];
            [controllerHandler handlePreEventObservers:ecEvent];
            ECModalEventCapture *movedCapture = [controllerHandler mouseMovedCapture];
            ECModalEventCapture *newCapture = [self _dispatchAction:@selector(mouseMoved:)
                                                     delegateAction:@selector(mouseMoved:in:)
                                                           forEvent:ecEvent
                                                   withEventCapture:movedCapture
                                                           topLayer:hitTopLayer
                                                       hitTestLayer:hitLayer
                                                            handler:modalHandler];
            [controllerHandler setMouseMovedCapture:newCapture];
            break;
        }
        case kCGEventLeftMouseDragged: // 6
        case kCGEventRightMouseDragged: { // 7
            CGPoint loc = CGEventGetLocation(cgEvent);
            CGPoint delta = CGPointMake(sLastMouseDownLocation.x - loc.x, sLastMouseDownLocation.y - loc.y);
            hitWindow = nil;
            hitTopLayer = modalLayer;
            hitLayer = ECHitTestWindows(loc, windows, effectiveTopLayers, (unsigned int)windowCount, &winPoint, &hitWindow, &hitTopLayer);
            ecEvent = [[ECEvent alloc] initWithEvent:event hitLayer:hitLayer hitWindow:hitWindow session:modalHandler];
            [ecEvent setDraggedDelta:delta];
            [controllerHandler setMouseWasDragged:YES];
            [controllerHandler mouseDraggedAtPoint:winPoint withEvent:ecEvent inLayer:hitLayer topLayer:hitTopLayer handler:modalHandler window:hitWindow];
            if (![gDragController coreDragIsDragging]) {
                [ecEvent setHitLayer:[controllerHandler mouseDownHitLayer]];
            }
            [controllerHandler handlePreEventObservers:ecEvent];
            ECModalEventCapture *downCapture = [controllerHandler mouseDownCapture];
            if ((![downCapture respondsToAction:@selector(leftMouseDragged:) delegateAction:@selector(leftMouseDragged:in:)] ||
                 ![downCapture performAction:@selector(leftMouseDragged:) delegateAction:@selector(leftMouseDragged:in:) withEvent:ecEvent]) &&
                [modalHandler respondsToSelector:@selector(leftMouseDragged:)]) {
                ((void (*)(id, SEL, id))objc_msgSend)(modalHandler, @selector(leftMouseDragged:), ecEvent);
            }
            ECForwardDragEvent(cgEvent);
            break;
        }
        case 8: { // mouseEntered
            if ([modalHandler respondsToSelector:@selector(mouseEntered:)]) {
                ecEvent = [[ECEvent alloc] initWithEvent:event hitLayer:nil hitWindow:nil session:modalHandler];
                [controllerHandler handlePreEventObservers:ecEvent];
                ((void (*)(id, SEL, id))objc_msgSend)(modalHandler, @selector(mouseEntered:), ecEvent);
            }
            break;
        }
        case 9: { // mouseExited
            if ([modalHandler respondsToSelector:@selector(mouseExited:)]) {
                ecEvent = [[ECEvent alloc] initWithEvent:event hitLayer:nil hitWindow:nil session:modalHandler];
                [controllerHandler handlePreEventObservers:ecEvent];
                ((void (*)(id, SEL, id))objc_msgSend)(modalHandler, @selector(mouseExited:), ecEvent);
            }
            break;
        }
        case kCGEventKeyDown: { // 10
            ecEvent = [[ECEvent alloc] initWithEvent:event hitLayer:nil hitWindow:nil session:modalHandler];
            [controllerHandler handlePreEventObservers:ecEvent];
            BOOL handled = NO;
            if (modalLayer != nil && [modalLayer respondsToSelector:@selector(keyDown:)]) {
                handled = ((BOOL (*)(id, SEL, id))objc_msgSend)(modalLayer, @selector(keyDown:), ecEvent);
            }
            if (!handled && [modalHandler respondsToSelector:@selector(keyDown:)]) {
                ((void (*)(id, SEL, id))objc_msgSend)(modalHandler, @selector(keyDown:), ecEvent);
            }
            break;
        }
        case kCGEventKeyUp: { // 11
            ecEvent = [[ECEvent alloc] initWithEvent:event hitLayer:nil hitWindow:nil session:modalHandler];
            [controllerHandler handlePreEventObservers:ecEvent];
            BOOL handled = NO;
            if (modalLayer != nil && [modalLayer respondsToSelector:@selector(keyUp:)]) {
                handled = ((BOOL (*)(id, SEL, id))objc_msgSend)(modalLayer, @selector(keyUp:), ecEvent);
            }
            if (!handled && [modalHandler respondsToSelector:@selector(keyUp:)]) {
                ((void (*)(id, SEL, id))objc_msgSend)(modalHandler, @selector(keyUp:), ecEvent);
            }
            break;
        }
        case kCGEventFlagsChanged: { // 12
            CGPoint loc = CGEventGetLocation(cgEvent);
            hitWindow = nil;
            hitTopLayer = modalLayer;
            hitLayer = ECHitTestWindows(loc, windows, effectiveTopLayers, (unsigned int)windowCount, &winPoint, &hitWindow, &hitTopLayer);
            ecEvent = [[ECEvent alloc] initWithEvent:event hitLayer:hitLayer hitWindow:hitWindow session:modalHandler];
            [controllerHandler handlePreEventObservers:ecEvent];
            ECModalEventCapture *downCapture = [controllerHandler mouseDownCapture];
            (void)[self _dispatchAction:@selector(flagsChanged:)
                         delegateAction:@selector(flagsChanged:in:)
                               forEvent:ecEvent
                       withEventCapture:downCapture
                               topLayer:hitTopLayer
                           hitTestLayer:hitLayer
                                handler:modalHandler];
            break;
        }
        case 0x15: { // CGS notification event
            int64_t notifyCode = CGEventGetIntegerValueField(cgEvent, (CGEventField)0x40);
            if (notifyCode == 0x1000 || notifyCode == 0xf102 || notifyCode == 0x4000) {
                if ([modalHandler respondsToSelector:@selector(lostKeyFocus:)]) {
                    ecEvent = [[ECEvent alloc] initWithEvent:event hitLayer:nil hitWindow:nil session:modalHandler];
                    ((void (*)(id, SEL, id))objc_msgSend)(modalHandler, @selector(lostKeyFocus:), ecEvent);
                }
            }
            break;
        }
        case kCGEventScrollWheel: { // 22 (0x16)
            CGPoint loc = CGEventGetLocation(cgEvent);
            hitWindow = nil;
            hitTopLayer = modalLayer;
            hitLayer = ECHitTestWindows(loc, windows, effectiveTopLayers, (unsigned int)windowCount, &winPoint, &hitWindow, &hitTopLayer);
            ecEvent = [[ECEvent alloc] initWithEvent:event hitLayer:hitLayer hitWindow:hitWindow session:modalHandler];
            [controllerHandler handlePreEventObservers:ecEvent];
            (void)[self _dispatchAction:@selector(scrollWheel:)
                         delegateAction:@selector(scrollWheel:in:)
                               forEvent:ecEvent
                       withEventCapture:nil
                               topLayer:hitTopLayer
                           hitTestLayer:hitLayer
                                handler:modalHandler];
            break;
        }
        case 0x1d: { // Gesture event (29)
            CGPoint loc = CGEventGetLocation(cgEvent);
            hitWindow = nil;
            hitTopLayer = modalLayer;
            hitLayer = ECHitTestWindows(loc, windows, effectiveTopLayers, (unsigned int)windowCount, &winPoint, &hitWindow, &hitTopLayer);
            ecEvent = [[ECEvent alloc] initWithEvent:event hitLayer:hitLayer hitWindow:hitWindow session:modalHandler];
            [controllerHandler handlePreEventObservers:ecEvent];
            (void)[self _dispatchAction:@selector(gesture:)
                         delegateAction:@selector(gesture:in:)
                               forEvent:ecEvent
                       withEventCapture:nil
                               topLayer:hitTopLayer
                           hitTestLayer:hitLayer
                                handler:modalHandler];
            if ([ecEvent gestureType] == 0x20 &&
                CGEventGetIntegerValueField(cgEvent, (CGEventField)0x90) == 5) {
                long long stage = CGEventGetIntegerValueField(cgEvent, (CGEventField)0x8f);
                if (stage != [controllerHandler lastStage]) {
                    [controllerHandler setLastStage:stage];
                    if (stage == 2) {
                        (void)[self _dispatchAction:@selector(deepPress:)
                                     delegateAction:@selector(deepPress:in:)
                                           forEvent:ecEvent
                                   withEventCapture:nil
                                           topLayer:hitTopLayer
                                       hitTestLayer:hitLayer
                                            handler:modalHandler];
                    }
                }
            }
            break;
        }
        default:
            break;
    }

    if (ecEvent != nil) {
        [controllerHandler handlePostEventObservers:ecEvent];
        [ecEvent invalidate];
    }

    if ([modalHandler respondsToSelector:@selector(modalEventProcessed)]) {
        [modalHandler modalEventProcessed];
    }
    [CATransaction flush];
}

- (int)handleDrag:(void *)drag type:(long long)type windows:(id *)windows topLayers:(id *)topLayers windowCount:(unsigned int)windowCount {
    ECModalEventControllerHandler *controllerHandler = [_eventHandlers lastObject];
    id modalHandler = [controllerHandler handler];
    if (modalHandler == nil) {
        return 0;
    }

    CALayer *modalLayer = [modalHandler modalEventLayer];
    id fallbackTopLayer = modalLayer;
    id const *effectiveTopLayers = topLayers;
    if (windowCount == 1 && (topLayers == NULL || topLayers[0] == nil)) {
        effectiveTopLayers = &fallbackTopLayer;
    }

    CGPoint loc = ECCurrentGlobalPointerPosition();
    int result = 0;
    ECDragManagerEvent *dragEvent = nil;

    if (type == 0xf4241) {
        [controllerHandler exitDragEnterCaptures];
    } else if (type == 0xf4242) {
        CGPoint winPoint = CGPointZero;
        id hitWindow = nil;
        id hitTopLayer = modalLayer;
        CALayer *hitLayer = ECHitTestWindows(loc, windows, effectiveTopLayers, windowCount, &winPoint, &hitWindow, &hitTopLayer);
        dragEvent = [[ECDragManagerEvent alloc] initWithDrag:drag type:0xf4242 location:loc hitLayer:hitLayer hitWindow:hitWindow session:modalHandler];
        [dragEvent setHitLayer:hitLayer];
        [controllerHandler dragMovedAtPoint:winPoint withEvent:dragEvent inLayer:hitLayer topLayer:hitTopLayer handler:modalHandler window:hitWindow];
        [controllerHandler handlePreEventObservers:dragEvent];
        ECModalEventCapture *dragCapture = [controllerHandler dragMovedCapture];
        ECModalEventCapture *newCapture = [self _dispatchAction:@selector(dragMoved:)
                                                 delegateAction:@selector(dragMoved:in:)
                                                       forEvent:dragEvent
                                               withEventCapture:dragCapture
                                                       topLayer:hitTopLayer
                                                   hitTestLayer:hitLayer
                                                        handler:modalHandler];
        [controllerHandler setDragMovedCapture:newCapture];

        uint32_t springAttrs = 0;
        static EC_CoreDragGetSpringLoadingAttributes_fn getSpringAttrs = NULL;
        static EC_CoreDragEnableSpringLoading_fn enableSpring = NULL;
        static dispatch_once_t onceToken;
        dispatch_once(&onceToken, ^{
            getSpringAttrs = (EC_CoreDragGetSpringLoadingAttributes_fn)dlsym(RTLD_DEFAULT, "CoreDragGetSpringLoadingAttributes");
            enableSpring = (EC_CoreDragEnableSpringLoading_fn)dlsym(RTLD_DEFAULT, "CoreDragEnableSpringLoading");
        });
        if (getSpringAttrs && drag != NULL) {
            getSpringAttrs(drag, &springAttrs);
        }
        if ((springAttrs & 0x40000U) != 0) {
            if (enableSpring) {
                enableSpring(drag, 0, 8);
            }
            ECDragManagerEvent *springEvent = [[ECDragManagerEvent alloc] initWithDrag:drag type:0xf4244 location:loc hitLayer:hitLayer hitWindow:hitWindow session:modalHandler];
            dragEvent = springEvent;
            [dragEvent setHitLayer:hitLayer];
            [controllerHandler handlePreEventObservers:dragEvent];
            ECModalEventCapture *cap = [controllerHandler dragMovedCapture];
            (void)[self _dispatchAction:@selector(dragSpring:)
                         delegateAction:@selector(dragSpring:in:)
                               forEvent:dragEvent
                       withEventCapture:cap
                               topLayer:hitTopLayer
                           hitTestLayer:hitLayer
                                handler:modalHandler];
        }
    } else if (type == 0xf4243) {
        CGPoint winPoint = CGPointZero;
        id hitWindow = nil;
        id hitTopLayer = modalLayer;
        CALayer *hitLayer = ECHitTestWindows(loc, windows, effectiveTopLayers, windowCount, &winPoint, &hitWindow, &hitTopLayer);
        dragEvent = [[ECDragManagerEvent alloc] initWithDrag:drag type:0xf4243 location:loc hitLayer:hitLayer hitWindow:hitWindow session:modalHandler];
        [dragEvent setHitLayer:hitLayer];
        [controllerHandler handlePreEventObservers:dragEvent];
        ECModalEventCapture *cap = [self _dispatchAction:@selector(dragDropped:)
                                          delegateAction:@selector(dragDropped:in:)
                                                forEvent:dragEvent
                                        withEventCapture:nil
                                                topLayer:hitTopLayer
                                            hitTestLayer:hitLayer
                                                 handler:modalHandler];
        result = (cap != nil) ? 0 : (int)0xfffff8bf;
    }

    if (dragEvent != nil) {
        [controllerHandler handlePostEventObservers:dragEvent];
        [dragEvent invalidate];
    }

    [CATransaction flush];
    return result;
}

- (void)_handleEvents:(void *)info {
    (void)info;
    static EC_CGEventCreateNextEvent_fn nextEventFn = NULL;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        nextEventFn = (EC_CGEventCreateNextEvent_fn)dlsym(RTLD_DEFAULT, "CGEventCreateNextEvent");
    });
    if (!nextEventFn) return;

    while (_cid != 0) {
        CGEventRef cgEvent = nextEventFn(_cid);
        if (cgEvent == NULL) break;
        if (CGEventGetType(cgEvent) == kCGEventNull) {
            CFRelease(cgEvent);
            break;
        }
        id win = gDockBar ? ((id (*)(id, SEL))objc_msgSend)(gDockBar, @selector(window)) : nil;
        id topLayer = nil;
        [self handleEvent:(__bridge id)cgEvent windows:&win topLayers:&topLayer windowCount:1];
        CFRelease(cgEvent);
    }
}

- (id)_dispatchAction:(SEL)action
       delegateAction:(SEL)delegateAction
             forEvent:(id)event
     withEventCapture:(id)eventCapture
             topLayer:(id)topLayer
         hitTestLayer:(id)hitTestLayer
              handler:(id)handler {
    if (eventCapture != nil) {
        if ([eventCapture performAction:action delegateAction:delegateAction withEvent:event]) {
            return eventCapture;
        }
        return nil;
    }

    long long evType = [(ECEvent *)event type];
    CALayer *stopLayer = [topLayer superlayer];
    CALayer *layer = hitTestLayer;
    while (layer != nil && layer != stopLayer) {
        id delegate = [layer eventDelegate];
        if (delegate != nil &&
            [delegate respondsToSelector:delegateAction] &&
            ((BOOL (*)(id, SEL, id, id))objc_msgSend)(delegate, delegateAction, event, layer)) {
            return [ECModalEventCaptureDelegate modalEventCaptureWithHandler:delegate layer:layer eventType:evType];
        }
        if ([layer respondsToSelector:action] &&
            ((BOOL (*)(id, SEL, id))objc_msgSend)(layer, action, event)) {
            return [ECModalEventCapture modalEventCaptureWithHandler:layer layer:layer eventType:evType];
        }
        layer = [layer superlayer];
    }

    if ([handler respondsToSelector:action] &&
        ((BOOL (*)(id, SEL, id))objc_msgSend)(handler, action, event)) {
        return [ECModalEventCapture modalEventCaptureWithHandler:handler layer:nil eventType:evType];
    }

    return nil;
}

- (BOOL)dragging {
    return _dragging;
}

- (void)setDragging:(BOOL)dragging {
    _dragging = dragging;
}

@end
