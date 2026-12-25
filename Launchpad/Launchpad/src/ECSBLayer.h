/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "ECPagerLayer.h"

@interface ECSBLayer : ECPagerLayer
{
@public
    CALayer * _noResultsContainerLayer; // +0x98 (@"CALayer")
    ECShadowTextLayer * _noResultsLayer; // +0xa0 (@"ECShadowTextLayer")
    NSString * _searchString; // +0xa8 (@"NSString")
    ECTextInputLayer * _searchTextInputLayer; // +0xb0 (@"ECTextInputLayer")
    double _zoomFactor; // +0xb8 (d)
    long long _zoomStyle; // +0xc0 (q)
    float _scaleFactor; // +0xc8 (f)
    unsigned long long _numberOfRowsPerPage; // +0xd0 (Q)
    unsigned long long _numberOfColumnsPerPage; // +0xd8 (Q)
    dispatch_source_t _searchStringTimer; // +0xe0 (@"NSObject<OS_dispatch_source>")
    dispatch_source_t _pageChangeTimer; // +0xe8 (@"NSObject<OS_dispatch_source>")
    unsigned int _searchStringBeingSet:1; // +0xf0
    unsigned int _leftMouseDown:1; // +0xf0
    unsigned int _keyDownHandled:1; // +0xf0
    unsigned int _mouseDragged:1; // +0xf0
}
+ (void)calculateIconSize:(unsigned long long *)iconSize miniIconSize:(unsigned long long *)miniIconSize forBounds:(CGRect)bounds andScaleFactor:(float)scaleFactor usingLeftMargin:(double)leftMargin rightMargin:(double)rightMargin topMargin:(double)topMargin bottomMargin:(double)bottomMargin zoomStyle:(long long)zoomStyle zoomFactor:(double)zoomFactor withNumberOfRows:(unsigned long long)rows andColumns:(unsigned long long)columns;
- (id)initWithPager:(id)pager scaleFactor:(float)scaleFactor layoutRTL:(BOOL)layoutRTL;
- (void)dealloc;
- (void)setSearchString:(id)searchString;
- (void)setScrollValue:(double)scrollValue;
- (void)setZoomFactor:(double)zoomFactor;
- (double)adjustedLeftMargin;
- (double)adjustedRightMargin;
- (double)adjustedTopMargin;
- (double)adjustedBottomMargin;
- (void)setScaleFactor:(float)scaleFactor;
- (void)setCurrentPageIndex:(unsigned long long)pageIndex;
- (void)observeValueForKeyPath:(id)keyPath ofObject:(id)object change:(id)change context:(void *)context;
- (BOOL)keyDown:(id)event;
- (BOOL)keyUp:(id)event;
- (void)cancelTimers;
- (void)layout;
- (BOOL)leftMouseDown:(id)event;
- (BOOL)leftMouseDragged:(id)event;
- (BOOL)leftMouseUp:(id)event;
- (BOOL)gesture:(id)event;
- (BOOL)scrollWheel:(id)event;
- (BOOL)leftMouseDown:(id)event in:(id)layer;
- (BOOL)leftMouseUp:(id)event in:(id)layer;
- (BOOL)dragEntered:(id)event;
- (BOOL)dragExited:(id)event;
- (id)searchString;
- (id)searchTextInputLayer;
- (id)noResultsLayer;
- (double)zoomFactor;
- (long long)zoomStyle;
- (void)setZoomStyle:(long long)zoomStyle;
- (float)scaleFactor;
- (unsigned long long)numberOfRowsPerPage;
- (void)setNumberOfRowsPerPage:(unsigned long long)rows;
- (unsigned long long)numberOfColumnsPerPage;
- (void)setNumberOfColumnsPerPage:(unsigned long long)columns;
@end
