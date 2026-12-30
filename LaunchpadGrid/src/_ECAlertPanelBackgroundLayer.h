/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface _ECAlertPanelBackgroundLayer : CALayer
- (BOOL)leftMouseDown:(id)event;
- (BOOL)leftMouseUp:(id)event;
- (BOOL)leftMouseDragged:(id)event;
@end
