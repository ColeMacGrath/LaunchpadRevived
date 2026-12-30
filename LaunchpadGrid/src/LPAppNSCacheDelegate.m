/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation LPAppNSCacheDelegate

- (void)cache:(id)cache willEvictObject:(id)obj {
    os_log_t log = LPLogSpringboard();
    if (os_log_type_enabled(log, OS_LOG_TYPE_DEBUG)) {
        os_log_debug(log, "Evicting %@ from cache.", obj);
    }
}

@end
