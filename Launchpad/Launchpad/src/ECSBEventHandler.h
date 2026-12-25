/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECSBEventHandler : NSObject
{
@public
    __weak ECSBSpringboard * _springBoard; // +0x8 (@"ECSBSpringboard")
    ECSBDragCapture * _dragCapture; // +0x10 (@"ECSBDragCapture")
    CGPoint _startLocation; // +0x18 ({CGPoint="x"d"y"d})
    unsigned long long _startTime; // +0x28 (Q)
    dispatch_source_t _deletingTimer; // +0x30 (@"NSObject<OS_dispatch_source>")
    dispatch_source_t _springGroupTimer; // +0x38 (@"NSObject<OS_dispatch_source>")
    dispatch_source_t _closeGroupTimer; // +0x40 (@"NSObject<OS_dispatch_source>")
    unsigned int _allowDeleting:1; // +0x48
    unsigned int _allowDragging:1; // +0x48
    unsigned int _deleting:1; // +0x48
    unsigned int _didStartDeleting:1; // +0x48
    unsigned int _hideShownGroup:1; // +0x48
    unsigned int _didDrag:1; // +0x48
    unsigned int _dragCanceled:1; // +0x48
    unsigned int _isAnimatingGroup:1; // +0x48
    unsigned int _didDragIntoGroup:1; // +0x49
}
- (id)initWithSpringboard:(id)springboard;
- (void)dealloc;
- (BOOL)dragging;
- (BOOL)leftMouseDown:(id)event inLayer:(id)layer ofPage:(id)page;
- (BOOL)leftMouseDragged:(id)event inLayer:(id)layer ofPage:(id)page;
- (BOOL)leftMouseUp:(id)event inLayer:(id)layer ofPage:(id)page;
- (BOOL)dragEntered:(id)event inLayer:(id)layer ofPage:(id)page;
- (BOOL)dragMoved:(id)event inLayer:(id)layer ofPage:(id)page;
- (BOOL)dragExited:(id)event inLayer:(id)layer ofPage:(id)page;
- (BOOL)dragDropped:(id)event inLayer:(id)layer ofPage:(id)page;
- (BOOL)flagsChanged:(id)event inLayer:(id)layer ofPage:(id)page;
- (void)cancelTimers;
- (id)springboard;
- (BOOL)allowDragging;
- (void)setAllowDragging:(BOOL)allowDragging;
- (BOOL)allowDeleting;
- (void)setAllowDeleting:(BOOL)allowDeleting;
- (id)dragCapture;
- (void)setDragCapture:(id)dragCapture;
@end
