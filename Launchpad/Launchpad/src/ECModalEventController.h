/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECModalEventController : NSObject
{
@public
    unsigned int _cid; // +0x8 (I)
    CFRunLoopSourceRef _source; // +0x10 (^{__CFRunLoopSource=})
    NSMutableArray * _eventHandlers; // +0x18 (@"NSMutableArray")
    BOOL _dragging; // +0x20 (B)
}
+ (id)sharedController;
+ (BOOL)shiftKeyDown;
+ (BOOL)optionKeyDown;
+ (unsigned long long)modifierKeyState;
- (id)init;
- (void)setSuppressDraggedEnterExits:(BOOL)suppress;
- (BOOL)suppressDraggedEnterExits;
- (id)currentHandler;
- (BOOL)coreDragging;
- (void)addHandler:(id)handler externalEventSource:(BOOL)externalEventSource usingMouseHysteresis:(BOOL)usingMouseHysteresis;
- (void)removeHandler:(id)handler;
- (void)setLayerForCapture:(id)layer;
- (void)addCompletionBlockOnMouseUp:(id)block;
- (id)observeEvent:(long long)eventType atStage:(unsigned long long)stage usingSession:(id)session withBlock:(id)block;
- (void)removeObserver:(id)observer forSession:(id)session;
- (void)test:(id *)arg1 count:(unsigned int)arg2;
- (void)handleEvent:(id)event windows:(id *)windows topLayers:(id *)topLayers windowCount:(unsigned long long)windowCount;
- (int)handleDrag:(void *)drag type:(long long)type windows:(id *)windows topLayers:(id *)topLayers windowCount:(unsigned int)windowCount;
- (void)_handleEvents:(void *)info;
- (id)_dispatchAction:(SEL)action delegateAction:(SEL)delegateAction forEvent:(id)event withEventCapture:(id)eventCapture topLayer:(id)topLayer hitTestLayer:(id)hitTestLayer handler:(id)handler;
- (BOOL)dragging;
- (void)setDragging:(BOOL)dragging;
@end
