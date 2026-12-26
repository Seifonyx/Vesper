#import "SGSheetStyle.h"

static UIColor *rgb(uint32_t value) {
    return [UIColor colorWithRed:((value >> 16) & 0xFF) / 255.0 green:((value >> 8) & 0xFF) / 255.0 blue:(value & 0xFF) / 255.0 alpha:1];
}

UIColor *SGStarlight(void) { return rgb(0xA6BBED); }
UIColor *SGOnStarlight(void) { return rgb(0x0F1C3C); }
UIColor *SGGraphite(void) { return rgb(0x1B1D22); }
UIColor *SGGraphiteRaised(void) { return rgb(0x292C33); }
UIColor *SGQuietGrey(void) { return rgb(0x8E8E96); }

const CGFloat SGCornerCard = 18;
const CGFloat SGCornerField = 12;
const CGFloat SGCornerSheet = 28;
const CGFloat SGPageTitleSize = 30;
const CGFloat SGSheetTitleSize = 26;
const CGFloat SGSheetBarTitleSize = 19;
const CGFloat SGEmptyTitleSize = 22;
const CGFloat SGSheetButtonHeight = 50;

UIFont *SGDisplayFont(CGFloat size) {
    UIFont *system = [UIFont systemFontOfSize:size weight:UIFontWeightBold];
    UIFontDescriptor *serif = [system.fontDescriptor fontDescriptorWithDesign:UIFontDescriptorSystemDesignSerif];
    return serif ? [UIFont fontWithDescriptor:serif size:size] : system;
}

UILabel *SGSheetTitle(NSString *text) {
    UILabel *label = [UILabel new];
    label.text = text;
    label.font = SGDisplayFont(SGSheetTitleSize);
    label.textColor = UIColor.whiteColor;
    label.numberOfLines = 0;
    label.accessibilityTraits = UIAccessibilityTraitHeader;
    return label;
}

static UIButton *sheetButton(NSString *title, BOOL main) {
    UIButtonConfiguration *config = main ? UIButtonConfiguration.filledButtonConfiguration : UIButtonConfiguration.plainButtonConfiguration;
    config.title = title;
    config.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
    config.contentInsets = NSDirectionalEdgeInsetsMake(0, 16, 0, 16);
    if (main) config.baseBackgroundColor = SGStarlight();
    config.baseForegroundColor = main ? SGOnStarlight() : UIColor.whiteColor;
    config.titleTextAttributesTransformer = ^NSDictionary<NSAttributedStringKey, id> *(NSDictionary<NSAttributedStringKey, id> *incoming) {
        NSMutableDictionary *attributes = [incoming mutableCopy];
        attributes[NSFontAttributeName] = [UIFont systemFontOfSize:17 weight:main ? UIFontWeightSemibold : UIFontWeightMedium];
        return attributes;
    };
    UIButton *button = [UIButton buttonWithConfiguration:config primaryAction:nil];
    [button setTitle:title forState:UIControlStateNormal];   // so what asks the button for its title gets it
    NSLayoutConstraint *height = [button.heightAnchor constraintEqualToConstant:SGSheetButtonHeight];
    height.priority = UILayoutPriorityDefaultHigh;   // a page that sets frames sets its own
    height.active = YES;
    return button;
}

UIButton *SGSheetMainButton(NSString *title) { return sheetButton(title, YES); }
UIButton *SGSheetPlainButton(NSString *title) { return sheetButton(title, NO); }

void SGSheetSetTitle(UIButton *button, NSString *title) {
    UIButtonConfiguration *config = button.configuration;
    config.title = title;
    button.configuration = config;
    [button setTitle:title forState:UIControlStateNormal];
}

void SGStyleSheetBar(UINavigationController *sheet) {
    SGStyleSheet(sheet);
    UINavigationBar *bar = sheet.navigationBar;
    NSMutableDictionary *title = [bar.titleTextAttributes ?: @{} mutableCopy];
    title[NSFontAttributeName] = SGDisplayFont(SGSheetBarTitleSize);
    title[NSForegroundColorAttributeName] = UIColor.whiteColor;
    bar.titleTextAttributes = title;
    bar.tintColor = SGStarlight();
}

void SGStyleSheet(UIViewController *controller) {
    controller.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    UISheetPresentationController *sheet = controller.sheetPresentationController;
    sheet.prefersGrabberVisible = YES;
    sheet.preferredCornerRadius = SGCornerSheet;
}
