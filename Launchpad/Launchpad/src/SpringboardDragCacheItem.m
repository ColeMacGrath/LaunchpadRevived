/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <dlfcn.h>

typedef OSStatus (*LPCoreDragGetPasteboardFn)(void *drag, PasteboardRef *outPasteboard);
typedef Boolean (*LPLSCanOpenContentsOfPasteboardFn)(PasteboardRef pasteboard, CFURLRef appURL);

@implementation SpringboardDragCacheItem

- (id)initWithRunnable:(id)arg1 drag:(void *)arg2 forceAcceptance:(BOOL)arg3 {
    if ((self = [super init])) {
        _fileURL = [arg1 fileURLForDrag];
        if (!_fileURL) {
            _drag = arg2;
            return nil;
        }
        if (arg3) {
            _accepts = YES;
        } else if (arg2 != NULL) {
            static LPCoreDragGetPasteboardFn sCoreDragGetPasteboard = NULL;
            static LPLSCanOpenContentsOfPasteboardFn sLSCanOpenContentsOfPasteboard = NULL;
            static dispatch_once_t onceToken;
            dispatch_once(&onceToken, ^{
                sCoreDragGetPasteboard = (LPCoreDragGetPasteboardFn)dlsym(RTLD_DEFAULT, "CoreDragGetPasteboard");
                sLSCanOpenContentsOfPasteboard = (LPLSCanOpenContentsOfPasteboardFn)dlsym(RTLD_DEFAULT, "_LSCanOpenContentsOfPasteboard");
            });
            PasteboardRef pasteboard = NULL;
            if (sCoreDragGetPasteboard && sLSCanOpenContentsOfPasteboard &&
                sCoreDragGetPasteboard(arg2, &pasteboard) == 0 &&
                pasteboard != NULL &&
                sLSCanOpenContentsOfPasteboard(pasteboard, (__bridge CFURLRef)_fileURL)) {
                _accepts = YES;
            }
        }
        _drag = arg2;
    }
    return self;
}

- (id)fileURL {
    return _fileURL;
}

- (void *)drag {
    return _drag;
}

- (BOOL)accepts {
    return _accepts;
}

- (void)setAccepts:(BOOL)arg1 {
    _accepts = arg1;
}

@end
