/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECImageGridLayer : CALayer
{
@public
    __weak id _layerSource; // +0x8 (@"<ECLayerSource>")
    unsigned long long _rowHeight; // +0x10 (Q)
    unsigned long long _columnWidth; // +0x18 (Q)
    unsigned long long _spacing; // +0x20 (Q)
    long long _rows; // +0x28 (q)
    long long _columns; // +0x30 (q)
    unsigned long long _numberOfItems; // +0x38 (Q)
    NSMutableArray * _itemLayers; // +0x40 (@"NSMutableArray")
    NSRange _itemRange; // +0x48 ({_NSRange="location"Q"length"Q})
    float _scaleFactor; // +0x58 (f)
    CAScrollLayer * _itemsLayer; // +0x60 (@"CAScrollLayer")
    BOOL _layoutRTL; // +0x68 (B)
}
+ (unsigned long long)iconSizeForBounds:(CGRect)bounds withNumberOfRows:(unsigned long long)rows andColumns:(unsigned long long)columns withSpacing:(unsigned long long)spacing;
- (id)initWithLayerSource:(id)layerSource rows:(long long)rows columns:(long long)columns spacing:(unsigned long long)spacing scaleFactor:(float)scaleFactor layoutRTL:(BOOL)layoutRTL;
- (void)setScaleFactor:(float)scaleFactor;
- (void)setLayoutRTL:(BOOL)layoutRTL;
- (void)_layoutItemLayers;
- (void)layout;
- (void)scrollToTop;
- (void)scrollToAvailableSpace;
- (id)itemLayerAtIndex:(unsigned long long)index;
- (void)layerSourceInvalidated:(id)source;
- (id)layerSource;
- (void)setLayerSource:(id)layerSource;
- (unsigned long long)numberOfItems;
- (float)scaleFactor;
- (BOOL)layoutRTL;
@end
