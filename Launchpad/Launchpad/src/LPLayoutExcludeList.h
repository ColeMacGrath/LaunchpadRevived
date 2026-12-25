/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface LPLayoutExcludeList : NSObject
{
@public
    NSSet * _bundleIDExcludeList; // +0x8 (@"NSSet")
    unsigned long long _version; // +0x10 (Q)
    NSArray * _rulesBasedExcludeList; // +0x18 (@"NSArray")
}
- (id)initWithDictionary:(id)arg1;
- (BOOL)itemExcluded:(id)arg1;
- (unsigned long long)version;
- (void)setVersion:(unsigned long long)arg1;
@end
