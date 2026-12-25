/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface SpringboardDragCacheItem : NSObject
{
@public
    BOOL _accepts; // +0x8 (B)
    NSURL * _fileURL; // +0x10 (@"NSURL")
    void * _drag; // +0x18 (^{OpaqueCoreDrag=II{DragTarget=QiI}{DragTarget=QiI}{CGPoint=dd}{CGPoint=dd}{CGPoint=dd}{CGPoint=dd}III{AEDesc=I^^{OpaqueAEDataStorageType}}IIIIiIIII{CGPoint=dd}C^{CGSRegionObject}{CGPoint=dd}^v^v^v{CGRect={CGPoint=dd}{CGSize=dd}}{CGRect={CGPoint=dd}{CGSize=dd}}ssss^{__CFRunLoopTimer}^{__CFRunLoopTimer}^{__CFRunLoopTimer}dfdiI{CGPoint=dd}^{__CFString}^{__CFDictionary}^{__CFDictionary}^v^?^?^vI^{OpaquePasteboardRef}^{OpaqueCoreDrag}^{__CFString}I^?^vq^{__CFDictionary}^{__CFDictionary}I{CGPoint=dd}^{__CFRunLoopTimer}^{__CFRunLoopTimer}ddq{CoreEnsembleInfo=^vi^{__CFRunLoop}III}{CoreWindowManagerInfo=^vI}^?^v^{__CFRunLoopTimer}d^?^v{CPSProcessSerNum=II}})
}
- (id)initWithRunnable:(id)arg1 drag:(void *)arg2 forceAcceptance:(BOOL)arg3;
- (id)fileURL;
- (void *)drag;
- (BOOL)accepts;
- (void)setAccepts:(BOOL)arg1;
@end
