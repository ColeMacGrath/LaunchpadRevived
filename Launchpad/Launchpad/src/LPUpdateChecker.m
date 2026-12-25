/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LPUpdateChecker.h"
#import "LPAccessibilitySheetController.h"

static NSString * const LPReleasePage = @"https://github.com/nfzerox/LaunchpadRevived/releases";
static NSString * const LPLatestReleaseAPI = @"https://api.github.com/repos/nfzerox/LaunchpadRevived/releases/latest";

@interface LPUpdateChecker ()
@property (nonatomic, readwrite, getter=isChecking) BOOL checking;
@property (nonatomic) BOOL manualRequested;
@end

@implementation LPUpdateChecker

+ (NSString *)stableVersion:(id)value {
    if (![value isKindOfClass:NSString.class] || [value length] > 48) return nil;
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:
        @"^v?([0-9]{1,9})(\\.[0-9]{1,9}){0,3}$" options:0 error:nil];
    NSRange range = NSMakeRange(0, [value length]);
    NSTextCheckingResult *match = [regex firstMatchInString:value options:0 range:range];
    if (!match || !NSEqualRanges(match.range, range)) return nil;
    return [value hasPrefix:@"v"] ? [value substringFromIndex:1] : value;
}

+ (NSComparisonResult)compareVersion:(NSString *)left toVersion:(NSString *)right {
    NSArray *a = [left componentsSeparatedByString:@"."];
    NSArray *b = [right componentsSeparatedByString:@"."];
    for (NSUInteger i = 0; i < MAX(a.count, b.count); i++) {
        long long x = i < a.count ? [a[i] longLongValue] : 0;
        long long y = i < b.count ? [b[i] longLongValue] : 0;
        if (x != y) return x > y ? NSOrderedDescending : NSOrderedAscending;
    }
    return NSOrderedSame;
}

- (void)showTitle:(NSString *)title detail:(NSString *)detail release:(BOOL)release {
    NSAlert *alert = [NSAlert new];
    alert.messageText = title;
    alert.informativeText = detail;
    if (release) {
        [alert addButtonWithTitle:LPLocalized(@"updatechecker.view-release", @"View Releases")];
    }
    [alert addButtonWithTitle:LPLocalized(@"common.ok", @"OK")];
    [NSApp activateIgnoringOtherApps:YES];
    NSModalResponse response = [alert runModal];
    if (response == NSAlertFirstButtonReturn && release) {
        [[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:LPReleasePage]];
    }
}

- (void)checkManually:(BOOL)manual {
    NSAssert(NSThread.isMainThread, @"Update state belongs to the main thread");
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    if (self.checking) {
        self.manualRequested |= manual;
        return;
    }
    if (!manual) {
        if ([defaults objectForKey:@"LPAutomaticUpdateChecks"] != nil && ![defaults boolForKey:@"LPAutomaticUpdateChecks"]) return;
        NSDate *last = [defaults objectForKey:@"LPLastUpdateAttempt"];
        if ([last isKindOfClass:NSDate.class] && -last.timeIntervalSinceNow < 86400) return;
    }
    self.checking = YES;
    self.manualRequested = manual;
    [defaults setObject:NSDate.date forKey:@"LPLastUpdateAttempt"];

    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:LPLatestReleaseAPI]
                                                           cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                       timeoutInterval:20];
    [request setValue:@"application/vnd.github+json" forHTTPHeaderField:@"Accept"];
    [request setValue:@"2026-03-10" forHTTPHeaderField:@"X-GitHub-Api-Version"];
    [request setValue:@"LaunchpadRevived-UpdateChecker" forHTTPHeaderField:@"User-Agent"];

    [[[NSURLSession sharedSession] dataTaskWithRequest:request completionHandler:
      ^(NSData *data, NSURLResponse *response, NSError *error) {
        NSInteger status = [response isKindOfClass:NSHTTPURLResponse.class]
            ? ((NSHTTPURLResponse *)response).statusCode : 0;
        id object = (data.length && data.length <= 1024 * 1024)
            ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
        NSDictionary *release = [object isKindOfClass:NSDictionary.class] ? object : nil;
        NSString *version = [LPUpdateChecker stableVersion:release[@"tag_name"]];
        BOOL stable = [release[@"draft"] isKindOfClass:NSNumber.class] &&
                      [release[@"prerelease"] isKindOfClass:NSNumber.class] &&
                      ![release[@"draft"] boolValue] && ![release[@"prerelease"] boolValue];

        dispatch_async(dispatch_get_main_queue(), ^{
            BOOL interactive = self.manualRequested;
            self.checking = NO;
            self.manualRequested = NO;

            NSString *failure = nil;
            if (error) {
                failure = error.localizedDescription;
            } else if (status == 404) {
                failure = LPLocalized(@"updatechecker.no-release", @"GitHub has no accessible published release for this project yet.");
            } else if (status == 403 || status == 429) {
                failure = LPLocalized(@"updatechecker.rate-limited", @"GitHub temporarily limited update checks. Please try again later.");
            } else if (status != 200) {
                failure = [NSString stringWithFormat:LPLocalized(@"updatechecker.http-error", @"GitHub returned HTTP %ld. Please try again later."), (long)status];
            } else if (!version || !stable) {
                failure = LPLocalized(@"updatechecker.unsupported-version", @"The latest release has an unsupported version format. You can check the project’s Releases page.");
            }

            NSString *current = [LPUpdateChecker stableVersion:
                [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"]];
            if (!failure && !current) {
                failure = LPLocalized(@"updatechecker.dev-build", @"This development build has no comparable release version.");
            }
            if (failure) {
                if (interactive) {
                    [self showTitle:LPLocalized(@"updatechecker.unable-title", @"Unable to Check for Updates")
                             detail:failure
                            release:YES];
                }
                return;
            }
            if ([LPUpdateChecker compareVersion:version toVersion:current] == NSOrderedDescending) {
                if (!interactive && [[defaults stringForKey:@"LPAnnouncedRelease"] isEqual:version]) return;
                [defaults setObject:version forKey:@"LPAnnouncedRelease"];
                [self showTitle:LPLocalized(@"updatechecker.new-version-title", @"A New Version Is Available")
                         detail:[NSString stringWithFormat:LPLocalized(@"updatechecker.new-version-detail", @"Launchpad Revived %@ is available. You’re using %@."), version, current]
                        release:YES];
            } else {
                if (interactive) {
                    [self showTitle:LPLocalized(@"updatechecker.up-to-date-title", @"You’re Up to Date")
                             detail:[NSString stringWithFormat:LPLocalized(@"updatechecker.up-to-date-detail", @"You’re using Launchpad Revived %@."), current]
                            release:YES];
                }
            }
        });
    }] resume];
}

@end
