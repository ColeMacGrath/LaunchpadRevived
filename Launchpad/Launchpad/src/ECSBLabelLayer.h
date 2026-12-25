/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECSBLabelLayer : CALayer
{
@public
    ECShadowTextLayer * _textLayer; // +0x8 (@"ECShadowTextLayer")
    float _scaleFactor; // +0x10 (f)
    double _leftMargin; // +0x18 (d)
    double _rightMargin; // +0x20 (d)
    double _topMargin; // +0x28 (d)
    double _bottomMargin; // +0x30 (d)
}
- (id)initWithString:(id)string andScaleFactor:(float)scaleFactor;
- (id)string;
- (void)setString:(id)string;
- (BOOL)shadowHidden;
- (void)setShadowHidden:(BOOL)hidden;
- (void)setScaleFactor:(float)scaleFactor;
- (void)layout;
- (CGSize)preferredFrameSize;
- (float)scaleFactor;
- (id)textLayer;
- (double)leftMargin;
- (void)setLeftMargin:(double)leftMargin;
- (double)rightMargin;
- (void)setRightMargin:(double)rightMargin;
- (double)topMargin;
- (void)setTopMargin:(double)topMargin;
- (double)bottomMargin;
- (void)setBottomMargin:(double)bottomMargin;
@end
