/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "ECSBPager.h"

@interface ECSBGroupPager : ECSBPager
{
@public
    __weak ECSBGroup * _group; // +0x48 (@"ECSBGroup")
}
- (id)initWithGroup:(id)group layoutRTL:(BOOL)layoutRTL;
- (id)addClientPage;
- (void)removeClientPage:(id)clientPage;
- (BOOL)keyDown:(id)event;
- (BOOL)navigate:(long long)direction withEvent:(id)event;
- (id)group;
@end
