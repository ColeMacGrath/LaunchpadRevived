/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <objc/message.h>

@implementation ECModalEventCapture

+ (id)modalEventCaptureWithHandler:(id)handler layer:(id)layer eventType:(long long)eventType {
    return [[self alloc] initWithHandler:handler layer:layer eventType:eventType];
}

- (id)initWithHandler:(id)handler layer:(id)layer eventType:(long long)eventType {
    self = [super init];
    if (self) {
        _handler = handler;
        _layer = layer;
        _eventType = eventType;
    }
    return self;
}

- (id)description {
    return [NSString stringWithFormat:@"ECModalEventCapture %p: handler=%@ layer=%@", self, _handler, _layer];
}

- (BOOL)performAction:(SEL)action delegateAction:(SEL)delegateAction withEvent:(id)event {
    (void)delegateAction;
    if ([_handler respondsToSelector:action]) {
        return ((BOOL (*)(id, SEL, id))objc_msgSend)(_handler, action, event);
    }
    return NO;
}

- (BOOL)respondsToAction:(SEL)action delegateAction:(SEL)delegateAction {
    (void)delegateAction;
    return [_handler respondsToSelector:action];
}

- (id)layer {
    return _layer;
}

- (void)setLayer:(id)layer {
    _layer = layer;
}

- (long long)eventType {
    return _eventType;
}

- (id)window {
    return _window;
}

- (void)setWindow:(id)window {
    _window = window;
}

@end
