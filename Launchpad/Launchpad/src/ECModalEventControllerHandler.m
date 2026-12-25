/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <objc/message.h>
#import <dlfcn.h>

typedef CGPoint (*EC_CGSCurrentInputPointerPosition_fn)(void);

static CGPoint ECHandlerCurrentPointerPosition(void) {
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

static BOOL ECPointWithinDistance(CGPoint p1, CGPoint p2, double dist) {
    return fabs(p1.y - p2.y) <= dist && fabs(p1.x - p2.x) <= dist;
}

static void ECHandleObserversForMap(NSMapTable *map, id event) {
    if (!map || !event) return;
    long long evType = [(ECEvent *)event type];
    NSMutableArray *observers = (__bridge id)NSMapGet(map, (const void *)(intptr_t)evType);
    if (observers != nil) {
        NSArray *snapshot = [NSArray arrayWithArray:observers];
        for (ECEventObserver *observer in snapshot) {
            [observer perform:event];
        }
    }
}

@implementation ECModalEventControllerHandler

- (id)initWithHandler:(id)handler usingMouseHysteresis:(BOOL)usingMouseHysteresis {
    self = [super init];
    if (self) {
        _handler = handler;
        _suppressDraggedEnterExits = 0;
        _usingMouseHysteresis = usingMouseHysteresis ? 1 : 0;
        if (usingMouseHysteresis) {
            _hysteresisMouseLocation = ECHandlerCurrentPointerPosition();
        }
    }
    return self;
}

- (void)performMouseUpBlocksWithEvent:(id)event {
    NSMutableArray *blocks = _mouseUpCompletionBlocks;
    if (blocks != nil) {
        _mouseUpCompletionBlocks = nil;
        for (void (^block)(id) in blocks) {
            block(event);
        }
    }
}

- (void)exitEnterCaptures {
    NSMutableArray *mouseEnters = _mouseEnterCaptures;
    NSMutableArray *mouseDragEnters = _mouseDragEnterCaptures;
    NSMutableArray *dragEnters = _dragEnterCaptures;

    _mouseEnterCaptures = nil;
    _mouseDragEnterCaptures = nil;
    _dragEnterCaptures = nil;

    struct {
        NSMutableArray * __unsafe_unretained captures;
        SEL action;
        SEL delegateAction;
    } groups[3] = {
        { mouseEnters, @selector(mouseExited:), @selector(mouseExited:in:) },
        { mouseDragEnters, @selector(leftMouseDraggedExited:), @selector(leftMouseDraggedExited:in:) },
        { dragEnters, @selector(dragExited:), @selector(dragExited:in:) },
    };

    for (int i = 0; i < 3; i++) {
        NSMutableArray *list = groups[i].captures;
        if (list != nil) {
            for (ECModalEventCapture *capture in list) {
                [capture performAction:groups[i].action delegateAction:groups[i].delegateAction withEvent:nil];
            }
        }
    }
}

- (void)exitDragEnterCaptures {
    NSMutableArray *dragEnters = _dragEnterCaptures;
    if (dragEnters != nil) {
        _dragEnterCaptures = nil;
        for (ECModalEventCapture *capture in dragEnters) {
            [capture performAction:@selector(dragExited:) delegateAction:@selector(dragExited:in:) withEvent:nil];
        }
    }
}

- (void)addCompletionBlockOnMouseUp:(id)block {
    if (_mouseUpCompletionBlocks == nil) {
        _mouseUpCompletionBlocks = [[NSMutableArray alloc] initWithCapacity:0];
    }
    [_mouseUpCompletionBlocks addObject:[block copy]];
}

- (void)mouseMovedAtPoint:(CGPoint)point withEvent:(id)event inLayer:(id)inLayer topLayer:(id)topLayer handler:(id)handler window:(id)window {
    (void)handler;
    if (_usingMouseHysteresis) {
        if (ECPointWithinDistance([(ECEvent *)event location], _hysteresisMouseLocation, 3.0)) {
            return;
        }
        _usingMouseHysteresis = 0;
    }

    NSMutableSet *stillInside = nil;
    if (_mouseEnterCaptures != nil) {
        NSMutableArray *kept = [[NSMutableArray alloc] initWithCapacity:[_mouseEnterCaptures count]];
        stillInside = [NSMutableSet setWithCapacity:0];
        NSUInteger keptCount = 0;
        for (ECModalEventCapture *capture in _mouseEnterCaptures) {
            CALayer *layer = [capture layer];
            CALayer *superlayer = [layer superlayer];
            BOOL keep = NO;
            if (superlayer == nil) {
                keep = YES;
            } else if ([capture window] == window) {
                CGPoint localPt = [layer convertPoint:point fromLayer:nil];
                if ([layer containsPoint:localPt]) {
                    keep = YES;
                }
            }
            if (keep) {
                [kept addObject:capture];
                keptCount++;
                if (layer) [stillInside addObject:layer];
            } else {
                [capture performAction:@selector(mouseExited:) delegateAction:@selector(mouseExited:in:) withEvent:event];
            }
        }
        _mouseEnterCaptures = (keptCount > 0) ? kept : nil;
    }

    if (inLayer != nil) {
        CALayer *stopLayer = [topLayer superlayer];
        CALayer *cur = inLayer;
        while (cur != nil && cur != stopLayer) {
            if (stillInside == nil || ![stillInside containsObject:cur]) {
                CGPoint localPt = [cur convertPoint:point fromLayer:nil];
                if ([cur containsPoint:localPt]) {
                    id delegate = [cur eventDelegate];
                    if (delegate != nil &&
                        [delegate respondsToSelector:@selector(mouseEntered:in:)] &&
                        ((BOOL (*)(id, SEL, id, id))objc_msgSend)(delegate, @selector(mouseEntered:in:), event, cur)) {
                        if (_mouseEnterCaptures == nil) {
                            _mouseEnterCaptures = [[NSMutableArray alloc] initWithCapacity:1];
                        }
                        ECModalEventCaptureDelegate *cap = [[ECModalEventCaptureDelegate alloc] initWithHandler:delegate layer:cur eventType:[(ECEvent *)event type]];
                        [_mouseEnterCaptures addObject:cap];
                        [cap setWindow:window];
                    } else if ([cur respondsToSelector:@selector(mouseEntered:)] &&
                               ((BOOL (*)(id, SEL, id))objc_msgSend)(cur, @selector(mouseEntered:), event)) {
                        if (_mouseEnterCaptures == nil) {
                            _mouseEnterCaptures = [[NSMutableArray alloc] initWithCapacity:1];
                        }
                        ECModalEventCapture *cap = [[ECModalEventCapture alloc] initWithHandler:cur layer:cur eventType:[(ECEvent *)event type]];
                        [_mouseEnterCaptures addObject:cap];
                        [cap setWindow:window];
                    }
                }
            }
            cur = [cur superlayer];
        }
    }
}

- (void)mouseDraggedAtPoint:(CGPoint)point withEvent:(id)event inLayer:(id)inLayer topLayer:(id)topLayer handler:(id)handler window:(id)window {
    (void)handler;
    if (_usingMouseHysteresis) {
        if (ECPointWithinDistance([(ECEvent *)event location], _hysteresisMouseLocation, 3.0)) {
            return;
        }
        _usingMouseHysteresis = 0;
    }
    if (_suppressDraggedEnterExits) {
        return;
    }

    NSMutableSet *stillInside = nil;
    if (_mouseDragEnterCaptures != nil) {
        NSUInteger count = [_mouseDragEnterCaptures count];
        NSMutableArray *kept = [[NSMutableArray alloc] initWithCapacity:count];
        stillInside = [NSMutableSet setWithCapacity:count];
        NSUInteger keptCount = 0;
        for (ECModalEventCapture *capture in _mouseDragEnterCaptures) {
            CALayer *layer = [capture layer];
            CALayer *superlayer = [layer superlayer];
            BOOL keep = NO;
            if (superlayer == nil) {
                keep = YES;
            } else if ([capture window] == window) {
                CGPoint localPt = [layer convertPoint:point fromLayer:nil];
                if ([layer containsPoint:localPt]) {
                    keep = YES;
                }
            }
            if (keep) {
                [kept addObject:capture];
                keptCount++;
                if (layer) [stillInside addObject:layer];
            } else {
                [capture performAction:@selector(leftMouseDraggedExited:) delegateAction:@selector(leftMouseDraggedExited:in:) withEvent:event];
            }
        }
        _mouseDragEnterCaptures = (keptCount > 0) ? kept : nil;
    }

    if (inLayer != nil) {
        CALayer *stopLayer = [topLayer superlayer];
        CALayer *cur = inLayer;
        while (cur != nil && cur != stopLayer) {
            if (stillInside == nil || ![stillInside containsObject:cur]) {
                CGPoint localPt = [cur convertPoint:point fromLayer:nil];
                if ([cur containsPoint:localPt]) {
                    id delegate = [cur eventDelegate];
                    if (delegate != nil &&
                        [delegate respondsToSelector:@selector(leftMouseDraggedEntered:in:)] &&
                        ((BOOL (*)(id, SEL, id, id))objc_msgSend)(delegate, @selector(leftMouseDraggedEntered:in:), event, cur)) {
                        if (_mouseDragEnterCaptures == nil) {
                            _mouseDragEnterCaptures = [[NSMutableArray alloc] initWithCapacity:1];
                        }
                        ECModalEventCaptureDelegate *cap = [[ECModalEventCaptureDelegate alloc] initWithHandler:delegate layer:cur eventType:[(ECEvent *)event type]];
                        [_mouseDragEnterCaptures addObject:cap];
                        [cap setWindow:window];
                    } else if ([cur respondsToSelector:@selector(leftMouseDraggedEntered:)] &&
                               ((BOOL (*)(id, SEL, id))objc_msgSend)(cur, @selector(leftMouseDraggedEntered:), event)) {
                        if (_mouseDragEnterCaptures == nil) {
                            _mouseDragEnterCaptures = [[NSMutableArray alloc] initWithCapacity:1];
                        }
                        ECModalEventCapture *cap = [[ECModalEventCapture alloc] initWithHandler:cur layer:cur eventType:[(ECEvent *)event type]];
                        [_mouseDragEnterCaptures addObject:cap];
                        [cap setWindow:window];
                    }
                }
            }
            cur = [cur superlayer];
        }
    }
}

- (void)dragMovedAtPoint:(CGPoint)point withEvent:(id)event inLayer:(id)inLayer topLayer:(id)topLayer handler:(id)handler window:(id)window {
    (void)handler;
    if (_usingMouseHysteresis) {
        if (ECPointWithinDistance([(ECEvent *)event location], _hysteresisMouseLocation, 3.0)) {
            return;
        }
        _usingMouseHysteresis = 0;
    }

    NSMutableSet *stillInside = nil;
    if (_dragEnterCaptures != nil) {
        NSUInteger count = [_dragEnterCaptures count];
        NSMutableArray *kept = [[NSMutableArray alloc] initWithCapacity:count];
        stillInside = [NSMutableSet setWithCapacity:count];
        NSUInteger keptCount = 0;
        for (ECModalEventCapture *capture in _dragEnterCaptures) {
            CALayer *layer = [capture layer];
            CALayer *superlayer = [layer superlayer];
            BOOL keep = NO;
            if (superlayer == nil) {
                keep = YES;
            } else if ([capture window] == window) {
                CGPoint localPt = [layer convertPoint:point fromLayer:nil];
                if ([layer containsPoint:localPt]) {
                    keep = YES;
                }
            }
            if (keep) {
                [kept addObject:capture];
                keptCount++;
                if (layer) [stillInside addObject:layer];
            } else {
                [capture performAction:@selector(dragExited:) delegateAction:@selector(dragExited:in:) withEvent:event];
            }
        }
        _dragEnterCaptures = (keptCount > 0) ? kept : nil;
    }

    if (inLayer != nil) {
        CALayer *stopLayer = [topLayer superlayer];
        CALayer *cur = inLayer;
        while (cur != nil && cur != stopLayer) {
            if (stillInside == nil || ![stillInside containsObject:cur]) {
                CGPoint localPt = [cur convertPoint:point fromLayer:nil];
                if ([cur containsPoint:localPt]) {
                    id delegate = [cur eventDelegate];
                    if (delegate != nil &&
                        [delegate respondsToSelector:@selector(dragEntered:in:)] &&
                        ((BOOL (*)(id, SEL, id, id))objc_msgSend)(delegate, @selector(dragEntered:in:), event, cur)) {
                        if (_dragEnterCaptures == nil) {
                            _dragEnterCaptures = [[NSMutableArray alloc] initWithCapacity:1];
                        }
                        CALayer *captureLayer = _captureLayer ? _captureLayer : cur;
                        ECModalEventCaptureDelegate *cap = [[ECModalEventCaptureDelegate alloc] initWithHandler:delegate layer:captureLayer eventType:[(ECEvent *)event type]];
                        [self setCaptureLayer:nil];
                        [_dragEnterCaptures addObject:cap];
                        [cap setWindow:window];
                    } else if ([cur respondsToSelector:@selector(dragEntered:)] &&
                               ((BOOL (*)(id, SEL, id))objc_msgSend)(cur, @selector(dragEntered:), event)) {
                        if (_dragEnterCaptures == nil) {
                            _dragEnterCaptures = [[NSMutableArray alloc] initWithCapacity:1];
                        }
                        ECModalEventCapture *cap = [[ECModalEventCapture alloc] initWithHandler:cur layer:cur eventType:[(ECEvent *)event type]];
                        [_dragEnterCaptures addObject:cap];
                        [cap setWindow:window];
                    }
                }
            }
            cur = [cur superlayer];
        }
    }
}

- (id)observeEvent:(long long)eventType atStage:(unsigned long long)stage usingSession:(id)session withBlock:(id)block {
    ECEventObserver *observer = [[ECEventObserver alloc] initWithSession:session stage:stage type:eventType andBlock:block];
    NSMapTable *map = nil;
    if (stage == 2) {
        if (_postObservers == nil) {
            _postObservers = [[NSMapTable alloc] initWithKeyOptions:(NSPointerFunctionsOpaqueMemory | NSPointerFunctionsIntegerPersonality)
                                                       valueOptions:NSPointerFunctionsStrongMemory
                                                           capacity:0];
        }
        map = _postObservers;
    } else if (stage == 1) {
        if (_preObservers == nil) {
            _preObservers = [[NSMapTable alloc] initWithKeyOptions:(NSPointerFunctionsOpaqueMemory | NSPointerFunctionsIntegerPersonality)
                                                      valueOptions:NSPointerFunctionsStrongMemory
                                                          capacity:0];
        }
        map = _preObservers;
    }

    if (map != nil) {
        NSMutableArray *list = (__bridge id)NSMapGet(map, (const void *)(intptr_t)eventType);
        if (list == nil) {
            list = [NSMutableArray arrayWithObject:observer];
            NSMapInsert(map, (const void *)(intptr_t)eventType, (__bridge const void *)list);
        } else {
            [list addObject:observer];
        }
    }
    return observer;
}

- (void)removeObserver:(id)observer {
    unsigned long long stage = [(ECEventObserver *)observer stage];
    long long evType = [(ECEventObserver *)observer type];
    NSMapTable *map = nil;
    if (stage == 1) {
        map = _preObservers;
    } else if (stage == 2) {
        map = _postObservers;
    } else {
        return;
    }

    if (map != nil) {
        NSMutableArray *list = (__bridge id)NSMapGet(map, (const void *)(intptr_t)evType);
        if (list != nil) {
            [list removeObjectIdenticalTo:observer];
            if ([list count] == 0) {
                NSMapRemove(map, (const void *)(intptr_t)evType);
                if ([map count] == 0) {
                    if (stage == 1) {
                        _preObservers = nil;
                    } else {
                        _postObservers = nil;
                    }
                }
            }
        }
    }
}

- (void)handlePreEventObservers:(id)event {
    if (_preObservers != nil) {
        ECHandleObserversForMap(_preObservers, event);
    }
}

- (void)handlePostEventObservers:(id)event {
    if (_postObservers != nil) {
        ECHandleObserversForMap(_postObservers, event);
    }
}

- (id)handler {
    return _handler;
}

- (id)mouseDownCapture {
    return _mouseDownCapture;
}

- (void)setMouseDownCapture:(id)capture {
    _mouseDownCapture = capture;
}

- (id)mouseMovedCapture {
    return _mouseMovedCapture;
}

- (void)setMouseMovedCapture:(id)capture {
    _mouseMovedCapture = capture;
}

- (id)dragMovedCapture {
    return _dragMovedCapture;
}

- (void)setDragMovedCapture:(id)capture {
    _dragMovedCapture = capture;
}

- (id)mouseDownHitLayer {
    return _mouseDownHitLayer;
}

- (void)setMouseDownHitLayer:(id)layer {
    _mouseDownHitLayer = layer;
}

- (BOOL)mouseWasDragged {
    return _mouseWasDragged != 0;
}

- (void)setMouseWasDragged:(BOOL)mouseWasDragged {
    _mouseWasDragged = mouseWasDragged ? 1 : 0;
}

- (BOOL)suppressDraggedEnterExits {
    return _suppressDraggedEnterExits != 0;
}

- (void)setSuppressDraggedEnterExits:(BOOL)suppress {
    _suppressDraggedEnterExits = suppress ? 1 : 0;
}

- (id)captureLayer {
    return _captureLayer;
}

- (void)setCaptureLayer:(id)layer {
    _captureLayer = layer;
}

- (long long)lastStage {
    return _lastStage;
}

- (void)setLastStage:(long long)lastStage {
    _lastStage = lastStage;
}

@end
