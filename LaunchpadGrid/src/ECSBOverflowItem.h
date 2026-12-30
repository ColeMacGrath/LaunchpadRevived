/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECSBOverflowItem : NSObject
{
@public
    ECSBItem * _item; // +0x8 (@"ECSBItem")
    ECSBPageItem * _pageItem; // +0x10 (@"ECSBPageItem")
}
- (id)initWithItem:(id)item onPageItem:(id)pageItem;
- (id)item;
- (id)pageItem;
@end
