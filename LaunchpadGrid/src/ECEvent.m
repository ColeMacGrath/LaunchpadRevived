/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <dlfcn.h>

typedef CGPoint (*EC_CGEventGetWindowLocation_fn)(CGEventRef event);

static CGPoint ECGetCGEventWindowLocation(CGEventRef event) {
    if (!event) return CGPointZero;
    static EC_CGEventGetWindowLocation_fn fn = NULL;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        fn = (EC_CGEventGetWindowLocation_fn)dlsym(RTLD_DEFAULT, "CGEventGetWindowLocation");
    });
    if (fn) {
        return fn(event);
    }
    return CGEventGetLocation(event);
}

@implementation ECEvent

- (id)initWithEvent:(id)event hitLayer:(id)hitLayer hitWindow:(id)hitWindow session:(id)session {
    self = [super init];
    if (self) {
        _event = event;
        _hitLayer = hitLayer;
        _hitWindow = hitWindow;
        _session = session;
    }
    return self;
}

- (void)invalidate {
    _hitLayer = nil;
    _hitWindow = nil;
    _event = nil;
    _session = nil;
}

- (long long)type {
    if (!_event) return 0;
    return (long long)CGEventGetType((__bridge CGEventRef)_event);
}

- (unsigned short)charCode {
    if (!_event) return 0;
    return (unsigned short)CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x4d);
}

- (BOOL)keyRepeat {
    if (!_event) return NO;
    return CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)8) > 0;
}

- (unsigned short)keyData {
    if (!_event) return 0;
    return (unsigned short)CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x4e);
}

- (id)characters {
    if (_characters == nil) {
        UniChar chars[20];
        UniCharCount length = 0;
        if (_event) {
            CGEventKeyboardGetUnicodeString((__bridge CGEventRef)_event, 20, &length, chars);
        }
        if (length == 0) {
            _characters = @"";
        } else {
            _characters = [[NSString alloc] initWithCharacters:chars length:(NSUInteger)length];
        }
    }
    return _characters;
}

- (unsigned long long)time {
    if (!_event) return 0;
    return (unsigned long long)CGEventGetTimestamp((__bridge CGEventRef)_event);
}

- (unsigned long long)flags {
    if (!_event) return 0;
    return (unsigned long long)CGEventGetFlags((__bridge CGEventRef)_event);
}

- (BOOL)shiftKeyDown {
    if (!_event) return NO;
    return (CGEventGetFlags((__bridge CGEventRef)_event) >> 17) & 1;
}

- (BOOL)commandKeyDown {
    if (!_event) return NO;
    return (CGEventGetFlags((__bridge CGEventRef)_event) >> 20) & 1;
}

- (BOOL)alternateKeyDown {
    if (!_event) return NO;
    return (CGEventGetFlags((__bridge CGEventRef)_event) >> 19) & 1;
}

- (BOOL)controlKeyDown {
    if (!_event) return NO;
    return (CGEventGetFlags((__bridge CGEventRef)_event) >> 18) & 1;
}

- (long long)clickCount {
    if (!_event) return 0;
    return CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)1);
}

- (long long)scrollCount {
    if (!_event) return 0;
    return CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)100);
}

- (CGPoint)location {
    if (!_event) return CGPointZero;
    return CGEventGetLocation((__bridge CGEventRef)_event);
}

- (CGPoint)windowLocation {
    if (!_event) return CGPointZero;
    return ECGetCGEventWindowLocation((__bridge CGEventRef)_event);
}

- (double)deltaX {
    if (!_event) return 0.0;
    return (double)CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x5e) * 1.52587890625e-05;
}

- (double)deltaY {
    if (!_event) return 0.0;
    return (double)CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x5d) * 1.52587890625e-05;
}

- (double)mouseDeltaX {
    if (!_event) return 0.0;
    return (double)CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)4);
}

- (double)mouseDeltaY {
    if (!_event) return 0.0;
    return (double)CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)5);
}

- (double)deltaZ {
    if (!_event) return 0.0;
    return (double)CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0xd) * 1.52587890625e-05;
}

- (double)deviceDeltaX {
    if (!_event) return 0.0;
    return (double)CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x61);
}

- (double)deviceDeltaY {
    if (!_event) return 0.0;
    return (double)CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x60);
}

- (double)deviceDeltaZ {
    if (!_event) return 0.0;
    return (double)CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x62);
}

- (double)zoomValue {
    if (!_event) return 0.0;
    return CGEventGetDoubleValueField((__bridge CGEventRef)_event, (CGEventField)0x71);
}

- (BOOL)isContinuous {
    if (!_event) return NO;
    return CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x58) != 0;
}

- (BOOL)isMomentum {
    if (!_event) return NO;
    return CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x7b) != 0;
}

- (BOOL)scrollWheelReversed {
    if (!_event) return NO;
    return CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x89) != 0;
}

- (long long)gestureType {
    if (!_event) return 0;
    return CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x6e);
}

- (long long)navigationGestureType {
    long long result = 0x7fffffffffffffffLL;
    if (!_event) return result;
    int64_t gType = CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x6e);
    if (gType == 0x10) {
        uint32_t reversed = (uint32_t)CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x88);
        int64_t dir = CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x73);
        switch (dir) {
            case 1:
                result = 1;
                break;
            case 2:
                result = 0;
                break;
            case 4:
                result = (long long)((reversed & 1U) | 2U);
                break;
            case 8:
                result = (long long)((reversed & 1U) ^ 3U);
                break;
            default:
                break;
        }
    }
    return result;
}

- (unsigned long long)gesturePhase {
    if (!_event) return 0;
    static const unsigned long long kGesturePhaseTable[8] = {
        1, 2, 0, 4, 0, 0, 0, 8
    };
    uint8_t val = (uint8_t)CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x84);
    uint8_t idx = (uint8_t)(val - 1U);
    if (idx < 8) {
        return kGesturePhaseTable[idx];
    }
    return 0;
}

- (unsigned long long)scrollWheelPhase {
    if (!_event) return 0;
    uint8_t val = (uint8_t)CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)99);
    switch (val) {
        case 1:
            return 1;
        case 2:
            return 2;
        case 4:
            return 4;
        case 8:
            return 8;
        case 0x80:
            return 0x10;
        default:
            return 0;
    }
}

- (unsigned long long)momentumPhase {
    if (!_event) return 0;
    static const unsigned long long kMomentumPhaseTable[4] = {
        4, 0, 1, 2
    };
    uint32_t val = (uint32_t)CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x7b);
    if ((val & 0xfffffffcU) == 0) {
        return kMomentumPhaseTable[val & 3U];
    }
    return 0;
}

- (unsigned int)connection {
    if (!_event) return 0;
    return (unsigned int)CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x34);
}

- (unsigned int)window {
    if (!_event) return 0;
    return (unsigned int)CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x33);
}

- (unsigned short)notifyCode {
    if (!_event) return 0;
    return (unsigned short)CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x40);
}

- (void *)drag {
    return NULL;
}

- (unsigned long long)deviceID {
    if (!_event) return 0;
    return (unsigned long long)CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x57);
}

- (double)timestamp {
    return (double)[self time] / 1000000000.0;
}

- (long long)stage {
    if (!_event) return 0;
    return CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x8f);
}

- (long long)gestureBehaviorType {
    if (!_event) return 0;
    static const long long kGestureBehaviorTypeTable[10] = {
        2, 0, 2, 2, 3, 2, 2, 4, 4, 5
    };
    uint8_t val = (uint8_t)CGEventGetIntegerValueField((__bridge CGEventRef)_event, (CGEventField)0x90);
    uint8_t idx = (uint8_t)(val - 1U);
    if (idx < 10) {
        return kGestureBehaviorTypeTable[idx];
    }
    return 0;
}

- (id)event {
    return _event;
}

- (id)session {
    return _session;
}

- (id)hitLayer {
    return _hitLayer;
}

- (void)setHitLayer:(id)hitLayer {
    _hitLayer = hitLayer;
}

- (id)hitWindow {
    return _hitWindow;
}

- (void)setHitWindow:(id)hitWindow {
    _hitWindow = hitWindow;
}

- (CGPoint)draggedDelta {
    return _draggedDelta;
}

- (void)setDraggedDelta:(CGPoint)draggedDelta {
    _draggedDelta = draggedDelta;
}

@end
