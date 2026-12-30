#import "PrivateTrackpad.h"
#import <QuartzCore/QuartzCore.h>
#import <dlfcn.h>
#import <stdatomic.h>
// The undocumented API is isolated here. Individual positions never leave the callback.
// Main queue owns the callback, device registration and teardown.
// Skip the rest of each undocumented contact record. Abort detection on invalid fields.
typedef struct {
    uint8_t reserved[20];
    int32_t state;
    uint8_t flags[8];
    float x, y;
    uint8_t tail[56];
} Contact;
_Static_assert(sizeof(Contact) == 96 && offsetof(Contact, x) == 32, "Unexpected contact layout");
typedef int (*FrameFn)(const void *, const Contact *, size_t, double, int);
static void (*removeCallback)(const void *, FrameFn);
static OSStatus (*stopDevice)(const void *);
static const void *pad;
static CFArrayRef devices;
typedef enum { Idle, Tracking, WaitingForLift } ContactPhase;
static _Atomic ContactPhase contactPhase;
static _Atomic bool ready;
static _Atomic unsigned generation;
static void (^acceptFrame)(NSInteger, double, double, double, double);
static int readContacts(const void *device, const Contact *points, size_t count, double stamp, int frame) {
    unsigned token = atomic_load(&generation);
    if (!atomic_load(&ready))
        return 0;
    ContactPhase phase = atomic_load(&contactPhase);
    if (phase == Idle && (count < 4 || count > 5))
        return 0;
    double x = 0, y = 0, r = 0;
    size_t n = 0;
    bool corrupt = count > 5 || (!points && count != 0);
    if (!corrupt) {
        for (size_t i = 0; i < count; i++) {
            if (points[i].state != 3 && points[i].state != 4)
                continue;
            if (phase == WaitingForLift)
                return 0;
            n++;
            if (count < 4)
                continue;
            if (!isfinite(points[i].x) || !isfinite(points[i].y) || points[i].x < -.1 || points[i].x > 1.1 ||
                points[i].y < -.1 || points[i].y > 1.1) {
                corrupt = true;
                break;
            }
            x += points[i].x;
            y += points[i].y;
        }
    }
    if (!corrupt && (n == 4 || n == 5)) {
        atomic_store(&contactPhase, Tracking);

        x /= n;
        y /= n;
        for (size_t i = 0; i < count; i++)
            if (points[i].state == 3 || points[i].state == 4)
                r += hypot(points[i].x - x, points[i].y - y);
        r /= n;
    } else {
        // End once when a finger lifts. Replacing it must not turn the same
        // grid dismissal into a new Show Desktop gesture.
        if (phase == Idle)
            return 0;
        atomic_store(&contactPhase, (corrupt || n) ? WaitingForLift : Idle);
        if (phase != Tracking)
            return 0;
        n = corrupt ? 6 : 0;
        x = y = r = 0;
    }
    double t = CACurrentMediaTime();
    dispatch_async(dispatch_get_main_queue(), ^{
        if (token == atomic_load(&generation) && acceptFrame && atomic_load(&ready))
            acceptFrame((NSInteger)n, x, y, r, t);
    });
    return 0;
}
static void disconnectPad(void) {
    atomic_store(&ready, false);
    atomic_fetch_add(&generation, 1);
    if (pad) {
        removeCallback(pad, readContacts);
        stopDevice(pad);
        pad = NULL;
    }
    if (devices) {
        CFRelease(devices);
        devices = NULL;
    }
    atomic_store(&contactPhase, Idle);
}
static BOOL connectPad(void) {
    disconnectPad();
    static void *mt;
    if (!mt)
        mt = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport",
                    RTLD_LOCAL | RTLD_LAZY);
    if (!mt)
        return NO;
    CFArrayRef (*list)(void) = dlsym(mt, "MTDeviceCreateList");
    bool (*internal)(const void *) = dlsym(mt, "MTDeviceIsBuiltIn");
    void (*add)(const void *, FrameFn) = dlsym(mt, "MTRegisterContactFrameCallback");
    removeCallback = dlsym(mt, "MTUnregisterContactFrameCallback");
    OSStatus (*start)(const void *, int) = dlsym(mt, "MTDeviceStart");
    stopDevice = dlsym(mt, "MTDeviceStop");
    if (!list || !add || !removeCallback || !start || !stopDevice || !internal)
        return NO;
    devices = list();
    if (!devices)
        return NO;
    for (CFIndex i = 0; i < CFArrayGetCount(devices); i++) {
        const void *candidate = CFArrayGetValueAtIndex(devices, i);
        if (candidate && internal(candidate)) {
            pad = candidate;
            break;
        }
    }
    if (!pad) {
        disconnectPad();
        return NO;
    }
    add(pad, readContacts);
    if (start(pad, 0) != 0) {
        removeCallback(pad, readContacts);
        pad = NULL;
        disconnectPad();
        return NO;
    }
    atomic_store(&ready, true);
    return YES;
}

BOOL StartTrackpad(void (^callback)(NSInteger, double, double, double, double)) {
    if (!connectPad())
        return NO;
    acceptFrame = [callback copy];
    return YES;
}

void StopTrackpad(void) {
    disconnectPad();
    acceptFrame = nil;
}
