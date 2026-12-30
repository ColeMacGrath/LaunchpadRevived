/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "ECPagerLayer.h"

@interface ECSBGroupLayer : ECPagerLayer
{
@public
    __weak ECSBGroup * _group; // +0x98 (@"ECSBGroup")
    ECSBLabelLayer * _labelLayer; // +0xa0 (@"ECSBLabelLayer")
    CALayer * _labelEditLayer; // +0xa8 (@"CALayer")
    CALayer * _backdropLayer; // +0xb0 (@"CALayer")
    CALayer * _tintLayer; // +0xb8 (@"CALayer")
    CALayer * _maskLayer; // +0xc0 (@"CALayer")
    CALayer * _maskContainerLayer; // +0xc8 (@"CALayer")
    unsigned long long _numberOfColumns; // +0xd0 (Q)
    unsigned long long _numberOfRows; // +0xd8 (Q)
    unsigned int _leftMouseDown:1; // +0xe0
    unsigned int _leftKeyDownHandled:1; // +0xe0
    unsigned int _mouseDragged:1; // +0xe0
    unsigned int _mouseDownOutsideGroup:1; // +0xe0
}
- (id)initWithGroup:(id)group groupPager:(id)groupPager layoutRTL:(BOOL)layoutRTL;
- (id)pager;
- (double)preferredHeightForRowHeight:(double)rowHeight width:(double)width;
- (void)layout;
- (void)_showPagerElements:(BOOL)show;
- (void)_showItemElements:(BOOL)show;
- (void)_showItemLayers;
- (void)_removeItemLayerFilters;
- (void)_minimizePagerElements;
- (void)_minimizeItemLayers;
- (void)prepareForAnimatedShow;
- (void)animatedShow;
- (void)prepareForAnimatedHide;
- (void)animatedHide;
- (BOOL)leftMouseDown:(id)event;
- (BOOL)leftMouseDragged:(id)event;
- (BOOL)leftMouseUp:(id)event;
- (BOOL)gesture:(id)event;
- (BOOL)scrollWheel:(id)event;
- (id)group;
- (id)labelLayer;
- (id)labelEditLayer;
- (unsigned long long)numberOfColumns;
- (unsigned long long)numberOfRows;
- (id)backdropLayer;
@end
