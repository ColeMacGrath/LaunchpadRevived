/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface LPStorageStatementCache : NSObject
{
@public
    NSMapTable * _statements; // +0x8 (@"NSMapTable")
    dispatch_source_t _clearTimer; // +0x10 (@"NSObject<OS_dispatch_source>")
    dispatch_queue_t _queue; // +0x18 (@"NSObject<OS_dispatch_queue>")
}
- (id)initWithQueue:(id)queue;
- (void)dealloc;
- (int)statmentWithNSString:(id)sqlString database:(sqlite3 *)db statement:(void *)outStmt;
- (int)statementWithString:(char *)sql database:(sqlite3 *)db statement:(void *)outStmt;
- (void)clearStatements;
@end
