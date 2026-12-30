/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECSBItemLayer : CALayer
{
@public
    __weak ECSBItem * _item; // +0x8 (@"ECSBItem")
    CALayer * _transformLayer; // +0x10 (@"CALayer")
    CALayer * _jitterLayer; // +0x18 (@"CALayer")
    CALayer * _imageLayer; // +0x20 (@"CALayer")
    ECSBLabelLayer * _labelLayer; // +0x28 (@"ECSBLabelLayer")
    CALayer * _backdropLayer; // +0x30 (@"CALayer")
    CALayer * _tintLayer; // +0x38 (@"CALayer")
    CALayer * _selectionLayer; // +0x40 (@"CALayer")
    CALayer * _closeboxLayer; // +0x48 (@"CALayer")
    CALayer * _notFoundLayer; // +0x50 (@"CALayer")
    CALayer * _restrictedLayer; // +0x58 (@"CALayer")
    ECFlagLayer * _flagLayer; // +0x60 (@"ECFlagLayer")
    ECProgressLayer * _progressLayer; // +0x68 (@"ECProgressLayer")
    ECSBProgressLabelLayer * _progressLabelLayer; // +0x70 (@"ECSBProgressLabelLayer")
    ECStatusLabelLayer * _statusLayer; // +0x78 (@"ECStatusLabelLayer")
    CGSize _customImageSize; // +0x80 ({CGSize="width"d"height"d})
    id _closeboxActionBlock; // +0x90 (@?)
    float _scaleFactor; // +0x98 (f)
    unsigned int _highlighted:1; // +0x9c
    unsigned int _selected:1; // +0x9c
    unsigned int _darkened:1; // +0x9c
    unsigned int _faded:1; // +0x9c
    unsigned int _magnified:1; // +0x9c
    unsigned int _jittering:1; // +0x9c
    unsigned int _flagged:1; // +0x9c
    unsigned int _disableLayout:1; // +0x9c
    unsigned int _needsUpdate:1; // +0x9d
    unsigned int _visible:1; // +0x9d
    unsigned int _closeboxVisible:1; // +0x9d
    unsigned int _statusVisible:1; // +0x9d
    unsigned int _notFound:1; // +0x9d
    unsigned int _deletable:1; // +0x9d
    unsigned int _recentlyAdded:1; // +0x9d
    unsigned int _inClosebox:1; // +0x9d
    unsigned int _internalDisableLayout:1; // +0x9e
    unsigned int _isRestricted:1; // +0x9e
    unsigned int _isBeta:1; // +0x9e
    BOOL isRestricted; // +0x9f (B)
    BOOL _layoutRTL; // +0xa0 (B)
    NSString * _title; // +0xa8 (@"NSString")
}
+ (void)calculateIconSize:(unsigned long long *)iconSize miniIconSize:(unsigned long long *)miniIconSize forBounds:(CGRect)bounds andScaleFactor:(float)scaleFactor;
+ (void)calculateIconFrame:(CGRect *)iconFrame forBounds:(CGRect)bounds andScaleFactor:(float)scaleFactor;
- (id)initWithScaleFactor:(float)scaleFactor layoutRTL:(BOOL)layoutRTL;
- (void)setHighlighted:(BOOL)highlighted;
- (void)setSelected:(BOOL)selected;
- (BOOL)darkened;
- (void)setDarkened:(BOOL)darkened;
- (BOOL)darkenedForDrop;
- (void)setDarkenedForDrop:(BOOL)darkened;
- (BOOL)faded;
- (void)setFaded:(BOOL)faded;
- (BOOL)magnified;
- (void)setMagnified:(BOOL)magnified;
- (BOOL)jittering;
- (void)setJittering:(BOOL)jittering;
- (BOOL)flagged;
- (void)setFlagged:(BOOL)flagged;
- (BOOL)visible;
- (void)setVisible:(BOOL)visible;
- (BOOL)closeboxVisible;
- (void)setCloseboxVisible:(BOOL)visible;
- (BOOL)statusVisible;
- (void)setStatusVisible:(BOOL)visible;
- (void)setTitle:(id)title;
- (void)_setTitle:(id)title;
- (id)icon;
- (void)setIcon:(id)icon;
- (id)progress;
- (void)setProgress:(id)progress;
- (id)status;
- (void)setStatus:(id)status;
- (void)setNotFound:(BOOL)notFound;
- (void)setRecentlyAdded:(BOOL)recentlyAdded;
- (void)setIsBeta:(BOOL)isBeta;
- (void)setScaleFactor:(float)scaleFactor;
- (void)setIsRestricted:(BOOL)restricted;
- (id)description;
- (BOOL)isGroupItem;
- (void)setContentFromDataSource:(id)dataSource atIndex:(unsigned long long)index withItemInfo:(id)itemInfo;
- (void)_makeSelectionLayer;
- (void)_makeCloseBoxLayer;
- (void)_makeBackdropLayer;
- (CGRect)_selectionFrame;
- (CGRect)_closeboxFrame;
- (double)_backdropInsetForFrame:(CGRect)frame;
- (CGRect)_backdropFrame;
- (double)_baselineImageOpacity;
- (void)layout;
- (void)applyProgressFilter;
- (void)purgeItemContents;
- (void)reloadItemContentsWithDataSource:(id)dataSource atIndex:(unsigned long long)index;
- (BOOL)leftMouseDown:(id)event in:(id)layer;
- (BOOL)leftMouseDragged:(id)event in:(id)layer;
- (BOOL)leftMouseUp:(id)event in:(id)layer;
- (id)item;
- (void)setItem:(id)item;
- (id)imageLayer;
- (id)labelLayer;
- (CGSize)customImageSize;
- (void)setCustomImageSize:(CGSize)size;
- (BOOL)highlighted;
- (BOOL)selected;
- (BOOL)disableLayout;
- (void)setDisableLayout:(BOOL)disableLayout;
- (BOOL)needsUpdate;
- (void)setNeedsUpdate:(BOOL)needsUpdate;
- (id)progressLabelLayer;
- (id)title;
- (BOOL)notFound;
- (BOOL)deletable;
- (void)setDeletable:(BOOL)deletable;
- (BOOL)recentlyAdded;
- (BOOL)isBeta;
- (id)closeboxActionBlock;
- (void)setCloseboxActionBlock:(id)block;
- (float)scaleFactor;
- (BOOL)isRestricted;
- (id)progressLayer;
- (id)statusLayer;
- (id)flagLayer;
- (id)backdropLayer;
- (BOOL)layoutRTL;
- (void)setLayoutRTL:(BOOL)layoutRTL;
@end
