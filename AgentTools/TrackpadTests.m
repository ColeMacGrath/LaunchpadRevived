// Compile the private callback in isolation. Never connect to a device or start a reader.
#import "PrivateTrackpad.m"
#import <assert.h>

static void frame(size_t count, int state) {
    Contact contacts[6] = {0};
    assert(count <= 6);
    for (size_t i = 0; i < count; i++) {
        contacts[i].state = state;
        contacts[i].x = 0.1f * i;
        contacts[i].y = 0.3f;
    }
    readContacts(NULL, count ? contacts : NULL, count, 0, 0);
}

int main(void) {
    @autoreleasepool {
        NSMutableArray *counts = [NSMutableArray array];
        acceptFrame = ^(NSInteger fingers, double x, double y, double radius, double time) {
            [counts addObject:@(fingers)];
        };
        atomic_store(&ready, true);

        // A partial lift and replacement cannot begin a second gesture.
        frame(4, 4);
        frame(3, 4);
        frame(4, 4);
        frame(0, 0);
        // Inactive records also count as a full lift.
        frame(5, 4);
        frame(4, 4);
        frame(2, 4);
        frame(2, 5);
        // Too many contacts cancel once, then wait for a fresh hand.
        frame(4, 4);
        frame(6, 4);
        frame(4, 4);
        frame(0, 0);
        frame(4, 4);
        frame(0, 0);

        dispatch_async(dispatch_get_main_queue(), ^{
            NSArray *expected = @[@4, @0, @5, @4, @0, @4, @6, @4, @0];
            assert([counts isEqualToArray:expected]);
            puts("Trackpad release checks passed");
            exit(0);
        });
        dispatch_main();
    }
}
