/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECGridLayer : CALayer
{
@public
    __weak id _layerSource; // +0x8 (@"<ECLayerSource>")
    unsigned long long _rowHeight; // +0x10 (Q)
    unsigned long long _columnWidth; // +0x18 (Q)
    unsigned long long _rowSpacing; // +0x20 (Q)
    unsigned long long _columnSpacing; // +0x28 (Q)
    long long _rows; // +0x30 (q)
    long long _columns; // +0x38 (q)
    unsigned long long _numberOfItems; // +0x40 (Q)
    NSMutableArray * _itemLayers; // +0x48 (@"NSMutableArray")
    NSRange _itemRange; // +0x50 ({_NSRange="location"Q"length"Q})
    CALayer * _clipLayer; // +0x60 (@"CALayer")
    CALayer * _itemsLayer; // +0x68 (@"CALayer")
    float _scaleFactor; // +0x70 (f)
    BOOL _autoCalcSizes; // +0x74 (B)
    BOOL _layoutRTL; // +0x75 (B)
}
- (id)initWithLayerSource:(id)layerSource scaleFactor:(float)scaleFactor layoutRTL:(BOOL)layoutRTL;
- (id)initWithLayerSource:(id)layerSource rows:(long long)rows columns:(long long)columns scaleFactor:(float)scaleFactor layoutRTL:(BOOL)layoutRTL;
- (void)setColumns:(long long)columns;
- (void)update;
- (id)itemLayerForIndex:(unsigned long long)index;
- (id)itemLayersForRange:(NSRange)range;
- (unsigned long long)itemIndexForLayer:(id)layer;
- (void)layerSourceInvalidated:(id)source;
- (void)layerSourceInvalidated:(id)source forRange:(NSRange)range;
- (void)layout;
- (void)_layoutItemLayers;
- (unsigned long long)rowHeight;
- (void)setRowHeight:(unsigned long long)rowHeight;
- (unsigned long long)columnWidth;
- (void)setColumnWidth:(unsigned long long)columnWidth;
- (unsigned long long)rowSpacing;
- (unsigned long long)columnSpacing;
- (long long)rows;
- (void)setRows:(long long)rows;
- (unsigned long long)numberOfItems;
- (long long)columns;
- (id)clipLayer;
- (id)itemsLayer;
- (id)itemLayers;
- (float)scaleFactor;
- (void)setScaleFactor:(float)scaleFactor;
- (BOOL)layoutRTL;
- (void)setLayoutRTL:(BOOL)layoutRTL;
@end
