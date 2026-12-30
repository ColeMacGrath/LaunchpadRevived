/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "ECEvent.h"

@interface ECDragManagerEvent : ECEvent
{
@public
    CGPoint _location; // +0x40 ({CGPoint="x"d"y"d})
    void * _drag; // +0x50 (^{OpaqueCoreDrag=II{DragTarget=QiI}{DragTarget=QiI}{CGPoint=dd}{CGPoint=dd}{CGPoint=dd}{CGPoint=dd}III{AEDesc=I^^{OpaqueAEDataStorageType}}IIIIiIIII{CGPoint=dd}C^{CGSRegionObject}{CGPoint=dd}^v^v^v{CGRect={CGPoint=dd}{CGSize=dd}}{CGRect={CGPoint=dd}{CGSize=dd}}ssss^{__CFRunLoopTimer}^{__CFRunLoopTimer}^{__CFRunLoopTimer}dfdiI{CGPoint=dd}^{__CFString}^{__CFDictionary}^{__CFDictionary}^v^?^?^vI^{OpaquePasteboardRef}^{OpaqueCoreDrag}^{__CFString}I^?^vq^{__CFDictionary}^{__CFDictionary}I{CGPoint=dd}^{__CFRunLoopTimer}^{__CFRunLoopTimer}ddq{CoreEnsembleInfo=^vi^{__CFRunLoop}III}{CoreWindowManagerInfo=^vI}^?^v^{__CFRunLoopTimer}d^?^v{CPSProcessSerNum=II}})
    long long _type; // +0x58 (q)
    unsigned long long _flags; // +0x60 (Q)
}
- (id)initWithDrag:(void *)drag type:(long long)type location:(CGPoint)location hitLayer:(id)hitLayer hitWindow:(id)hitWindow session:(id)session;
- (void)invalidate;
- (void *)drag;
- (long long)type;
- (CGPoint)location;
- (unsigned long long)flags;
- (BOOL)shiftKeyDown;
- (BOOL)commandKeyDown;
- (BOOL)alternateKeyDown;
- (BOOL)controlKeyDown;
@end
