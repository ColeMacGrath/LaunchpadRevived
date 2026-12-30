/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@protocol LPLayoutItem <NSObject>
@end

@implementation LPAppTree

- (id)init {
    self = [super initWithName:@"/"];
    if (self) {
        _nodesByBundleIdentifier = [[NSMutableDictionary alloc] initWithCapacity:0];
    }
    return self;
}

- (void)addAppsFromGroup:(id)group {
    Protocol *layoutItemProto = @protocol(LPLayoutItem);
    [group iterateChildren:^(id item) {
        if ([item conformsToProtocol:layoutItemProto] ||
            [item isKindOfClass:[LPRunnable class]] ||
            [item isKindOfClass:[LPDownloadingApp class]]) {
            [self addApp:item];
        }
    }];
}

- (id)addApp:(id)app {
    LPAppTreeApp *appNode = [[LPAppTreeApp alloc] initWithApp:app];
    NSArray *components = [appNode pathComponents];
    if ([components count] > 1) {
        components = [components subarrayWithRange:NSMakeRange(1, [components count] - 1)];
    }
    [self _insertNode:appNode atPathComponents:components];
    NSString *bundleID = [app bundleIdentifier];
    if (bundleID) {
        NSMutableSet *set = _nodesByBundleIdentifier[bundleID];
        if (!set) {
            set = [NSMutableSet set];
            _nodesByBundleIdentifier[bundleID] = set;
        }
        [set addObject:appNode];
    }
    return appNode;
}

- (void)addApps:(id)apps {
    Class groupClass = [LPGroup class];
    for (id item in apps) {
        if ([item isKindOfClass:groupClass]) {
            [self addAppsFromGroup:item];
        } else {
            [self addApp:item];
        }
    }
}

- (void)removeApp:(id)app {
    NSString *path = [LPAppTreeApp _pathForApp:app];
    NSArray *components = [path componentsSeparatedByString:@"/"];
    if ([components count] > 1) {
        components = [components subarrayWithRange:NSMakeRange(1, [components count] - 1)];
    }
    [self _deleteNodeAndPruneEmptyNodes:YES atPathComponents:components];
    NSString *bundleID = [app bundleIdentifier];
    if (bundleID) {
        NSMutableSet *set = _nodesByBundleIdentifier[bundleID];
        [set removeObject:app];
        if (set && [set count] == 0) {
            [_nodesByBundleIdentifier removeObjectForKey:bundleID];
        }
    }
}

- (id)splitOutTreeAtPath:(id)path {
    NSArray *components = [path componentsSeparatedByString:@"/"];
    if ([components count] > 1) {
        components = [components subarrayWithRange:NSMakeRange(1, [components count] - 1)];
    }
    LPAppTree *newTree = nil;
    LPAppTreeNode *node = [self _nodeAtPathComponents:components createIfNecessary:NO];
    if (node) {
        newTree = [[LPAppTree alloc] init];
        if ([components count] < 2) {
            [newTree addChild:node];
        } else {
            NSArray *parentComponents = [components subarrayWithRange:NSMakeRange(0, [components count] - 1)];
            [newTree _insertNode:node atPathComponents:parentComponents];
        }
    }
    return newTree;
}

- (void)mergeTree:(id)otherTree {
    NSMutableArray *apps = [NSMutableArray array];
    [otherTree iterateAllAppsAtPath:@"/" matching:^(id appNode, BOOL *stop) {
        [apps addObject:appNode];
    }];
    [self addApps:apps];
}

- (void)removeApps:(id)apps {
    for (id app in apps) {
        [self removeApp:app];
    }
}

- (id)subNodeAtPath:(id)path {
    if ([path isEqualToString:@"/"]) {
        return self;
    }
    NSArray *components = [path componentsSeparatedByString:@"/"];
    if ([components count] > 1) {
        components = [components subarrayWithRange:NSMakeRange(1, [components count] - 1)];
    }
    return [self _nodeAtPathComponents:components createIfNecessary:NO];
}

- (void)iterateAllAppsAtPath:(id)path matching:(id)block {
    void (^matchingBlock)(LPAppTreeApp *, BOOL *) = block;
    LPAppTreeNode *startNode = nil;
    if ([path isEqualToString:@"/"]) {
        startNode = self;
    } else {
        NSArray *components = [path componentsSeparatedByString:@"/"];
        if ([components count] > 1) {
            components = [components subarrayWithRange:NSMakeRange(1, [components count] - 1)];
        }
        startNode = [self _nodeAtPathComponents:components createIfNecessary:NO];
    }
    [startNode _apps:^(LPAppTreeApp *appNode, BOOL *stop) {
        BOOL localStop = NO;
        matchingBlock(appNode, &localStop);
        if (stop && localStop) {
            *stop = YES;
        }
    }];
}

- (id)nodesForBundleIdentifier:(id)bundleID {
    return _nodesByBundleIdentifier[bundleID];
}

- (id)treeDescription {
    NSMutableString *str = [NSMutableString string];
    [self _appendTreeDescriptionToString:str atLevel:0];
    return str;
}

@end
