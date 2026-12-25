/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "LPGroup.h"

@interface LPPage : LPGroup
- (long long)storageType;
- (void)updateTitleStorage;
- (id)initWithItems:(id)items;
- (BOOL)pagesOnly;
- (BOOL)isEmpty;
- (BOOL)isGroup;
- (BOOL)isPage;
@end
