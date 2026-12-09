#import "CloseNotice.h"
#import <QuartzCore/QuartzCore.h>
#import "Core/SGLog.h"
#import "Settings/SGPageStyle.h"
#import "Settings/SGVesperArt.h"

// The notice after an unexpected close: Vesper's pixel player unplugged, what happened, and the log to share. A
// sheet of Vesper's own rather than a system alert, dark whatever the phone's appearance.

static const CGFloat kTop = 28;

@implementation SGCloseNotice {
    NSString *_reason;
    void (^_share)(UIViewController *under);
    UIStackView *_column;
}

- (instancetype)initWithReason:(NSString *)reason share:(void (^)(UIViewController *under))share {
    if (!(self = [super initWithNibName:nil bundle:nil])) return nil;
    _reason = reason;
    _share = [share copy];
    self.modalPresentationStyle = UIModalPresentationPageSheet;
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    // As tall as what it holds, whatever the phone's size and text size.
    __weak typeof(self) weakSelf = self;
    UISheetPresentationController *sheet = self.sheetPresentationController;
    sheet.detents = @[[UISheetPresentationControllerDetent customDetentWithIdentifier:@"vesper.close"
        resolver:^CGFloat(id<UISheetPresentationControllerDetentResolutionContext> context) {
            return MIN([weakSelf fittedHeight], context.maximumDetentValue);
        }]];
    sheet.prefersGrabberVisible = YES;
    return self;
}

- (UIButton *)button:(NSString *)title filled:(BOOL)filled action:(SEL)action {
    UIButtonConfiguration *config = filled ? UIButtonConfiguration.filledButtonConfiguration : UIButtonConfiguration.grayButtonConfiguration;
    config.title = title;
    config.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
    config.buttonSize = UIButtonConfigurationSizeLarge;
    if (filled) {
        config.baseBackgroundColor = UIColor.whiteColor;
        config.baseForegroundColor = UIColor.blackColor;
    }
    UIButton *button = [UIButton buttonWithConfiguration:config primaryAction:nil];
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0x1B / 255.0 green:0x1D / 255.0 blue:0x22 / 255.0 alpha:1];
    UIImageView *art = [[UIImageView alloc] initWithImage:SGVesperArtImage(SGVesperArtUnplugged, 2)];
    art.layer.magnificationFilter = kCAFilterNearest;
    art.contentMode = UIViewContentModeCenter;
    art.accessibilityIdentifier = @"vesper.art.unplugged";
    UILabel *title = [UILabel new];
    title.text = @"Vesper closed unexpectedly";
    title.font = [UIFont systemFontOfSize:22 weight:UIFontWeightBold];
    title.textColor = UIColor.whiteColor;
    title.textAlignment = NSTextAlignmentCenter;
    title.numberOfLines = 0;
    UILabel *detail = [UILabel new];
    detail.text = [NSString stringWithFormat:@"%@.\nThe log from just before is kept under Mod > Last unexpected close.", _reason];
    detail.font = [UIFont systemFontOfSize:15];
    detail.textColor = SGGrey();
    detail.textAlignment = NSTextAlignmentCenter;
    detail.numberOfLines = 0;
    UIStackView *buttons = [[UIStackView alloc] initWithArrangedSubviews:@[
        [self button:@"Share log" filled:YES action:@selector(share)],
        [self button:@"Not now" filled:NO action:@selector(close)],
    ]];
    buttons.axis = UILayoutConstraintAxisVertical;
    buttons.spacing = 10;
    UIStackView *column = [[UIStackView alloc] initWithArrangedSubviews:@[art, title, detail, buttons]];
    column.axis = UILayoutConstraintAxisVertical;
    column.spacing = 10;
    [column setCustomSpacing:18 afterView:art];
    [column setCustomSpacing:24 afterView:detail];
    column.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:column];
    _column = column;
    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [column.topAnchor constraintEqualToAnchor:safe.topAnchor constant:kTop],
        [column.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:24],
        [column.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-24],
    ]];
}

// The column at the sheet's width, with room above and below (the detent's height leaves out the bottom safe area).
- (CGFloat)fittedHeight {
    [self loadViewIfNeeded];
    CGFloat width = self.view.window ? self.view.window.bounds.size.width : UIScreen.mainScreen.bounds.size.width;
    CGSize fitted = [_column systemLayoutSizeFittingSize:CGSizeMake(width - 48, UILayoutFittingCompressedSize.height)
                          withHorizontalFittingPriority:UILayoutPriorityRequired verticalFittingPriority:UILayoutPriorityFittingSizeLevel];
    return ceil(kTop + fitted.height + 16);
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    SGLog(@"identity: the close notice shows Vesper's pixel player unplugged");
}

- (void)share {
    UIViewController *under = self.presentingViewController;
    void (^share)(UIViewController *) = _share;
    [self dismissViewControllerAnimated:YES completion:^{ if (share) share(under); }];
}

- (void)close {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end

