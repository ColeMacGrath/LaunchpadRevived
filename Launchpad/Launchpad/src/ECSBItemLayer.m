/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"
#import <float.h>

extern NSString * const kCAFilterDarkenBlendMode;
extern NSString * const kCAFilterColorMonochrome;

@interface CALayer (ECSBItemLayerPrivateSPI)
@property (nonatomic) BOOL allowsHitTesting;
@property (nonatomic) BOOL allowsGroupBlending;
@end

@interface CAAnimation (ECSBItemLayerPrivateSPI)
@property (nonatomic) double frameInterval;
@end

// FUN_10000a37f: compute rounded-up line height for CTFont/CGFont/CFString font
static double _ECSBFontLineHeight(double size, CFTypeRef fontObj)
{
    double result = size;
    if (fontObj != NULL) {
        CFTypeID typeID = CFGetTypeID(fontObj);
        CTFontRef ctFont = NULL;
        if (typeID == CGFontGetTypeID()) {
            ctFont = CTFontCreateWithGraphicsFont((CGFontRef)fontObj, size, NULL, NULL);
        } else if (typeID == CFStringGetTypeID()) {
            ctFont = CTFontCreateWithName((CFStringRef)fontObj, size, NULL);
        } else if (typeID == CTFontGetTypeID()) {
            ctFont = (CTFontRef)CFRetain(fontObj);
        } else {
            return size;
        }
        if (ctFont != NULL) {
            double ascent = CTFontGetAscent(ctFont);
            double descent = CTFontGetDescent(ctFont);
            double leading = CTFontGetLeading(ctFont);
            result = ceil(leading + descent + ascent);
            CFRelease(ctFont);
        }
    }
    return result;
}

// FUN_100069a66: round-half-toward-zero helper used for cornerRadius
static double _ECSBRoundHalfTowardZero(double value)
{
    if (value > 0.0) {
        return ceil(value - 0.5);
    }
    return floor(value + 0.5);
}

// FUN_100116047: Springboard jiggle position keyframe animation
static CAKeyframeAnimation *_ECSBCreateJitterPositionAnimation(void)
{
    CAKeyframeAnimation *anim = [CAKeyframeAnimation animation];
    [anim setKeyPath:@"position"];
    [anim setDuration:0.25];
    [anim setAdditive:YES];
    [anim setRepeatCount:FLT_MAX];
    [anim setRemovedOnCompletion:NO];

    NSMutableArray *values = [[NSMutableArray alloc] initWithCapacity:5];
    NSValue *firstPoint = nil;
    for (int i = 0; i < 4; i++) {
        double rx = (double)(arc4random() % 1000) / 1000.0;
        float px = floorf((float)((rx + rx) * 0.25 - 0.25));
        double ry = (double)(arc4random() % 1000) / 1000.0;
        float py = floorf((float)((ry + ry) * 0.25 - 0.25));
        NSValue *ptVal = [NSValue valueWithPoint:NSMakePoint((CGFloat)px, (CGFloat)py)];
        if (i == 0) {
            firstPoint = ptVal;
        }
        [values addObject:ptVal];
    }
    [values addObject:firstPoint];

    float phase = ceilf((float)(arc4random() % 1000 + 1) * 0.19999999f);
    [anim setBeginTime:(double)phase * 0.05];
    [anim setValues:values];
    [anim setFrameInterval:0.05];
    return anim;
}

// FUN_1001164ed: Springboard jiggle rotation keyframe animation
static CAKeyframeAnimation *_ECSBCreateJitterTransformAnimation(void)
{
    CAKeyframeAnimation *anim = [CAKeyframeAnimation animation];
    [anim setKeyPath:@"transform"];
    [anim setDuration:0.25];
    [anim setValueFunction:[CAValueFunction functionWithName:kCAValueFunctionRotateZ]];
    [anim setAdditive:YES];
    [anim setRepeatCount:FLT_MAX];
    [anim setRemovedOnCompletion:NO];

    float phase = ceilf((float)(arc4random() % 1000 + 1) * 0.19999999f);
    [anim setBeginTime:(double)phase * 0.05];
    [anim setValues:@[@(-0.03525565085), @(0.03525565085), @(-0.03525565085)]];
    [anim setFrameInterval:0.05];
    return anim;
}

@implementation ECSBItemLayer

+ (void)calculateIconSize:(unsigned long long *)iconSize
             miniIconSize:(unsigned long long *)miniIconSize
                forBounds:(CGRect)bounds
           andScaleFactor:(float)scaleFactor
{
    ECSBEnvironment *env = [ECSBEnvironment shared];
    CTFontRef labelFont = [env labelFont];
    double labelHeight = _ECSBFontLineHeight((double)[env labelFontSize], labelFont);

    double minDim = (bounds.size.width <= bounds.size.height) ? bounds.size.width : bounds.size.height;
    double avail = minDim - (labelHeight + 11.0 + 24.0);
    unsigned int raw = (unsigned int)(long long)avail;
    unsigned int aligned = raw & 0x7ffffff8u;
    if (aligned > 0x7fu) {
        aligned = 0x80u;
    }
    unsigned int sz = ((int)raw > 7) ? aligned : 1u;
    double clampedD = (20.0 <= (double)sz) ? (double)sz : 20.0;
    unsigned long long clamped = (unsigned long long)clampedD;

    *iconSize = (unsigned long long)((float)clamped * scaleFactor);
    *miniIconSize = [ECSBGroupItemLayer miniIconSizeForBounds:CGRectMake(0.0, 0.0, (CGFloat)clamped, (CGFloat)clamped)
                                               andScaleFactor:scaleFactor];
}

+ (void)calculateIconFrame:(CGRect *)iconFrame
                 forBounds:(CGRect)bounds
            andScaleFactor:(float)scaleFactor
{
    ECSBEnvironment *env = [ECSBEnvironment shared];
    CTFontRef labelFont = [env labelFont];
    double labelHeight = _ECSBFontLineHeight((double)[env labelFontSize], labelFont);

    double minDim = (bounds.size.width <= bounds.size.height) ? bounds.size.width : bounds.size.height;
    double avail = minDim - (labelHeight + 11.0 + 24.0);
    unsigned int raw = (unsigned int)(long long)avail;
    unsigned int aligned = raw & 0x7ffffff8u;
    if (aligned > 0x7fu) {
        aligned = 0x80u;
    }
    unsigned int sz = ((int)raw > 7) ? aligned : 1u;
    double clampedD = (20.0 <= (double)sz) ? (double)sz : 20.0;
    unsigned long long clamped = (unsigned long long)clampedD;
    unsigned long long scaled = (unsigned long long)((float)clamped * scaleFactor);

    double bottomPad = ceil(bounds.size.height * 0.125);
    if (bottomPad >= 20.0) {
        bottomPad = 20.0;
    }

    iconFrame->origin.x = (double)(int)(bounds.size.width * 0.5 - (double)(clamped >> 1));
    iconFrame->origin.y = labelHeight + 11.0 + bottomPad;
    iconFrame->size.width = (double)scaled;
    iconFrame->size.height = (double)scaled;
}

- (id)initWithScaleFactor:(float)scaleFactor layoutRTL:(BOOL)layoutRTL
{
    self = [super init];
    if (self != nil) {
        _item = nil;
        _scaleFactor = scaleFactor;
        _layoutRTL = layoutRTL;

        _imageLayer = [[CALayer alloc] init];
        [_imageLayer setContentsGravity:kCAGravityResizeAspect];

        _labelLayer = [[ECSBLabelLayer alloc] initWithString:@"" andScaleFactor:_scaleFactor];
        [_labelLayer setContentsCenter:CGRectMake(0.5, 0.5, 0.0, 0.0)];

        _transformLayer = [[CALayer alloc] init];
        _jitterLayer = [[CALayer alloc] init];

        [_jitterLayer setSublayers:@[_imageLayer, _labelLayer]];
        [_jitterLayer setAllowsGroupBlending:NO];
        [_transformLayer setSublayers:@[_jitterLayer]];
        [self addSublayer:_transformLayer];

        if (gEyeCandyShowBorders) {
            [_imageLayer setBorderWidth:1.0];
            CGColorRef red = CGColorCreateGenericRGB(1.0, 0.0, 0.0, 1.0);
            [_imageLayer setBorderColor:red];
            if (red != NULL) CFRelease(red);

            [_transformLayer setBorderWidth:1.0];
            CGColorRef blue1 = CGColorCreateGenericRGB(0.0, 0.0, 1.0, 1.0);
            [_transformLayer setBorderColor:blue1];
            if (blue1 != NULL) CFRelease(blue1);

            [self setBorderWidth:1.0];
            CGColorRef blue2 = CGColorCreateGenericRGB(0.0, 0.0, 1.0, 1.0);
            [self setBorderColor:blue2];
            if (blue2 != NULL) CFRelease(blue2);
        }

        _darkened = 0;
        _faded = 0;
        _magnified = 0;
        _jittering = 0;
        _flagged = 0;
        _visible = 0;
        _closeboxVisible = 0;
        _statusVisible = 1;
        _disableLayout = 0;
        _needsUpdate = 1;
        _notFound = 0;
        _deletable = 0;
        _recentlyAdded = 0;
        _isBeta = 0;
    }
    return self;
}

- (void)setHighlighted:(BOOL)highlighted
{
    if ((_highlighted ? YES : NO) == (highlighted ? YES : NO)) {
        return;
    }
    _highlighted = highlighted ? 1 : 0;
    if (!highlighted) {
        [_backdropLayer setOpacity:0.0f];
        [_backdropLayer setTransform:CATransform3DIdentity];
        [_tintLayer setOpacity:0.0f];
        [_tintLayer setTransform:CATransform3DIdentity];

        BOOL changed = ECDisableActionsBegin();
        [_backdropLayer removeFromSuperlayer];
        [_tintLayer removeFromSuperlayer];
        _backdropLayer = nil;
        _tintLayer = nil;
        ECDisableActionsEnd(changed);
    } else {
        BOOL changed = ECDisableActionsBegin();
        [self _makeBackdropLayer];
        [_jitterLayer insertSublayer:_backdropLayer below:_imageLayer];
        [_jitterLayer insertSublayer:_tintLayer below:_imageLayer];
        CGRect bf = [self _backdropFrame];
        [_backdropLayer setFrame:bf];
        [_tintLayer setFrame:bf];
        ECDisableActionsEnd(changed);

        CATransform3D scale = CATransform3DMakeScale(1.1, 1.1, 1.0);
        [_backdropLayer setOpacity:1.0f];
        [_backdropLayer setTransform:scale];
        [_tintLayer setOpacity:1.0f];
        [_tintLayer setTransform:scale];

        CABasicAnimation *anim = [CABasicAnimation animationWithKeyPath:@"opacity"];
        [anim setFromValue:@1];
        [anim setToValue:@0.4];
        [anim setRepeatCount:2.0f];
        [anim setAutoreverses:YES];
        [anim setDuration:[ECModalEventController shiftKeyDown] ? 0.55 : 0.11];
        [anim setBeginTime:[_backdropLayer convertTime:CACurrentMediaTime() + 0.65 fromLayer:nil]];
        [_backdropLayer addAnimation:anim forKey:@"opacity"];
        [_tintLayer addAnimation:anim forKey:@"opacity"];
    }
}

- (void)setSelected:(BOOL)selected
{
    if ((_selected ? YES : NO) == (selected ? YES : NO)) {
        return;
    }
    _selected = selected ? 1 : 0;
    BOOL changed = ECDisableActionsBegin();
    if (!_selected) {
        if (_selectionLayer != nil) {
            [_selectionLayer setOpacity:0.0f];
            [_selectionLayer removeFromSuperlayer];
            _selectionLayer = nil;
        }
    } else {
        [self _makeSelectionLayer];
        [_jitterLayer insertSublayer:_selectionLayer atIndex:0];
        [_selectionLayer setFrame:[self _selectionFrame]];
        CGRect imgFrame = _imageLayer ? [_imageLayer frame] : CGRectZero;
        [_selectionLayer setCornerRadius:_ECSBRoundHalfTowardZero(imgFrame.size.height * 0.15625)];
        [_selectionLayer setOpacity:1.0f];
    }
    ECDisableActionsEnd(changed);
}

- (BOOL)darkened
{
    return _darkened ? YES : NO;
}

- (void)setDarkened:(BOOL)darkened
{
    if ((_darkened ? YES : NO) == (darkened ? YES : NO)) {
        return;
    }
    _darkened = darkened ? 1 : 0;
    if (!darkened) {
        [_imageLayer setFilters:nil];
        [_statusLayer setFilters:nil];
        [_progressLayer setOpacity:1.0f];
        [_progressLabelLayer setOpacity:1.0f];
    } else {
        CAFilter *filter = [CAFilter filterWithType:kCAFilterMultiplyColor];
        CGColorRef color = CGColorCreateGenericGray(0.4, 1.0);
        [filter setValue:(__bridge id)color forKey:@"inputColor"];
        if (color != NULL) CFRelease(color);
        NSArray *filters = filter ? @[filter] : nil;
        [_imageLayer setFilters:filters];
        [_statusLayer setFilters:filters];
        [_progressLayer setOpacity:0.25f];
        [_progressLabelLayer setOpacity:0.25f];
    }

    float progressVal = [[[self progress] objectForKeyedSubscript:@"progressValue"] floatValue];
    if (progressVal != -1.0f) {
        [self applyProgressFilter];
    }
}

- (BOOL)darkenedForDrop
{
    return [self darkened];
}

- (void)setDarkenedForDrop:(BOOL)darkened
{
    [self setDarkened:darkened];
    id status = [self status];
    if (!darkened) {
        if (status != nil && _statusVisible) {
            [_statusLayer setOpacity:1.0f];
        }
    } else if (status != nil) {
        [_statusLayer setOpacity:0.0f];
    }
}

- (BOOL)faded
{
    return _faded ? YES : NO;
}

- (void)setFaded:(BOOL)faded
{
    if ((_faded ? YES : NO) == (faded ? YES : NO)) {
        return;
    }
    _faded = faded ? 1 : 0;
    if (faded) {
        [_imageLayer setOpacity:0.2f];
        [_labelLayer setOpacity:0.2f];
        [_progressLayer setOpacity:0.25f];
        [_progressLabelLayer setOpacity:0.25f];
        return;
    }
    [_imageLayer setOpacity:(float)[self _baselineImageOpacity]];
    [_labelLayer setOpacity:1.0f];
    [_progressLayer setOpacity:1.0f];
    [_progressLabelLayer setOpacity:1.0f];

    float progressVal = [[[self progress] objectForKeyedSubscript:@"progressValue"] floatValue];
    if (progressVal != -1.0f) {
        [self applyProgressFilter];
    }
}

- (BOOL)magnified
{
    return _magnified ? YES : NO;
}

- (void)setMagnified:(BOOL)magnified
{
    if ((_magnified ? YES : NO) == (magnified ? YES : NO)) {
        return;
    }
    _magnified = magnified ? 1 : 0;
    if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
        [CATransaction setAnimationDuration:5.0];
    }
    if (!magnified) {
        [_transformLayer setTransform:CATransform3DIdentity];
        [_imageLayer setOpacity:(float)[self _baselineImageOpacity]];
        [_labelLayer setOpacity:1.0f];
    } else {
        [_transformLayer setTransform:CATransform3DMakeScale(1.1, 1.1, 1.0)];
        [_imageLayer setOpacity:(float)[self _baselineImageOpacity]];
        [_labelLayer setOpacity:0.9f];
    }
}

- (BOOL)jittering
{
    return _jittering ? YES : NO;
}

- (void)setJittering:(BOOL)jittering
{
    if ((_jittering ? YES : NO) == (jittering ? YES : NO)) {
        return;
    }
    _jittering = jittering ? 1 : 0;
    if ([gDockGlobals slowMotionAllowed] && [ECModalEventController shiftKeyDown]) {
        [CATransaction setAnimationDuration:5.0];
    }
    if (jittering) {
        [_jitterLayer addAnimation:_ECSBCreateJitterPositionAnimation() forKey:@"position"];
        [_jitterLayer addAnimation:_ECSBCreateJitterTransformAnimation() forKey:@"transform"];
    } else {
        [_jitterLayer removeAnimationForKey:@"position"];
        [_jitterLayer removeAnimationForKey:@"transform"];
    }
}

- (BOOL)flagged
{
    return _flagged ? YES : NO;
}

- (void)setFlagged:(BOOL)flagged
{
    if ((_flagged ? YES : NO) == (flagged ? YES : NO)) {
        return;
    }
    _flagged = flagged ? 1 : 0;
    if (_flagLayer == nil && flagged) {
        _flagLayer = [[ECFlagLayer alloc] initWithStyle:[self isBeta] ? 1 : 0];
        BOOL changed = ECDisableActionsBegin();
        [_jitterLayer addSublayer:_flagLayer];
        ECDisableActionsEnd(changed);
        [_flagLayer setOpacity:1.0f];
        [self layout];
    } else if (!flagged && _flagLayer != nil) {
        [_flagLayer removeFromSuperlayer];
        _flagLayer = nil;
    }
}

- (BOOL)visible
{
    return _visible ? YES : NO;
}

- (void)setVisible:(BOOL)visible
{
    if ((_visible ? YES : NO) == (visible ? YES : NO)) {
        return;
    }
    _visible = visible ? 1 : 0;
    if (!visible) {
        if (_flagged) {
            [self setFlagged:NO];
        }
    } else if ((_recentlyAdded || _isBeta) && !_flagged) {
        [self setFlagged:YES];
    }
}

- (BOOL)closeboxVisible
{
    return _closeboxVisible ? YES : NO;
}

- (void)setCloseboxVisible:(BOOL)visible
{
    if ((_closeboxVisible ? YES : NO) == (visible ? YES : NO)) {
        return;
    }
    _closeboxVisible = visible ? 1 : 0;
    BOOL changed = ECDisableActionsBegin();
    if (_closeboxLayer == nil) {
        if (_closeboxVisible && _deletable && gShowDeleteBadges) {
            [self _makeCloseBoxLayer];
            [_jitterLayer addSublayer:_closeboxLayer];
            [_closeboxLayer setFrame:[self _closeboxFrame]];
            [_closeboxLayer setOpacity:1.0f];
        }
    } else {
        [_closeboxLayer setOpacity:0.0f];
        [_closeboxLayer removeFromSuperlayer];
        _closeboxLayer = nil;
    }
    ECDisableActionsEnd(changed);
}

- (BOOL)statusVisible
{
    return _statusVisible ? YES : NO;
}

- (void)setStatusVisible:(BOOL)visible
{
    if ((_statusVisible ? YES : NO) == (visible ? YES : NO)) {
        return;
    }
    _statusVisible = visible ? 1 : 0;
    BOOL changed = ECDisableActionsBegin();
    [_statusLayer setOpacity:_statusVisible ? 1.0f : 0.0f];
    ECDisableActionsEnd(changed);
}

- (void)setTitle:(id)title
{
    if (_title != title) {
        _title = title;
        BOOL changed = ECDisableActionsBegin();
        [_labelLayer setString:title];
        [self layout];
        [(CALayer *)[_labelLayer textLayer] display];
        ECDisableActionsEnd(changed);
    }
}

- (void)_setTitle:(id)title
{
    BOOL changed = ECDisableActionsBegin();
    [_labelLayer setString:title];
    [self layout];
    [(CALayer *)[_labelLayer textLayer] display];
    ECDisableActionsEnd(changed);
}

- (id)icon
{
    return [_imageLayer contents];
}

- (void)setIcon:(id)icon
{
    BOOL changed = ECDisableActionsBegin();
    [_imageLayer setContents:icon];
    [self layout];
    ECDisableActionsEnd(changed);
}

- (id)progress
{
    float val = (_progressLayer != nil) ? [_progressLayer progress] : -1.0f;
    NSString *str = [_progressLabelLayer string];
    if (str == nil) {
        str = @"";
    }
    return @{
        @"progressValue": @(val),
        @"progressString": str,
    };
}

- (void)setProgress:(id)progress
{
    float progressVal = [[progress objectForKeyedSubscript:@"progressValue"] floatValue];
    NSString *progressStr = [progress objectForKeyedSubscript:@"progressString"];

    if (_progressLayer == nil && progressVal != -1.0f) {
        _progressLayer = [[ECProgressLayer alloc] init];
        _progressLabelLayer = [[ECSBProgressLabelLayer alloc] initWithString:progressStr andScaleFactor:_scaleFactor];
        BOOL changed = ECDisableActionsBegin();
        [_jitterLayer addSublayer:_progressLayer];
        [_jitterLayer addSublayer:_progressLabelLayer];
        ECDisableActionsEnd(changed);
        [self layout];
        if (![self isGroupItem]) {
            [self applyProgressFilter];
        }
    } else if (_progressLayer != nil && progressVal == -1.0f) {
        [_progressLayer removeFromSuperlayer];
        _progressLayer = nil;
        [_progressLabelLayer removeFromSuperlayer];
        _progressLabelLayer = nil;
        if (![self isGroupItem]) {
            [self applyProgressFilter];
        }
    }

    if (_progressLayer != nil) {
        [_progressLayer setProgress:progressVal];
    }
    if (_progressLabelLayer != nil) {
        BOOL changed = ECDisableActionsBegin();
        [_progressLabelLayer setString:progressStr];
        [_progressLabelLayer layout];
        ECDisableActionsEnd(changed);
    }
}

- (id)status
{
    if (_statusLayer != nil) {
        return [_statusLayer labelDescription];
    }
    return nil;
}

- (void)setStatus:(id)status
{
    if (status != nil && _statusLayer == nil) {
        _statusLayer = [[ECStatusLabelLayer alloc] initWithMaxSize:128.0 scaleFactor:_scaleFactor rightToLeft:gRightToLeft];
        BOOL changed = ECDisableActionsBegin();
        if (_progressLayer == nil) {
            [_jitterLayer addSublayer:_statusLayer];
        } else {
            [_jitterLayer insertSublayer:_statusLayer below:_progressLayer];
        }
        ECDisableActionsEnd(changed);
        [self layout];
    } else if (status == nil && _statusLayer != nil) {
        [_statusLayer removeFromSuperlayer];
        _statusLayer = nil;
    }
    [_statusLayer setLabelDescription:status];
}

- (void)setNotFound:(BOOL)notFound
{
    if (_notFoundLayer == nil && notFound) {
        _notFoundLayer = [[CALayer alloc] init];
        [_notFoundLayer setAllowsHitTesting:NO];
        [_notFoundLayer setContentsGravity:kCAGravityResizeAspect];
        id img = [[ECMultiScaleImageCache sharedCache] imageWithName:@"ecsb_notFound"
                                                      andScaleFactor:_scaleFactor
                                           removingOtherScaleFactors:YES];
        if (img != nil) {
            [_notFoundLayer setContents:img];
        }
        BOOL changed = ECDisableActionsBegin();
        [_jitterLayer addSublayer:_notFoundLayer];
        ECDisableActionsEnd(changed);
        [self layout];
    } else if (_notFoundLayer != nil && !notFound) {
        BOOL changed = ECDisableActionsBegin();
        [_notFoundLayer removeFromSuperlayer];
        ECDisableActionsEnd(changed);
        _notFoundLayer = nil;
    }
    _notFound = notFound ? 1 : 0;
}

- (void)setRecentlyAdded:(BOOL)recentlyAdded
{
    if ((_recentlyAdded ? YES : NO) == (recentlyAdded ? YES : NO)) {
        return;
    }
    _recentlyAdded = recentlyAdded ? 1 : 0;
    if (!recentlyAdded) {
        if (!_isBeta) {
            [self setFlagged:NO];
        }
    } else if (_visible) {
        [self setFlagged:YES];
    }
}

- (void)setIsBeta:(BOOL)isBeta
{
    if ((_isBeta ? YES : NO) == (isBeta ? YES : NO)) {
        return;
    }
    _isBeta = isBeta ? 1 : 0;
    if (!isBeta) {
        [self setFlagged:NO];
    } else {
        if (!_visible) {
            return;
        }
        if ([self flagged]) {
            [self setFlagged:NO];
        }
        [self setFlagged:YES];
    }
}

- (void)setScaleFactor:(float)scaleFactor
{
    if (_scaleFactor == scaleFactor) {
        return;
    }
    _scaleFactor = scaleFactor;
    ECMultiScaleImageCache *cache = [ECMultiScaleImageCache sharedCache];
    if (_closeboxLayer != nil) {
        [_closeboxLayer setContentsScale:(double)_scaleFactor];
        id img = [cache imageWithName:@"ecsb_closebox" andScaleFactor:_scaleFactor removingOtherScaleFactors:YES];
        [_closeboxLayer setContents:img];
    }
    [_notFoundLayer setContentsScale:(double)_scaleFactor];
    id nfImg = [cache imageWithName:@"ecsb_notFound" andScaleFactor:_scaleFactor removingOtherScaleFactors:YES];
    [_notFoundLayer setContents:nfImg];

    if (_restrictedLayer != nil) {
        [_restrictedLayer setContents:(__bridge id)[ECScreenTimeController restrictedImageFor:_scaleFactor]];
        [_restrictedLayer setContentsScale:(double)_scaleFactor];
        [_restrictedLayer setNeedsDisplay];
    }
    [_imageLayer setContentsScale:(double)_scaleFactor];
    [_imageLayer setNeedsDisplay];
    [_labelLayer setScaleFactor:scaleFactor];
    [_progressLabelLayer setScaleFactor:scaleFactor];
}

- (void)setIsRestricted:(BOOL)restricted
{
    if ((_isRestricted ? YES : NO) == (restricted ? YES : NO)) {
        return;
    }
    _isRestricted = restricted ? 1 : 0;
    isRestricted = restricted;
    [_imageLayer setOpacity:(float)[self _baselineImageOpacity]];

    if (_restrictedLayer == nil) {
        if (_isRestricted) {
            _restrictedLayer = [CALayer layer];
            [_restrictedLayer setImageMaterialControl:1 appearance:0];
            [_restrictedLayer setContents:(__bridge id)[ECScreenTimeController restrictedImageFor:_scaleFactor]];
            [_restrictedLayer setContentsScale:(double)_scaleFactor];
            BOOL changed = ECDisableActionsBegin();
            [_jitterLayer addSublayer:_restrictedLayer];
            ECDisableActionsEnd(changed);
            [_restrictedLayer setOpacity:1.0f];
            [self layout];
        }
    } else if (!_isRestricted) {
        [_restrictedLayer removeFromSuperlayer];
        _restrictedLayer = nil;
    }
}

- (id)description
{
    return [NSString stringWithFormat:@"<%@: %p> {label=%@}",
            NSStringFromClass([self class]),
            self,
            [_labelLayer string]];
}

- (BOOL)isGroupItem
{
    return NO;
}

- (void)setContentFromDataSource:(id)dataSource atIndex:(unsigned long long)index withItemInfo:(id)itemInfo
{
    CGRect imgFrame = _imageLayer ? [_imageLayer frame] : CGRectZero;
    long long imgHeight = (long long)imgFrame.size.height;
    NSNumber *scaleNum = [itemInfo objectForKeyedSubscript:@"scaleFactor"];
    float scale = (scaleNum != nil) ? [scaleNum floatValue] : 1.0f;
    int iconSz = (imgHeight > 1) ? (int)imgHeight : 128;

    NSDictionary *iconInfo = @{
        @"iconSize": @(iconSz),
        @"scaleFactor": @(scale),
    };

    _internalDisableLayout = 1;
    id icon = [dataSource gridValueForKey:@"icon" atIndex:index withItemInfo:iconInfo];
    [self setIcon:icon];
    id title = [dataSource gridValueForKey:@"title" atIndex:index withItemInfo:itemInfo];
    [self setTitle:title];
    id progress = [dataSource gridValueForKey:@"progress" atIndex:index withItemInfo:itemInfo];
    [self setProgress:progress];
    id status = [dataSource gridValueForKey:@"status" atIndex:index withItemInfo:itemInfo];
    [self setStatus:status];
    id deletable = [dataSource gridValueForKey:@"deletable" atIndex:index withItemInfo:itemInfo];
    [self setDeletable:[deletable boolValue]];
    id notFound = [dataSource gridValueForKey:@"notFound" atIndex:index withItemInfo:itemInfo];
    [self setNotFound:[notFound boolValue]];
    id recentlyAdded = [dataSource gridValueForKey:@"recentlyAdded" atIndex:index withItemInfo:itemInfo];
    [self setRecentlyAdded:[recentlyAdded boolValue]];
    id restricted = [dataSource gridValueForKey:@"isRestricted" atIndex:index withItemInfo:itemInfo];
    [self setIsRestricted:[restricted boolValue]];
    id isBeta = [dataSource gridValueForKey:@"isBeta" atIndex:index withItemInfo:itemInfo];
    [self setIsBeta:[isBeta boolValue]];
    _internalDisableLayout = 0;

    [self layout];
}

- (void)_makeSelectionLayer
{
    _selectionLayer = [[CALayer alloc] init];
    CGColorRef bg = CGColorCreateGenericGray(0.0, 0.14);
    [_selectionLayer setBackgroundColor:bg];
    if (bg != NULL) CFRelease(bg);
    [_selectionLayer setMaterialControl:3 appearance:1];
}

- (void)_makeCloseBoxLayer
{
    _closeboxLayer = [[CALayer alloc] init];
    id img = [[ECMultiScaleImageCache sharedCache] imageWithName:@"ecsb_closebox"
                                                  andScaleFactor:_scaleFactor
                                       removingOtherScaleFactors:YES];
    if (img != nil) {
        [_closeboxLayer setContentsScale:(double)_scaleFactor];
        [_closeboxLayer setContents:img];
        CGImageRef cgImg = (__bridge CGImageRef)img;
        double w = (double)((float)CGImageGetWidth(cgImg) / _scaleFactor);
        double h = (double)((float)CGImageGetHeight(cgImg) / _scaleFactor);
        [_closeboxLayer setBounds:CGRectMake(0.0, 0.0, w, h)];
    }
    [_closeboxLayer setContentsCenter:CGRectMake(0.5, 0.5, 0.0, 0.0)];
    [_closeboxLayer setEventDelegate:self];
}

- (void)_makeBackdropLayer
{
    _backdropLayer = [[CALayer alloc] init];
    CGColorRef bg = CGColorCreateGenericGray(0.9686, 0.5);
    [_backdropLayer setBackgroundColor:bg];
    if (bg != NULL) CFRelease(bg);
    [_backdropLayer setOpacity:0.0f];
    [_backdropLayer setCornerRadius:24.0];
    [_backdropLayer setCornerCurve:kCACornerCurveContinuous];

    _tintLayer = [[CALayer alloc] init];
    [_tintLayer setName:@"tint"];
    CGColorRef tintBg = CGColorCreateGenericGray(0.9412, 1.0);
    [_tintLayer setBackgroundColor:tintBg];
    if (tintBg != NULL) CFRelease(tintBg);
    [_tintLayer setCompositingFilter:kCAFilterDarkenBlendMode];
    [_tintLayer setCornerRadius:24.0];
    [_tintLayer setOpacity:0.0f];
}

- (CGRect)_selectionFrame
{
    CGRect imgFrame = _imageLayer ? [_imageLayer frame] : CGRectZero;
    CGRect labelFrame = _labelLayer ? [_labelLayer frame] : CGRectZero;
    CGRect u = CGRectUnion(imgFrame, labelFrame);

    double dx;
    if (labelFrame.size.width <= imgFrame.size.width) {
        dx = 15.0;
    } else if (imgFrame.size.width + 15.0 <= labelFrame.size.width) {
        dx = 7.0;
    } else {
        double d = 8.0 - floor((labelFrame.size.width - imgFrame.size.width) * 0.5);
        dx = (d > 0.0 ? d : 0.0) + 7.0;
    }

    CGRect selFrame = CGRectInset(u, -dx, -5.0);
    selFrame.size.height += 10.0;
    return selFrame;
}

- (CGRect)_closeboxFrame
{
    CGRect imgFrame = _imageLayer ? [_imageLayer frame] : CGRectZero;
    double insetX = (double)(int)(imgFrame.size.width * 0.1);
    double insetY = (double)(int)(imgFrame.size.height * 0.1);
    CGRect cbBounds = _closeboxLayer ? [_closeboxLayer bounds] : CGRectZero;

    double xBase;
    if (_layoutRTL) {
        xBase = CGRectGetMaxX(imgFrame) - insetX;
    } else {
        xBase = CGRectGetMinX(imgFrame) + insetX;
    }
    double x = xBase - (double)(int)(cbBounds.size.width * 0.5);
    double y = imgFrame.origin.y + (double)(int)(cbBounds.size.height * 0.5) + (imgFrame.size.height - (insetY + cbBounds.size.height));
    return CGRectMake(x, y, cbBounds.size.width, cbBounds.size.height);
}

- (double)_backdropInsetForFrame:(CGRect)frame
{
    double inset = 5.0;
    if (_imageLayer != nil) {
        CGRect imgFrame = [_imageLayer frame];
        if (imgFrame.size.height > 60.0) {
            if (imgFrame.size.height <= 80.0) {
                inset = 7.0;
            } else if (imgFrame.size.height >= 128.0) {
                inset = 12.0;
            } else {
                inset = 10.0;
            }
        }
    }
    return inset;
}

- (CGRect)_backdropFrame
{
    CGRect imgFrame = _imageLayer ? [_imageLayer frame] : CGRectZero;
    double inset = [self _backdropInsetForFrame:imgFrame];
    CGRect imgFrame2 = _imageLayer ? [_imageLayer frame] : CGRectZero;
    return CGRectInset(imgFrame2, inset, inset);
}

- (double)_baselineImageOpacity
{
    return _isRestricted ? 0.2 : 1.0;
}

- (void)layout
{
    if (_internalDisableLayout) {
        return;
    }
    CGRect bounds = [self bounds];
    if (!_magnified) {
        [_transformLayer setFrame:bounds];
    }
    [_jitterLayer setFrame:bounds];

    CGSize prefSize = [_labelLayer preferredFrameSize];
    double labelHeight = prefSize.height;
    double prefWidth = prefSize.width;
    double flagSize = labelHeight - 8.0;
    double labelXOffset = 0.0;
    double labelWidth = 0.0;

    if (_flagLayer != nil) {
        if (_restrictedLayer != nil) {
            double flagSpan = flagSize + 1.0;
            if (prefWidth + flagSpan + 1.0 + 16.0 > bounds.size.width - 12.0) {
                labelXOffset = (double)(int)(flagSpan * 0.5);
                labelWidth = bounds.size.width - (flagSpan + 16.0 + 1.0 + 12.0);
                [[_labelLayer textLayer] setAlignmentMode:(gRightToLeft ? kCAAlignmentRight : kCAAlignmentLeft)];
                goto doneLabelAlign;
            }
        }
        if (prefWidth + flagSize + 1.0 > bounds.size.width - 12.0) {
            labelXOffset = (double)(int)((flagSize + 1.0) * 0.5);
            labelWidth = bounds.size.width - (flagSize + 1.0 + 12.0);
            [[_labelLayer textLayer] setAlignmentMode:(gRightToLeft ? kCAAlignmentRight : kCAAlignmentLeft)];
            goto doneLabelAlign;
        }
    }

    if (_restrictedLayer != nil && (prefWidth + 1.0 + 16.0 > bounds.size.width - 12.0)) {
        labelWidth = bounds.size.width - 29.0;
        [[_labelLayer textLayer] setAlignmentMode:(gRightToLeft ? kCAAlignmentRight : kCAAlignmentLeft)];
        labelXOffset = -8.0;
    } else if (bounds.size.width - 12.0 < prefWidth) {
        labelWidth = bounds.size.width - 12.0;
        [[_labelLayer textLayer] setAlignmentMode:kCAAlignmentCenter];
        labelXOffset = 0.0;
    } else {
        labelWidth = prefWidth;
        labelXOffset = (_restrictedLayer != nil) ? -8.0 : 0.0;
        [[_labelLayer textLayer] setAlignmentMode:kCAAlignmentCenter];
    }

doneLabelAlign:;
    double bottomPad = ceil(bounds.size.height * 0.125);
    if (bottomPad >= 20.0) {
        bottomPad = 20.0;
    }

    double minDim = (bounds.size.width <= bounds.size.height) ? bounds.size.width : bounds.size.height;
    double avail = minDim - (labelHeight + 24.0);
    unsigned int raw = (unsigned int)(long long)avail;
    unsigned int aligned = raw & 0x7ffffff8u;
    if (aligned > 0x7fu) {
        aligned = 0x80u;
    }
    unsigned int iconSz = ((int)raw > 7) ? aligned : 1u;

    if (_labelLayer != nil) {
        double lx = bounds.size.width * 0.5 - labelWidth * 0.5;
        lx = (((int)labelWidth & 1u) == 0) ? trunc(lx) : round(lx);
        [_labelLayer setFrame:CGRectMake(labelXOffset + lx, bottomPad, labelWidth, labelHeight)];
        [_labelLayer layout];
    }

    if (_progressLabelLayer != nil) {
        CGSize progSize = [_progressLabelLayer preferredFrameSize];
        double pw = bounds.size.width - 12.0;
        double px = bounds.size.width * 0.5 - pw * 0.5;
        px = (((int)pw & 1u) == 0) ? trunc(px) : round(px);
        [_progressLabelLayer setFrame:CGRectMake(px, bottomPad - 16.0, pw, progSize.height)];
        [_progressLabelLayer layout];
    }

    if (_imageLayer != nil) {
        double clampedD = (20.0 <= (double)iconSz) ? (double)iconSz : 20.0;
        unsigned long long iconDim = (unsigned long long)clampedD;
        double ix = bounds.size.width * 0.5 - (double)(iconDim >> 1);
        ix = ((iconDim & 1ULL) == 0) ? trunc(ix) : round(ix);
        [_imageLayer setFrame:CGRectMake(ix, labelHeight + bottomPad, (double)iconDim, (double)iconDim)];
    }

    if (_notFoundLayer != nil) {
        CGRect imgFrame = _imageLayer ? [_imageLayer frame] : CGRectZero;
        [_notFoundLayer setFrame:imgFrame];
    }

    CGRect selFrame = [self _selectionFrame];
    if (_selectionLayer != nil) {
        [_selectionLayer setFrame:selFrame];
    }

    if (_flagLayer != nil) {
        CGRect lf = _labelLayer ? [_labelLayer frame] : CGRectZero;
        double fx = _layoutRTL ? CGRectGetMaxX(lf) : (CGRectGetMinX(lf) - flagSize + 1.0);
        double fy = CGRectGetMinY(lf) + 5.0;
        [_flagLayer setFrame:CGRectMake(fx, fy, flagSize, flagSize)];
        [_flagLayer layout];
    }

    if (_restrictedLayer != nil) {
        CGRect lf = _labelLayer ? [_labelLayer frame] : CGRectZero;
        double rx = _layoutRTL ? (CGRectGetMinX(lf) - 16.0) : CGRectGetMaxX(lf);
        double ry = CGRectGetMinY(lf) + 4.0;
        [_restrictedLayer setFrame:CGRectMake(rx, ry, 16.0, 16.0)];
    }

    if (_closeboxLayer != nil) {
        [_closeboxLayer setFrame:[self _closeboxFrame]];
    }

    if (_backdropLayer != nil) {
        CGRect bf = [self _backdropFrame];
        CGRect imgFrame = _imageLayer ? [_imageLayer frame] : CGRectZero;
        double cr = round(CGRectGetHeight(imgFrame) * 0.15625);
        [_backdropLayer setCornerRadius:cr];
        [_tintLayer setCornerRadius:cr];
        [_backdropLayer setFrame:bf];
        [_tintLayer setFrame:bf];
    }

    if (_statusLayer != nil) {
        CGRect imgFrame = _imageLayer ? [_imageLayer frame] : CGRectZero;
        [_statusLayer layoutForFrame:imgFrame];
    }

    if (_progressLayer != nil) {
        CGRect imgBounds = _imageLayer ? [_imageLayer bounds] : CGRectZero;
        CGRect imgFrame = _imageLayer ? [_imageLayer frame] : CGRectZero;
        double padY = round(CGRectGetHeight(imgBounds) * 0.15);
        double padX = round(CGRectGetWidth(imgBounds) * 0.15);
        [_progressLayer setFrame:CGRectMake(CGRectGetMinX(imgFrame) + padX,
                                            CGRectGetMinY(imgFrame) + padY,
                                            CGRectGetWidth(imgBounds) - (padX + padX),
                                            12.0)];
    }
}

- (void)applyProgressFilter
{
    float progressVal = [[[self progress] objectForKeyedSubscript:@"progressValue"] floatValue];
    if (progressVal != -1.0f) {
        CAFilter *filter = [CAFilter filterWithType:kCAFilterColorMonochrome];
        [filter setValue:@(1.0f) forKey:@"inputAmount"];
        CGColorRef color = CGColorCreateGenericRGB(1.0, 1.0, 1.0, 0.5);
        [filter setValue:(__bridge id)color forKey:@"inputColor"];
        if (color != NULL) CFRelease(color);
        [_imageLayer setFilters:(filter ? @[filter] : nil)];
        [_labelLayer setOpacity:0.8f];
    } else {
        [CATransaction begin];
        [CATransaction setAnimationDuration:1.0];
        [_imageLayer setFilters:nil];
        [_labelLayer setOpacity:1.0f];
        [CATransaction commit];
    }
}

- (void)purgeItemContents
{
    BOOL changed = ECDisableActionsBegin();
    [_imageLayer setContents:nil];
    ECDisableActionsEnd(changed);
}

- (void)reloadItemContentsWithDataSource:(id)dataSource atIndex:(unsigned long long)index
{
    long long iconDim = 128;
    if (_imageLayer != nil) {
        CGRect imgFrame = [_imageLayer frame];
        long long h = (long long)imgFrame.size.height;
        if (h > 1) {
            iconDim = h;
        }
    }
    NSDictionary *info = @{
        @"iconSize": @((int)((float)iconDim * _scaleFactor)),
    };
    BOOL changed = ECDisableActionsBegin();
    id icon = [dataSource gridValueForKey:@"icon" atIndex:index withItemInfo:info];
    [self setIcon:icon];
    ECDisableActionsEnd(changed);
}

- (BOOL)leftMouseDown:(id)event in:(id)layer
{
    _inClosebox = 0;
    BOOL hitClosebox = (_closeboxLayer == layer);
    if (hitClosebox) {
        _inClosebox = 1;
        [[ECModalEventController sharedController] addCompletionBlockOnMouseUp:^(ECEvent *upEvent) {
            BOOL changed = ECDisableActionsBegin();
            id img = [[ECMultiScaleImageCache sharedCache] imageWithName:@"ecsb_closebox"
                                                          andScaleFactor:self->_scaleFactor
                                               removingOtherScaleFactors:YES];
            [self->_closeboxLayer setContents:img];
            ECDisableActionsEnd(changed);
        }];

        BOOL changed = ECDisableActionsBegin();
        id pressedImg = [[ECMultiScaleImageCache sharedCache] imageWithName:@"ecsb_closebox_pressed"
                                                             andScaleFactor:_scaleFactor
                                                  removingOtherScaleFactors:YES];
        [_closeboxLayer setContents:pressedImg];
        ECDisableActionsEnd(changed);
    }
    return hitClosebox;
}

- (BOOL)leftMouseDragged:(id)event in:(id)layer
{
    BOOL hitClosebox = (_closeboxLayer == layer);
    if (hitClosebox) {
        ECEvent *ecEvent = (ECEvent *)event;
        CGPoint globalPt = [ecEvent location];
        WALayerKitWindow *hitWindow = [ecEvent hitWindow];
        CGPoint winPt = [hitWindow convertPointFromGlobal:globalPt];
        CGPoint localPt = [self convertPoint:winPt fromLayer:nil];
        CGRect cbFrame = _closeboxLayer ? [_closeboxLayer frame] : CGRectZero;
        _inClosebox = CGRectContainsPoint(cbFrame, localPt) ? 1 : 0;

        BOOL changed = ECDisableActionsBegin();
        NSString *imgName = _inClosebox ? @"ecsb_closebox_pressed" : @"ecsb_closebox";
        id img = [[ECMultiScaleImageCache sharedCache] imageWithName:imgName
                                                      andScaleFactor:_scaleFactor
                                           removingOtherScaleFactors:YES];
        [_closeboxLayer setContents:img];
        ECDisableActionsEnd(changed);
    }
    return hitClosebox;
}

- (BOOL)leftMouseUp:(id)event in:(id)layer
{
    BOOL hitClosebox = (_closeboxLayer == layer);
    if (hitClosebox && _inClosebox) {
        void (^actionBlock)(id, id) = _closeboxActionBlock;
        if (actionBlock != nil) {
            actionBlock(event, [self item]);
        }
    }
    _inClosebox = 0;
    return hitClosebox;
}

- (id)item
{
    return _item;
}

- (void)setItem:(id)item
{
    _item = item;
}

- (id)imageLayer
{
    return _imageLayer;
}

- (id)labelLayer
{
    return _labelLayer;
}

- (CGSize)customImageSize
{
    return _customImageSize;
}

- (void)setCustomImageSize:(CGSize)size
{
    _customImageSize = size;
}

- (BOOL)highlighted
{
    return _highlighted ? YES : NO;
}

- (BOOL)selected
{
    return _selected ? YES : NO;
}

- (BOOL)disableLayout
{
    return _disableLayout ? YES : NO;
}

- (void)setDisableLayout:(BOOL)disableLayout
{
    _disableLayout = disableLayout ? 1 : 0;
}

- (BOOL)needsUpdate
{
    return _needsUpdate ? YES : NO;
}

- (void)setNeedsUpdate:(BOOL)needsUpdate
{
    _needsUpdate = needsUpdate ? 1 : 0;
}

- (id)progressLabelLayer
{
    return _progressLabelLayer;
}

- (id)title
{
    return _title;
}

- (BOOL)notFound
{
    return _notFound ? YES : NO;
}

- (BOOL)deletable
{
    return _deletable ? YES : NO;
}

- (void)setDeletable:(BOOL)deletable
{
    _deletable = deletable ? 1 : 0;
}

- (BOOL)recentlyAdded
{
    return _recentlyAdded ? YES : NO;
}

- (BOOL)isBeta
{
    return _isBeta ? YES : NO;
}

- (id)closeboxActionBlock
{
    return _closeboxActionBlock;
}

- (void)setCloseboxActionBlock:(id)block
{
    _closeboxActionBlock = [block copy];
}

- (float)scaleFactor
{
    return _scaleFactor;
}

- (BOOL)isRestricted
{
    return isRestricted;
}

- (id)progressLayer
{
    return _progressLayer;
}

- (id)statusLayer
{
    return _statusLayer;
}

- (id)flagLayer
{
    return _flagLayer;
}

- (id)backdropLayer
{
    return _backdropLayer;
}

- (BOOL)layoutRTL
{
    return _layoutRTL;
}

- (void)setLayoutRTL:(BOOL)layoutRTL
{
    _layoutRTL = layoutRTL;
}

@end
