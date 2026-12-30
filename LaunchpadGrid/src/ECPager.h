/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECPager : NSObject
{
@public
    ECPagerLayer * _layer; // +0x8 (@"ECPagerLayer")
    __weak id _pagerSource; // +0x10 (@"<ECPagerSource>")
    NSMutableArray * _pages; // +0x18 (@"NSMutableArray")
    BOOL _disableScrolling; // +0x20 (B)
    BOOL _layoutRTL; // +0x21 (B)
}
- (id)initWithPagerSource:(id)pagerSource layoutRTL:(BOOL)layoutRTL;
- (unsigned long long)currentPageIndex;
- (void)setCurrentPageIndex:(unsigned long long)index;
- (double)leftPageMargin;
- (void)setLeftPageMargin:(double)margin;
- (double)rightPageMargin;
- (void)setRightPageMargin:(double)margin;
- (double)topPageMargin;
- (void)setTopPageMargin:(double)margin;
- (double)bottomPageMargin;
- (void)setBottomPageMargin:(double)margin;
- (Class)pagerLayerClass;
- (long long)pagerControlVisibility;
- (void)setPagerControlVisibility:(long long)visibility;
- (void)setLayoutRTL:(BOOL)layoutRTL;
- (void)layout;
- (void)invalidate;
- (void)willChangeToPageIndex:(unsigned long long)index;
- (void)didChangeToPageIndex:(unsigned long long)index;
- (BOOL)leftMouseDragged:(id)event in:(id)layer;
- (BOOL)navigate:(long long)direction withEvent:(id)event;
- (id)layer;
- (id)pagerSource;
- (void)setPagerSource:(id)pagerSource;
- (id)pages;
- (BOOL)disableScrolling;
- (void)setDisableScrolling:(BOOL)disableScrolling;
- (BOOL)layoutRTL;
@end
