/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

extern xpc_object_t xpc_connection_copy_entitlement_value(xpc_connection_t connection, const char *entitlement);

static void _LPXPCSetString(xpc_object_t dict, const char *key, NSString *value) {
    if (value) {
        const char *utf8 = [value UTF8String];
        if (utf8) {
            xpc_dictionary_set_string(dict, key, utf8);
        }
    }
}

@implementation LPSpringboardConnection

- (id)initWithSpringboard:(id)arg1 {
    self = [super init];
    if (self) {
        _connection = nil;
        _springboard = arg1;
    }
    return self;
}

- (void)dealloc {
    if (_connection) {
        xpc_connection_cancel(_connection);
    }
}

- (void)activate {
    [self _setupListener];
}

- (void)_setupListener {
    xpc_connection_t conn = xpc_connection_create_mach_service("com.apple.dock.launchpad",
                                                               dispatch_get_main_queue(),
                                                               XPC_CONNECTION_MACH_SERVICE_LISTENER);
    if (conn) {
        xpc_connection_set_event_handler(conn, ^(xpc_object_t event) {
            xpc_type_t type = xpc_get_type(event);
            if (type == XPC_TYPE_ERROR) {
                if (event != XPC_ERROR_CONNECTION_INVALID) {
                    const char *desc = xpc_dictionary_get_string(event, XPC_ERROR_KEY_DESCRIPTION);
                    NSLog(@"LPSpringboard connection xpc error: %s", desc);
                }
            } else if (type == XPC_TYPE_CONNECTION) {
                xpc_connection_t peer = (xpc_connection_t)event;
                xpc_connection_set_target_queue(peer, dispatch_get_main_queue());
                [self _acceptConnection:peer];
            } else {
                char *desc = xpc_copy_description(event);
                if (desc) {
                    NSLog(@"%s: unknown XPC message type %p for event: %s",
                          "-[LPSpringboardConnection _setupListener]_block_invoke", type, desc);
                    free(desc);
                }
            }
        });
        xpc_connection_resume(conn);
    } else {
        fprintf(stderr, "Failed to set up %s service.\n", "com.apple.dock.launchpad");
    }
    _connection = conn;
}

- (void)_acceptConnection:(id)arg1 {
    xpc_connection_t peer = (xpc_connection_t)arg1;
    xpc_connection_set_event_handler(peer, ^(xpc_object_t event) {
        xpc_type_t type = xpc_get_type(event);
        if (type == XPC_TYPE_ERROR) {
            return;
        }
        if (type == XPC_TYPE_DICTIONARY) {
            uint64_t message = xpc_dictionary_get_uint64(event, "message");
            if (message == 1) {
                [self _getApplicationList:event];
            }
        } else {
            char *desc = xpc_copy_description(event);
            if (desc) {
                NSLog(@"%s: unknown launchpad connection XPC message type %p for event: %s",
                      "-[LPSpringboardConnection _acceptConnection:]_block_invoke", type, desc);
                free(desc);
            }
        }
    });
    xpc_connection_resume(peer);
}

- (void)_getApplicationList:(id)arg1 {
    xpc_object_t msg = (xpc_object_t)arg1;
    xpc_connection_t remote = xpc_dictionary_get_remote_connection(msg);
    xpc_object_t entitlement = xpc_connection_copy_entitlement_value(remote, "com.apple.private.launchpad.list");
    BOOL entitled = NO;
    xpc_object_t appsArray = xpc_array_create(NULL, 0);
    if (entitlement && xpc_bool_get_value(entitlement)) {
        NSArray *allApps = [_springboard allApps];
        if (appsArray && allApps) {
            for (LPApp *app in allApps) {
                xpc_object_t appDict = xpc_dictionary_create(NULL, NULL, 0);
                if (appDict) {
                    _LPXPCSetString(appDict, "title", [app title]);
                    _LPXPCSetString(appDict, "bundleID", [app bundleIdentifier]);
                    _LPXPCSetString(appDict, "lastKnownPath", [[app lastURL] path]);
                    xpc_dictionary_set_bool(appDict, "addedByUser", [app addedByUser]);
                    xpc_dictionary_set_bool(appDict, "storeApp", [app isStoreApp]);
                    NSData *bookmarkData = [app bookmarkData];
                    if (bookmarkData) {
                        xpc_dictionary_set_data(appDict, "bookmarkData", [bookmarkData bytes], [bookmarkData length]);
                    }
                    xpc_array_append_value(appsArray, appDict);
                }
            }
        }
        entitled = YES;
    }
    xpc_object_t reply = xpc_dictionary_create_reply(msg);
    if (reply) {
        if (appsArray) {
            xpc_dictionary_set_value(reply, "applications", appsArray);
        }
        if (!entitled) {
            xpc_dictionary_set_string(reply, "error", "not entitled");
        }
        xpc_connection_send_message(remote, reply);
    }
}

@end
