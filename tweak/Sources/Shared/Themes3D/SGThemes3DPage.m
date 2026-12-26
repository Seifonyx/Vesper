// Screens > 3D Themes: the switch and the themes to pick from, drawn as every page of Vesper's. The things that fall and
// float over the app are SGTheme3DOverlay's, from the Taurus 2 fork (gitlab.com/useriscoolb/taurus-3).
#import "SGThemes3DPage.h"
#import "SGTheme3DOverlay.h"
#import "Core/SGCore.h"
#import "Settings/SGPage.h"
#import "Settings/SGPageStyle.h"

static NSString *const kSG3DThemeEnabledKey = @"com.spotifyglass.taurus.theme3d.enabled";
static NSString *const kSG3DThemeSelectedKey = @"com.spotifyglass.taurus.theme3d.selected";

@interface SGThemes3DPage : SGPage
@end

@implementation SGThemes3DPage {
    NSArray<NSString *> *_themes;
    NSString *_selected;
}

- (instancetype)init {
    if (!(self = [super initWithStyle:UITableViewStyleInsetGrouped])) return nil;
    self.title = @"3D Themes";
    _themes = [SGTheme3DOverlay availableThemeNames] ?: @[];
    NSString *saved = [NSUserDefaults.standardUserDefaults stringForKey:kSG3DThemeSelectedKey];
    _selected = saved.length ? saved : _themes.firstObject ?: @"Christmas";
    return self;
}

- (BOOL)themesOn {
    return [NSUserDefaults.standardUserDefaults boolForKey:kSG3DThemeEnabledKey];
}

// Shows or takes away the theme at once; no restart is needed.
- (void)setThemesOn:(BOOL)on {
    [NSUserDefaults.standardUserDefaults setBool:on forKey:kSG3DThemeEnabledKey];
    if (on) [NSUserDefaults.standardUserDefaults setObject:_selected forKey:kSG3DThemeSelectedKey];
    if (on) [SGThemes3DMenu attachOverlayToKeyWindow];
    else [SGThemes3DMenu detachOverlayFromKeyWindow];
    SGLog(@"3d themes: %@, %@", on ? @"on" : @"off", _selected);
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    SGInsetForBars(self.tableView);
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (self.themesOn) [SGThemes3DMenu attachOverlayToKeyWindow];
}

- (void)switched:(UISwitch *)sender {
    [self setThemesOn:sender.isOn];
    [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:1] withRowAnimation:UITableViewRowAnimationNone];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)table { return 2; }

- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    return section == 0 ? 1 : (NSInteger)_themes.count;
}

- (UIView *)tableView:(UITableView *)table viewForHeaderInSection:(NSInteger)section {
    return section == 1 ? SGSectionHeader(table, @"Theme") : nil;
}

- (CGFloat)tableView:(UITableView *)table heightForHeaderInSection:(NSInteger)section {
    return section == 1 ? SGSectionHeaderHeight : SGFirstSectionGap;
}

- (CGFloat)tableView:(UITableView *)table heightForFooterInSection:(NSInteger)section { return CGFLOAT_MIN; }

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    if (path.section == 0) {
        UITableViewCell *cell = SGDequeueCell(table, @"switch");
        SGFillCell(cell, @"3D Themes", @"Things falling softly over Spotify", nil, @"snowflake");
        UISwitch *toggle = [UISwitch new];
        toggle.onTintColor = SGStarlight();
        toggle.on = self.themesOn;
        toggle.accessibilityLabel = @"3D Themes";
        [toggle addTarget:self action:@selector(switched:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = toggle;
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        return cell;
    }
    UITableViewCell *cell = SGDequeueCell(table, @"theme");
    NSString *name = _themes[(NSUInteger)path.row];
    BOOL chosen = [name isEqualToString:_selected] && self.themesOn;
    SGFillCell(cell, name, nil, nil, nil);
    cell.accessoryType = chosen ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    cell.tintColor = SGStarlight();
    cell.accessibilityTraits = UIAccessibilityTraitButton | (chosen ? UIAccessibilityTraitSelected : 0);
    return cell;
}

- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    [table deselectRowAtIndexPath:path animated:YES];
    if (path.section != 1) return;
    _selected = _themes[(NSUInteger)path.row];   // picking one turns the themes on
    [self setThemesOn:YES];
    [table reloadData];
}

@end

@implementation SGThemes3DMenu

+ (UIViewController *)makePageViewController {
    return [SGThemes3DPage new];
}

+ (void)sg_runOnMain:(dispatch_block_t)block {
    if (!block) return;
    if ([NSThread isMainThread]) {
        block();
    } else {
        dispatch_async(dispatch_get_main_queue(), block);
    }
}

+ (nullable UIWindow *)findBestTargetWindow {
    UIWindow *fallbackWindow = nil;
    NSSet<UIScene *> *scenes = [UIApplication sharedApplication].connectedScenes;

    for (UIScene *scene in scenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        UIWindowScene *windowScene = (UIWindowScene *)scene;
        BOOL isForegroundActive = (windowScene.activationState == UISceneActivationStateForegroundActive);

        for (UIWindow *win in windowScene.windows) {
            if (![win isKindOfClass:[UIWindow class]] || win.isHidden || win.alpha <= 0.01) continue;
            if (isForegroundActive && win.isKeyWindow) {
                return win;
            }
            if (!fallbackWindow) {
                fallbackWindow = win;
            }
        }
    }

    return fallbackWindow;
}

+ (void)attachOverlayToKeyWindow {
    [self sg_runOnMain:^{
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        BOOL enabled = [defaults boolForKey:kSG3DThemeEnabledKey];
        NSString *themeName = [defaults stringForKey:kSG3DThemeSelectedKey] ?: @"Christmas";

        UIWindow *targetWindow = [self findBestTargetWindow];
        if (!targetWindow) return;

        [SGTheme3DOverlay applyThemeNamed:themeName toView:targetWindow enabled:enabled];
    }];
}

+ (void)detachOverlayFromKeyWindow {
    [self sg_runOnMain:^{
        UIWindow *targetWindow = [self findBestTargetWindow];
        if (!targetWindow) return;

        [SGTheme3DOverlay removeFromView:targetWindow];
    }];
}

@end
