/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation WAWindow {
    unsigned int _localWID;
    CGRect _windowFrame;
    CGRect _sysFrame;
    float _sysAlpha;
    int _sysLevel;
}

+ (void *)_animationComplete:(void *)arg1 type:(unsigned int)arg2 wid:(unsigned int)arg3 completion:(id)arg4 {
    if (arg4) {
        void (^blk)(void) = (void (^)(void))arg4;
        blk();
    }
    return NULL;
}

+ (id)cachedWindowWithExternal:(unsigned int)arg1 includeAttached:(char)arg2 {
    return nil;
}

+ (void)setSafeApertureOverride:(double)arg1 force:(char)arg2 {
}

- (id)init {
    if ((self = [super init])) {
        _sysAlpha = 1.0f;
        _windowFrame = CGRectZero;
        _sysFrame = CGRectZero;
    }
    return self;
}

- (id)initWithLocal:(unsigned int)arg1 frame:(CGRect)arg2 connection:(unsigned int)arg3 {
    if ((self = [super init])) {
        _sysAlpha = 1.0f;
        _localWID = arg1;
        _windowFrame = arg2;
        _sysFrame = arg2;
    }
    return self;
}

- (void)dealloc {
}

- (id)description {
    return [NSString stringWithFormat:@"<%@: %p wid=%u frame=%@>",
            NSStringFromClass([self class]), self, _localWID, NSStringFromRect(NSRectFromCGRect(_windowFrame))];
}

- (unsigned int)wid {
    return _localWID;
}

- (void)_setInternalWID:(unsigned int)w {
    _localWID = w;
}

- (CGRect)frame {
    return _windowFrame;
}

- (void)_setInternalFrame:(CGRect)f {
    _windowFrame = f;
    _sysFrame = f;
}

- (CGRect)systemFrame {
    return _sysFrame;
}

- (void)setSystemFrame:(CGRect)arg1 {
    _sysFrame = arg1;
    _windowFrame = arg1;
}

- (float)systemAlpha {
    return _sysAlpha;
}

- (void)setSystemAlpha:(float)arg1 {
    _sysAlpha = arg1;
}

- (void)genieTo:(CGRect)arg1 direction:(unsigned char)arg2 genie:(char)arg3 {
}

- (void)suckTo:(CGRect)arg1 suck:(char)arg2 {
}

- (void)removeWarp {
}

- (void)order:(int)arg1 otherWindow:(unsigned int)arg2 {
}

- (void)setSystemFrame:(CGRect)arg1 from:(CGRect)arg2 {
    _sysFrame = arg1;
    _windowFrame = arg1;
}

- (void)orderImmediate:(int)arg1 otherWindow:(unsigned int)arg2 with:(void *)arg3 {
    [self order:arg1 otherWindow:arg2];
}

- (void)setSystemFrameImmediate:(CGRect)arg1 with:(void *)arg2 check:(char)arg3 {
    [self setSystemFrame:arg1];
}

- (void)setSystemAlphaImmediate:(float)arg1 with:(void *)arg2 {
    [self setSystemAlpha:arg1];
}

@end
