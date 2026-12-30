/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

extern CTFontDescriptorRef CTFontDescriptorCreateForUIType(CTFontUIFontType uiType, CGFloat size, CFStringRef language);

@implementation ECSBEnvironment

+ (id)shared
{
    static ECSBEnvironment *sShared = nil;
    if (sShared == nil) {
        sShared = [[ECSBEnvironment alloc] init];
    }
    return sShared;
}

- (id)init
{
    self = [super init];
    if (self != nil) {
        _labelFontSize = 13;
        _labelFontType = 0x69;
        [self _createFont];
    }
    return self;
}

- (void)setLabelFontType:(unsigned int)type
{
    if (_labelFontType == type) {
        return;
    }
    _labelFontType = type;
    [self _createFont];
}

- (void)setLabelFontSize:(long long)size
{
    if (_labelFontSize == size) {
        return;
    }
    _labelFontSize = size;
    [self _createFont];
}

- (CTFontRef)labelFont
{
    return (__bridge CTFontRef)_labelFont;
}

- (void)_createFont
{
    CTFontDescriptorRef uiDesc = CTFontDescriptorCreateForUIType((CTFontUIFontType)_labelFontType, (CGFloat)_labelFontSize, NULL);
    int featureType = 6;      // kNumberSpacingType
    int featureSelector = 0;  // kMonospacedNumbersSelector
    CFNumberRef typeNum = CFNumberCreate(NULL, kCFNumberIntType, &featureType);
    CFNumberRef selNum = CFNumberCreate(NULL, kCFNumberIntType, &featureSelector);
    CTFontDescriptorRef featureDesc = CTFontDescriptorCreateCopyWithFeature(uiDesc, typeNum, selNum);
    if (uiDesc != NULL) CFRelease(uiDesc);
    if (typeNum != NULL) CFRelease(typeNum);
    if (selNum != NULL) CFRelease(selNum);
    CTFontRef font = CTFontCreateWithFontDescriptor(featureDesc, 0.0, NULL);
    if (featureDesc != NULL) CFRelease(featureDesc);
    _labelFont = CFBridgingRelease(font);
}

- (unsigned int)labelFontType
{
    return _labelFontType;
}

- (long long)labelFontSize
{
    return _labelFontSize;
}

@end
