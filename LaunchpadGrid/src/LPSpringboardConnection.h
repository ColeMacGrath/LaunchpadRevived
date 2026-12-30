/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface LPSpringboardConnection : NSObject
{
@public
    xpc_object_t _connection; // +0x8 (@"NSObject<OS_xpc_object>")
    __weak LPSpringboard * _springboard; // +0x10 (@"LPSpringboard")
}
- (id)initWithSpringboard:(id)arg1;
- (void)dealloc;
- (void)activate;
- (void)_setupListener;
- (void)_acceptConnection:(id)arg1;
- (void)_getApplicationList:(id)arg1;
@end
