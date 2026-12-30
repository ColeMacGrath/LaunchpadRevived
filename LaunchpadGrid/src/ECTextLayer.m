/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation ECTextLayer

- (id)init {
    self = [super init];
    if (self) {
        self.alignmentMode = gRightToLeft ? kCAAlignmentRight : kCAAlignmentLeft;
    }
    return self;
}

- (void)drawInContext:(CGContextRef)ctx {
    CGContextSetAllowsFontSubpixelQuantization(ctx, true);
    [super drawInContext:ctx];
}

@end
