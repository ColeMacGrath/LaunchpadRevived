/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation LPDatabaseException

- (id)initExceptionInMethod:(char *)method lineNumber:(long long)line database:(sqlite3 *)db ret:(int)ret {
    self = [super initWithName:@"LPDatabaseException" reason:@"Database Corruption" userInfo:nil];
    if (self) {
        const char *errMsg = sqlite3_errmsg(db);
        if (errMsg != NULL) {
            _dbErrorStr = [[NSString alloc] initWithUTF8String:errMsg];
        }
        _dbError = (long long)ret;
        if (method != NULL) {
            _method = [[NSString alloc] initWithUTF8String:method];
        }
        _line = line;
    }
    return self;
}

- (id)description {
    return [NSString stringWithFormat:@"LPDatabaseException: %@:%ld %@ (%ld)",
            _method, (long)_line, _dbErrorStr, (long)_dbError];
}

- (id)method {
    return _method;
}

- (long long)line {
    return _line;
}

- (long long)dbError {
    return _dbError;
}

- (id)dbErrorStr {
    return _dbErrorStr;
}

@end
