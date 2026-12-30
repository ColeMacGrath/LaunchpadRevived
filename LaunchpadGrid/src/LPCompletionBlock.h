/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface LPCompletionBlock : NSObject
{
@public
    id _block; // +0x8 (@?)
    NSDictionary * _userinfo; // +0x10 (@"NSDictionary")
    unsigned int _identifier; // +0x18 (I)
}
- (id)initCompletionBlock:(id)block;
- (void)dealloc;
- (void)invalidate;
- (unsigned int)identifier;
- (void)setIdentifier:(unsigned int)identifier;
- (id)userinfo;
- (void)setUserinfo:(id)userinfo;
@end
