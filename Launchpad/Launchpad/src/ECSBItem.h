/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECSBItem : NSObject
{
@public
    __weak ECSBItem * _parent; // +0x8 (@"ECSBItem")
    __weak id _clientItem; // +0x10 (@)
    __weak ECSBItemLayer * _itemLayer; // +0x18 (@"ECSBItemLayer")
}
- (id)items;
- (void)setItems:(id)items;
- (id)description;
- (unsigned long long)numberOfItems;
- (id)valueForKey:(id)key withHandler:(id)handler andInfo:(id)info;
- (id)itemForClientItem:(id)clientItem;
- (id)parent;
- (void)setParent:(id)parent;
- (id)clientItem;
- (void)setClientItem:(id)clientItem;
- (id)itemLayer;
- (void)setItemLayer:(id)itemLayer;
@end
