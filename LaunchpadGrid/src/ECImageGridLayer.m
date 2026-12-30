/*
 * Based on static decompilation of macOS Tahoe 26.0 beta 3 Dock.app
 * Launchpad, adapted and fixed up by a frontier coding agent.
 * See Bringup/REPRODUCTION.md and Bringup/SUBAGENT_BATCHES.md
 * to reproduce this pipeline with your favorite agent.
 */

#import "LaunchpadMaster.h"

@interface NSObject (ECImageGridLayerSourceProtocol)
- (unsigned long long)numberOfItemsForLayer:(id)layer;
- (id)makeLayerForLayer:(id)layer;
- (void)setContentInLayers:(id)layers withDataRange:(NSRange)range forLayer:(id)layer usingScaleFactor:(float)scaleFactor;
@end

@implementation ECImageGridLayer

+ (unsigned long long)iconSizeForBounds:(CGRect)bounds withNumberOfRows:(unsigned long long)rows andColumns:(unsigned long long)columns withSpacing:(unsigned long long)spacing {
    if (rows == 0) {
        return 0;
    }
    unsigned long long cell = (unsigned long long)(long long)(int)bounds.size.height / rows;
    double result = (double)cell - (double)spacing;
    return (result > 0.0) ? (unsigned long long)result : 0;
}

- (id)initWithLayerSource:(id)layerSource rows:(long long)rows columns:(long long)columns spacing:(unsigned long long)spacing scaleFactor:(float)scaleFactor layoutRTL:(BOOL)layoutRTL {
    self = [super init];
    if (self) {
        _layerSource = layerSource;
        _scaleFactor = scaleFactor;
        _layoutRTL = layoutRTL;
        _rows = rows;
        _columns = columns;
        _spacing = spacing;

        _itemLayers = [[NSMutableArray alloc] initWithCapacity:0];
        _itemsLayer = [CAScrollLayer new];
        [self addSublayer:_itemsLayer];

        _numberOfItems = NSNotFound;
    }
    return self;
}

- (void)setScaleFactor:(float)scaleFactor {
    if (_scaleFactor == scaleFactor) {
        return;
    }
    _scaleFactor = scaleFactor;
    [self layout];
}

- (void)setLayoutRTL:(BOOL)layoutRTL {
    if (_layoutRTL == layoutRTL) {
        return;
    }
    _layoutRTL = layoutRTL;
    [self layout];
}

- (void)_layoutItemLayers {
    if (_numberOfItems == NSNotFound) {
        id src = _layerSource;
        _numberOfItems = [src numberOfItemsForLayer:self];
    }

    CGRect bounds = _itemsLayer ? _itemsLayer.bounds : CGRectZero;
    unsigned long long existingCount = [_itemLayers count];
    BOOL rtl = _layoutRTL;

    if (_rows > 0) {
        _rowHeight = (unsigned long long)(long long)(int)(bounds.size.height / (double)_rows);
    }
    if (_columns > 0) {
        _columnWidth = (unsigned long long)(long long)(int)(bounds.size.width / (double)_columns);
    }

    if (existingCount < _numberOfItems) {
        unsigned long long toAdd = _numberOfItems - existingCount;
        for (unsigned long long i = 0; i < toAdd; i++) {
            id src = _layerSource;
            CALayer *layer = [src makeLayerForLayer:self];
            if (layer) {
                [_itemLayers addObject:layer];
                double w = (double)(_columnWidth - _spacing);
                double h = (double)(_rowHeight - _spacing);
                layer.bounds = CGRectMake(0.0, 0.0, w, h);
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
        id src = _layerSource;
        [src setContentInLayers:layers withDataRange:NSMakeRange(0, _numberOfItems) forLayer:self usingScaleFactor:_scaleFactor];
    }

    double halfSpacing = (double)_spacing * 0.5;
    double colW = (double)_columnWidth;
    double rowH = (double)_rowHeight;
    double startX = rtl ? (CGRectGetMaxX(bounds) - (colW * 0.5 + halfSpacing)) : (colW * 0.5 + halfSpacing);
    double x = startX;
    double y = ((double)(long long)bounds.size.height - rowH * 0.5) - halfSpacing;
    double itemW = (double)(_columnWidth - _spacing);
    double itemH = (double)(_rowHeight - _spacing);

    int col = 0;
    for (CALayer *layer in _itemLayers) {
        layer.position = CGPointMake(x, y);
        layer.bounds = CGRectMake(0.0, 0.0, itemW, itemH);
        col++;
        if (col == _columns) {
            y -= rowH;
            col = 0;
            x = startX;
        } else {
            x += rtl ? -colW : colW;
        }
    }
}

- (void)layout {
    CGRect bounds = self.bounds;
    double halfSpacing = (double)(int)((double)_spacing * 0.5);
    _itemsLayer.frame = CGRectMake(bounds.origin.x - halfSpacing,
                                   bounds.origin.y + halfSpacing,
                                   bounds.size.width,
                                   bounds.size.height);
    [self _layoutItemLayers];
}

- (void)scrollToTop {
    [_itemsLayer scrollToPoint:CGPointZero];
}

- (void)scrollToAvailableSpace {
    unsigned long long capacity = (unsigned long long)(_rows * _columns);
    if (_numberOfItems < capacity || _columns <= 0) {
        return;
    }
    unsigned long long overflow = _numberOfItems - capacity;
    unsigned long long extraRows = (unsigned long long)ceilf((float)overflow / (float)_columns);
    if ((_numberOfItems % (unsigned long long)_columns) == 0) {
        extraRows += 1;
    }
    [_itemsLayer scrollToPoint:CGPointMake(0.0, -(double)(extraRows * _rowHeight))];
}

- (id)itemLayerAtIndex:(unsigned long long)index {
    if (index < [_itemLayers count]) {
        return _itemLayers[index];
    }
    return nil;
}

- (void)layerSourceInvalidated:(id)source {
    _numberOfItems = NSNotFound;
    _itemRange = NSMakeRange(0, 0);
    [self layout];
}

- (id)layerSource {
    return _layerSource;
}

- (void)setLayerSource:(id)layerSource {
    _layerSource = layerSource;
}

- (unsigned long long)numberOfItems {
    return _numberOfItems;
}

- (float)scaleFactor {
    return _scaleFactor;
}

- (BOOL)layoutRTL {
    return _layoutRTL;
}

@end
