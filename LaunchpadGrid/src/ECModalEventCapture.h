/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECModalEventCapture : NSObject
{
@public
    id _handler; // +0x8 (@)
    CALayer * _layer; // +0x10 (@"CALayer")
    long long _eventType; // +0x18 (q)
    WALayerKitWindow * _window; // +0x20 (@"WALayerKitWindow")
}
+ (id)modalEventCaptureWithHandler:(id)handler layer:(id)layer eventType:(long long)eventType;
- (id)initWithHandler:(id)handler layer:(id)layer eventType:(long long)eventType;
- (id)description;
- (BOOL)performAction:(SEL)action delegateAction:(SEL)delegateAction withEvent:(id)event;
- (BOOL)respondsToAction:(SEL)action delegateAction:(SEL)delegateAction;
- (id)layer;
- (void)setLayer:(id)layer;
- (long long)eventType;
- (id)window;
- (void)setWindow:(id)window;
@end
