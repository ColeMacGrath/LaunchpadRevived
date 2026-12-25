/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECSBEnvironment : NSObject
{
@public
    id _labelFont; // +0x8 (@)
    unsigned int _labelFontType; // +0x10 (I)
    long long _labelFontSize; // +0x18 (q)
}
+ (id)shared;
- (id)init;
- (void)setLabelFontType:(unsigned int)type;
- (void)setLabelFontSize:(long long)size;
- (CTFontRef)labelFont;
- (void)_createFont;
- (unsigned int)labelFontType;
- (long long)labelFontSize;
@end
