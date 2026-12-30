/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <objc/message.h>

@implementation ECModalEventCaptureDelegate

- (BOOL)performAction:(SEL)action delegateAction:(SEL)delegateAction withEvent:(id)event {
    (void)action;
    if ([_handler respondsToSelector:delegateAction]) {
        return ((BOOL (*)(id, SEL, id, id))objc_msgSend)(_handler, delegateAction, event, _layer);
    }
    return NO;
}

- (BOOL)respondsToAction:(SEL)action delegateAction:(SEL)delegateAction {
    (void)action;
    return [_handler respondsToSelector:delegateAction];
}

@end
