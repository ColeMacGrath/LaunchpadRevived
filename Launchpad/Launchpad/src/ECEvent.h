/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECEvent : NSObject
{
@public
    id _event; // +0x8 (@)
    CALayer * _hitLayer; // +0x10 (@"CALayer")
    WALayerKitWindow * _hitWindow; // +0x18 (@"WALayerKitWindow")
    CGPoint _draggedDelta; // +0x20 ({CGPoint="x"d"y"d})
    NSString * _characters; // +0x30 (@"NSString")
    __weak id _session; // +0x38 (@)
}
- (id)initWithEvent:(id)event hitLayer:(id)hitLayer hitWindow:(id)hitWindow session:(id)session;
- (void)invalidate;
- (long long)type;
- (unsigned short)charCode;
- (BOOL)keyRepeat;
- (unsigned short)keyData;
- (id)characters;
- (unsigned long long)time;
- (unsigned long long)flags;
- (BOOL)shiftKeyDown;
- (BOOL)commandKeyDown;
- (BOOL)alternateKeyDown;
- (BOOL)controlKeyDown;
- (long long)clickCount;
- (long long)scrollCount;
- (CGPoint)location;
- (CGPoint)windowLocation;
- (double)deltaX;
- (double)deltaY;
- (double)mouseDeltaX;
- (double)mouseDeltaY;
- (double)deltaZ;
- (double)deviceDeltaX;
- (double)deviceDeltaY;
- (double)deviceDeltaZ;
- (double)zoomValue;
- (BOOL)isContinuous;
- (BOOL)isMomentum;
- (BOOL)scrollWheelReversed;
- (long long)gestureType;
- (long long)navigationGestureType;
- (unsigned long long)gesturePhase;
- (unsigned long long)scrollWheelPhase;
- (unsigned long long)momentumPhase;
- (unsigned int)connection;
- (unsigned int)window;
- (unsigned short)notifyCode;
- (void *)drag;
- (unsigned long long)deviceID;
- (double)timestamp;
- (long long)stage;
- (long long)gestureBehaviorType;
- (id)event;
- (id)session;
- (id)hitLayer;
- (void)setHitLayer:(id)hitLayer;
- (id)hitWindow;
- (void)setHitWindow:(id)hitWindow;
- (CGPoint)draggedDelta;
- (void)setDraggedDelta:(CGPoint)draggedDelta;
@end
