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
static _Atomic bool activeFrames, ready;
static _Atomic unsigned generation;
static void (^acceptFrame)(NSInteger, double, double, double, double);
static int readContacts(const void *device, const Contact *points, size_t count, double stamp, int frame) {
    unsigned token = atomic_load(&generation);
    if (!atomic_load(&ready))
        return 0;
    double x = 0, y = 0, r = 0;
    size_t n = 0;
    bool corrupt = !points && count != 0;
    if (points && count >= 4 && count <= 5) {
        for (size_t i = 0; i < count; i++) {
            if (points[i].state != 3 && points[i].state != 4)
                continue;
            if (!isfinite(points[i].x) || !isfinite(points[i].y) || points[i].x < -.1 || points[i].x > 1.1 ||
                points[i].y < -.1 || points[i].y > 1.1) {
                corrupt = true;
                n = 0;
                break;
            }
            x += points[i].x;
            y += points[i].y;
            n++;
        }
    }
    if (n == 4 || n == 5) {
        atomic_store(&activeFrames, true);

        x /= n;
        y /= n;
        for (size_t i = 0; i < count; i++)
            if (points[i].state == 3 || points[i].state == 4)
                r += hypot(points[i].x - x, points[i].y - y);
        r /= n;
    } else {
        if (!atomic_exchange(&activeFrames, false))
            return 0;
        n = (corrupt || count > 5) ? 6 : 0;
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
    atomic_store(&activeFrames, false);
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
