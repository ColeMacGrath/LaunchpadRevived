/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@interface CALayer (ECPagerIndicatorPrivate)
@property (nonatomic, assign) BOOL allowsHitTesting;
@end

@implementation ECPagerIndicatorLayer

- (id)init {
    self = [super init];
    if (self) {
        _onColor = CFBridgingRelease(CGColorCreateGenericGray(1.0, 1.0));
        _offColor = CFBridgingRelease(CGColorCreateGenericGray(1.0, 0.2));
        _state = 0;

        _layer = [CALayer new];
        _layer.allowsHitTesting = NO;
        _layer.backgroundColor = (__bridge CGColorRef)_offColor;
        [self addSublayer:_layer];

        if (gEyeCandyShowBorders) {
            self.borderWidth = 1.0;
            CGColorRef red = CGColorCreateGenericRGB(1.0, 0.0, 0.0, 1.0);
            self.borderColor = red;
            CGColorRelease(red);
        }
    }
    return self;
}

- (void)setState:(long long)state {
    if (_state == state) {
        return;
    }
    _state = state;
    if (_onImage && _offImage) {
        _layer.contents = (state == 1) ? _onImage : _offImage;
        _layer.minificationFilter = kCAFilterTrilinear;
        _layer.backgroundColor = NULL;
    } else {
        _layer.contents = nil;
        _layer.minificationFilter = kCAFilterLinear;
        _layer.backgroundColor = (__bridge CGColorRef)((state == 1) ? _onColor : _offColor);
    }
}

- (void)layout {
    CGRect bounds = self.bounds;
    if (_onImage && _offImage) {
        _layer.frame = CGRectInset(bounds, 1.0, 1.0);
    } else {
        double x = (double)(int)((bounds.size.width - 8.0) * 0.5);
        double y = (double)(int)((bounds.size.height - 8.0) * 0.5);
        _layer.cornerRadius = 4.0;
        _layer.frame = CGRectMake(x, y, 8.0, 8.0);
    }
}

- (unsigned long long)index {
    return _index;
}

- (void)setIndex:(unsigned long long)index {
    _index = index;
}

- (long long)state {
    return _state;
}

- (id)onImage {
    return _onImage;
}

- (void)setOnImage:(id)onImage {
    _onImage = onImage;
}

- (id)offImage {
    return _offImage;
}

- (void)setOffImage:(id)offImage {
    _offImage = offImage;
}

@end
