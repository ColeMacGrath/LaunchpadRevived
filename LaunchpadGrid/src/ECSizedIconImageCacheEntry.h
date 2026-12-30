/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECSizedIconImageCacheEntry : NSObject
{
@public
    ECSizedIconImageCacheRenderObject * _render; // +0x8 (@"ECSizedIconImageCacheRenderObject")
}
- (id)initWithRenderObject:(id)renderObject;
- (void)dealloc;
- (id)description;
- (unsigned int)width;
- (unsigned int)height;
- (id)image;
- (void *)CA_copyRenderValue;
- (id)replacementObjectForCoder:(id)coder;
@end
