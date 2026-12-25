/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface SBSearchPage : NSObject
{
@public
    NSArray * _items; // +0x8 (@"NSArray")
}
- (id)initWithItems:(id)arg1;
- (id)items;
- (void)setItems:(id)arg1;
@end
