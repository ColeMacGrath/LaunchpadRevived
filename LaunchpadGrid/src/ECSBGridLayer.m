/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@implementation ECSBGridLayer

+ (void)calculateIconSize:(unsigned long long *)iconSize
             miniIconSize:(unsigned long long *)miniIconSize
                forBounds:(CGRect)bounds
           andScaleFactor:(float)scaleFactor
         withNumberOfRows:(unsigned long long)rows
               andColumns:(unsigned long long)columns {
    NSUInteger itemHeight = (NSUInteger)(int)bounds.size.height / rows;
    NSUInteger itemWidth = (NSUInteger)(int)bounds.size.width / columns;
    CGRect itemBounds = CGRectMake(0.0, 0.0, (double)itemWidth, (double)itemHeight);
    [ECSBItemLayer calculateIconSize:iconSize
                        miniIconSize:miniIconSize
                           forBounds:itemBounds
                      andScaleFactor:scaleFactor];
}

+ (void)calculateIconFrame:(CGRect *)iconFrame
                itemBounds:(CGRect *)itemBounds
                 forBounds:(CGRect)bounds
            andScaleFactor:(float)scaleFactor
          withNumberOfRows:(unsigned long long)rows
                andColumns:(unsigned long long)columns {
    NSUInteger itemHeight = (NSUInteger)(int)bounds.size.height / rows;
    NSUInteger itemWidth = (NSUInteger)(int)bounds.size.width / columns;
    CGRect calcBounds = CGRectMake(0.0, 0.0, (double)itemWidth, (double)itemHeight);
    *itemBounds = calcBounds;
    [ECSBItemLayer calculateIconFrame:iconFrame
                            forBounds:calcBounds
                       andScaleFactor:scaleFactor];
}

- (id)initWithLayerSource:(id)layerSource scaleFactor:(float)scaleFactor layoutRTL:(BOOL)layoutRTL {
    self = [super initWithLayerSource:layerSource scaleFactor:scaleFactor layoutRTL:layoutRTL];
    if (self) {
        [_clipLayer setMasksToBounds:NO];
        _offset = 0.0;
        _lockedRange = NSMakeRange(NSNotFound, 0);
        _placeholderIndex = NSNotFound;
        _faded = NO;
        _centerSingleRow = NO;
        if (gEyeCandyShowBorders) {
            [self setBorderWidth:1.0];
            CGColorRef red = CGColorCreateGenericRGB(1.0, 0.0, 0.0, 1.0);
            [self setBorderColor:red];
            CGColorRelease(red);
        }
    }
    return self;
}

- (id)itemLayers {
    return _itemLayers;
}

- (id)itemsLayer {
    return _itemsLayer;
}

- (BOOL)faded {
    return _faded;
}

- (void)setFaded:(BOOL)faded {
    if (_faded == faded) {
        return;
    }
    _faded = faded;
    CAMediaTimingFunction *timing = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionDefault];
    if (faded) {
        CAFilter *filter = [CAFilter filterWithType:@"colorMonochrome"];
        [filter setValue:@(0.0f) forKey:@"inputBias"];
        [filter setValue:@(0.0f) forKey:@"inputAmount"];
        CGColorRef initColor = CGColorCreateGenericRGB(0.0, 0.0, 1.0, 0.0);
        [filter setValue:(__bridge id)initColor forKey:@"inputColor"];
        CGColorRelease(initColor);

        BOOL disable = ECDisableActionsBegin();
        [_itemsLayer setFilters:@[filter]];
        ECDisableActionsEnd(disable);

        CABasicAnimation *biasAnim = [CABasicAnimation animationWithKeyPath:@"filters.colorMonochrome.inputBias"];
        [biasAnim setFromValue:@(0.0f)];
        [biasAnim setToValue:@(-0.2f)];
        [biasAnim setTimingFunction:timing];
        [biasAnim setRemovedOnCompletion:NO];
        [biasAnim setFillMode:kCAFillModeForwards];
        [_itemsLayer addAnimation:biasAnim forKey:@"filters.colorMonochrome.inputBias"];

        CABasicAnimation *amountAnim = [CABasicAnimation animationWithKeyPath:@"filters.colorMonochrome.inputAmount"];
        [amountAnim setFromValue:@(0.0f)];
        [amountAnim setToValue:@(1.0f)];
        [amountAnim setTimingFunction:timing];
        [amountAnim setRemovedOnCompletion:NO];
        [amountAnim setFillMode:kCAFillModeForwards];
        [_itemsLayer addAnimation:amountAnim forKey:@"filters.colorMonochrome.inputAmount"];

        CABasicAnimation *colorAnim = [CABasicAnimation animationWithKeyPath:@"filters.colorMonochrome.inputColor"];
        CGColorRef fromColor = CGColorCreateGenericRGB(1.0, 1.0, 1.0, 0.0);
        [colorAnim setFromValue:(__bridge id)fromColor];
        CGColorRelease(fromColor);
        CGColorRef toColor = CGColorCreateGenericRGB(0.9869, 0.9905, 1.0, 0.1);
        [colorAnim setToValue:(__bridge id)toColor];
        CGColorRelease(toColor);
        [colorAnim setTimingFunction:timing];
        [colorAnim setRemovedOnCompletion:NO];
        [colorAnim setFillMode:kCAFillModeForwards];
        [_itemsLayer addAnimation:colorAnim forKey:@"filters.colorMonochrome.inputColor"];
    } else {
        [CATransaction begin];
        [CATransaction setCompletionBlock:^{
            BOOL disable = ECDisableActionsBegin();
            [_itemsLayer setFilters:nil];
            ECDisableActionsEnd(disable);
        }];

        CABasicAnimation *biasAnim = [CABasicAnimation animationWithKeyPath:@"filters.colorMonochrome.inputBias"];
        [biasAnim setFromValue:@(-0.2f)];
        [biasAnim setToValue:@(0.0f)];
        [biasAnim setTimingFunction:timing];
        [biasAnim setRemovedOnCompletion:NO];
        [biasAnim setFillMode:kCAFillModeForwards];
        [_itemsLayer addAnimation:biasAnim forKey:@"filters.colorMonochrome.inputBias"];

        CABasicAnimation *amountAnim = [CABasicAnimation animationWithKeyPath:@"filters.colorMonochrome.inputAmount"];
        [amountAnim setFromValue:@(1.0f)];
        [amountAnim setToValue:@(0.0f)];
        [amountAnim setTimingFunction:timing];
        [amountAnim setRemovedOnCompletion:NO];
        [amountAnim setFillMode:kCAFillModeForwards];
        [_itemsLayer addAnimation:amountAnim forKey:@"filters.colorMonochrome.inputAmount"];

        CABasicAnimation *colorAnim = [CABasicAnimation animationWithKeyPath:@"filters.colorMonochrome.inputColor"];
        CGColorRef fromColor = CGColorCreateGenericRGB(0.9869, 0.9905, 1.0, 0.1);
        [colorAnim setFromValue:(__bridge id)fromColor];
        CGColorRelease(fromColor);
        CGColorRef toColor = CGColorCreateGenericRGB(1.0, 1.0, 1.0, 0.0);
        [colorAnim setToValue:(__bridge id)toColor];
        CGColorRelease(toColor);
        [colorAnim setTimingFunction:timing];
        [colorAnim setRemovedOnCompletion:NO];
        [colorAnim setFillMode:kCAFillModeForwards];
        [_itemsLayer addAnimation:colorAnim forKey:@"filters.colorMonochrome.inputColor"];

        [CATransaction commit];
    }
}

- (void)_layoutItemLayers {
    CGRect itemsBounds = _itemsLayer ? [_itemsLayer bounds] : CGRectZero;
    NSUInteger count = [_itemLayers count];
    if (_autoCalcSizes) {
        _rowHeight = (NSUInteger)(int)(itemsBounds.size.height / (double)_rows);
        _columnWidth = (NSUInteger)(int)(itemsBounds.size.width / (double)_columns);
    }
    double rowStep = (double)(_rowSpacing + _rowHeight);
    BOOL rtl = [self layoutRTL];

    if (count < _numberOfItems) {
        for (NSUInteger i = count; i < _numberOfItems; i++) {
            id layerSource = _layerSource;
            CALayer *layer = [layerSource makeLayerForLayer:self atIndex:i];
            [_itemLayers addObject:layer];
            [layer setBounds:CGRectMake(0.0, 0.0, (double)_columnWidth, (double)_rowHeight)];
            [_itemsLayer insertSublayer:layer atIndex:0];
        }
    } else if (count > _numberOfItems) {
        NSUInteger toRemove = count - _numberOfItems;
        for (NSUInteger i = 0; i < toRemove; i++) {
            CALayer *last = [_itemLayers lastObject];
            [last removeFromSuperlayer];
            [_itemLayers removeObject:last];
        }
    }

    NSArray *reloadedLayers = nil;
    if (_itemRange.location != 0 || _itemRange.length != _numberOfItems) {
        _itemRange = NSMakeRange(0, _numberOfItems);
        if (_numberOfItems != [_itemLayers count]) {
            reloadedLayers = [_itemLayers subarrayWithRange:NSMakeRange(0, _numberOfItems)];
        } else {
            reloadedLayers = _itemLayers;
        }
        id layerSource = _layerSource;
        [layerSource setContentInLayers:reloadedLayers
                          withDataRange:NSMakeRange(0, _numberOfItems)
                               forLayer:self
                       usingScaleFactor:_scaleFactor];
    }

    double xOffset = 0.0;
    if (_centerSingleRow && _numberOfItems < (NSUInteger)_columns) {
        double raw = (itemsBounds.size.width - (double)(_numberOfItems * _columnWidth)) * 0.5;
        xOffset = round(raw);
        if (((int)xOffset & 1) != 0) {
            xOffset -= 1.0;
        }
    }

    double y = (double)(long)itemsBounds.size.height - (double)_rowHeight * 0.5 - _offset;
    double colWidthF = (double)_columnWidth;
    double rowHeightF = (double)_rowHeight;
    double startX;
    if (!rtl) {
        startX = xOffset + colWidthF * 0.5;
    } else {
        startX = CGRectGetMaxX(itemsBounds) - (xOffset + colWidthF * 0.5);
    }

    NSUInteger maxVisible = (NSUInteger)(_columns * _rows);
    NSUInteger slotIdx = 0;
    int col = 0;
    double x = startX;
    double rowStepInt = (double)(long)rowStep;

    for (ECSBItemLayer *itemLayer in _itemLayers) {
        CALayer *superlayer = [itemLayer superlayer];
        if (slotIdx == _placeholderIndex) {
            col++;
            if ((long)col == _columns) {
                y -= rowStepInt;
                col = 0;
                x = startX;
            } else {
                x = rtl ? (x - (double)_columnWidth) : (x + (double)_columnWidth);
            }
            slotIdx++;
        }

        if (![itemLayer disableLayout]) {
            if (slotIdx < maxVisible) {
                if (![itemLayer isHidden]) {
                    CGPoint pos = CGPointMake(x, y);
                    if (superlayer != _itemsLayer) {
                        pos = [_itemsLayer convertPoint:pos toLayer:superlayer];
                    }
                    [itemLayer setPosition:pos];
                    [itemLayer setBounds:CGRectMake(0.0, 0.0, colWidthF, rowHeightF)];
                    if (!reloadedLayers || [reloadedLayers indexOfObjectIdenticalTo:itemLayer] == NSNotFound) {
                        [itemLayer layout];
                    }
                } else {
                    BOOL disable = ECDisableActionsBegin();
                    [itemLayer setHidden:NO];
                    [itemLayer setPosition:CGPointMake(x, y)];
                    [itemLayer setBounds:CGRectMake(0.0, 0.0, colWidthF, rowHeightF)];
                    ECDisableActionsEnd(disable);
                }
            } else {
                BOOL disable = ECDisableActionsBegin();
                [itemLayer setHidden:YES];
                [itemLayer setPosition:CGPointMake(x, y)];
                [itemLayer setBounds:CGRectMake(0.0, 0.0, colWidthF, rowHeightF)];
                ECDisableActionsEnd(disable);
            }
        }

        col++;
        if ((long)col == _columns) {
            y -= rowStepInt;
            col = 0;
            x = startX;
            if (slotIdx == _placeholderIndex) {
                x = rtl ? (startX - (double)_columnWidth) : (startX + (double)_columnWidth);
                col = 1;
            }
        } else {
            x = rtl ? (x - (double)_columnWidth) : (x + (double)_columnWidth);
        }
        slotIdx++;
    }
}

- (void)addItemLayer:(id)itemLayer {
    [_itemLayers addObject:itemLayer];
    if ([itemLayer superlayer] == nil) {
        [_itemsLayer insertSublayer:itemLayer atIndex:0];
    }
    _itemRange.length += 1;
    _numberOfItems += 1;
}

- (void)insertItemLayer:(id)itemLayer atIndex:(unsigned long long)index {
    if (index < [_itemLayers count]) {
        [_itemLayers insertObject:itemLayer atIndex:index];
    } else {
        [_itemLayers addObject:itemLayer];
    }
    if ([itemLayer superlayer] == nil) {
        [_itemsLayer insertSublayer:itemLayer atIndex:0];
    }
    _itemRange.length += 1;
    _numberOfItems += 1;
}

- (void)moveItemLayer:(id)itemLayer toIndex:(unsigned long long)index {
    [_itemLayers removeObject:itemLayer];
    _itemRange.length -= 1;
    _numberOfItems -= 1;
    [self insertItemLayer:itemLayer atIndex:index];
}

- (void)removeItemLayer:(id)itemLayer {
    [_itemLayers removeObject:itemLayer];
    _itemRange.length -= 1;
    _numberOfItems -= 1;
}

- (CGRect)frameForItemIndex:(unsigned long long)index {
    CGRect result = CGRectZero;
    CGRect itemsBounds = _itemsLayer ? [_itemsLayer bounds] : CGRectZero;
    if (_autoCalcSizes) {
        _rowHeight = (NSUInteger)(int)(itemsBounds.size.height / (double)_rows);
        _columnWidth = (NSUInteger)(int)(itemsBounds.size.width / (double)_columns);
    }
    double rowStep = (double)(_rowSpacing + _rowHeight);
    BOOL rtl = [self layoutRTL];

    double xOffset = 0.0;
    BOOL useRTLStart = YES;
    if (_centerSingleRow && _numberOfItems < (NSUInteger)_columns) {
        double raw = (itemsBounds.size.width - (double)(_numberOfItems * _columnWidth)) * 0.5;
        xOffset = round(raw);
        if (((int)xOffset & 1) != 0) {
            xOffset -= 1.0;
        }
        useRTLStart = NO;
    }

    double y = (double)(long)itemsBounds.size.height - (double)_rowHeight * 0.5 - _offset;
    double halfCol = (double)_columnWidth * 0.5;
    double startX;
    if (useRTLStart && rtl) {
        startX = CGRectGetMaxX(itemsBounds) - halfCol;
    } else {
        startX = xOffset + halfCol;
    }

    NSUInteger itemCount = [_itemLayers count];
    if (itemCount != 0) {
        NSUInteger itemIdx = 0;
        NSUInteger slotIdx = 0;
        int col = 0;
        double x = startX;
        do {
            if (slotIdx == _placeholderIndex) {
                col++;
                if ((long)col == _columns) {
                    y -= rowStep;
                    col = 0;
                    x = startX;
                } else {
                    x = rtl ? (x - (double)_columnWidth) : (x + (double)_columnWidth);
                }
                slotIdx++;
            }
            if (itemIdx == index) {
                double w = (double)_columnWidth;
                double h = (double)_rowHeight;
                result = CGRectMake(x - w * 0.5, y - h * 0.5, w, h);
                break;
            }
            col++;
            if ((long)col == _columns) {
                y -= rowStep;
                col = 0;
                x = startX;
            } else {
                x = rtl ? (x - (double)_columnWidth) : (x + (double)_columnWidth);
            }
            itemIdx++;
            slotIdx++;
        } while (itemIdx < [_itemLayers count]);
    }
    return result;
}

- (unsigned long long)itemIndexWithFrame:(CGRect)frame
                     relativeToItemIndex:(unsigned long long)relativeIndex
                         usingHysteresis:(BOOL)usingHysteresis {
    CGRect selfFrame = [self frame];
    double midX = CGRectGetMidX(frame);
    double midY = selfFrame.size.height - CGRectGetMidY(frame);
    BOOL rtl = [self layoutRTL];
    NSUInteger cols = (NSUInteger)_columns;
    NSUInteger rowH = _rowHeight;
    NSUInteger colW = _columnWidth;

    double colF;
    if (!rtl) {
        colF = floor(midX / (double)colW);
    } else {
        colF = (double)cols - floor(midX / (double)colW) - 1.0;
    }
    double rowF = floor(midY / (double)rowH);
    NSUInteger idx = (NSUInteger)rowF * cols + (NSUInteger)colF;

    if (usingHysteresis && idx != relativeIndex) {
        NSUInteger relRow = relativeIndex / cols;
        NSUInteger relCol = rtl ? (cols - 1 - (relativeIndex % cols)) : (relativeIndex % cols);
        CGRect relRect = CGRectMake((double)(relCol * colW), (double)(relRow * rowH), (double)colW, (double)rowH);
        CGRect expanded = CGRectInset(relRect, -ceil((double)colW * 0.5), -ceil((double)rowH * 0.5));
        if (CGRectContainsPoint(expanded, CGPointMake(midX, midY))) {
            idx = relativeIndex;
        }
    }

    if (_placeholderIndex <= idx) {
        idx -= 1;
    }
    if (idx >= _numberOfItems) {
        idx = _numberOfItems - 1;
    }
    return idx;
}

- (void)purgeItemContents {
    for (ECSBItemLayer *layer in _itemLayers) {
        [layer purgeItemContents];
    }
}

- (void)reloadItemContentsWithDataSource:(id)dataSource {
    NSUInteger index = 0;
    for (ECSBItemLayer *layer in _itemLayers) {
        [layer reloadItemContentsWithDataSource:dataSource atIndex:index];
        index++;
    }
}

- (double)offset {
    return _offset;
}

- (void)setOffset:(double)offset {
    _offset = offset;
}

- (NSRange)lockedRange {
    return _lockedRange;
}

- (void)setLockedRange:(NSRange)lockedRange {
    _lockedRange = lockedRange;
}

- (unsigned long long)placeholderIndex {
    return _placeholderIndex;
}

- (void)setPlaceholderIndex:(unsigned long long)placeholderIndex {
    _placeholderIndex = placeholderIndex;
}

- (BOOL)centerSingleRow {
    return _centerSingleRow;
}

- (void)setCenterSingleRow:(BOOL)centerSingleRow {
    _centerSingleRow = centerSingleRow;
}

@end
