/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#pragma once
#import "LPForwardDecls.h"

@interface ECTextInputLayer : CALayer
{
@public
    CALayerHost * _hostLayer; // +0x8 (@"CALayerHost")
    CALayer * _magnifyLayer; // +0x10 (@"CALayer")
    CALayer * _cancelSearchLayer; // +0x18 (@"CALayer")
    ECTextLayer * _placeholderLayer; // +0x20 (@"ECTextLayer")
    long long _type; // +0x28 (q)
    unsigned int _windowID; // +0x30 (I)
    LPProcessSerialNumber _psn; // +0x34 ({CPSProcessSerNum="hi"I"lo"I})
    int _pid; // +0x3c (i)
    NSString * _stringValue; // +0x40 (@"NSString")
    NSString * _placeholderString; // +0x48 (@"NSString")
    NSDictionary * _placeholderAttributes; // +0x50 (@"NSDictionary")
    unsigned char _connection_uuid[16]; // +0x58
    CGSize _size; // +0x68 ({CGSize="width"d"height"d})
    CGRect _globalHostFrame; // +0x78 ({CGRect="origin"{CGPoint="x"d"y"d}"size"{CGSize="width"d"height"d}})
    double _margin; // +0x98 (d)
    id _font; // +0xa0 (@)
    double _fontSize; // +0xa8 (d)
    CGColorRef _foregroundColor; // +0xb0 (^{CGColor=})
    float _scaleFactor; // +0xb8 (f)
    unsigned int _mouseDownInHost:1; // +0xbc
    unsigned int _mouseDownInClear:1; // +0xbc
    unsigned int _hasConnection:1; // +0xbc
    unsigned int _connectionInvalid:1; // +0xbc
    unsigned int _textFieldActive:1; // +0xbc
    unsigned int _queueEvents:1; // +0xbc
    unsigned int _fadeWhenNotActive:1; // +0xbc
    unsigned int _hasFocus:1; // +0xbc
    unsigned int _updatingValueFromServer:1; // +0xbd
    unsigned int _isMarked:1; // +0xbd
    unsigned int _layoutRTL:1; // +0xbd
    id _visibleBlock; // +0xc0 (@?)
    NSMutableArray * _queuedEvents; // +0xc8 (@"NSMutableArray")
    xpc_object_t _connection; // +0xd0 (@"NSObject<OS_xpc_object>")
    WALayerKitWindow * _containerWindow; // +0xd8 (@"WALayerKitWindow")
    double _actualWidth; // +0xe0 (d)
}
+ (id)layerForHelperPID:(int)pid;
- (id)initWithCGSize:(CGSize)size type:(long long)type scaleFactor:(float)scaleFactor layoutRTL:(BOOL)layoutRTL containerWindow:(id)containerWindow;
- (void)dealloc;
- (void)_fontChanged;
- (LPProcessSerialNumber)_fetchPSN;
- (void)setStringValue:(id)stringValue;
- (void)_sendStringValueMessage;
- (void)setPlaceholderString:(id)placeholderString;
- (void)setFont:(id)font;
- (void)setFontSize:(double)fontSize;
- (void)setForegroundColor:(CGColorRef)color;
- (void)setTextFieldActive:(BOOL)active;
- (void)setFadeWhenNotActive:(BOOL)fade;
- (void)setHasFocus:(BOOL)hasFocus;
- (void)setScaleFactor:(float)scaleFactor;
- (void)invalidate;
- (void)registerContext:(unsigned int)contextId window:(unsigned int)windowId;
- (void)_getStringValueWithBlock:(id)block;
- (CGRect)_getHostFrame;
- (void)_synchronizeWindowLocation;
- (void)_setupSearchLayers;
- (void)_darkenCancelLayer:(BOOL)darken;
- (void)_updateStringValue:(id)value width:(double)width complete:(BOOL)complete;
- (void)_updateStringValue;
- (void)_processPendingEvents;
- (void)layout;
- (void)selectAllText;
- (void)setFrame:(CGRect)frame;
- (void)layoutSublayers;
- (void)_ensureConnection;
- (void)_sendSetMiniViewMessage;
- (void)_doCommunicationSetup;
- (void)_setupConnection;
- (void)_closeConnection;
- (void)_forwardEvent:(id)event;
- (BOOL)leftMouseDown:(id)event;
- (BOOL)leftMouseUp:(id)event;
- (BOOL)leftMouseDragged:(id)event;
- (BOOL)mouseEntered:(id)event;
- (BOOL)mouseMoved:(id)event;
- (BOOL)mouseExited:(id)event;
- (BOOL)mouseEntered:(id)event in:(id)layer;
- (BOOL)mouseExited:(id)event in:(id)layer;
- (BOOL)leftMouseDraggedEntered:(id)event in:(id)layer;
- (BOOL)leftMouseDraggedExited:(id)event in:(id)layer;
- (BOOL)handleKeyEvent:(id)event;
- (id)visibleBlock;
- (void)setVisibleBlock:(id)block;
- (id)stringValue;
- (id)placeholderString;
- (id)font;
- (double)fontSize;
- (CGColorRef)foregroundColor;
- (BOOL)textFieldActive;
- (BOOL)fadeWhenNotActive;
- (BOOL)hasFocus;
- (float)scaleFactor;
- (BOOL)isMarked;
- (id)containerWindow;
- (void)setContainerWindow:(id)containerWindow;
- (LPProcessSerialNumber)psn;
- (unsigned int)windowID;
- (double)actualWidth;
- (void)setActualWidth:(double)actualWidth;
@end
