/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@interface CALayer (ECProgressLayerPrivate)
@property (nonatomic, assign) BOOL allowsHitTesting;
@end

@implementation ECProgressLayer

- (id)init {
    self = [super init];
    if (self) {
        _progressContentLayer = [CAGradientLayer new];
        _progressContentLayer.allowsHitTesting = NO;
        _progressContentLayer.name = @"thumb";
        self.sublayers = @[ _progressContentLayer ];
        self.name = @"progress";
        self.allowsHitTesting = NO;

        CGColorRef bgTop = CGColorCreateGenericRGB(50.0 / 255.0, 50.0 / 255.0, 50.0 / 255.0, 0.5);
        CGColorRef bgBottom = CGColorCreateGenericRGB(0.0, 0.0, 0.0, 0.5);
        CGColorRef borderColor = CGColorCreateGenericRGB(0.0, 0.0, 0.0, 0.3);
        self.borderColor = borderColor;
        CGColorRelease(borderColor);
        self.borderWidth = 1.0;
        self.colors = @[ (__bridge id)bgTop, (__bridge id)bgBottom ];
        CGColorRelease(bgTop);
        CGColorRelease(bgBottom);

        CGColorRef thumbTop = CGColorCreateGenericRGB(235.0 / 255.0, 235.0 / 255.0, 235.0 / 255.0, 0.8);
        CGColorRef thumbBottom = CGColorCreateGenericRGB(1.0, 1.0, 1.0, 1.0);
        CGColorRef shadowColor = CGColorCreateGenericRGB(0.0, 0.0, 0.0, 1.0);
        _progressContentLayer.colors = @[ (__bridge id)thumbTop, (__bridge id)thumbBottom ];
        _progressContentLayer.locations = nil;
        _progressContentLayer.shadowColor = shadowColor;
        _progressContentLayer.shadowRadius = 2.0;
        CGColorRelease(thumbTop);
        CGColorRelease(thumbBottom);
        CGColorRelease(shadowColor);
    }
    return self;
}

- (void)setProgress:(float)progress {
    _progress = progress;
    [self setNeedsLayout];
}

- (void)layoutSublayers {
    float p = _progress;
    if (p > 1.0f) {
        p = 1.0f;
    } else if (p == -2.0f) {
        p = 0.0f;
    }

    CGRect bounds = self.bounds;
    double rawWidth = (double)p * bounds.size.width;
    double thumbHeight = bounds.size.height - 4.0;
    double adjusted = (rawWidth >= 4.0) ? (rawWidth - 4.0) : rawWidth;
    double thumbWidth = (double)rintf((float)adjusted);
    if (p > 0.0f && thumbWidth < thumbHeight - 1.0) {
        thumbWidth = thumbHeight - 1.0;
    }

    BOOL changed = ECDisableActionsBegin();
    double x = gRightToLeft ? (bounds.size.width - (thumbWidth + 2.0)) : 2.0;
    _progressContentLayer.frame = CGRectMake(x, 2.0, thumbWidth, thumbHeight);
    self.cornerRadius = bounds.size.height * 0.5;
    _progressContentLayer.cornerRadius = thumbHeight * 0.5;
    ECDisableActionsEnd(changed);
}

- (float)progress {
    return _progress;
}

@end
