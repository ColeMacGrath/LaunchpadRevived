/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LaunchpadMaster.h"
#import "LPSystemTriggers.h"
#import "LPSettingsWindowController.h"

@interface LPStandaloneAppDelegate : NSObject <NSApplicationDelegate>
@property (nonatomic, strong) LPSpringboard *springboard;
@property (nonatomic, strong) LPSystemTriggers *triggers;
@property (nonatomic, strong) NSStatusItem *statusItem;
@property (nonatomic, strong) LPSettingsWindowController *settingsController;
@end
