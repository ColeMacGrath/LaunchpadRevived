/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@interface NSObject (ECGridLayerSourceProtocol)
- (unsigned long long)numberOfItemsForLayer:(id)layer;
- (id)makeLayerForLayer:(id)layer;
- (void)setContentInLayers:(id)layers withDataRange:(NSRange)range forLayer:(id)layer usingScaleFactor:(float)scaleFactor;
@end

@implementation ECGridLayer

- (id)initWithLayerSource:(id)layerSource scaleFactor:(float)scaleFactor layoutRTL:(BOOL)layoutRTL {
    self = [super init];
    if (self) {
        _layerSource = layerSource;
        _scaleFactor = scaleFactor;

        _clipLayer = [CALayer new];
        _clipLayer.masksToBounds = YES;
        [self addSublayer:_clipLayer];

        _itemsLayer = [CALayer new];
        [_clipLayer addSublayer:_itemsLayer];

        _numberOfItems = [layerSource numberOfItemsForLayer:self];
        _itemLayers = [[NSMutableArray alloc] initWithCapacity:0];
        _layoutRTL = layoutRTL;

        if (gEyeCandyShowBorders) {
            _itemsLayer.borderWidth = 1.0;
            CGColorRef blue = CGColorCreateGenericRGB(0.0, 0.0, 1.0, 1.0);
            _itemsLayer.borderColor = blue;
            CGColorRelease(blue);

            _clipLayer.borderWidth = 1.0;
            CGColorRef cyan = CGColorCreateGenericRGB(0.0, 1.0, 1.0, 1.0);
            _clipLayer.borderColor = cyan;
            CGColorRelease(cyan);
        }
    }
    return self;
}

- (id)initWithLayerSource:(id)layerSource rows:(long long)rows columns:(long long)columns scaleFactor:(float)scaleFactor layoutRTL:(BOOL)layoutRTL {
    self = [self initWithLayerSource:layerSource scaleFactor:scaleFactor layoutRTL:layoutRTL];
    if (self) {
        _rows = rows;
        _columns = columns;
        _autoCalcSizes = YES;
    }
    return self;
}

- (void)setColumns:(long long)columns {
    if (_columns != columns) {
        _columns = columns;
        for (CALayer *layer in _itemLayers) {
            [layer removeFromSuperlayer];
        }
        [_itemLayers removeAllObjects];
        _itemRange = NSMakeRange(0, 0);
    }
}

- (void)update {
    CGRect itemBounds = CGRectMake(0.0, 0.0, (double)_columnWidth, (double)_rowHeight);
    for (CALayer *layer in _itemLayers) {
        layer.bounds = itemBounds;
    }
    [self _layoutItemLayers];
}

- (id)itemLayerForIndex:(unsigned long long)index {
    unsigned long long relIndex = index - _itemRange.location;
    if (relIndex < [_itemLayers count]) {
        return _itemLayers[relIndex];
    }
    return nil;
}

- (id)itemLayersForRange:(NSRange)range {
    NSMutableArray *result = [NSMutableArray arrayWithCapacity:0];
    unsigned long long end = range.location + range.length;
    for (unsigned long long i = range.location; i < end; i++) {
        id layer = [self itemLayerForIndex:i];
        if (layer) {
            [result addObject:layer];
        }
    }
    return result;
}

- (unsigned long long)itemIndexForLayer:(id)layer {
    if (!layer) {
        return NSNotFound;
    }
    NSUInteger idx = [_itemLayers indexOfObject:layer];
    if (idx != NSNotFound) {
        return idx + _itemRange.location;
    }
    return NSNotFound;
}

- (void)layerSourceInvalidated:(id)source {
    _itemRange = NSMakeRange(0, 0);
    [self _layoutItemLayers];
}

- (void)layerSourceInvalidated:(id)source forRange:(NSRange)range {
    NSRange intersection = NSIntersectionRange(range, _itemRange);
    if (intersection.length != 0) {
        NSArray *layers = [self itemLayersForRange:intersection];
        [_layerSource setContentInLayers:layers withDataRange:intersection forLayer:self usingScaleFactor:_scaleFactor];
        [self _layoutItemLayers];
    }
}

- (void)layout {
    CGRect bounds = self.bounds;
    _clipLayer.frame = CGRectMake(0.0, 0.0, bounds.size.width, bounds.size.height + 10.0);
    _itemsLayer.frame = CGRectMake(0.0, 0.0, bounds.size.width, bounds.size.height);
    [self _layoutItemLayers];
}

- (void)_layoutItemLayers {
    CGRect bounds = _itemsLayer ? _itemsLayer.bounds : CGRectZero;
    unsigned long long existingCount = [_itemLayers count];

    if (_autoCalcSizes) {
        if (_rows > 0) {
            _rowHeight = (unsigned long long)(long long)(int)(bounds.size.height / (double)_rows);
        }
        if (_columns > 0) {
            _columnWidth = (unsigned long long)(long long)(int)(bounds.size.width / (double)_columns);
        }
    }

    unsigned long long rowStep = _rowSpacing + _rowHeight;
    BOOL rtl = [self layoutRTL];
    BOOL changed = ECDisableActionsBegin();

    if (existingCount < _numberOfItems) {
        unsigned long long toAdd = _numberOfItems - existingCount;
        for (unsigned long long i = 0; i < toAdd; i++) {
            CALayer *layer = [_layerSource makeLayerForLayer:self];
            if (layer) {
                [_itemLayers addObject:layer];
                layer.bounds = CGRectMake(0.0, 0.0, (double)_columnWidth, (double)_rowHeight);
                [_itemsLayer insertSublayer:layer atIndex:0];
            }
        }
    } else if (existingCount > _numberOfItems) {
        unsigned long long toRemove = existingCount - _numberOfItems;
        for (unsigned long long i = 0; i < toRemove; i++) {
            CALayer *last = [_itemLayers lastObject];
            [last removeFromSuperlayer];
            if (last) {
                [_itemLayers removeObject:last];
            }
        }
    }

    if (_itemRange.location != 0 || _itemRange.length != _numberOfItems) {
        _itemRange = NSMakeRange(0, _numberOfItems);
        NSArray *layers = _itemLayers;
        if (_numberOfItems != [_itemLayers count] && _numberOfItems <= [_itemLayers count]) {
            layers = [_itemLayers subarrayWithRange:NSMakeRange(0, _numberOfItems)];
        }
        [_layerSource setContentInLayers:layers withDataRange:NSMakeRange(0, _numberOfItems) forLayer:self usingScaleFactor:_scaleFactor];
    }

    double colW = (double)_columnWidth;
    double rowH = (double)_rowHeight;
    double startX = rtl ? (CGRectGetMaxX(bounds) - colW * 0.5) : (colW * 0.5);
    double x = startX;
    double y = (double)(long long)bounds.size.height - rowH * 0.5;
    double stepY = (double)rowStep;

    int col = 0;
    for (CALayer *layer in _itemLayers) {
        layer.position = CGPointMake(x, y);
        layer.bounds = CGRectMake(0.0, 0.0, colW, rowH);
        col++;
        if (col == _columns) {
            y -= stepY;
            col = 0;
            x = startX;
        } else {
            x += rtl ? -colW : colW;
        }
    }

    ECDisableActionsEnd(changed);
}

- (unsigned long long)rowHeight {
    return _rowHeight;
}

- (void)setRowHeight:(unsigned long long)rowHeight {
    _rowHeight = rowHeight;
}

- (unsigned long long)columnWidth {
    return _columnWidth;
}

- (void)setColumnWidth:(unsigned long long)columnWidth {
    _columnWidth = columnWidth;
}

- (unsigned long long)rowSpacing {
    return _rowSpacing;
}

- (unsigned long long)columnSpacing {
    return _columnSpacing;
}

- (long long)rows {
    return _rows;
}

- (void)setRows:(long long)rows {
    _rows = rows;
}

- (unsigned long long)numberOfItems {
    return _numberOfItems;
}

- (long long)columns {
    return _columns;
}

- (id)clipLayer {
    return _clipLayer;
}

- (id)itemsLayer {
    return _itemsLayer;
}

- (id)itemLayers {
    return _itemLayers;
}

- (float)scaleFactor {
    return _scaleFactor;
}

- (void)setScaleFactor:(float)scaleFactor {
    _scaleFactor = scaleFactor;
}

- (BOOL)layoutRTL {
    return _layoutRTL;
}

- (void)setLayoutRTL:(BOOL)layoutRTL {
    _layoutRTL = layoutRTL;
}

@end
