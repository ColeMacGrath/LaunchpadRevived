#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN
/// Starts the built-in pad. Sends a summary on the main queue for four or five contacts and a zero count on release.
BOOL StartTrackpad(void (^callback)(NSInteger, double, double, double, double));
/// Stops callbacks and relinquishes the trackpad.
void StopTrackpad(void);
NS_ASSUME_NONNULL_END
