#pragma once
#import <AppKit/AppKit.h>

/// One resolved macOS icon style shared by app tiles, folder previews and live Calendar.
@interface LPIconAppearance : NSObject
@property(nonatomic, readonly, copy) NSString *cacheKey;
/// Read the system on the main thread only, at startup and when presenting the grid.
+ (instancetype)refresh;
/// Immutable snapshot for the serial image queue.
+ (instancetype)current;
/// Both bitmaps are drawn from the same native artwork, including its alpha channel.
- (void)renderURL:(NSURL *)url calendar:(BOOL)calendar large:(NSUInteger)largeSize mini:(NSUInteger)miniSize
           images:(void (^)(id large, id mini))images;
@end
