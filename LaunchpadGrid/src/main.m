#import "LaunchpadMaster.h"
#import "LPIconAppearance.h"
#import <AppKit/AppKit.h>
#import <unistd.h>
#import "LPDesktopGesture.h"

@interface LPCurveEvent : NSObject
@property BOOL canceled, reversed, movedEnough;
@property float progress, velocity;
@property long long gesture;
@end
@implementation LPCurveEvent
- (float)intendedProgress {
    return self.reversed ? -self.progress : self.progress;
}
@end

@interface LPStandaloneAppDelegate : NSObject <NSApplicationDelegate>
@property(nonatomic, strong) LPSpringboard *springboard;
@end
@implementation LPStandaloneAppDelegate {
    CGRect _lastDisplayBounds;
    CGDirectDisplayID _lastDisplayID;
    CFTimeInterval _lastCmdQTime, lastPacket;
    int current;
    double base, previous, speed, lastTime;
    LPCurveEvent *sample;
    NSTimer *timeout;
    LPDesktopGesture *desktop;
}
- (void)end:(BOOL)cancel {
    [timeout invalidate];
    timeout = nil;
    if (!current)
        return;
    current = 0;
    if (desktop) {
        [desktop finishCancelled:cancel || self.springboard.visible];
        desktop = nil;
        return;
    }
    sample.canceled = cancel;
    sample.movedEnough = !cancel && (previous >= 0.25 || speed > 0.45);
    [self.springboard fluidGestureEnd:sample];
    sample = nil;
}
// The controller owns the only write end. No global event or notification channel.
- (void)receive:(NSData *)packet {
    if (packet.length != 16)
        return;
    uint32_t fields[2];
    uint64_t tick;
    [packet getBytes:fields length:8];
    [packet getBytes:&tick range:NSMakeRange(8, 8)];
    unsigned int tag = fields[0], mag = fields[1];
    if (tag > 8 || mag > 100000 || !tick || (tag == 8 && mag != 0))
        return;
    int phase = (int)(tag / 2), dir = (int)(tag % 2);
    double now = CACurrentMediaTime(), t = tick / 1e6;
    if (t < lastPacket || fabs(now - t) > 1.0)
        return;
    lastPacket = t;
    if (tag == 8) {
        [self end:YES];
        [self toggle:nil];
        return;
    }
    LPSpringboard *sb = self.springboard;
    if (phase == 0) {
        [self end:YES];
        // Decide once. A grid dismissal must never turn into Show Desktop mid-spread.
        BOOL visible = [sb visible];
        double vis = visible ? [sb visibility] : 0.0;
        if (visible && ((!dir && vis >= .99) || (dir && vis <= .01))) return;
        if (!visible) {
            LPDesktopGesture *candidate = [LPDesktopGesture new];
            if ([candidate beginSpread:dir != 0]) desktop = candidate;
        }
        if (!desktop) {
            previous = base = dir ? 1 - vis : vis;
            lastTime = t;
            speed = 0;
            sample = [LPCurveEvent new];
            sample.gesture = dir ? 5 : 6;
            sample.reversed = dir;
            sample.progress = base;
            sample.movedEnough = YES;
            if (![sb fluidGestureStart:sample]) {
                sample = nil;
                return;
            }
        }
        current = dir + 1;
        timeout = [NSTimer scheduledTimerWithTimeInterval:3
                                                  repeats:NO
                                                    block:^(NSTimer *timer) {
                                                        [self end:YES];
                                                    }];
    }
    if (current != dir + 1)
        return;
    timeout.fireDate = [NSDate dateWithTimeIntervalSinceNow:3];
    if (desktop) {
        if (phase == 1 || phase == 2) [desktop updateProgress:mag / 100000.0 atRelease:phase == 2];
        if (phase >= 2) [self end:phase == 3];
        return;
    }
    // Release includes the desktop displacement check. Keep the grid on its last animated sample.
    if (phase == 1) {
        double p = fmin(1.0, base + mag / 100000.0), dt = t - lastTime;
        if (dt > .001)
            speed = .65 * speed + .35 * (p - previous) / dt;
        lastTime = t;
        previous = p;
        sample.progress = p;
        sample.velocity = fmax(-24, fmin(24, dir ? -speed : speed));
        [sb fluidGestureProgress:sample];
    }
    if (phase >= 2)
        [self end:phase == 3];
}
- (void)toggle:(id)sender {
    [self.springboard toggleForReason:1];
}
- (void)applicationDidFinishLaunching:(NSNotification *)note {
    [LPIconAppearance refresh];
    LPInitSpringboardGlobals();
    self.springboard = [[LPSpringboard alloc] initWithEnvironment:nil];
    gActiveSpringboard = self.springboard;
    [self.springboard start];
    [self.springboard activate];
    // Read exactly one fixed-width record at a time. A closed pipe ends this helper.
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INTERACTIVE, 0), ^{
        while (YES) {
            @autoreleasepool {
                uint8_t packet[16];
                size_t used = 0;
                while (used < sizeof(packet)) {
                    ssize_t got = read(STDIN_FILENO, packet + used, sizeof(packet) - used);
                    if (got < 0 && errno == EINTR)
                        continue;
                    if (got <= 0) {
                        dispatch_async(dispatch_get_main_queue(), ^{
                            [NSApp terminate:nil];
                        });
                        return;
                    }
                    used += (size_t)got;
                }
                NSData *record = [NSData dataWithBytes:packet length:sizeof(packet)];
                dispatch_sync(dispatch_get_main_queue(), ^{
                    [self receive:record];
                });
            }
        }
    });
    NSMenu *main = [NSMenu new];
    NSMenuItem *top = [NSMenuItem new];
    [main addItem:top];
    NSMenu *menu = [NSMenu new];
    top.submenu = menu;
    [menu addItemWithTitle:@"Quit Classic Launchpad" action:@selector(_menuQuit:) keyEquivalent:@"q"].target = self;
    NSApp.mainMenu = main;

    // Monitor display reconfiguration (only fire displayChanged when actual display ID or resolution changes,
    // NOT when visibleFrame shifts due to Menu Bar / Dock presentation options!)
    _lastDisplayID = [self.springboard display];
    _lastDisplayBounds = CGDisplayBounds(_lastDisplayID);
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(_screenParamsChanged:)
                                                 name:NSApplicationDidChangeScreenParametersNotification
                                               object:nil];

    // Dismiss Launchpad immediately when the user switches apps, launches an app from Dock/Spotlight,
    // or brings up Spotlight / Cmd+Tab App Switcher.
    {
        NSNotificationCenter *wsNC = [[NSWorkspace sharedWorkspace] notificationCenter];
        [wsNC addObserver:self
                 selector:@selector(_workspaceDidActivateApplication:)
                     name:NSWorkspaceDidActivateApplicationNotification
                   object:nil];
        [wsNC addObserver:self
                 selector:@selector(_workspaceWillLaunchApplication:)
                     name:NSWorkspaceWillLaunchApplicationNotification
                   object:nil];
        [wsNC addObserver:self
                 selector:@selector(_activeSpaceDidChange:)
                     name:NSWorkspaceActiveSpaceDidChangeNotification
                   object:nil];
        NSWindow *overlayWin = [[self.springboard containerWindow] nsWindow];
        if (overlayWin) {
            [[NSNotificationCenter defaultCenter] addObserver:self
                                                     selector:@selector(_overlayWindowDidResignKey:)
                                                         name:NSWindowDidResignKeyNotification
                                                       object:overlayWin];
        }
    }
}
- (BOOL)applicationShouldHandleReopen:(NSApplication *)app hasVisibleWindows:(BOOL)flag {
    [self toggle:nil];
    return NO;
}
- (void)applicationWillTerminate:(NSNotification *)note {

    [self.springboard invalidate];
}
- (BOOL)_isSystemAuthApp:(NSRunningApplication *)app {
    NSString *bid = app.bundleIdentifier;
    if (!bid.length)
        return NO;
    return [bid isEqualToString:@"com.apple.SecurityAgent"] || [bid isEqualToString:@"com.apple.CoreServicesUIAgent"] ||
           [bid isEqualToString:@"com.apple.LocalAuthentication.UIAgent"] ||
           [bid isEqualToString:@"com.apple.authorizationhost"] ||
           [bid isEqualToString:@"com.apple.UserNotificationCenter"];
}

- (void)_dismissLaunchpadIfExternal {
    if (!self.springboard || ![self.springboard visible])
        return;
    if ([self.springboard hasActiveDeletionAction])
        return;
    if ([self.springboard dragging])
        return;
    // A late release must not settle an interrupted pinch back to visible.
    [self end:YES];
    _lastCmdQTime = 0.0;
    [self.springboard dismissForReason:1];
}

- (void)_activeSpaceDidChange:(NSNotification *)note {
    // Another display may have switched independently.
    NSWindow *overlay = [[self.springboard containerWindow] nsWindow];
    if ([self.springboard visible] && !overlay.isOnActiveSpace)
        [self _dismissLaunchpadIfExternal];
}

- (void)_workspaceDidActivateApplication:(NSNotification *)note {
    NSRunningApplication *app = note.userInfo[NSWorkspaceApplicationKey];
    if (!app || app.processIdentifier == getpid())
        return;
    if ([self _isSystemAuthApp:app])
        return;
    [self _dismissLaunchpadIfExternal];
}

- (void)_workspaceWillLaunchApplication:(NSNotification *)note {
    NSRunningApplication *app = note.userInfo[NSWorkspaceApplicationKey];
    if (!app || app.processIdentifier == getpid())
        return;
    if (app.activationPolicy != NSApplicationActivationPolicyRegular)
        return;
    if ([self _isSystemAuthApp:app])
        return;
    [self _dismissLaunchpadIfExternal];
}

- (void)_overlayWindowDidResignKey:(NSNotification *)note {
    (void)note;
    if (!self.springboard || ![self.springboard visible])
        return;
    if ([self.springboard hasActiveDeletionAction])
        return;
    // Defer one tick so key transfers to our own windows (e.g. _dragWindow during icon drag) settle first.
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!self.springboard || ![self.springboard visible])
            return;
        if ([self.springboard hasActiveDeletionAction])
            return;
        if ([NSApp keyWindow] != nil)
            return;
        NSRunningApplication *front = [[NSWorkspace sharedWorkspace] frontmostApplication];
        if (front && [self _isSystemAuthApp:front])
            return;
        [self _dismissLaunchpadIfExternal];
    });
}

- (void)resetCmdQGuard {
    _lastCmdQTime = 0.0;
}

- (void)_menuQuit:(id)sender {
    NSEvent *ev = [NSApp currentEvent];
    BOOL isKeyEvent = (ev && ev.type == NSEventTypeKeyDown);
    if (self.springboard && [self.springboard visible] && isKeyEvent) {
        if (ev.isARepeat) {
            return;
        }
        CFTimeInterval now = CACurrentMediaTime();
        if (_lastCmdQTime > 0.0 && (now - _lastCmdQTime) <= 1.5) {
            _lastCmdQTime = 0.0;
            [NSApp terminate:sender];
            return;
        }
        _lastCmdQTime = now;
        return;
    }
    _lastCmdQTime = 0.0;
    [NSApp terminate:sender];
}

- (void)applicationDidResignActive:(NSNotification *)notification {
    (void)notification;
    if ([self.springboard visible]) {
        NSRunningApplication *front = [[NSWorkspace sharedWorkspace] frontmostApplication];
        if (![self.springboard hasActiveDeletionAction] && (!front || ![self _isSystemAuthApp:front])) {
            [self _dismissLaunchpadIfExternal];
        }
    } else {
        WALayerKitWindow *win = [self.springboard containerWindow];
        if ([win respondsToSelector:@selector(setMenuBarCoverOpacity:animated:duration:timingFunction:)]) {
            [win setMenuBarCoverOpacity:0.0f animated:NO duration:0.0 timingFunction:nil];
        }
    }
}

- (void)_screenParamsChanged:(NSNotification *)note {
    (void)note;
    CGDirectDisplayID curID = [self.springboard display];
    CGRect curBounds = CGDisplayBounds(curID);
    if (curID != _lastDisplayID || !CGRectEqualToRect(curBounds, _lastDisplayBounds)) {
        _lastDisplayID = curID;
        _lastDisplayBounds = curBounds;
        [self.springboard displayChanged];
    }
}

@end
int main(void) {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        __attribute__((objc_precise_lifetime)) LPStandaloneAppDelegate *d = [LPStandaloneAppDelegate new];
        app.delegate = d;
        [app run];
    }
    return 0;
}
