#import <AppKit/AppKit.h>
#import <ApplicationServices/ApplicationServices.h>
#import "LPStandaloneAppDelegate.h"

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        // A running app can keep reading cached AX trust after being added/removed
        // in System Settings; a fresh process gets macOS's live answer.
        if (argc == 2 && strcmp(argv[1], "--check-shortcut-access") == 0) {
            return AXIsProcessTrusted() ? 0 : 1;
        }
        NSApplication *app = [NSApplication sharedApplication];
        // Accessory policy: shows menu bar item & fullscreen overlay without stealing Dock space,
        // while still supporting clicking Launchpad.app in /Applications or Dock to toggle!
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        LPStandaloneAppDelegate *delegate = [[LPStandaloneAppDelegate alloc] init];
        app.delegate = delegate;
        [app run];
    }
    return 0;
}
