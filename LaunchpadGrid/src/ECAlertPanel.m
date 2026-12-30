/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <objc/runtime.h>

@interface NSObject (ECAlertPanelDelegateProtocol)
- (void)willPresentAlertPanel:(id)panel;
- (void)didPresentAlertPanel:(id)panel;
- (void)alertPanel:(id)panel clickedButtonIndex:(long long)index;
- (void)alertPanelCancel:(id)panel;
- (void)alertPanel:(id)panel willDismissWithButtonIndex:(long long)index;
- (void)alertPanel:(id)panel didDismissWithButtonIndex:(long long)index;
@end

@interface CALayer (ECAlertPanelHostCompat)
@property (nonatomic, assign) BOOL allowsHitTesting;
- (unsigned int)contextId;
- (void)setContextId:(unsigned int)cid;
@end

@interface WALayerKitWindow (ECAlertPanelHostWindow)
- (NSWindow *)nsWindow;
@end

// Exact native macOS NSPopover recreating Apple's com.apple.dock.ecap.xpc:
//   Popover content size: 400 x 84 (expands vertically if message wraps)
//   Icon:                 {{10, 10}, {64, 64}}
//   Message field:        {{82, 40}, {308, 34}} (.AppleSystemUIFont)
//   Cancel button:        left of Delete button (Escape)
//   Action button:        bottom-right (Return / default push button)
//   Anchor rect:          NSInsetRect(iconRect, floor(w*0.5) - 10, floor(h*0.5) - 10) (20x20 centered on icon)
//   Preferred edge:       NSRectEdgeMinY (1) — hangs below icon with arrow pointing into icon (auto-flips near edges)
//   Popover window level: 106 (0x6a)
@interface _LPECAPContentView : NSView
@property (nonatomic, weak) ECAlertPanel *ownerPanel;
@end

@implementation _LPECAPContentView
- (void)cancelOperation:(id)sender {
    (void)sender;
    [self.ownerPanel dismissWithClickedButtonIndex:0];
}
@end

@interface _ECAlertPanelLocalState : NSObject
@property (nonatomic, strong) id strongIcon;
@property (nonatomic, copy) NSString *strongTitle;
@property (nonatomic, copy) NSString *strongMessage;
@property (nonatomic, copy) NSString *strongCancelTitle;
@property (nonatomic, copy) NSString *strongActionTitle;
@property (nonatomic, strong) NSPopover *popover;
@property (nonatomic, assign) BOOL dismissed;
@end

@implementation _ECAlertPanelLocalState
@end

static NSHashTable *sECAlertPanels = nil;
static ECAlertPanel *sActiveAlertPanel = nil;
static char kECAlertPanelLocalStateKey;

@implementation ECAlertPanel

- (_ECAlertPanelLocalState *)_localState {
    _ECAlertPanelLocalState *st = objc_getAssociatedObject(self, &kECAlertPanelLocalStateKey);
    if (!st) {
        st = [[_ECAlertPanelLocalState alloc] init];
        objc_setAssociatedObject(self, &kECAlertPanelLocalStateKey, st, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return st;
}

+ (id)alertPanelForHelperPID:(int)pid {
    for (ECAlertPanel *panel in sECAlertPanels) {
        if (panel->_pid == pid) {
            return panel;
        }
    }
    return nil;
}

+ (id)activeAlertPanel {
    return sActiveAlertPanel;
}

- (id)initWithTitle:(id)title message:(id)message icon:(id)icon delegate:(id)delegate cancelButtonTitle:(id)cancelButtonTitle actionButtonTitle:(id)actionButtonTitle scaleFactor:(float)scaleFactor containerWindow:(id)containerWindow {
    self = [super init];
    if (self) {
        _delegate = delegate;
        _scaleFactor = scaleFactor;

        if (!sECAlertPanels) {
            sECAlertPanels = [[NSHashTable alloc] initWithOptions:NSPointerFunctionsWeakMemory | NSPointerFunctionsObjectPersonality capacity:0];
        }
        [sECAlertPanels addObject:self];
        uuid_generate(_connection_uuid);

        _hostLayer = (CALayerHost *)[CALayer new];
        [(CALayer *)_hostLayer setEventDelegate:self];

        // Transparent full-screen click-capture layer (matching Dock's stock _ECAlertPanelBackgroundLayer, no dimming)
        _backgroundLayer = [_ECAlertPanelBackgroundLayer new];
        [_backgroundLayer setEventDelegate:self];
        _backgroundLayer.opacity = 1.0f;
        _backgroundLayer.backgroundColor = NULL;

        _ECAlertPanelLocalState *st = [self _localState];
        st.strongIcon = icon;
        st.strongTitle = title;
        st.strongMessage = message;
        st.strongCancelTitle = cancelButtonTitle;
        st.strongActionTitle = actionButtonTitle;

        _icon = icon;
        _alertTitle = title;
        _alertMessage = message;
        _cancelButtonTitle = cancelButtonTitle;
        _actionButtonTitle = actionButtonTitle;
        _containerWindow = containerWindow;
        _queueEvents = 0;
    }
    return self;
}

- (void)dealloc {
    [self _closeConnection];
    BOOL changed = ECDisableActionsBegin();
    if ([(id)_hostLayer respondsToSelector:@selector(setContextId:)]) {
        [(id)_hostLayer setContextId:0];
    }
    [(CALayer *)_hostLayer removeFromSuperlayer];
    ECDisableActionsEnd(changed);
}

- (void)setScaleFactor:(float)scaleFactor {
    if (_scaleFactor != scaleFactor) {
        _scaleFactor = scaleFactor;
    }
}

- (void)_ecapCancelClicked:(id)sender {
    (void)sender;
    [self dismissWithClickedButtonIndex:0];
}

- (void)_ecapActionClicked:(id)sender {
    (void)sender;
    [self dismissWithClickedButtonIndex:1];
}

- (void)_presentNativeECAPPopoverRelativeToRect:(CGRect)iconRectInRoot inRootLayer:(CALayer *)rootLayer {
    _ECAlertPanelLocalState *st = [self _localState];
    if (st.popover) {
        [st.popover close];
        st.popover = nil;
    }

    NSString *msgStr = _alertMessage ?: st.strongMessage ?: @"";
    if (msgStr.length == 0) {
        msgStr = _alertTitle ?: st.strongTitle ?: @"";
    }
    NSString *cancelStr = _cancelButtonTitle ?: st.strongCancelTitle ?: @"Cancel";
    NSString *actionStr = _actionButtonTitle ?: st.strongActionTitle ?: @"Delete";
    id iconObj = _icon ?: st.strongIcon;

    // Exact Apple com.apple.dock.ecap MainMenu.nib dimensions:
    //   Width = 400, min Height = 84 (expands cleanly if localized message needs 3+ lines)
    CGFloat panelW = 400.0;
    NSFont *msgFont = [NSFont systemFontOfSize:13.0];
    CGFloat msgX = 82.0;
    CGFloat msgW = 308.0;
    CGRect measured = [msgStr boundingRectWithSize:CGSizeMake(msgW, 200.0)
                                           options:NSStringDrawingUsesLineFragmentOrigin
                                        attributes:@{ NSFontAttributeName: msgFont }];
    CGFloat msgH = MAX(34.0, ceil(measured.size.height) + 4.0);
    CGFloat panelH = MAX(84.0, 40.0 + msgH + 10.0);

    _LPECAPContentView *contentView = [[_LPECAPContentView alloc] initWithFrame:NSMakeRect(0, 0, panelW, panelH)];
    contentView.ownerPanel = self;

    // 1. App Icon on the LEFT — exact MainMenu.nib frame {{10, 10}, {64, 64}}
    NSImage *nsIcon = nil;
    if (iconObj) {
        CGImageRef cgImg = (__bridge CGImageRef)iconObj;
        nsIcon = [[NSImage alloc] initWithCGImage:cgImg size:NSMakeSize(64, 64)];
    } else {
        nsIcon = [[NSWorkspace sharedWorkspace] iconForContentType:UTTypeApplicationBundle];
    }
    NSImageView *iconView = [[NSImageView alloc] initWithFrame:NSMakeRect(10.0, round((panelH - 64.0) * 0.5), 64.0, 64.0)];
    iconView.image = nsIcon;
    iconView.imageScaling = NSImageScaleProportionallyUpOrDown;
    [contentView addSubview:iconView];

    // 2. Message text field — exact MainMenu.nib frame {{82, 40}, {308, 34}}
    NSTextField *msgField = [NSTextField wrappingLabelWithString:msgStr];
    msgField.frame = NSMakeRect(msgX, 40.0, msgW, msgH);
    msgField.font = msgFont;
    msgField.textColor = [NSColor labelColor];
    msgField.alignment = NSTextAlignmentLeft;
    msgField.selectable = NO;
    [contentView addSubview:msgField];

    // 3. Native macOS Action/Delete push button (bottom-right, Return key equivalent)
    NSButton *actionBtn = [NSButton buttonWithTitle:actionStr target:self action:@selector(_ecapActionClicked:)];
    actionBtn.bezelStyle = NSBezelStyleRounded;
    actionBtn.keyEquivalent = @"\r";
    [actionBtn sizeToFit];
    CGFloat actionW = MAX(80.0, ceil(actionBtn.frame.size.width) + 12.0);
    CGFloat actionX = panelW - 10.0 - actionW;
    actionBtn.frame = NSMakeRect(actionX, 6.0, actionW, 28.0);
    [contentView addSubview:actionBtn];

    // 4. Native macOS Cancel push button (left of Action button, Escape key equivalent)
    NSButton *cancelBtn = [NSButton buttonWithTitle:cancelStr target:self action:@selector(_ecapCancelClicked:)];
    cancelBtn.bezelStyle = NSBezelStyleRounded;
    cancelBtn.keyEquivalent = @"\033";
    [cancelBtn sizeToFit];
    CGFloat cancelW = MAX(80.0, ceil(cancelBtn.frame.size.width) + 12.0);
    CGFloat cancelX = actionX - 8.0 - cancelW;
    cancelBtn.frame = NSMakeRect(cancelX, 6.0, cancelW, 28.0);
    [contentView addSubview:cancelBtn];

    NSViewController *vc = [[NSViewController alloc] init];
    vc.view = contentView;

    NSPopover *popover = [[NSPopover alloc] init];
    popover.contentViewController = vc;
    popover.contentSize = NSMakeSize(panelW, panelH);
    popover.behavior = NSPopoverBehaviorApplicationDefined;
    popover.animates = YES;

    NSWindow *hostNSWin = [_containerWindow respondsToSelector:@selector(nsWindow)] ? [_containerWindow nsWindow] : nil;
    NSView *hostView = hostNSWin.contentView;
    if (!hostView) return;

    // Exact com.apple.dock.ecap anchor rect math:
    //   dx = floor(iconW * 0.5) - 10, dy = floor(iconH * 0.5) - 10 -> 20x20 rect centered on the icon!
    NSRect anchorRect;
    if (!CGRectIsEmpty(iconRectInRoot) && iconRectInRoot.size.width >= 20.0 && iconRectInRoot.size.height >= 20.0) {
        CGFloat dx = floor(iconRectInRoot.size.width * 0.5) - 10.0;
        CGFloat dy = floor(iconRectInRoot.size.height * 0.5) - 10.0;
        anchorRect = NSInsetRect(NSRectFromCGRect(iconRectInRoot), dx, dy);
    } else {
        NSRect vb = hostView.bounds;
        anchorRect = NSMakeRect(round(NSMidX(vb) - 10.0), round(NSMidY(vb) - 10.0), 20.0, 20.0);
    }

    st.popover = popover;
    st.dismissed = NO;

    // Exact com.apple.dock.ecap call: preferredEdge = NSRectEdgeMinY (1)
    [popover showRelativeToRect:anchorRect ofView:hostView preferredEdge:NSRectEdgeMinY];

    // Exact com.apple.dock.ecap window level: 106 (0x6a), floating above Launchpad and Dock
    NSWindow *popWin = vc.view.window;
    if (popWin) {
        popWin.level = (NSWindowLevel)106;
        [popWin makeKeyWindow];
    }
    (void)rootLayer;
}

- (void)showRelativeToLayer:(id)relativeLayer inRootLayer:(id)rootLayer {
    BOOL changed = ECDisableActionsBegin();
    [rootLayer addSublayer:_backgroundLayer];
    [rootLayer addSublayer:(CALayer *)_hostLayer];

    CGRect rootBounds = rootLayer ? [rootLayer bounds] : CGRectZero;
    _backgroundLayer.frame = rootBounds;

    CALayer *relSuper = [relativeLayer superlayer];
    CGRect relFrame = relativeLayer ? [relativeLayer frame] : CGRectZero;
    CGRect iconRectInRoot = (relSuper && !CGRectIsEmpty(relFrame))
        ? [relSuper convertRect:relFrame toLayer:nil]
        : CGRectZero;
    [(CALayer *)_hostLayer setFrame:!CGRectIsEmpty(iconRectInRoot) ? iconRectInRoot : rootBounds];
    ECDisableActionsEnd(changed);

    sActiveAlertPanel = self;
    [self _setupConnection];
    [self _synchronizeWindowLocation];

    id del = _delegate;
    if (del && [del respondsToSelector:@selector(willPresentAlertPanel:)]) {
        [del willPresentAlertPanel:self];
    }
    [self _presentNativeECAPPopoverRelativeToRect:iconRectInRoot inRootLayer:rootLayer];
    if (del && [del respondsToSelector:@selector(didPresentAlertPanel:)]) {
        [del didPresentAlertPanel:self];
    }
}

- (void)dismiss {
    [self dismissWithClickedButtonIndex:0];
}

- (void)dismissWithClickedButtonIndex:(long long)buttonIndex {
    _ECAlertPanelLocalState *st = [self _localState];
    if (st.dismissed) return;
    st.dismissed = YES;

    ECAlertPanel *strongSelf = self;
    id del = _delegate;
    if (del && [del respondsToSelector:@selector(alertPanel:willDismissWithButtonIndex:)]) {
        [del alertPanel:strongSelf willDismissWithButtonIndex:buttonIndex];
    }
    [self _sendClosePanelMessageWithButtonIndex:(unsigned long long)buttonIndex];
    if (del && [del respondsToSelector:@selector(alertPanel:clickedButtonIndex:)]) {
        [del alertPanel:strongSelf clickedButtonIndex:buttonIndex];
    }
    [self _closeConnection];
    if (del && [del respondsToSelector:@selector(alertPanel:didDismissWithButtonIndex:)]) {
        [del alertPanel:strongSelf didDismissWithButtonIndex:buttonIndex];
    }
    if (sActiveAlertPanel == strongSelf) {
        sActiveAlertPanel = nil;
    }
    // Restore key focus back to Launchpad's fullscreen overlay window
    NSWindow *hostNSWin = [_containerWindow respondsToSelector:@selector(nsWindow)] ? [_containerWindow nsWindow] : nil;
    if (hostNSWin && hostNSWin.visible) {
        [hostNSWin makeKeyAndOrderFront:nil];
    }
}

- (void)registerContext:(unsigned int)contextId window:(unsigned int)windowId {
    _windowID = windowId;
    if ([(id)_hostLayer respondsToSelector:@selector(setContextId:)]) {
        [(id)_hostLayer setContextId:contextId];
    }
    if (contextId != 0) {
        [self _synchronizeWindowLocation];
    }
}

- (void)_sendShowPanelMessage {}
- (void)_sendClosePanelMessageWithButtonIndex:(unsigned long long)buttonIndex { (void)buttonIndex; }
- (void)_sendSetMiniViewMessage {}
- (LPProcessSerialNumber)_fetchPSN { return _psn; }

- (void)_ensureConnection {
    if (_hasConnection || _connectionInvalid) return;
    _hasConnection = 1;
}

- (void)_setupConnection {
    [self _ensureConnection];
}

- (void)_closeConnection {
    _ECAlertPanelLocalState *st = [self _localState];
    if (st.popover) {
        NSPopover *pop = st.popover;
        st.popover = nil;
        if ([NSThread isMainThread]) {
            [pop close];
        } else {
            dispatch_async(dispatch_get_main_queue(), ^{
                [pop close];
            });
        }
    }

    BOOL changed = ECDisableActionsBegin();
    [_backgroundLayer removeFromSuperlayer];
    [(CALayer *)_hostLayer removeFromSuperlayer];
    ECDisableActionsEnd(changed);

    if (_connection) {
        xpc_connection_cancel(_connection);
        uuid_generate(_connection_uuid);
        _connection = nil;
    }
    _hasConnection = 0;
    _connectionInvalid = 0;
}

- (void)_synchronizeWindowLocation {
    if (_hasConnection) {
        CGRect hostFrame = _hostLayer ? [(CALayer *)_hostLayer frame] : CGRectZero;
        CALayer *superLayer = [(CALayer *)_hostLayer superlayer];
        CGRect rootRect = superLayer ? [superLayer convertRect:hostFrame toLayer:nil] : CGRectZero;
        _globalHostFrame = _containerWindow ? [_containerWindow convertRectToGlobal:rootRect] : rootRect;
    }
}

- (BOOL)keyDown:(id)event {
    unsigned short keyData = [event keyData];
    long long buttonIndex = -1;
    if (keyData == 3 || keyData == 0x0d) {
        buttonIndex = 1;
    } else if (keyData == 0x1b) {
        buttonIndex = 0;
    } else {
        unsigned short ch = [event charCode];
        if (ch == 0x2e && [event commandKeyDown]) {
            buttonIndex = 0;
        }
    }
    if (buttonIndex >= 0) {
        [self dismissWithClickedButtonIndex:buttonIndex];
        return YES;
    }
    return NO;
}

- (void)_processPendingEvents {
    if (_queuedEvents) {
        NSMutableArray *events = _queuedEvents;
        _queuedEvents = nil;
        for (id ev in events) {
            [self _forwardEvent:ev];
        }
    }
}

- (void)_forwardEvent:(id)event { (void)event; }

- (BOOL)leftMouseDown:(id)event in:(id)layer {
    (void)event; (void)layer;
    // Clicking the backdrop scrim outside the native popover panel cancels cleanly (or keeps focus)
    return YES;
}

- (BOOL)leftMouseDragged:(id)event in:(id)layer { (void)event; (void)layer; return YES; }
- (BOOL)leftMouseUp:(id)event in:(id)layer {
    (void)event;
    if (layer == _backgroundLayer) {
        [self dismissWithClickedButtonIndex:0];
    }
    return YES;
}
- (BOOL)mouseMoved:(id)event in:(id)layer { (void)event; (void)layer; return NO; }

- (float)scaleFactor { return _scaleFactor; }
- (LPProcessSerialNumber)psn { return _psn; }
- (id)icon { return _icon; }
- (void)setIcon:(id)icon { _icon = icon; [self _localState].strongIcon = icon; }
- (id)alertTitle { return _alertTitle; }
- (void)setAlertTitle:(id)title { _alertTitle = title; [self _localState].strongTitle = title; }
- (id)alertMessage { return _alertMessage; }
- (void)setAlertMessage:(id)message { _alertMessage = message; [self _localState].strongMessage = message; }
- (id)cancelButtonTitle { return _cancelButtonTitle; }
- (void)setCancelButtonTitle:(id)title { _cancelButtonTitle = title; [self _localState].strongCancelTitle = title; }
- (id)actionButtonTitle { return _actionButtonTitle; }
- (void)setActionButtonTitle:(id)title { _actionButtonTitle = title; [self _localState].strongActionTitle = title; }
- (id)containerWindow { return _containerWindow; }
- (void)setContainerWindow:(id)containerWindow { _containerWindow = containerWindow; }

@end
