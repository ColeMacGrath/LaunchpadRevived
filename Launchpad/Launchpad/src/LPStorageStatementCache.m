/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation LPStorageStatementCache

- (id)initWithQueue:(id)queue {
    self = [super init];
    if (self) {
        _queue = queue;
        _statements = [[NSMapTable alloc] initWithKeyOptions:NSPointerFunctionsStrongMemory
                                                valueOptions:(NSPointerFunctionsOpaqueMemory | NSPointerFunctionsOpaquePersonality)
                                                    capacity:0];
    }
    return self;
}

- (void)dealloc {
    if (_clearTimer != nil) {
        dispatch_source_cancel(_clearTimer);
    }
    _clearTimer = nil;
    [self clearStatements];
}

- (int)statmentWithNSString:(id)sqlString database:(sqlite3 *)db statement:(void *)outStmt {
    sqlite3_stmt *stmt = (sqlite3_stmt *)NSMapGet(_statements, (__bridge const void *)sqlString);
    if (stmt == NULL) {
        const char *zSql = [(NSString *)sqlString UTF8String];
        int err = sqlite3_prepare_v2(db, zSql, -1, &stmt, NULL);
        if (err != SQLITE_OK) {
            return err;
        }
        NSMapInsert(_statements, (__bridge const void *)sqlString, stmt);
    } else {
        sqlite3_reset(stmt);
    }

    if (outStmt != NULL) {
        *(sqlite3_stmt **)outStmt = stmt;
    }

    if (_clearTimer == nil) {
        dispatch_source_t timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, _queue);
        dispatch_source_set_event_handler(timer, ^{
            if (self->_clearTimer != nil) {
                dispatch_source_cancel(self->_clearTimer);
            }
            self->_clearTimer = nil;
            [self clearStatements];
        });
        dispatch_source_set_timer(timer, dispatch_time(DISPATCH_TIME_NOW, 3000000000LL), DISPATCH_TIME_FOREVER, 0);
        dispatch_resume(timer);
        _clearTimer = timer;
    } else {
        dispatch_source_set_timer(_clearTimer, dispatch_time(DISPATCH_TIME_NOW, 3000000000LL), DISPATCH_TIME_FOREVER, 0);
    }

    return SQLITE_OK;
}

- (int)statementWithString:(char *)sql database:(sqlite3 *)db statement:(void *)outStmt {
    NSString *sqlString = [NSString stringWithUTF8String:sql];
    return [self statmentWithNSString:sqlString database:db statement:outStmt];
}

- (void)clearStatements {
    NSMapEnumerator enumerator = NSEnumerateMapTable(_statements);
    void *key = NULL;
    void *value = NULL;
    while (NSNextMapEnumeratorPair(&enumerator, &key, &value)) {
        if (value != NULL) {
            sqlite3_finalize((sqlite3_stmt *)value);
        }
    }
    NSEndMapTableEnumeration(&enumerator);
    [_statements removeAllObjects];
}

@end
