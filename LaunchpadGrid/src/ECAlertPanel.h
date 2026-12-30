/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECAlertPanel : NSObject
{
@public
    __weak id _delegate; // +0x8 (@"<ECAlertPanelDelegate>")
    _ECAlertPanelBackgroundLayer * _backgroundLayer; // +0x10 (@"_ECAlertPanelBackgroundLayer")
    CALayerHost * _hostLayer; // +0x18 (@"CALayerHost")
    unsigned int _windowID; // +0x20 (I)
    CGRect _globalHostFrame; // +0x28 ({CGRect="origin"{CGPoint="x"d"y"d}"size"{CGSize="width"d"height"d}})
    LPProcessSerialNumber _psn; // +0x48 ({CPSProcessSerNum="hi"I"lo"I})
    int _pid; // +0x50 (i)
    unsigned char _connection_uuid[16]; // +0x54
    xpc_object_t _connection; // +0x68 (@"NSObject<OS_xpc_object>")
    NSMutableArray * _queuedEvents; // +0x70 (@"NSMutableArray")
    float _scaleFactor; // +0x78 (f)
    unsigned int _mouseDownInHost:1; // +0x7c
    unsigned int _hasConnection:1; // +0x7c
    unsigned int _connectionInvalid:1; // +0x7c
    unsigned int _queueEvents:1; // +0x7c
    __weak id _icon; // +0x80 (@)
    __weak NSString * _alertTitle; // +0x88 (@"NSString")
    __weak NSString * _alertMessage; // +0x90 (@"NSString")
    __weak NSString * _cancelButtonTitle; // +0x98 (@"NSString")
    __weak NSString * _actionButtonTitle; // +0xa0 (@"NSString")
    WALayerKitWindow * _containerWindow; // +0xa8 (@"WALayerKitWindow")
}
+ (id)alertPanelForHelperPID:(int)pid;
+ (id)activeAlertPanel;
- (id)initWithTitle:(id)title message:(id)message icon:(id)icon delegate:(id)delegate cancelButtonTitle:(id)cancelButtonTitle actionButtonTitle:(id)actionButtonTitle scaleFactor:(float)scaleFactor containerWindow:(id)containerWindow;
- (void)dealloc;
- (void)setScaleFactor:(float)scaleFactor;
- (void)showRelativeToLayer:(id)relativeLayer inRootLayer:(id)rootLayer;
- (void)dismiss;
- (void)dismissWithClickedButtonIndex:(long long)buttonIndex;
- (void)registerContext:(unsigned int)contextId window:(unsigned int)windowId;
- (void)_sendShowPanelMessage;
- (void)_sendClosePanelMessageWithButtonIndex:(unsigned long long)buttonIndex;
- (void)_sendSetMiniViewMessage;
- (LPProcessSerialNumber)_fetchPSN;
- (void)_ensureConnection;
- (void)_setupConnection;
- (void)_closeConnection;
- (void)_synchronizeWindowLocation;
- (BOOL)keyDown:(id)event;
- (void)_processPendingEvents;
- (void)_forwardEvent:(id)event;
- (BOOL)leftMouseDown:(id)event in:(id)layer;
- (BOOL)leftMouseDragged:(id)event in:(id)layer;
- (BOOL)leftMouseUp:(id)event in:(id)layer;
- (BOOL)mouseMoved:(id)event in:(id)layer;
- (float)scaleFactor;
- (LPProcessSerialNumber)psn;
- (id)icon;
- (void)setIcon:(id)icon;
- (id)alertTitle;
- (void)setAlertTitle:(id)title;
- (id)alertMessage;
- (void)setAlertMessage:(id)message;
- (id)cancelButtonTitle;
- (void)setCancelButtonTitle:(id)title;
- (id)actionButtonTitle;
- (void)setActionButtonTitle:(id)title;
- (id)containerWindow;
- (void)setContainerWindow:(id)containerWindow;
@end
