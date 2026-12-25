/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation ECSBContainerItem

- (id)init
{
    self = [super init];
    if (self != nil) {
        _items = [[NSMutableArray alloc] initWithCapacity:0];
    }
    return self;
}

- (unsigned long long)numberOfItems
{
    return [_items count];
}

- (void)addItem:(id)item
{
    [_items addObject:item];
    [item setParent:self];
}

- (void)insertItem:(id)item atIndex:(unsigned long long)index
{
    if (index < [_items count]) {
        [_items insertObject:item atIndex:index];
    } else {
        [_items addObject:item];
    }
    [item setParent:self];
}

- (void)moveItem:(id)item toIndex:(unsigned long long)index
{
    [_items removeObject:item];
    [self insertItem:item atIndex:index];
}

- (void)removeItem:(id)item
{
    [_items removeObject:item];
}

- (unsigned long long)indexOfItem:(id)item
{
    return [_items indexOfObjectIdenticalTo:item];
}

- (id)itemForClientItem:(id)clientItem
{
    id found = [super itemForClientItem:clientItem];
    if (found == nil) {
        for (ECSBItem *item in _items) {
            found = [item itemForClientItem:clientItem];
            if (found != nil) {
                break;
            }
        }
    }
    return found;
}

- (id)itemAtIndex:(unsigned long long)index
{
    if (index < [_items count]) {
        return _items[index];
    }
    return nil;
}

- (id)items
{
    return _items;
}

- (void)setItems:(id)items
{
    _items = items;
}

@end
