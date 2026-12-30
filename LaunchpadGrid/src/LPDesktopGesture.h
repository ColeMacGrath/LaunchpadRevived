#import <Foundation/Foundation.h>

/// A single action, owned by the grid and confined to one continuous gesture.
@interface LPDesktopGesture : NSObject
/// Returns YES when the desktop owns the gesture, including an ignored outward spread.
- (BOOL)beginSpread:(BOOL)spread;
- (void)updateProgress:(double)progress;
- (void)finishCancelled:(BOOL)cancelled;
@end
