/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "ECTextLayer.h"

@interface ECShadowTextLayer : ECTextLayer
{
@public
    id _textShadowColor; // +0x10 (@)
    CGSize _textShadowOffset; // +0x18 ({CGSize="width"d"height"d})
    BOOL _textShadowHidden; // +0x28 (B)
    double _cachedHeight; // +0x30 (d)
    double _textShadowBlur; // +0x38 (d)
}
+ (char)needsDisplayForKey:(id)key;
- (id)init;
- (void)setTextShadowHidden:(BOOL)hidden;
- (void)setFont:(void *)font;
- (void)setFontSize:(double)fontSize;
- (void)drawInContext:(CGContextRef)ctx;
- (CGSize)preferredFrameSize;
- (id)textShadowColor;
- (void)setTextShadowColor:(id)color;
- (CGSize)textShadowOffset;
- (void)setTextShadowOffset:(CGSize)offset;
- (double)textShadowBlur;
- (void)setTextShadowBlur:(double)blur;
- (BOOL)textShadowHidden;
@end
