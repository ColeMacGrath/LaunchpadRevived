/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECPagerLayer : CALayer
{
@public
    __weak ECPager * _pager; // +0x8 (@"ECPager")
    ECPagerControlLayer * _controlLayer; // +0x10 (@"ECPagerControlLayer")
    CAScrollLayer * _scrollLayer; // +0x18 (@"CAScrollLayer")
    unsigned long long _currentPageIndex; // +0x20 (Q)
    double _leftMargin; // +0x28 (d)
    double _rightMargin; // +0x30 (d)
    double _topMargin; // +0x38 (d)
    double _bottomMargin; // +0x40 (d)
    double _startScrollValue; // +0x48 (d)
    CGPoint _startLocation; // +0x50 ({CGPoint="x"d"y"d})
    CGPoint _lastLocation; // +0x60 ({CGPoint="x"d"y"d})
    double _cummulativeDelta; // +0x70 (d)
    unsigned long long _lastTime; // +0x78 (Q)
    long long _pagerControlVisibility; // +0x80 (q)
    unsigned int _isDragScrolling:1; // +0x88
    unsigned int _isGestureScrolling:1; // +0x88
    dispatch_source_t _scrollWheelTimer; // +0x90 (@"NSObject<OS_dispatch_source>")
    BOOL _layoutRTL; // +0x98 (B)
}
- (id)initWithPager:(id)pager layoutRTL:(BOOL)layoutRTL;
- (void)dealloc;
- (double)scrollValue;
- (void)setScrollValue:(double)value;
- (void)setCurrentPageIndex:(unsigned long long)index;
- (void)setLayoutRTL:(BOOL)layoutRTL;
- (void)layout;
- (void)invalidate;
- (void)scrollToPageIndex:(unsigned long long)index;
- (BOOL)leftMouseDown:(id)event;
- (BOOL)leftMouseDragged:(id)event;
- (BOOL)leftMouseUp:(id)event;
- (BOOL)gesture:(id)event;
- (BOOL)scrollWheel:(id)event;
- (id)controlLayer;
- (id)scrollLayer;
- (double)leftMargin;
- (void)setLeftMargin:(double)margin;
- (double)rightMargin;
- (void)setRightMargin:(double)margin;
- (double)topMargin;
- (void)setTopMargin:(double)margin;
- (double)bottomMargin;
- (void)setBottomMargin:(double)margin;
- (unsigned long long)currentPageIndex;
- (long long)pagerControlVisibility;
- (void)setPagerControlVisibility:(long long)visibility;
- (BOOL)layoutRTL;
@end
