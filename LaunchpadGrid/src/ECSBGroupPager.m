/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation ECSBGroupPager

- (id)initWithGroup:(id)group layoutRTL:(BOOL)layoutRTL {
    self = [super init];
    if (self) {
        _group = group;
        _layoutRTL = layoutRTL;
        _pagerSource = group;
        _scaleFactor = [group scaleFactor];
        _layer = [[ECSBGroupLayer alloc] initWithGroup:group groupPager:self layoutRTL:layoutRTL];
        _pages = [[NSMutableArray alloc] initWithCapacity:0];
    }
    return self;
}

- (id)addClientPage {
    id handler = _handler;
    ECSBGroup *group = _group;
    return [handler addPageToGroup:[[group item] clientItem]];
}

- (void)removeClientPage:(id)clientPage {
    id handler = _handler;
    ECSBGroup *group = _group;
    [handler removePage:clientPage fromGroup:[[group item] clientItem]];
}

- (BOOL)keyDown:(id)event {
    short keyData = [event keyData];
    if ((keyData == 13 || keyData == 3) && _selectedItem != nil) {
        id handler = _handler;
        [handler performActionForItem:[_selectedItem clientItem] withEvent:event sender:self];
    }
    return NO;
}

- (BOOL)navigate:(long long)direction withEvent:(id)event {
    ECSBEventHandler *eventHandler = _eventHandler;
    BOOL dragging = [eventHandler dragging];
    if (direction == 0 && !dragging && _selectedItem != nil) {
        if ([event commandKeyDown]) {
            id parent = [[_selectedItem parent] parent];
            if ([parent isKindOfClass:[ECSBGroupItem class]]) {
                __weak ECSBPager *weakPager = [[eventHandler springboard] pager];
                [CATransaction begin];
                [CATransaction setCompletionBlock:^{
                    [weakPager setSelectedItem:parent];
                }];
                [weakPager hideGroup];
                [CATransaction commit];
                return YES;
            }
        }
    }
    return [super navigate:direction withEvent:event];
}

- (id)group {
    return _group;
}

@end
