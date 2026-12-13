#import <UIKit/UIKit.h>

@class SGModRow;

// The Now card (13 December 2026: the owner asked for a summary at the top of Settings, each line tappable): what is
// set right now, one line each, its page's icon and name and what it says; a tap on a line opens that page.
@interface SGNowLine : UIControl
@property (nonatomic, strong) SGModRow *row;
@property (nonatomic, readonly) UILabel *valueLabel;
- (void)refresh;
@end


@interface SGNowCard : UIView
@property (nonatomic, readonly) NSArray<SGNowLine *> *lines;
- (instancetype)initWithRows:(NSArray<SGModRow *> *)rows target:(id)target action:(SEL)action;
- (CGFloat)height;
- (void)refresh;
@end

