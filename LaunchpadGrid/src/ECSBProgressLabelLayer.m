/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation ECSBProgressLabelLayer

- (id)initWithString:(id)string andScaleFactor:(float)scaleFactor
{
    self = [super initWithString:string andScaleFactor:scaleFactor];
    if (self != nil) {
        [_textLayer setFontSize:11.0];
        CGColorRef fgColor = CGColorCreateGenericGray(1.0, 0.6);
        [_textLayer setForegroundColor:fgColor];
        if (fgColor != NULL) CFRelease(fgColor);
        [_textLayer setTruncationMode:kCATruncationEnd];
        [_textLayer setAlignmentMode:kCAAlignmentCenter];
    }
    return self;
}

@end
