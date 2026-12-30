/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <objc/message.h>
#import <dlfcn.h>

@implementation ECScreenTimeController {
    BOOL _enabledFlag;
}

+ (id)queue {
    static dispatch_queue_t sScreenTimeQueue = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sScreenTimeQueue = dispatch_queue_create("Screen Time", DISPATCH_QUEUE_SERIAL);
    });
    return sScreenTimeQueue;
}

+ (CGImageRef)restrictedImageFor:(float)scaleFactor {
    id img = [[ECMultiScaleImageCache sharedCache] imageWithName:@"hourglass"
                                                  andScaleFactor:scaleFactor
                                       removingOtherScaleFactors:NO];
    if (img != nil && CFGetTypeID((__bridge CFTypeRef)img) == CGImageGetTypeID()) {
        return (__bridge CGImageRef)img;
    }
    return NULL;
}

- (id)debugDescription {
    NSArray<NSString *> *apps = [self applications] ?: @[];
    NSUInteger totalSize = 0;
    for (NSString *app in apps) {
        totalSize += [app lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
    }
    return [NSString stringWithFormat:@"%@ { isEnabled=%@, appCount=%lu, sizeOfApps=%lu, applications=%@, policiesByApplication=%@ }",
            [self description],
            [self isEnabled] ? @"true" : @"false",
            (unsigned long)apps.count,
            (unsigned long)totalSize,
            apps,
            policiesByApplication ?: @{}];
}

- (id)applications {
    return applications ?: @[];
}

- (void)setApplications:(id)newApps {
    NSArray *oldApps = applications;
    NSArray *updated = [newApps isKindOfClass:[NSArray class]] ? [newApps copy] : @[];
    applications = updated;

    if ([oldApps isEqualToArray:updated]) {
        return;
    }

    dispatch_source_t timer = (dispatch_source_t)assignmentTimer;
    if (timer == nil) {
        timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
        __weak ECScreenTimeController *weakSelf = self;
        dispatch_source_set_event_handler(timer, ^{
            ECScreenTimeController *strongSelf = weakSelf;
            if (!strongSelf) return;
            [strongSelf _handleAssignmentTimerFired];
        });
        dispatch_source_set_timer(timer,
                                  dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1 * NSEC_PER_SEC)),
                                  DISPATCH_TIME_FOREVER,
                                  (uint64_t)(0.01 * NSEC_PER_SEC));
        assignmentTimer = timer;
        dispatch_resume(timer);
    } else {
        dispatch_source_set_timer(timer,
                                  dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1 * NSEC_PER_SEC)),
                                  DISPATCH_TIME_FOREVER,
                                  (uint64_t)(0.01 * NSEC_PER_SEC));
    }
}

- (void)_handleAssignmentTimerFired {
    NSSet *appSet = [NSSet setWithArray:([self applications] ?: @[])];
    NSMutableDictionary *dict = (NSMutableDictionary *)policiesByApplication;
    if ([dict isKindOfClass:[NSMutableDictionary class]]) {
        NSArray *keys = [dict allKeys];
        for (id key in keys) {
            if (![appSet containsObject:key]) {
                [dict removeObjectForKey:key];
            }
        }
    }
    [self _requestPoliciesIfNeeded];

    dispatch_source_t timer = (dispatch_source_t)assignmentTimer;
    if (timer != nil) {
        dispatch_source_cancel(timer);
        assignmentTimer = nil;
    }
}

- (void)_requestPoliciesIfNeeded {
    if (![self isEnabled]) return;
    NSArray *apps = [self applications];
    if (apps.count == 0) return;
    if (policyMonitor == nil) return;

    SEL reqSel = NSSelectorFromString(@"requestPoliciesForBundleIdentifiers:completionHandler:");
    if (![policyMonitor respondsToSelector:reqSel]) return;

    void (^completion)(NSDictionary *, NSError *) = ^(NSDictionary *policies, NSError *error) {
        if (error != nil || policies == nil) return;
        dispatch_async(dispatch_get_main_queue(), ^{
            [self _applyPolicies:policies];
        });
    };

    ((void (*)(id, SEL, id, id))objc_msgSend)(policyMonitor, reqSel, apps, completion);
}

- (void)_applyPolicies:(NSDictionary *)policies {
    if (![policiesByApplication isKindOfClass:[NSMutableDictionary class]]) {
        policiesByApplication = [NSMutableDictionary dictionary];
    }
    NSMutableDictionary *current = (NSMutableDictionary *)policiesByApplication;
    NSMutableDictionary *changed = [NSMutableDictionary dictionary];
    BOOL anyRestricted = NO;

    for (NSString *bundleID in policies) {
        NSNumber *policyVal = policies[bundleID];
        BOOL restricted = ([policyVal integerValue] != 0);
        if (restricted) {
            anyRestricted = YES;
        }
        NSNumber *existing = current[bundleID];
        if (existing == nil || [existing boolValue] != restricted) {
            current[bundleID] = @(restricted);
            changed[bundleID] = @(restricted);
        }
    }

    void (^policyBlock)(id, NSDictionary *) = policyChangedCompletion;
    if (policyBlock) {
        policyBlock(self, changed);
    }

    if (!anyRestricted) {
        BOOL hasAny = NO;
        for (NSString *key in current) {
            if ([current[key] boolValue]) {
                hasAny = YES;
                break;
            }
        }
        if (!hasAny) {
            [self setIsEnabled:0];
        }
    }
}

- (id)restrictedApplications {
    NSMutableSet *result = [NSMutableSet set];
    NSDictionary *dict = (NSDictionary *)policiesByApplication;
    for (NSString *bundleID in dict) {
        if ([dict[bundleID] boolValue]) {
            [result addObject:bundleID];
        }
    }
    return result;
}

- (char)isEnabled {
    return _enabledFlag ? 1 : 0;
}

- (void)setIsEnabled:(char)enabled {
    BOOL newVal = (enabled != 0);
    BOOL oldVal = _enabledFlag;
    _enabledFlag = newVal;
    isEnabled = @(newVal);

    if (oldVal != newVal) {
        if (!newVal) {
            [self setApplications:@[]];
        }
        void (^stateBlock)(id, BOOL) = stateChangedCompletion;
        if (stateBlock) {
            stateBlock(self, _enabledFlag);
        }
    }
}

- (id)initWithPolicyChangedCompletion:(id)policyCompletion stateChangedCompletion:(id)stateCompletion {
    self = [super init];
    if (self) {
        policyMonitor = nil;
        policiesByApplication = [NSMutableDictionary dictionary];
        assignmentTimer = nil;
        applications = @[];
        _enabledFlag = NO;
        isEnabled = @NO;
        policyChangedCompletion = [policyCompletion copy];
        stateChangedCompletion = [stateCompletion copy];

        static dispatch_once_t dlOnce;
        dispatch_once(&dlOnce, ^{
            dlopen("/System/Library/PrivateFrameworks/DeviceManagement.framework/DeviceManagement", RTLD_LAZY);
        });

        Class monitorCls = NSClassFromString(@"DMFApplicationPolicyMonitor");
        SEL createSel = NSSelectorFromString(@"createPolicyMonitorWithPolicyChangeHandler:completionHandler:");
        if (monitorCls != Nil && [monitorCls respondsToSelector:createSel]) {
            __weak ECScreenTimeController *weakSelf = self;
            void (^changeHandler)(void) = ^{
                dispatch_async(dispatch_get_main_queue(), ^{
                    ECScreenTimeController *strongSelf = weakSelf;
                    if (!strongSelf) return;
                    if (![strongSelf isEnabled]) {
                        [strongSelf setIsEnabled:1];
                    } else {
                        [strongSelf _requestPoliciesIfNeeded];
                    }
                });
            };

            void (^completionHandler)(id, BOOL, NSError *) = ^(id monitor, BOOL enabled, NSError *error) {
                (void)error;
                self->policyMonitor = monitor;
                [self setIsEnabled:enabled ? 1 : 0];
            };

            ((void (*)(id, SEL, id, id))objc_msgSend)(monitorCls, createSel, changeHandler, completionHandler);
        }
    }
    return self;
}

- (char)isApplicationRestrictedWithBundleID:(id)bundleID {
    if (!bundleID) return 0;
    NSDictionary *dict = (NSDictionary *)policiesByApplication;
    NSNumber *val = dict[bundleID];
    return [val boolValue] ? 1 : 0;
}

- (id)init {
    [self doesNotRecognizeSelector:_cmd];
    return nil;
}

@end
