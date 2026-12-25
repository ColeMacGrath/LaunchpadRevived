/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface _LPGroupPromise : NSObject
{
@public
    NSMutableArray * _children; // +0x8 (@"NSMutableArray")
    NSString * _title; // +0x10 (@"NSString")
    unsigned long long _kind; // +0x18 (Q)
}
- (id)initWithTitle:(id)arg1 kind:(unsigned long long)arg2;
- (id)title;
- (id)children;
- (unsigned long long)kind;
@end
