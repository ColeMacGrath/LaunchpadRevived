/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation ECPagerControlLayer

- (id)initWithPager:(id)pager layoutRTL:(BOOL)layoutRTL {
    self = [super init];
    if (self) {
        _pager = pager;
        _layoutRTL = layoutRTL;
        _indicatorLayers = [[NSMutableArray alloc] initWithCapacity:0];
        if (gEyeCandyShowBorders) {
            self.borderWidth = 1.0;
            CGColorRef red = CGColorCreateGenericRGB(1.0, 0.0, 0.0, 1.0);
            self.borderColor = red;
            CGColorRelease(red);
        }
    }
    return self;
}

- (void)setLayoutRTL:(BOOL)layoutRTL {
    if (_layoutRTL == layoutRTL) {
        return;
    }
    _layoutRTL = layoutRTL;
    [self layout];
}

- (void)layout {
    CGRect bounds = self.bounds;
    id source = [_pager pagerSource];
    unsigned long long existingCount = [_indicatorLayers count];
    unsigned long long numPages = [source numberOfPagesForPager:_pager];

    if ((long long)existingCount < (long long)numPages) {
        for (unsigned long long i = existingCount; i < numPages; i++) {
            ECPagerIndicatorLayer *indicator = [ECPagerIndicatorLayer new];
            if (indicator) {
                NSArray *pages = [_pager pages];
                if (i < [pages count]) {
                    ECPage *page = pages[i];
                    if (page) {
                        [indicator setOnImage:[page onIndicatorImage]];
                        [indicator setOffImage:[page offIndicatorImage]];
                    }
                }
                [indicator setEventDelegate:self];
                [_indicatorLayers addObject:indicator];
                [self addSublayer:indicator];
            }
        }
    } else if ((long long)numPages < (long long)existingCount) {
        unsigned long long i = existingCount;
        while ((long long)numPages < (long long)i) {
            i--;
            ECPagerIndicatorLayer *indicator = _indicatorLayers[i];
            if (indicator) {
                [indicator removeFromSuperlayer];
                [_indicatorLayers removeObjectAtIndex:i];
            }
        }
    }

    BOOL rtl = _layoutRTL;
    unsigned long long currentPageIndex = [_pager currentPageIndex];

    if ([_indicatorLayers count] > 0) {
        double y = (double)(int)(bounds.size.height * 0.5 - 7.5);
        double halfTotal = ((double)(long long)numPages * 15.0 + (double)((long long)numPages - 1) * 5.0) * 0.5;
        double xOffset = rtl ? (halfTotal - 15.0) : -halfTotal;
        double x = (double)(int)(bounds.size.width * 0.5 + xOffset);
        double step = rtl ? -20.0 : 20.0;

        unsigned long long idx = 0;
        for (ECPagerIndicatorLayer *indicator in _indicatorLayers) {
            [indicator setIndex:idx];
            indicator.frame = CGRectMake(x, y, 15.0, 15.0);
            [indicator setState:(idx == currentPageIndex) ? 1 : 0];
            [indicator layout];
            x += step;
            idx++;
        }
    }
}

- (BOOL)leftMouseDown:(id)event in:(id)layer {
    return YES;
}

- (BOOL)leftMouseDragged:(id)event in:(id)layer {
    return NO;
}

- (BOOL)leftMouseUp:(id)event in:(id)layer {
    if ([layer isKindOfClass:[ECPagerIndicatorLayer class]]) {
        unsigned long long idx = [(ECPagerIndicatorLayer *)layer index];
        [_pager setCurrentPageIndex:idx];
    }
    return NO;
}

- (id)indicatorLayers {
    return _indicatorLayers;
}

- (BOOL)layoutRTL {
    return _layoutRTL;
}

@end
