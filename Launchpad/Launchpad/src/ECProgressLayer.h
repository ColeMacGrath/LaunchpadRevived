/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECProgressLayer : CAGradientLayer
{
@public
    float _progress; // +0x8 (f)
    CAGradientLayer * _progressContentLayer; // +0x10 (@"CAGradientLayer")
}
- (id)init;
- (void)setProgress:(float)progress;
- (void)layoutSublayers;
- (float)progress;
@end
