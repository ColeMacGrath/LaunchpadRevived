/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"
#import "ECSBDragState.h"

@interface ECSBBeginningDragState : ECSBDragState
{
@public
    CGPoint _location; // +0x60 ({CGPoint="x"d"y"d})
    CGRect _frame; // +0x70 ({CGRect="origin"{CGPoint="x"d"y"d}"size"{CGSize="width"d"height"d}})
}
- (id)initWithDragCapture:(id)dragCapture pager:(id)pager page:(id)page group:(id)group item:(id)item rootLayer:(id)rootLayer;
- (long long)type;
- (void)_restoreItemLayer:(id)itemLayer toGridLayer:(id)gridLayer layerSource:(id)layerSource animateSlideBack:(BOOL)animateSlideBack;
- (void)cancelDrag:(id)beginningState animateSlideBack:(BOOL)animateSlideBack;
- (id)description;
- (CGPoint)location;
- (void)setLocation:(CGPoint)location;
- (CGRect)frame;
- (void)setFrame:(CGRect)frame;
@end
