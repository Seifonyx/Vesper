// Vesper's checkmark on a saved song (SGRPlainCheck.x): a brushed tick in its tintColor, the short leg heavier as the
// mark's brush is, tilted 6 degrees. It stands whole; drawIn has it draw itself, leg first, in about a third of a
// second, with a small give as it lands.
#import <UIKit/UIKit.h>

@interface SGRSaveCheck : UIView
- (void)drawIn;
// For the harness: the long stroke's layer.
@property (nonatomic, readonly) CAShapeLayer *lineLayer;
@end
