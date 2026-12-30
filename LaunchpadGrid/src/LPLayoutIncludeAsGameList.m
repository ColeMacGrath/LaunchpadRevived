/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation LPLayoutIncludeAsGameList

- (id)initWithDictionary:(id)arg1 {
    NSDictionary *dict = arg1;
    self = [super init];
    if (self) {
        NSArray *bundleIDs = dict[@"bundleids"];
        if (bundleIDs) {
            _bundleIDIncludeAsGameList = [[NSSet alloc] initWithArray:bundleIDs];
        }
        _version = (unsigned long long)[dict[@"version"] integerValue];
    }
    return self;
}

- (BOOL)itemIncluded:(id)arg1 {
    if ([arg1 isStoreApp] || [arg1 addedByUser]) {
        return NO;
    }
    return [_bundleIDIncludeAsGameList containsObject:[arg1 bundleIdentifier]];
}

- (unsigned long long)version {
    return _version;
}

- (void)setVersion:(unsigned long long)arg1 {
    _version = arg1;
}

@end
