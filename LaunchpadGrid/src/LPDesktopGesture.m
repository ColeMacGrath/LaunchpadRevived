#import "LPDesktopGesture.h"
#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>
#import <dlfcn.h>

typedef NS_ENUM(NSInteger, LPDesktopState) {
    LPDesktopUnknown, LPDesktopCovered, LPDesktopRevealed
};

// This private interface is a toggle. Check the actual state again on release.
// Read only WindowManager's layer and display geometry. No titles, images or retained list.
static LPDesktopState desktopState(void) {
    NSArray<NSRunningApplication *> *managers =
        [NSRunningApplication runningApplicationsWithBundleIdentifier:@"com.apple.WindowManager"];
    if (managers.count != 1) return LPDesktopUnknown;
    pid_t owner = managers.firstObject.processIdentifier;
    if (owner <= 0) return LPDesktopUnknown;
    NSArray *windows = CFBridgingRelease(CGWindowListCopyWindowInfo(kCGWindowListOptionOnScreenOnly,
                                                                    kCGNullWindowID));
    if (!windows || !NSScreen.screens.count) return LPDesktopUnknown;
    for (NSDictionary *info in windows) {
        if ([info[(__bridge NSString *)kCGWindowOwnerPID] intValue] != owner) continue;
        NSInteger level = [info[(__bridge NSString *)kCGWindowLayer] integerValue];
        if (level != 18 && level != 19) continue;
        CGRect bounds;
        NSDictionary *value = info[(__bridge NSString *)kCGWindowBounds];
        if (![value isKindOfClass:NSDictionary.class] ||
            !CGRectMakeWithDictionaryRepresentation((__bridge CFDictionaryRef)value, &bounds))
            return LPDesktopUnknown;
        for (NSScreen *screen in NSScreen.screens) {
            NSNumber *number = screen.deviceDescription[@"NSScreenNumber"];
            if (number && CGRectEqualToRect(CGDisplayBounds(number.unsignedIntValue), bounds))
                return LPDesktopRevealed;
        }
    }
    return LPDesktopCovered;
}

static void toggleDesktop(void) {
    // Only this fixed system action. No event injection, user-supplied values or shell.
    void (*send)(CFStringRef, int) = dlsym(RTLD_DEFAULT, "CoreDockSendNotification");
    if (send) send(CFSTR("com.apple.showdesktop.awake"), 0);
}

@implementation LPDesktopGesture {
    LPDesktopState _initial;
    double _progress;
    CFTimeInterval _started;
}
- (BOOL)beginSpread:(BOOL)spread {
    _initial = LPDesktopUnknown;
    _progress = 0;
    _started = CACurrentMediaTime();
    LPDesktopState state = desktopState();
    if (!spread && state != LPDesktopRevealed) return NO;
    if (state == (spread ? LPDesktopCovered : LPDesktopRevealed)) _initial = state;
    return YES;
}
- (void)updateProgress:(double)progress atRelease:(BOOL)release {
    _progress = release ? MIN(_progress, progress) : progress;
}
- (void)finishCancelled:(BOOL)cancelled {
    LPDesktopState initial = _initial;
    _initial = LPDesktopUnknown;
    if (cancelled || initial == LPDesktopUnknown || !(_progress >= 0.30 && _progress <= 1.0) ||
        CACurrentMediaTime() - _started > 3.0) return;
    if (desktopState() == initial) toggleDesktop();
}
@end
