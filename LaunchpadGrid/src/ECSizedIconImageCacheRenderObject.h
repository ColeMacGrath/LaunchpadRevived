/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECSizedIconImageCacheRenderObject : NSObject
{
@public
    id _icon; // +0x8 (@)
    unsigned short _size; // +0x10 (S)
    float _scaleFactor; // +0x14 (f)
    void * _image; // +0x18 (^{_CARenderImage=})
    unsigned int _count; // +0x20 (I)
}
- (id)initWithIcon:(id)icon andSize:(int)size usingScaleFactor:(float)scaleFactor;
- (void)dealloc;
- (id)entry;
- (void)removeEntry;
- (void *)image;
@end
