/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

static double _ECShadowTextLayerFontLineHeight(void *font, double fontSize) {
    if (!font) {
        return fontSize;
    }
    CFTypeRef fontRef = (CFTypeRef)font;
    CFTypeID typeID = CFGetTypeID(fontRef);
    CTFontRef ctFont = NULL;
    if (typeID == CGFontGetTypeID()) {
        ctFont = CTFontCreateWithGraphicsFont((CGFontRef)fontRef, fontSize, NULL, NULL);
    } else if (typeID == CFStringGetTypeID()) {
        ctFont = CTFontCreateWithName((CFStringRef)fontRef, fontSize, NULL);
    } else if (typeID == CTFontGetTypeID()) {
        ctFont = (CTFontRef)CFRetain(fontRef);
    } else {
        return fontSize;
    }
    double height = fontSize;
    if (ctFont) {
        CGFloat ascent = CTFontGetAscent(ctFont);
        CGFloat descent = CTFontGetDescent(ctFont);
        CGFloat leading = CTFontGetLeading(ctFont);
        height = ceil(ascent + descent + leading);
        CFRelease(ctFont);
    }
    return height;
}

static CGSize _ECShadowTextLayerSuggestWrappedSize(void *font, double fontSize, id string, CGSize constraintSize) {
    CGSize result = constraintSize;
    if (!font || !string) {
        return result;
    }
    CFTypeRef fontRef = (CFTypeRef)font;
    CFTypeID typeID = CFGetTypeID(fontRef);
    CTFontRef ctFont = NULL;
    if (typeID == CGFontGetTypeID()) {
        ctFont = CTFontCreateWithGraphicsFont((CGFontRef)fontRef, fontSize, NULL, NULL);
    } else if (typeID == CFStringGetTypeID()) {
        ctFont = CTFontCreateWithName((CFStringRef)fontRef, fontSize, NULL);
    } else if (typeID == CTFontGetTypeID()) {
        ctFont = (CTFontRef)CFRetain(fontRef);
    } else {
        return result;
    }
    if (ctFont) {
        const void *keys[] = { kCTFontAttributeName };
        const void *values[] = { ctFont };
        CFDictionaryRef attrs = CFDictionaryCreate(NULL, keys, values, 1,
                                                   &kCFCopyStringDictionaryKeyCallBacks,
                                                   &kCFTypeDictionaryValueCallBacks);
        if (attrs) {
            CFStringRef cfStr = (__bridge CFStringRef)([string isKindOfClass:[NSAttributedString class]] ? [(NSAttributedString *)string string] : (NSString *)string);
            CFAttributedStringRef attrStr = CFAttributedStringCreate(NULL, cfStr, attrs);
            if (attrStr) {
                CTFramesetterRef framesetter = CTFramesetterCreateWithAttributedString(attrStr);
                if (framesetter) {
                    CFIndex len = CFStringGetLength(cfStr);
                    result = CTFramesetterSuggestFrameSizeWithConstraints(framesetter,
                                                                          CFRangeMake(0, len),
                                                                          NULL,
                                                                          constraintSize,
                                                                          NULL);
                    CFRelease(framesetter);
                }
                CFRelease(attrStr);
            }
            CFRelease(attrs);
        }
        CFRelease(ctFont);
    }
    return result;
}

@implementation ECShadowTextLayer

+ (char)needsDisplayForKey:(id)key {
    if ([CATextLayer needsDisplayForKey:key]) {
        return 1;
    }
    return [key isEqualToString:@"textShadowHidden"] ? 1 : 0;
}

- (id)init {
    self = [super init];
    if (self) {
        CGColorRef black = CGColorCreateGenericGray(0.0, 1.0);
        _textShadowColor = CFBridgingRelease(black);
        _textShadowOffset = CGSizeMake(0.0, 1.0);
        _textShadowHidden = NO;
    }
    return self;
}

- (void)setTextShadowHidden:(BOOL)hidden {
    if (_textShadowHidden == hidden) {
        return;
    }
    _textShadowHidden = hidden;
    [self setNeedsDisplay];
}

- (void)setFont:(void *)font {
    [super setFont:font];
    _cachedHeight = 0.0;
}

- (void)setFontSize:(double)fontSize {
    [super setFontSize:fontSize];
    _cachedHeight = 0.0;
}

- (void)drawInContext:(CGContextRef)ctx {
    if (!_textShadowHidden && _textShadowColor) {
        double scale = self.contentsScale;
        if (scale > 1.0) {
            scale *= 0.6;
        }
        CGContextSetShadowWithColor(ctx,
                                    CGSizeMake(_textShadowOffset.width * scale, _textShadowOffset.height * scale),
                                    _textShadowBlur * scale,
                                    (__bridge CGColorRef)_textShadowColor);
    }
    [super drawInContext:ctx];
}

- (CGSize)preferredFrameSize {
    CGSize superSize = [super preferredFrameSize];
    double h = _cachedHeight;
    if (h == 0.0) {
        if (self.isWrapped && self.string != nil) {
            CGRect bounds = self.bounds;
            CGSize suggested = _ECShadowTextLayerSuggestWrappedSize((void *)self.font,
                                                                    self.fontSize,
                                                                    self.string,
                                                                    CGSizeMake(bounds.size.width, DBL_MAX));
            h = suggested.height;
        } else {
            h = _ECShadowTextLayerFontLineHeight((void *)self.font, self.fontSize);
        }
        _cachedHeight = h;
    }
    return CGSizeMake(superSize.width, (h != 0.0) ? h : superSize.height);
}

- (id)textShadowColor {
    return _textShadowColor;
}

- (void)setTextShadowColor:(id)color {
    _textShadowColor = color;
}

- (CGSize)textShadowOffset {
    return _textShadowOffset;
}

- (void)setTextShadowOffset:(CGSize)offset {
    _textShadowOffset = offset;
}

- (double)textShadowBlur {
    return _textShadowBlur;
}

- (void)setTextShadowBlur:(double)blur {
    _textShadowBlur = blur;
}

- (BOOL)textShadowHidden {
    return _textShadowHidden;
}

@end
