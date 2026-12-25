/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation LPAppTreeApp

+ (id)_pathForApp:(id)app {
    if ([app isKindOfClass:[LPRunnable class]]) {
        return [[app lastURL] path];
    }
    if ([app isKindOfClass:[LPDownloadingApp class]]) {
        return [app likelyInstallPath];
    }
    return nil;
}

- (id)initWithApp:(id)app {
    NSString *path = [LPAppTreeApp _pathForApp:app];
    NSString *name = [path lastPathComponent];
    self = [super initWithName:name];
    if (self) {
        _app = app;
    }
    return self;
}

- (BOOL)isLeaf {
    return YES;
}

- (id)pathComponents {
    NSString *path = [LPAppTreeApp _pathForApp:_app];
    NSString *dir = [path stringByDeletingLastPathComponent];
    return [dir componentsSeparatedByString:@"/"];
}

- (id)app {
    return _app;
}

@end
