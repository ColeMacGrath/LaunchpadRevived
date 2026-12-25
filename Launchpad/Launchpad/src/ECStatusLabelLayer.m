/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@interface NSObject (ECStatusLabelPrivate)
- (BOOL)axIncreasedContrast;
- (BOOL)axReduceTransparency;
- (BOOL)darkDock;
- (id)iconAppearance;
- (CGColorRef)tintColor;
- (unsigned char)style;
- (void)setShadowPathIsBounds:(BOOL)flag;
@end

@interface CALayer (ECStatusLabelLayerPrivate)
@property (nonatomic, assign) BOOL allowsHitTesting;
@end

static NSDictionary *sECStatusLabelTextAttributes = nil;

static CGRect _ECStatusLabelComputeNormalizedRect(CGSize badgeSize, double maxSize, BOOL rightToLeft, ECStatusLabelDescription *desc) {
    CGRect normBounds = CGRectZero;
    CGPoint normCenter = CGPointZero;
    if (desc) {
        normBounds = [desc normalizedBounds:rightToLeft normalizedCenter:&normCenter];
    }
    if (maxSize <= 0.0) {
        maxSize = 128.0;
    }
    double nw = badgeSize.width / maxSize;
    double nh = badgeSize.height / maxSize;
    double nx = normCenter.x - nw * 0.5;
    double ny = normCenter.y - nh * 0.5;

    CGRect result = CGRectMake(nx, ny, nw, nh);

    if (CGRectGetMinX(result) < CGRectGetMinX(normBounds)) {
        result.origin.x = CGRectGetMinX(normBounds);
    } else if (CGRectGetMaxX(result) > CGRectGetMaxX(normBounds)) {
        result.origin.x = CGRectGetMaxX(normBounds) - nw;
    }

    if (CGRectGetMinY(result) < CGRectGetMinY(normBounds)) {
        result.origin.y = CGRectGetMinY(normBounds);
    } else if (CGRectGetMaxY(result) > CGRectGetMaxY(normBounds)) {
        result.origin.y = CGRectGetMaxY(normBounds) - nh;
    }

    return result;
}

static CGImageRef _ECStatusLabelRenderBitmap(size_t pixelWidth, size_t pixelHeight, void (^drawBlock)(CGContextRef ctx)) {
    if (pixelWidth == 0 || pixelHeight == 0) {
        return NULL;
    }
    CGColorSpaceRef cs = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    if (!cs) {
        cs = CGColorSpaceCreateDeviceRGB();
    }
    CGContextRef ctx = CGBitmapContextCreate(NULL,
                                             pixelWidth,
                                             pixelHeight,
                                             8,
                                             pixelWidth * 4,
                                             cs,
                                             kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Host);
    CGColorSpaceRelease(cs);
    if (!ctx) {
        return NULL;
    }
    if (drawBlock) {
        drawBlock(ctx);
    }
    CGImageRef image = CGBitmapContextCreateImage(ctx);
    CGContextRelease(ctx);
    return image;
}

@implementation ECStatusLabelLayer

+ (void)initialize {
    if (self == [ECStatusLabelLayer class]) {
        CTFontRef font = CTFontCreateUIFontForLanguage(kCTFontUIFontSystem, 25.0, NULL);
        if (font) {
            sECStatusLabelTextAttributes = @{
                (__bridge id)kCTFontAttributeName: (__bridge id)font
            };
            CFRelease(font);
        }
    }
}

- (id)initWithMaxSize:(double)maxSize scaleFactor:(float)scaleFactor rightToLeft:(BOOL)rightToLeft {
    self = [super init];
    if (self) {
        _size = maxSize;
        _scaleFactor = scaleFactor;
        _rightToLeft = rightToLeft;
        self.allowsHitTesting = NO;
        [self _createLayers];
    }
    return self;
}

- (void)setLabelDescription:(id)labelDescription {
    if (_labelDescription != labelDescription && ![_labelDescription isEqual:labelDescription]) {
        _labelDescription = labelDescription;
        [self _renderBadgeImage];
    }
}

- (void)setScaleFactor:(float)scaleFactor {
    if (_scaleFactor == scaleFactor) {
        return;
    }
    _scaleFactor = scaleFactor;
    [self _renderBadgeImage];
}

- (void)setRightToLeft:(BOOL)rightToLeft {
    if (_rightToLeft == rightToLeft) {
        return;
    }
    _rightToLeft = rightToLeft;
    [self _renderBadgeImage];
}

- (void)layoutForFrame:(CGRect)frame {
    double w = CGRectGetWidth(frame);
    double h = CGRectGetHeight(frame);

    double x = round(_normalizedFrame.origin.x * w) + frame.origin.x;
    double y = round(_normalizedFrame.origin.y * h) + frame.origin.y;
    double fw = round(_normalizedFrame.size.width * w);
    double fh = round(_normalizedFrame.size.height * h);

    _lastLayoutFrame = frame;

    self.frame = CGRectMake(x, y, fw, fh);
    _imageLayer.frame = CGRectMake(0.0, 0.0, fw, fh);

    double bgW = round(_backgroundNormalizedFrame.size.width * w);
    double bgH = round(_backgroundNormalizedFrame.size.height * h);
    double bgX = (fw - bgW) * 0.5;
    double bgY = (fh - bgH) * 0.5;
    CGRect bgFrame = CGRectMake(bgX, bgY, bgW, bgH);
    double cornerRadius = bgH * 0.5;

    _backgroundLayer.frame = bgFrame;
    _backgroundLayer.cornerRadius = cornerRadius;

    _shadowLayer.frame = bgFrame;
    _shadowLayer.cornerRadius = cornerRadius;

    _secondShadowLayer.frame = bgFrame;
    _secondShadowLayer.cornerRadius = cornerRadius;
}

- (void)updateBadgeColor {
    BOOL increasedContrast = [gDockGlobals respondsToSelector:@selector(axIncreasedContrast)] ? [gDockGlobals axIncreasedContrast] : NO;
    BOOL reduceTransparency = [gDockGlobals respondsToSelector:@selector(axReduceTransparency)] ? [gDockGlobals axReduceTransparency] : NO;
    CGColorRef bgColor = NULL;

    if (!increasedContrast && !reduceTransparency) {
        bgColor = CGColorCreateSRGB(1.0, 0.2314, 0.1882, 0.92);
    } else {
        BOOL dark = [gDockGlobals respondsToSelector:@selector(darkDock)] ? [gDockGlobals darkDock] : NO;
        if (dark) {
            bgColor = CGColorCreateSRGB(0.843, 0.0, 0.082, 1.0);
        } else {
            bgColor = CGColorCreateSRGB(1.0, 0.259, 0.212, 1.0);
        }
    }

    _backgroundLayer.backgroundColor = bgColor;
    CGColorRelease(bgColor);

    [self _renderBadgeImage];
}

- (void)_createLayers {
    _imageLayer = [CALayer new];
    _imageLayer.minificationFilter = kCAFilterTrilinear;
    _imageLayer.minificationFilterBias = -0.5f;
    _imageLayer.contentsGravity = kCAGravityResizeAspect;

    _backgroundLayer = [CALayer new];
    [self updateBadgeColor];

    _shadowLayer = [CALayer new];
    if ([_shadowLayer respondsToSelector:@selector(setShadowPathIsBounds:)]) {
        [_shadowLayer setShadowPathIsBounds:YES];
    }
    _shadowLayer.shadowOpacity = 0.2f;
    _shadowLayer.shadowRadius = 3.0;
    _shadowLayer.shadowOffset = CGSizeMake(0.0, -1.0);

    _secondShadowLayer = [CALayer new];
    if ([_secondShadowLayer respondsToSelector:@selector(setShadowPathIsBounds:)]) {
        [_secondShadowLayer setShadowPathIsBounds:YES];
    }
    _secondShadowLayer.shadowOpacity = 0.2f;
    _secondShadowLayer.shadowRadius = 1.75;
    _secondShadowLayer.shadowOffset = CGSizeZero;

    self.sublayers = @[ _shadowLayer, _secondShadowLayer, _backgroundLayer, _imageLayer ];
}

- (void)_renderBadgeImage {
    NSString *string = [_labelDescription string];
    if (!string) {
        return;
    }

    float scale = _scaleFactor;
    if (scale <= 0.0f) {
        scale = 1.0f;
    }

    id badgeContents = nil;

    if ([_labelDescription type] == 1) {
        badgeContents = [[ECMultiScaleImageCache sharedCache] symbolImageWithName:string andScaleFactor:scale];
        _normalizedFrame = _ECStatusLabelComputeNormalizedRect(CGSizeMake(54.0, 54.0), _size, _rightToLeft, _labelDescription);
    } else {
        CGRect normBounds = CGRectZero;
        CGPoint normCenter = CGPointZero;
        if (_labelDescription) {
            normBounds = [_labelDescription normalizedBounds:_rightToLeft normalizedCenter:&normCenter];
        }
        double maxTextWidth = _size * (CGRectGetWidth(normBounds) - CGRectGetMinX(normBounds));

        CGColorRef textColor = CGColorCreateGenericGray(1.0, 1.0);
        NSMutableDictionary *attrs = [sECStatusLabelTextAttributes mutableCopy] ?: [NSMutableDictionary dictionary];
        if (textColor) {
            attrs[(__bridge id)kCTForegroundColorAttributeName] = (__bridge id)textColor;
            CGColorRelease(textColor);
        }

        NSAttributedString *attrStr = [[NSAttributedString alloc] initWithString:string attributes:attrs];
        CTLineRef truncatedLine = NULL;
        if (attrStr) {
            CTLineRef fullLine = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)attrStr);
            if (fullLine) {
                NSString *ellipsis = [[NSBundle mainBundle] localizedStringForKey:@"ellipsis" value:@"…" table:nil];
                NSAttributedString *ellipsisAttr = [[NSAttributedString alloc] initWithString:ellipsis attributes:attrs];
                if (ellipsisAttr) {
                    CTLineRef tokenLine = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)ellipsisAttr);
                    if (tokenLine) {
                        truncatedLine = CTLineCreateTruncatedLine(fullLine, maxTextWidth, kCTLineTruncationEnd, tokenLine);
                        CFRelease(tokenLine);
                    }
                }
                CFRelease(fullLine);
            }
        }

        if (truncatedLine) {
            double opticalOffsetX = [string isEqualToString:@"1"] ? -1.0 : 0.0;
            CGFloat ascent = 0.0, descent = 0.0, leading = 0.0;
            double lineWidth = CTLineGetTypographicBounds(truncatedLine, &ascent, &descent, &leading);

            double clampedWidth = (double)(int)(lineWidth + 0.5);
            if (clampedWidth > maxTextWidth) {
                clampedWidth = maxTextWidth;
            }
            double badgeWidth = 54.0;
            if (clampedWidth + 20.0 >= 54.0) {
                badgeWidth = clampedWidth + 20.0;
            }
            double bgWidth = badgeWidth - 4.0;
            size_t logicalW = (size_t)badgeWidth;
            size_t pixelW = (size_t)((float)logicalW * scale);
            size_t pixelH = (size_t)(54.0f * scale);

            CGImageRef rendered = _ECStatusLabelRenderBitmap(pixelW, pixelH, ^(CGContextRef ctx) {
                CGContextSaveGState(ctx);
                CGContextScaleCTM(ctx, scale, scale);
                CGContextClearRect(ctx, CGRectMake(0.0, 0.0, (double)logicalW, 54.0));
                CGContextSetBlendMode(ctx, kCGBlendModeNormal);
                double tx = ceil((double)logicalW * 0.5 - clampedWidth * 0.5) + opticalOffsetX;
                double ty = (double)((int)(27.0 - ascent * 0.5) + 4);
                CGContextSetTextPosition(ctx, tx, ty);
                CTLineDraw(truncatedLine, ctx);
                CGContextRestoreGState(ctx);
            });
            badgeContents = CFBridgingRelease(rendered);

            _normalizedFrame = _ECStatusLabelComputeNormalizedRect(CGSizeMake(badgeWidth, 54.0), _size, _rightToLeft, _labelDescription);
            _backgroundNormalizedFrame = _ECStatusLabelComputeNormalizedRect(CGSizeMake(bgWidth, 50.0), _size, _rightToLeft, _labelDescription);

            CFRelease(truncatedLine);
        }
    }

    BOOL changed = ECDisableActionsBegin();
    if (!badgeContents) {
        _imageLayer.contents = nil;
        self.opacity = 0.0f;
        _hidden = YES;
    } else {
        _imageLayer.contents = badgeContents;
        if (_hidden) {
            self.opacity = 1.0f;
            _hidden = NO;
        }
    }
    [self layoutForFrame:_lastLayoutFrame];
    ECDisableActionsEnd(changed);

    dispatch_async(dispatch_get_main_queue(), ^{
        [[NSNotificationCenter defaultCenter] postNotificationName:@"ECStatusLabelLayerNewImage" object:self];
    });
}

- (id)copyWithZone:(void *)zone {
    ECStatusLabelLayer *copy = [[ECStatusLabelLayer alloc] init];
    copy->_normalizedFrame = _normalizedFrame;
    copy->_backgroundNormalizedFrame = _backgroundNormalizedFrame;
    copy->_lastLayoutFrame = _lastLayoutFrame;
    copy->_size = _size;
    copy->_scaleFactor = _scaleFactor;
    copy->_hidden = _hidden;
    copy->_labelDescription = _labelDescription;
    [copy _createLayers];
    copy->_imageLayer.contents = _imageLayer.contents;
    copy.frame = self.frame;
    copy.opacity = self.opacity;
    return copy;
}

- (id)labelDescription {
    return _labelDescription;
}

- (float)scaleFactor {
    return _scaleFactor;
}

- (BOOL)rightToLeft {
    return _rightToLeft;
}

@end
