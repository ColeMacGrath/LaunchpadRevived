/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation LPAppTreeNode

- (id)initWithName:(id)name {
    self = [super init];
    if (self) {
        _name = name;
    }
    return self;
}

- (id)description {
    return [NSString stringWithFormat:@"<%@: %@>", [self class], [self path]];
}

- (id)path {
    if (!_localizedName) {
        NSString *parentPath = [[self parent] path];
        NSString *name = [self name];
        if (!parentPath) {
            _localizedName = name;
        } else {
            _localizedName = [parentPath stringByAppendingPathComponent:name];
        }
    }
    return _localizedName;
}

- (id)localizedName {
    NSString *path = [self path];
    if (!path) {
        return [self name];
    }
    return [[NSFileManager defaultManager] displayNameAtPath:path];
}

- (unsigned long long)depth {
    return [(LPAppTreeNode *)[self parent] depth] + 1;
}

- (BOOL)isLeaf {
    return NO;
}

- (void)addChild:(id)child {
    if (![self isLeaf]) {
        if (!_children) {
            _children = [[NSMutableArray alloc] initWithCapacity:0];
        }
        if ([child parent] != nil) {
            [[child parent] removeChild:child];
        }
        [_children addObject:child];
        [child setParent:self];
    }
}

- (void)removeChild:(id)child {
    [child setParent:nil];
    [_children removeObject:child];
}

- (void)_appendTreeDescriptionToString:(id)str atLevel:(long long)level {
    for (long long i = 0; i < level; i++) {
        [str appendString:@"\t"];
    }
    NSString *fmt;
    if ([self isLeaf]) {
        fmt = @"%@\n";
    } else if ([self isKindOfClass:[LPAppTree class]]) {
        fmt = @"%@\n";
    } else {
        fmt = @"%@/\n";
    }
    [str appendFormat:fmt, [self name]];
    for (LPAppTreeNode *child in [self children]) {
        [child _appendTreeDescriptionToString:str atLevel:level + 1];
    }
}

- (id)_nodeAtPathComponents:(id)components createIfNecessary:(BOOL)create {
    if ([components count] == 0) {
        return nil;
    }
    if ([self isKindOfClass:[LPAppTreeApp class]]) {
        os_log_t log = LPLogSpringboard();
        if (os_log_type_enabled(log, OS_LOG_TYPE_ERROR)) {
            os_log_error(log, "Trying to application within another application. Will be excluded. %@/%@",
                         [self path], [components componentsJoinedByString:@"/"]);
        }
        return nil;
    }

    NSString *first = components[0];
    LPAppTreeNode *found = nil;
    for (LPAppTreeNode *child in [self children]) {
        if ([[child name] isEqualToString:first]) {
            found = child;
            break;
        }
    }
    if (create && !found) {
        found = [[LPAppTreeNode alloc] initWithName:first];
        [self addChild:found];
    }
    if ([components count] > 1) {
        NSArray *rest = [components subarrayWithRange:NSMakeRange(1, [components count] - 1)];
        return [found _nodeAtPathComponents:rest createIfNecessary:create];
    }
    return found;
}

- (void)_insertNode:(id)node atPathComponents:(id)components {
    if ([components count] != 0) {
        LPAppTreeNode *parentNode = [self _nodeAtPathComponents:components createIfNecessary:YES];
        [parentNode addChild:node];
    }
}

- (void)_deleteNodeAndPruneEmptyNodes:(BOOL)prune atPathComponents:(id)components {
    LPAppTreeNode *node = [self _nodeAtPathComponents:components createIfNecessary:NO];
    if (!node) {
        return;
    }
    LPAppTreeNode *parent = [node parent];
    [parent removeChild:node];
    if (prune) {
        LPAppTreeNode *curr = parent;
        while (curr != nil) {
            if ([[curr children] count] != 0) {
                break;
            }
            LPAppTreeNode *nextParent = [curr parent];
            [nextParent removeChild:curr];
            curr = nextParent;
        }
    }
}

- (BOOL)_apps:(id)block {
    void (^matchBlock)(LPAppTreeApp *, BOOL *) = block;
    BOOL stop = NO;
    for (LPAppTreeNode *child in [self children]) {
        if ([child isKindOfClass:[LPAppTreeApp class]]) {
            matchBlock((LPAppTreeApp *)child, &stop);
            if (stop) {
                break;
            }
        } else {
            if (![child _apps:block]) {
                stop = YES;
                break;
            }
        }
    }
    return !stop;
}

- (id)name {
    return _name;
}

- (id)parent {
    return _parent;
}

- (void)setParent:(id)parent {
    _parent = parent;
}

- (id)children {
    return _children;
}

@end
