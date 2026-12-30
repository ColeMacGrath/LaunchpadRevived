/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface LPAppTreeNode : NSObject
{
@public
    NSString * _name; // +0x8 (@"NSString")
    NSString * _localizedName; // +0x10 (@"NSString")
    NSMutableArray * _children; // +0x18 (@"NSMutableArray")
    __weak LPAppTreeNode * _parent; // +0x20 (@"LPAppTreeNode")
}
- (id)initWithName:(id)name;
- (id)description;
- (id)path;
- (id)localizedName;
- (unsigned long long)depth;
- (BOOL)isLeaf;
- (void)addChild:(id)child;
- (void)removeChild:(id)child;
- (void)_appendTreeDescriptionToString:(id)str atLevel:(long long)level;
- (id)_nodeAtPathComponents:(id)components createIfNecessary:(BOOL)create;
- (void)_insertNode:(id)node atPathComponents:(id)components;
- (void)_deleteNodeAndPruneEmptyNodes:(BOOL)prune atPathComponents:(id)components;
- (BOOL)_apps:(id)block;
- (id)name;
- (id)parent;
- (void)setParent:(id)parent;
- (id)children;
@end
