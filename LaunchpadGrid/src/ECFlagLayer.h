/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECFlagLayer : CALayer
{
@public
    CALayer * _layer; // +0x8 (@"CALayer")
}
- (id)initWithStyle:(unsigned long long)style;
- (void)layout;
@end
