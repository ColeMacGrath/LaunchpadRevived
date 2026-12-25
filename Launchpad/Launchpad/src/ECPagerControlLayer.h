/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECPagerControlLayer : CALayer
{
@public
    __weak ECPager * _pager; // +0x8 (@"ECPager")
    NSMutableArray * _indicatorLayers; // +0x10 (@"NSMutableArray")
    BOOL _layoutRTL; // +0x18 (B)
}
- (id)initWithPager:(id)pager layoutRTL:(BOOL)layoutRTL;
- (void)setLayoutRTL:(BOOL)layoutRTL;
- (void)layout;
- (BOOL)leftMouseDown:(id)event in:(id)layer;
- (BOOL)leftMouseDragged:(id)event in:(id)layer;
- (BOOL)leftMouseUp:(id)event in:(id)layer;
- (id)indicatorLayers;
- (BOOL)layoutRTL;
@end
