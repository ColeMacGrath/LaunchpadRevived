/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <dlfcn.h>
#import <objc/message.h>

typedef bool (*LPOSFeatureEnabledImplFn)(const char *domain, const char *feature);

// Detects whether Apple Intelligence / Siri AI (/System/Applications/Siri AI.app, com.apple.campo)
// is currently enabled and visible on this Mac, vs classic /System/Applications/Siri.app.
BOOL LPIsSiriAIEnabled(void) {
    static NSString * const kSiriAIPath = @"/System/Applications/Siri AI.app";
    if (![[NSFileManager defaultManager] fileExistsAtPath:kSiriAIPath]) {
        return NO;
    }

    // 1. Check Siri AI.app's exact LSRequiredFeatureFlags: IntelligenceFlow/Campo & IntelligenceFlow/Linwood
    static LPOSFeatureEnabledImplFn sFeatureEnabled = NULL;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sFeatureEnabled = (LPOSFeatureEnabledImplFn)dlsym(RTLD_DEFAULT, "_os_feature_enabled_impl");
        dlopen("/System/Library/PrivateFrameworks/CloudSubscriptionFeatures.framework/CloudSubscriptionFeatures", RTLD_LAZY);
    });
    if (sFeatureEnabled) {
        if (!sFeatureEnabled("IntelligenceFlow", "Campo") || !sFeatureEnabled("IntelligenceFlow", "Linwood")) {
            return NO;
        }
    }

    // 2. Check live Apple Intelligence / Enhanced Siri enablement via CloudSubscriptionFeatures
    Class csfClass = NSClassFromString(@"CSFFeatureManager");
    SEL cachedSel = sel_registerName("cachedFeatureObjectWithId:");
    if (csfClass && [csfClass respondsToSelector:cachedSel]) {
        typedef id (*CachedFn)(Class, SEL, NSString *);
        id featObj = ((CachedFn)objc_msgSend)(csfClass, cachedSel, @"ai.enhanced-siri");
        if (featObj) {
            SEL canUseSel = sel_registerName("canUse");
            if ([featObj respondsToSelector:canUseSel]) {
                typedef BOOL (*CanUseFn)(id, SEL);
                if (((CanUseFn)objc_msgSend)(featObj, canUseSel)) {
                    return YES;
                }
                return NO;
            }
        }
    }

    // 3. Fallback: com.apple.gms.availability preference (written by Apple Intelligence opt-in)
    NSUserDefaults *gms = [[NSUserDefaults alloc] initWithSuiteName:@"com.apple.gms.availability"];
    if ([gms boolForKey:@"com.apple.gms.enhancedSiri.wasEverAvailable"] &&
        [gms boolForKey:@"com.apple.gms.availability.wasAvailable"]) {
        NSArray *reasons = [gms arrayForKey:@"com.apple.gms.availability.reasons"];
        return (reasons == nil || reasons.count == 0);
    }
    return NO;
}

@implementation LPLayoutExcludeList

- (id)initWithDictionary:(id)arg1 {
    NSDictionary *dict = arg1;
    self = [super init];
    if (self) {
        NSArray *bundleIDs = dict[@"bundleids"];
        NSArray *rules = dict[@"rules"];
        NSMutableSet *ids = bundleIDs ? [NSMutableSet setWithArray:bundleIDs] : [NSMutableSet set];
        [ids addObject:@"com.apple.apps.launcher"];
        [ids addObject:@"com.apple.launchpad.launcher"];
        [ids addObject:@"com.mac.launchpad"];
        NSString *selfBundleID = [[NSBundle mainBundle] bundleIdentifier];
        if (selfBundleID.length > 0) {
            [ids addObject:selfBundleID];
        }
        _bundleIDExcludeList = [ids copy];
        NSMutableArray *parsedRules = [NSMutableArray arrayWithCapacity:[rules count]];
        for (id ruleDict in rules) {
            _LPLayoutRule *rule = [_LPLayoutRule rule:ruleDict];
            if (rule) {
                [parsedRules addObject:rule];
            }
        }
        _rulesBasedExcludeList = parsedRules;
        _version = (unsigned long long)[dict[@"version"] integerValue];
    }
    return self;
}

- (BOOL)itemExcluded:(id)arg1 {
    NSString *bid = [arg1 bundleIdentifier];
    NSString *lowerBid = [bid lowercaseString];

    // Always hide /System/Applications/Apps.app and Launchpad itself (our own bundle ID)
    NSString *selfBid = [[[NSBundle mainBundle] bundleIdentifier] lowercaseString];
    if ([lowerBid isEqualToString:@"com.apple.apps.launcher"] ||
        [lowerBid isEqualToString:@"com.apple.launchpad.launcher"] ||
        [lowerBid isEqualToString:@"com.mac.launchpad"] || [lowerBid isEqualToString:@"local.classic.pinch"] || [lowerBid isEqualToString:@"com.moisescordova.launchpad"] || [lowerBid hasPrefix:@"com.moisescordova.launchpad."] ||
        (selfBid.length > 0 && [lowerBid isEqualToString:selfBid])) {
        return YES;
    }

    // Auto-swap between /System/Applications/Siri AI.app (com.apple.campo) and
    // /System/Applications/Siri.app (com.apple.siri.launcher) based on Siri AI enablement!
    BOOL siriAIEnabled = LPIsSiriAIEnabled();
    if (siriAIEnabled && [lowerBid isEqualToString:@"com.apple.siri.launcher"]) {
        return YES;
    }
    if (!siriAIEnabled && [lowerBid isEqualToString:@"com.apple.campo"]) {
        return YES;
    }

    if ([arg1 isStoreApp] || [arg1 addedByUser]) {
        return NO;
    }
    if (bid && [_bundleIDExcludeList containsObject:bid]) {
        return YES;
    }
    for (_LPLayoutRule *rule in _rulesBasedExcludeList) {
        if ([rule matchItem:arg1]) {
            return YES;
        }
    }
    return NO;
}

- (unsigned long long)version {
    return _version;
}

- (void)setVersion:(unsigned long long)arg1 {
    _version = arg1;
}

@end
