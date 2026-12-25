/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@interface NSObject (ECStatusLabelBadgesPrivate)
- (BOOL)badgesDisabledForIdentifier:(id)identifier;
@end

@implementation ECStatusLabelDescription

+ (BOOL)statusLabelsEnabledForIdentifier:(id)identifier {
    if ([gNotificationCenterBadges respondsToSelector:@selector(badgesDisabledForIdentifier:)]) {
        return [gNotificationCenterBadges badgesDisabledForIdentifier:identifier];
    }
    return NO;
}

- (id)initWithDefaultPositioningAndString:(id)string {
    self = [self initWithString:string normalizedBounds:CGRectZero normalizedCenter:CGPointZero];
    if (self) {
        _positioning = 1;
        _type = 0;
    }
    return self;
}

- (id)initWithDebugPositioningAndString:(id)string {
    self = [self initWithString:string normalizedBounds:CGRectZero normalizedCenter:CGPointZero];
    if (self) {
        _positioning = 2;
        _type = 0;
    }
    return self;
}

- (id)initWithString:(id)string normalizedBounds:(CGRect)bounds normalizedCenter:(CGPoint)center {
    self = [super init];
    if (self) {
        if ([string length] == 0) {
            return nil;
        }
        _string = [string copy];
        _positioning = 3;
        _type = 0;
        _normalizedBounds = bounds;
        _normalizedCenter = center;
    }
    return self;
}

- (BOOL)isEqual:(id)object {
    if (!object || ![object isKindOfClass:[ECStatusLabelDescription class]]) {
        return NO;
    }
    ECStatusLabelDescription *other = (ECStatusLabelDescription *)object;
    if (![_string isEqualToString:other->_string]) {
        return NO;
    }
    if (_type != [other type]) {
        return NO;
    }
    if (_positioning == other->_positioning) {
        return YES;
    }
    if (CGRectEqualToRect(_normalizedBounds, other->_normalizedBounds) &&
        CGPointEqualToPoint(_normalizedCenter, other->_normalizedCenter)) {
        return YES;
    }
    return NO;
}

- (CGRect)normalizedBounds:(BOOL)rightToLeft normalizedCenter:(CGPoint *)outCenter {
    CGRect bounds = CGRectZero;
    CGPoint center = CGPointZero;
    if (_positioning == 3) {
        bounds = _normalizedBounds;
        center = _normalizedCenter;
    } else if (_positioning == 2) {
        bounds = CGRectMake(0.05, 0.0, 1.0, 1.08);
        center = CGPointMake(rightToLeft ? 1.0 : 0.0, 0.0);
    } else if (_positioning == 1) {
        if (rightToLeft) {
            bounds = CGRectMake(-0.01, 0.0, 1.01, 1.02);
            center = CGPointMake(0.0, 1.0);
        } else {
            bounds = CGRectMake(0.0, 0.0, 1.01, 1.02);
            center = CGPointMake(1.0, 1.0);
        }
    }
    if (outCenter) {
        *outCenter = center;
    }
    return bounds;
}

- (id)string {
    return _string;
}

- (unsigned char)type {
    return _type;
}

- (void)setType:(unsigned char)type {
    _type = type;
}

@end
