/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <dlfcn.h>

typedef BOOL (*EC_CGSInputModifierKeyState_fn)(int cid, int key);

static BOOL ECDragModifierKeyState(int key) {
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

@implementation ECDragManagerEvent

- (id)initWithDrag:(void *)drag type:(long long)type location:(CGPoint)location hitLayer:(id)hitLayer hitWindow:(id)hitWindow session:(id)session {
    self = [super initWithEvent:nil hitLayer:hitLayer hitWindow:hitWindow session:session];
    if (self) {
        _location = location;
        _drag = drag;
        _type = type;
        _flags = 0;
        if (ECDragModifierKeyState(1)) {
            _flags |= 0x20000ULL;
        }
        if (ECDragModifierKeyState(3)) {
            _flags |= 0x80000ULL;
        }
        if (ECDragModifierKeyState(4)) {
            _flags |= 0x100000ULL;
        }
    }
    return self;
}

- (void)invalidate {
    [super invalidate];
    _drag = NULL;
}

- (void *)drag {
    return _drag;
}

- (long long)type {
    return _type;
}

- (CGPoint)location {
    return _location;
}

- (unsigned long long)flags {
    return _flags;
}

- (BOOL)shiftKeyDown {
    return (_flags & 0x20000ULL) != 0;
}

- (BOOL)commandKeyDown {
    return (_flags & 0x100000ULL) != 0;
}

- (BOOL)alternateKeyDown {
    return (_flags & 0x80000ULL) != 0;
}

- (BOOL)controlKeyDown {
    return (_flags & 0x40000ULL) != 0;
}

@end
