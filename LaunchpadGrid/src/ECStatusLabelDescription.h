/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECStatusLabelDescription : NSObject
{
@public
    unsigned char _positioning; // +0x8 (C)
    NSString * _string; // +0x10 (@"NSString")
    CGRect _normalizedBounds; // +0x18 ({CGRect="origin"{CGPoint="x"d"y"d}"size"{CGSize="width"d"height"d}})
    CGPoint _normalizedCenter; // +0x38 ({CGPoint="x"d"y"d})
    unsigned char _type; // +0x48 (C)
}
+ (BOOL)statusLabelsEnabledForIdentifier:(id)identifier;
- (id)initWithDefaultPositioningAndString:(id)string;
- (id)initWithDebugPositioningAndString:(id)string;
- (id)initWithString:(id)string normalizedBounds:(CGRect)bounds normalizedCenter:(CGPoint)center;
- (BOOL)isEqual:(id)object;
- (CGRect)normalizedBounds:(BOOL)rightToLeft normalizedCenter:(CGPoint *)outCenter;
- (id)string;
- (unsigned char)type;
- (void)setType:(unsigned char)type;
@end
