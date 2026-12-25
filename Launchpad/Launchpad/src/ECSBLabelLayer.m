/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation ECSBLabelLayer

- (id)initWithString:(id)string andScaleFactor:(float)scaleFactor
{
    self = [super init];
    if (self != nil) {
        _textLayer = [[ECShadowTextLayer alloc] init];
        [_textLayer setFont:(void *)[[ECSBEnvironment shared] labelFont]];
        [_textLayer setFontSize:(double)[[ECSBEnvironment shared] labelFontSize]];

        CGColorRef fgColor = CGColorCreateGenericGray(1.0, 1.0);
        [_textLayer setForegroundColor:fgColor];
        if (fgColor != NULL) CFRelease(fgColor);

        [_textLayer setTruncationMode:kCATruncationMiddle];

        CGColorRef shadowColor = CGColorCreateGenericGray(0.0, 0.2);
        [_textLayer setTextShadowColor:(__bridge id)shadowColor];
        if (shadowColor != NULL) CFRelease(shadowColor);

        [_textLayer setTextShadowOffset:CGSizeMake(0.0, -1.0)];
        [_textLayer setTextShadowBlur:2.0];
        [_textLayer setAlignmentMode:kCAAlignmentCenter];
        [_textLayer setString:string];

        _scaleFactor = scaleFactor;
        [_textLayer setContentsScale:(double)scaleFactor];

        if (gEyeCandyShowBorders) {
            CGColorRef green = CGColorCreateGenericRGB(0.0, 1.0, 0.0, 1.0);
            [_textLayer setBorderColor:green];
            if (green != NULL) CFRelease(green);
            [_textLayer setBorderWidth:1.0];

            CGColorRef red = CGColorCreateGenericRGB(1.0, 0.0, 0.0, 1.0);
            [self setBorderColor:red];
            if (red != NULL) CFRelease(red);
            [self setBorderWidth:1.0];
        }

        [self addSublayer:_textLayer];
        _leftMargin = 2.0;
        _rightMargin = 2.0;
        _topMargin = 2.0;
        _bottomMargin = 2.0;
    }
    return self;
}

- (id)string
{
    return [_textLayer string];
}

- (void)setString:(id)string
{
    [_textLayer setString:string];
}

- (BOOL)shadowHidden
{
    return [_textLayer textShadowHidden];
}

- (void)setShadowHidden:(BOOL)hidden
{
    [_textLayer setTextShadowHidden:hidden];
}

- (void)setScaleFactor:(float)scaleFactor
{
    if (_scaleFactor == scaleFactor) {
        return;
    }
    _scaleFactor = scaleFactor;
    [_textLayer setContentsScale:(double)scaleFactor];
    [_textLayer setNeedsDisplay];
}

- (void)layout
{
    CGRect bounds = [self bounds];
    CGRect textFrame = CGRectMake(_leftMargin,
                                  _bottomMargin,
                                  bounds.size.width - (_leftMargin + _rightMargin),
                                  bounds.size.height - (_bottomMargin + _topMargin));
    [_textLayer setFrame:textFrame];
}

- (CGSize)preferredFrameSize
{
    CGSize textSize = [_textLayer preferredFrameSize];
    CGSize shadowOffset = [_textLayer textShadowOffset];
    double shadowBlur = [_textLayer textShadowBlur];
    return CGSizeMake(textSize.width + _leftMargin + _rightMargin,
                      textSize.height + _topMargin + _bottomMargin + (shadowBlur - shadowOffset.height));
}

- (float)scaleFactor
{
    return _scaleFactor;
}

- (id)textLayer
{
    return _textLayer;
}

- (double)leftMargin
{
    return _leftMargin;
}

- (void)setLeftMargin:(double)leftMargin
{
    _leftMargin = leftMargin;
}

- (double)rightMargin
{
    return _rightMargin;
}

- (void)setRightMargin:(double)rightMargin
{
    _rightMargin = rightMargin;
}

- (double)topMargin
{
    return _topMargin;
}

- (void)setTopMargin:(double)topMargin
{
    _topMargin = topMargin;
}

- (double)bottomMargin
{
    return _bottomMargin;
}

- (void)setBottomMargin:(double)bottomMargin
{
    _bottomMargin = bottomMargin;
}

@end
