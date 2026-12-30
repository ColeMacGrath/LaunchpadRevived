/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECMultiScaleImageCache : NSObject
{
@public
    NSMutableDictionary * _cache; // +0x8 (@"NSMutableDictionary")
    dispatch_queue_t _queue; // +0x10 (@"NSObject<OS_dispatch_queue>")
}
+ (id)sharedCache;
+ (id)_uncachedSymbolImageWithName:(id)name andScaleFactor:(float)scaleFactor;
- (id)init;
- (id)imageWithName:(id)name andScaleFactor:(float)scaleFactor removingOtherScaleFactors:(BOOL)removingOtherScaleFactors;
- (id)symbolImageWithName:(id)name andScaleFactor:(float)scaleFactor;
@end
