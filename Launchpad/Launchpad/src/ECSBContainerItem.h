/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "ECSBItem.h"

@interface ECSBContainerItem : ECSBItem
{
@public
    NSMutableArray * _items; // +0x8 (@"NSMutableArray")
}
- (id)init;
- (unsigned long long)numberOfItems;
- (void)addItem:(id)item;
- (void)insertItem:(id)item atIndex:(unsigned long long)index;
- (void)moveItem:(id)item toIndex:(unsigned long long)index;
- (void)removeItem:(id)item;
- (unsigned long long)indexOfItem:(id)item;
- (id)itemForClientItem:(id)clientItem;
- (id)itemAtIndex:(unsigned long long)index;
- (id)items;
- (void)setItems:(id)items;
@end
