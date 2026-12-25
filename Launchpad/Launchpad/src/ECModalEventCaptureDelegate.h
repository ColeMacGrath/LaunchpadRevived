/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "ECModalEventCapture.h"

@interface ECModalEventCaptureDelegate : ECModalEventCapture
- (BOOL)performAction:(SEL)action delegateAction:(SEL)delegateAction withEvent:(id)event;
- (BOOL)respondsToAction:(SEL)action delegateAction:(SEL)delegateAction;
@end
