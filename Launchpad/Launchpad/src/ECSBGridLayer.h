/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "ECGridLayer.h"

@interface ECSBGridLayer : ECGridLayer
{
@public
    double _offset; // +0x78 (d)
    NSRange _lockedRange; // +0x80 ({_NSRange="location"Q"length"Q})
    unsigned long long _placeholderIndex; // +0x90 (Q)
    BOOL _faded; // +0x98 (B)
    BOOL _centerSingleRow; // +0x99 (B)
}
+ (void)calculateIconSize:(unsigned long long *)iconSize miniIconSize:(unsigned long long *)miniIconSize forBounds:(CGRect)bounds andScaleFactor:(float)scaleFactor withNumberOfRows:(unsigned long long)rows andColumns:(unsigned long long)columns;
+ (void)calculateIconFrame:(CGRect *)iconFrame itemBounds:(CGRect *)itemBounds forBounds:(CGRect)bounds andScaleFactor:(float)scaleFactor withNumberOfRows:(unsigned long long)rows andColumns:(unsigned long long)columns;
- (id)initWithLayerSource:(id)layerSource scaleFactor:(float)scaleFactor layoutRTL:(BOOL)layoutRTL;
- (id)itemLayers;
- (id)itemsLayer;
- (BOOL)faded;
- (void)setFaded:(BOOL)faded;
- (void)_layoutItemLayers;
- (void)addItemLayer:(id)itemLayer;
- (void)insertItemLayer:(id)itemLayer atIndex:(unsigned long long)index;
- (void)moveItemLayer:(id)itemLayer toIndex:(unsigned long long)index;
- (void)removeItemLayer:(id)itemLayer;
- (CGRect)frameForItemIndex:(unsigned long long)index;
- (unsigned long long)itemIndexWithFrame:(CGRect)frame relativeToItemIndex:(unsigned long long)relativeIndex usingHysteresis:(BOOL)usingHysteresis;
- (void)purgeItemContents;
- (void)reloadItemContentsWithDataSource:(id)dataSource;
- (double)offset;
- (void)setOffset:(double)offset;
- (NSRange)lockedRange;
- (void)setLockedRange:(NSRange)lockedRange;
- (unsigned long long)placeholderIndex;
- (void)setPlaceholderIndex:(unsigned long long)placeholderIndex;
- (BOOL)centerSingleRow;
- (void)setCenterSingleRow:(BOOL)centerSingleRow;
@end
