#import <UIKit/UIKit.h>

// The notice after an unexpected close, a sheet of Vesper's own (CloseLog.m shows it once): Vesper's pixel player
// unplugged, the reason (the close report's first line), and Share log / Not now. share runs once the sheet is gone,
// with the controller that was under it.
@interface SGCloseNotice : UIViewController
- (instancetype)initWithReason:(NSString *)reason share:(void (^)(UIViewController *under))share;
@end
