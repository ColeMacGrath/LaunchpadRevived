/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECPage : NSObject
{
@public
    __weak ECPager * _pager; // +0x8 (@"ECPager")
    CALayer * _layer; // +0x10 (@"CALayer")
    unsigned long long _index; // +0x18 (Q)
    NSMutableArray * _items; // +0x20 (@"NSMutableArray")
}
- (id)initWithPager:(id)pager andLayer:(id)layer forIndex:(unsigned long long)index withItems:(id)items;
- (void)dealloc;
- (unsigned long long)numberOfItems;
- (id)onIndicatorImage;
- (id)offIndicatorImage;
- (id)itemAtIndex:(unsigned long long)index;
- (id)pager;
- (unsigned long long)index;
- (void)setIndex:(unsigned long long)index;
- (id)items;
- (void)setItems:(id)items;
- (id)layer;
- (void)setLayer:(id)layer;
@end
