/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECModalEventControllerHandler : NSObject
{
@public
    id _handler; // +0x8 (@"<ECModalEventHandler>")
    ECModalEventCapture * _mouseDownCapture; // +0x10 (@"ECModalEventCapture")
    ECModalEventCapture * _mouseMovedCapture; // +0x18 (@"ECModalEventCapture")
    ECModalEventCapture * _dragMovedCapture; // +0x20 (@"ECModalEventCapture")
    NSMutableArray * _mouseEnterCaptures; // +0x28 (@"NSMutableArray")
    NSMutableArray * _mouseDragEnterCaptures; // +0x30 (@"NSMutableArray")
    NSMutableArray * _dragEnterCaptures; // +0x38 (@"NSMutableArray")
    CALayer * _mouseDownHitLayer; // +0x40 (@"CALayer")
    CALayer * _captureLayer; // +0x48 (@"CALayer")
    NSMutableArray * _mouseUpCompletionBlocks; // +0x50 (@"NSMutableArray")
    NSMapTable * _preObservers; // +0x58 (@"NSMapTable")
    NSMapTable * _postObservers; // +0x60 (@"NSMapTable")
    unsigned int _mouseWasDragged:1; // +0x68
    unsigned int _suppressDraggedEnterExits:1; // +0x68
    unsigned int _usingMouseHysteresis:1; // +0x68
    CGPoint _hysteresisMouseLocation; // +0x70 ({CGPoint="x"d"y"d})
    long long _lastStage; // +0x80 (q)
}
- (id)initWithHandler:(id)handler usingMouseHysteresis:(BOOL)usingMouseHysteresis;
- (void)performMouseUpBlocksWithEvent:(id)event;
- (void)exitEnterCaptures;
- (void)exitDragEnterCaptures;
- (void)addCompletionBlockOnMouseUp:(id)block;
- (void)mouseMovedAtPoint:(CGPoint)point withEvent:(id)event inLayer:(id)inLayer topLayer:(id)topLayer handler:(id)handler window:(id)window;
- (void)mouseDraggedAtPoint:(CGPoint)point withEvent:(id)event inLayer:(id)inLayer topLayer:(id)topLayer handler:(id)handler window:(id)window;
- (void)dragMovedAtPoint:(CGPoint)point withEvent:(id)event inLayer:(id)inLayer topLayer:(id)topLayer handler:(id)handler window:(id)window;
- (id)observeEvent:(long long)eventType atStage:(unsigned long long)stage usingSession:(id)session withBlock:(id)block;
- (void)removeObserver:(id)observer;
- (void)handlePreEventObservers:(id)event;
- (void)handlePostEventObservers:(id)event;
- (id)handler;
- (id)mouseDownCapture;
- (void)setMouseDownCapture:(id)capture;
- (id)mouseMovedCapture;
- (void)setMouseMovedCapture:(id)capture;
- (id)dragMovedCapture;
- (void)setDragMovedCapture:(id)capture;
- (id)mouseDownHitLayer;
- (void)setMouseDownHitLayer:(id)layer;
- (BOOL)mouseWasDragged;
- (void)setMouseWasDragged:(BOOL)mouseWasDragged;
- (BOOL)suppressDraggedEnterExits;
- (void)setSuppressDraggedEnterExits:(BOOL)suppress;
- (id)captureLayer;
- (void)setCaptureLayer:(id)layer;
- (long long)lastStage;
- (void)setLastStage:(long long)lastStage;
@end
