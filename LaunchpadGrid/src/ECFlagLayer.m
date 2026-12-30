/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@interface NSObject (ECFlagLayerDockGlobals)
- (BOOL)darkDock;
@end

@interface CALayer (ECFlagLayerPrivate)
@property (nonatomic, assign) BOOL allowsGroupBlending;
@end

@implementation ECFlagLayer

- (id)initWithStyle:(unsigned long long)style {
    self = [super init];
    if (!self) {
        return nil;
    }
    _layer = [CALayer new];
    _layer.cornerRadius = 4.5;

    BOOL setColor = NO;
    CGFloat r = 0.0, g = 0.0, b = 0.0;
    if (style == 1) {
        BOOL dark = [gDockGlobals respondsToSelector:@selector(darkDock)] ? [gDockGlobals darkDock] : NO;
        if (dark) {
            r = 1.0;
            g = 224.0 / 255.0;
            b = 20.0 / 255.0;
        } else {
            r = 245.0 / 255.0;
            g = 194.0 / 255.0;
            b = 0.0;
        }
        setColor = YES;
    } else if (style == 0) {
        r = 0.0;
        g = 122.0 / 255.0;
        b = 1.0;
        setColor = YES;
    }

    if (setColor) {
        CGColorRef color = CGColorCreateGenericRGB(r, g, b, 1.0);
        _layer.backgroundColor = color;
        CGColorRelease(color);
    }

    self.allowsGroupBlending = NO;
    [self addSublayer:_layer];

    if (gEyeCandyShowBorders) {
        self.borderWidth = 1.0;
        CGColorRef red = CGColorCreateGenericRGB(1.0, 0.0, 0.0, 1.0);
        self.borderColor = red;
        CGColorRelease(red);
    }

    return self;
}

- (void)layout {
    CGRect bounds = self.bounds;
    double midX = CGRectGetMidX(bounds);
    double midY = CGRectGetMidY(bounds);
    double savedDuration = ECGetAnimationDuration();
    ECSetAnimationDuration(0.0);
    _layer.frame = CGRectMake((double)(int)(midX - 4.5), (double)(int)(midY - 4.5), 9.0, 9.0);
    if (savedDuration != 0.0) {
        ECSetAnimationDuration(savedDuration);
    }
}

@end
