/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "ECSBItemLayer.h"

@interface ECSBGroupItemLayer : ECSBItemLayer
{
@public
    BOOL _groupShown; // +0x9f (B)
    ECSBGroup * _group; // +0xa0 (@"ECSBGroup")
    ECImageGridLayer * _miniGridLayer; // +0xa8 (@"ECImageGridLayer")
}
+ (unsigned long long)miniIconSizeForBounds:(CGRect)bounds andScaleFactor:(float)scaleFactor;
- (id)initWithScaleFactor:(float)scaleFactor layoutRTL:(BOOL)layoutRTL;
- (void)setGroup:(id)group;
- (void)setGroupShown:(BOOL)groupShown;
- (void)setDarkened:(BOOL)darkened;
- (void)setDarkenedForDrop:(BOOL)darkened;
- (void)setFaded:(BOOL)faded;
- (void)setHighlighted:(BOOL)highlighted;
- (void)setCloseboxVisible:(BOOL)visible;
- (void)setScaleFactor:(float)scaleFactor;
- (void)setLayoutRTL:(BOOL)layoutRTL;
- (void)scrollMiniGridToTop;
- (void)scrollMiniGridToAvailableSpace;
- (void)purgeItemContents;
- (void)reloadItemContentsWithDataSource:(id)dataSource atIndex:(unsigned long long)index;
- (void)setValue:(id)value forKey:(id)key ofItem:(id)item;
- (void)layout;
- (BOOL)isGroupItem;
- (void)setContentFromDataSource:(id)dataSource atIndex:(unsigned long long)index withItemInfo:(id)itemInfo;
- (id)group;
- (BOOL)groupShown;
- (id)miniGridLayer;
@end
