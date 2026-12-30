/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "LPAppTreeNode.h"

@interface LPAppTree : LPAppTreeNode
{
@public
    NSMutableDictionary * _nodesByBundleIdentifier; // +0x28 (@"NSMutableDictionary")
}
- (id)init;
- (void)addAppsFromGroup:(id)group;
- (id)addApp:(id)app;
- (void)addApps:(id)apps;
- (void)removeApp:(id)app;
- (id)splitOutTreeAtPath:(id)path;
- (void)mergeTree:(id)otherTree;
- (void)removeApps:(id)apps;
- (id)subNodeAtPath:(id)path;
- (void)iterateAllAppsAtPath:(id)path matching:(id)block;
- (id)nodesForBundleIdentifier:(id)bundleID;
- (id)treeDescription;
@end
