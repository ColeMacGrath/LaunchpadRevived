/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECPagerIndicatorLayer : CALayer
{
@public
    unsigned long long _index; // +0x8 (Q)
    long long _state; // +0x10 (q)
    CALayer * _layer; // +0x18 (@"CALayer")
    id _onColor; // +0x20 (@)
    id _offColor; // +0x28 (@)
    id _onImage; // +0x30 (@)
    id _offImage; // +0x38 (@)
}
- (id)init;
- (void)setState:(long long)state;
- (void)layout;
- (unsigned long long)index;
- (void)setIndex:(unsigned long long)index;
- (long long)state;
- (id)onImage;
- (void)setOnImage:(id)onImage;
- (id)offImage;
- (void)setOffImage:(id)offImage;
@end
