/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface WAWindow : NSObject
{
@public
    id wid; // +0x8 ()
    id _cid; // +0xc ()
    id _tags; // +0x10 ()
    id _psn; // +0x18 ()
    id _wmWindow; // +0x20 ()
    id _frame; // +0x28 ()
    id _systemFrame; // +0x48 ()
    id cornerRadii; // +0x68 ()
    id _systemAlpha; // +0x88 ()
    id _systemLevel; // +0x8c ()
    id _brightness; // +0x90 ()
    id _displayName; // +0x98 ()
    id _options; // +0xa8 ()
    id _collection; // +0xb0 ()
}
+ (void *)_animationComplete:(void *)arg1 type:(unsigned int)arg2 wid:(unsigned int)arg3 completion:(id)arg4;
+ (id)cachedWindowWithExternal:(unsigned int)arg1 includeAttached:(char)arg2;
+ (void)setSafeApertureOverride:(double)arg1 force:(char)arg2;
- (id)description;
- (unsigned int)wid;
- (CGRect)frame;
- (id)initWithLocal:(unsigned int)arg1 frame:(CGRect)arg2 connection:(unsigned int)arg3;
- (void)dealloc;
- (CGRect)systemFrame;
- (void)setSystemFrame:(CGRect)arg1;
- (float)systemAlpha;
- (void)setSystemAlpha:(float)arg1;
- (void)genieTo:(CGRect)arg1 direction:(unsigned char)arg2 genie:(char)arg3;
- (void)suckTo:(CGRect)arg1 suck:(char)arg2;
- (void)removeWarp;
- (void)order:(int)arg1 otherWindow:(unsigned int)arg2;
- (void)setSystemFrame:(CGRect)arg1 from:(CGRect)arg2;
- (void)orderImmediate:(int)arg1 otherWindow:(unsigned int)arg2 with:(void *)arg3;
- (void)setSystemFrameImmediate:(CGRect)arg1 with:(void *)arg2 check:(char)arg3;
- (void)setSystemAlphaImmediate:(float)arg1 with:(void *)arg2;
- (id)init;
@end
