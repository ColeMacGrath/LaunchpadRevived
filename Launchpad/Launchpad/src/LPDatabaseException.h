/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface LPDatabaseException : NSException
{
@public
    NSString * _method; // +0x28 (@"NSString")
    long long _line; // +0x30 (q)
    long long _dbError; // +0x38 (q)
    NSString * _dbErrorStr; // +0x40 (@"NSString")
}
- (id)initExceptionInMethod:(char *)method lineNumber:(long long)line database:(sqlite3 *)db ret:(int)ret;
- (id)description;
- (id)method;
- (long long)line;
- (long long)dbError;
- (id)dbErrorStr;
@end
