#import <Foundation/Foundation.h>

/// A single action, owned by the grid and confined to one continuous gesture.
@interface LPDesktopGesture : NSObject
/// Returns YES when the desktop owns the gesture, including an ignored outward spread.
- (BOOL)beginSpread:(BOOL)spread;
/// A release can veto the last progress sample, but cannot commit a gesture on its own.
- (void)updateProgress:(double)progress atRelease:(BOOL)release;
- (void)finishCancelled:(BOOL)cancelled;
@end
