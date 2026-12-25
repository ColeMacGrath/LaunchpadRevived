/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECEventObserver : NSObject
{
@public
    id _block; // +0x8 (@?)
    unsigned long long _stage; // +0x10 (Q)
    __weak id _session; // +0x18 (@)
    long long _type; // +0x20 (q)
}
- (id)initWithSession:(id)session stage:(unsigned long long)stage type:(long long)type andBlock:(id)block;
- (void)perform:(id)event;
- (void)invalidate;
- (unsigned long long)stage;
- (long long)type;
@end
