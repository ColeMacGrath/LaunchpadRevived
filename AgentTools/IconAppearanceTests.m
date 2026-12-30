// Standalone local regression check. No fixture setters or theme numbers ship in either app.
#import "LPIconAppearance.h"

@interface LPIconAppearance (Fixture)
- (instancetype)initWithConfiguration:(id)configuration;
@end

@protocol LPStyleFixture <NSObject>
- (id)currentIconAppearanceConfiguration;
- (void)setIconAppearanceTheme:(unsigned)theme;
- (void)setAppearanceTheme:(unsigned)theme;
- (void)setIconTintColorName:(unsigned)name;
@end

static void require(BOOL condition, NSString *message) {
    if (!condition) {
        fprintf(stderr, "%s\n", message.UTF8String);
        exit(1);
    }
}

static NSData *bitmap(id image, size_t pixels) {
    CGImageRef cg = (__bridge CGImageRef)image;
    require(cg && CGImageGetWidth(cg) == pixels && CGImageGetHeight(cg) == pixels, @"Incorrect bitmap dimensions");
    NSData *data = CFBridgingRelease(CGDataProviderCopyData(CGImageGetDataProvider(cg)));
    require(data.length >= pixels * pixels * 4, @"Incomplete icon data");
    const unsigned char *bytes = data.bytes;
    BOOL visible = NO;
    for (NSUInteger i = 3; i < data.length; i += 4) {
        if (bytes[i]) { visible = YES; break; }
    }
    require(visible, @"Empty icon");
    return data;
}

int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        LPIconAppearance *initial = [LPIconAppearance refresh];
        require(initial == [LPIconAppearance refresh], @"Unchanged style should reuse the same snapshot");
        id<LPStyleFixture> workspace = (id)NSWorkspace.sharedWorkspace;
        require([workspace respondsToSelector:@selector(currentIconAppearanceConfiguration)], @"Missing test interface");
        id original = [workspace currentIconAppearanceConfiguration];
        id<LPStyleFixture> fixture = [original copy];
        require(fixture && fixture != original && [fixture respondsToSelector:@selector(setIconAppearanceTheme:)]
                && [fixture respondsToSelector:@selector(setAppearanceTheme:)]
                && [fixture respondsToSelector:@selector(setIconTintColorName:)], @"Expected a private configuration copy");

        // These values are for the macOS 27 test host only. Never call save on a configuration.
        NSMutableSet *keys = [NSMutableSet set];
        NSMutableSet *largeIcons = [NSMutableSet set], *folderIcons = [NSMutableSet set];
        NSMutableSet *mapIcons = [NSMutableSet set];
        NSURL *maps = [NSURL fileURLWithPath:@"/System/Applications/Maps.app"];
        NSURL *photos = [NSURL fileURLWithPath:@"/System/Applications/Photos.app"];
        for (NSNumber *style in @[@1, @2, @4, @5, @7, @8, @8]) {
            [fixture setIconAppearanceTheme:style.unsignedIntValue];
            [fixture setIconTintColorName:keys.count == 6 ? 2 : 0];
            LPIconAppearance *snapshot = [[LPIconAppearance alloc] initWithConfiguration:fixture];
            [keys addObject:snapshot.cacheKey];
            [snapshot renderURL:photos calendar:NO large:240 mini:56 images:^(id large, id mini) {
                [largeIcons addObject:bitmap(large, 240)];
                [folderIcons addObject:bitmap(mini, 56)];
            }];
            // Exercise another pixel size so warming Photos cannot hide a placeholder bug.
            [snapshot renderURL:maps calendar:NO large:196 mini:46 images:^(id large, id mini) {
                [mapIcons addObject:bitmap(large, 196)];
                bitmap(mini, 46);
            }];
            [snapshot renderURL:nil calendar:YES large:240 mini:56 images:^(id large, id mini) {
                bitmap(large, 240);
                bitmap(mini, 56);
            }];
        }
        require(keys.count == 7 && mapIcons.count == 7 && largeIcons.count == 7 && folderIcons.count == 7, @"Style or tint lost in rendering");
        [fixture setIconAppearanceTheme:0];
        for (unsigned background = 0; background <= 1; ++background) {
            [fixture setAppearanceTheme:background];
            LPIconAppearance *automatic = [[LPIconAppearance alloc] initWithConfiguration:fixture];
            [fixture setIconAppearanceTheme:background + 1];
            LPIconAppearance *explicit = [[LPIconAppearance alloc] initWithConfiguration:fixture];
            require([automatic.cacheKey isEqual:explicit.cacheKey], @"Automatic appearance did not resolve");
            [fixture setIconAppearanceTheme:0];
        }
        require(initial == [LPIconAppearance refresh], @"Test changed the active appearance");
        puts("Passed native app, folder and Calendar renders, tint changes and automatic light/dark resolution");
    }
}
