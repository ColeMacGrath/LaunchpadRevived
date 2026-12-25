/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECStatusLabelLayer : CALayer
{
@public
    ECStatusLabelDescription * _labelDescription; // +0x8 (@"ECStatusLabelDescription")
    CGRect _normalizedFrame; // +0x10 ({CGRect="origin"{CGPoint="x"d"y"d}"size"{CGSize="width"d"height"d}})
    CGRect _backgroundNormalizedFrame; // +0x30 ({CGRect="origin"{CGPoint="x"d"y"d}"size"{CGSize="width"d"height"d}})
    CGRect _lastLayoutFrame; // +0x50 ({CGRect="origin"{CGPoint="x"d"y"d}"size"{CGSize="width"d"height"d}})
    double _size; // +0x70 (d)
    float _scaleFactor; // +0x78 (f)
    BOOL _hidden; // +0x7c (B)
    CALayer * _imageLayer; // +0x80 (@"CALayer")
    CALayer * _backgroundLayer; // +0x88 (@"CALayer")
    CALayer * _shadowLayer; // +0x90 (@"CALayer")
    CALayer * _secondShadowLayer; // +0x98 (@"CALayer")
    BOOL _rightToLeft; // +0xa0 (B)
}
+ (void)initialize;
- (id)initWithMaxSize:(double)maxSize scaleFactor:(float)scaleFactor rightToLeft:(BOOL)rightToLeft;
- (void)setLabelDescription:(id)labelDescription;
- (void)setScaleFactor:(float)scaleFactor;
- (void)setRightToLeft:(BOOL)rightToLeft;
- (void)layoutForFrame:(CGRect)frame;
- (void)updateBadgeColor;
- (void)_createLayers;
- (void)_renderBadgeImage;
- (id)copyWithZone:(void *)zone;
- (id)labelDescription;
- (float)scaleFactor;
- (BOOL)rightToLeft;
@end
