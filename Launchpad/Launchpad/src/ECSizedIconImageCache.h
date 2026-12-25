/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECSizedIconImageCache : NSObject
+ (id)entryWithIcon:(id)icon forSize:(int)size andScaleFactor:(float)scaleFactor;
+ (id)entryWithIcon:(id)icon forSize:(int)size andScaleFactor:(float)scaleFactor queue:(id)queue completion:(id)completion;
+ (void)removeEntryForIcon:(id)icon withSize:(int)size andScaleFactor:(float)scaleFactor;
+ (void)removeAllCacheItems;
@end
