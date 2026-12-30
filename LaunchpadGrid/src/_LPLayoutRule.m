/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation _LPLayoutRule

+ (id)rule:(id)arg1 {
    NSDictionary *ruleDict = arg1;
    NSString *type = ruleDict[@"type"];
    Class ruleClass = Nil;
    if ([type isEqualToString:@"prefix"]) {
        ruleClass = [_LPLayoutPrefixRule class];
    } else if ([type isEqualToString:@"match"]) {
        ruleClass = [_LPLayoutMatchRule class];
    } else if ([type isEqualToString:@"contains"]) {
        ruleClass = [_LPLayoutContainsRule class];
    }
    return [[ruleClass alloc] initWithRule:ruleDict];
}

- (id)initWithRule:(id)arg1 {
    NSDictionary *ruleDict = arg1;
    self = [super init];
    if (self) {
        _stringToMatch = ruleDict[@"name"];
        if ([_stringToMatch length] == 0) {
            _stringToMatch = ruleDict[@"bundleid"];
            _matchesToBundleIdentifier = YES;
        }
        if (!_stringToMatch) {
            return nil;
        }
    }
    return self;
}

- (BOOL)matchItem:(id)arg1 {
    NSString *value = _matchesToBundleIdentifier ? [arg1 bundleIdentifier] : [arg1 excludeListName];
    return [self match:value];
}

- (BOOL)match:(id)arg1 {
    return NO;
}

- (id)stringToMatch {
    return _stringToMatch;
}

- (BOOL)matchesToBundleIdentifier {
    return _matchesToBundleIdentifier;
}

@end
