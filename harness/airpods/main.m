// The AirPods gestures page (Shared/HeadGestures/HeadGesturesSettings.m), with the real settings kit, read back from what
// is drawn. Asked 18 December 2026 for 1st generation AirPods: the left AirPod's double-tap for the song before, the
// right's for the next, which iOS sets per AirPod and Spotify follows. Checks:
//   1 the page opens with the taps first: "Double-tap left and right", "Left for the song before, right for the next",
//     in the first section, above the head gestures' switch
//   2 tapping it shows the steps: Settings, Bluetooth, (i) beside the AirPods, Double-Tap on AirPod, Left to Previous
//     Track and Right to Next Track, with Open Settings and Done
//   3 the head gestures are still there, in a section of their own after it
// The screen is kept ("keep the screenshot"). Logs "airpods checks: n of 3 right -- PASS".
#import <UIKit/UIKit.h>
#import "Settings/SGModPage.h"
#import "Shared/HeadGestures/HeadGestures.h"

static NSUInteger checks, failures;

static void check(BOOL right, NSString *what) {
    checks++;
    if (!right) failures++;
    NSLog(@"[harness] check %lu %@ -- %@", (unsigned long)checks, what, right ? @"ok" : @"WRONG");
}

static void eachView(UIView *view, void (^fn)(UIView *)) {
    fn(view);
    for (UIView *sub in view.subviews) eachView(sub, fn);
}

static UITableViewCell *cellWith(UIView *root, NSString *text) {
    __block UIView *found = nil;
    eachView(root, ^(UIView *view) {
        if (!found && [view isKindOfClass:UILabel.class] && [((UILabel *)view).text isEqualToString:text]) found = view;
    });
    while (found && ![found isKindOfClass:UITableViewCell.class]) found = found.superview;
    return (UITableViewCell *)found;
}

static BOOL hasText(UIView *root, NSString *text) {
    __block BOOL found = NO;
    eachView(root, ^(UIView *view) {
        if ([view isKindOfClass:UILabel.class] && [((UILabel *)view).text isEqualToString:text]) found = YES;
    });
    return found;
}

static void after(double seconds, dispatch_block_t block) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(seconds * NSEC_PER_SEC)), dispatch_get_main_queue(), block);
}

@interface HarnessDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation HarnessDelegate {
    UINavigationController *_nav;
    UITableViewController *_page;
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    _page = (UITableViewController *)SGHeadGesturesSettingsPage();
    _nav = [[UINavigationController alloc] initWithRootViewController:_page];
    _nav.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = _nav;
    [self.window makeKeyAndVisible];
    after(0.8, ^{ [self checkPage]; });
    return YES;
}

- (void)checkPage {
    UITableView *table = _page.tableView;
    UITableViewCell *taps = cellWith(table, @"Double-tap left and right");
    UITableViewCell *head = cellWith(table, @"AirPods gestures");
    NSIndexPath *tapsAt = taps ? [table indexPathForCell:taps] : nil, *headAt = head ? [table indexPathForCell:head] : nil;
    BOOL said = taps && hasText(taps, @"Left for the song before, right for the next");
    check(tapsAt && tapsAt.section == 0 && tapsAt.row == 0 && said,
          [NSString stringWithFormat:@"the taps row: %@ at %@, its line %@", taps ? @"there" : @"MISSING",
           tapsAt ? [NSString stringWithFormat:@"section %ld row %ld", (long)tapsAt.section, (long)tapsAt.row] : @"nowhere",
           said ? @"right" : @"wrong"]);
    check(headAt && headAt.section == 1 && headAt.row == 0 && CGRectGetMinY(head.frame) > CGRectGetMaxY(taps.frame),
          [NSString stringWithFormat:@"the head gestures' switch %@", headAt ? [NSString stringWithFormat:@"in section %ld, below the taps", (long)headAt.section] : @"MISSING"]);
    if (tapsAt) [_page tableView:table didSelectRowAtIndexPath:tapsAt];
    after(0.8, ^{ [self checkSteps]; });
}

- (void)checkSteps {
    UIViewController *shown = _nav.presentedViewController;
    UIAlertController *alert = [shown isKindOfClass:UIAlertController.class] ? (UIAlertController *)shown : nil;
    NSMutableArray<NSString *> *buttons = [NSMutableArray array];
    for (UIAlertAction *action in alert.actions) [buttons addObject:action.title ?: @""];
    NSString *steps = alert.message ?: @"";
    BOOL right = [alert.title isEqualToString:@"Double-tap left and right"] && [steps containsString:@"Settings, then Bluetooth"] &&
                 [steps containsString:@"(i) beside your AirPods"] && [steps containsString:@"Double-Tap on AirPod"] &&
                 [steps containsString:@"set Left to Previous Track and Right to Next Track"] &&
                 [buttons isEqualToArray:@[@"Open Settings", @"Done"]];
    check(right, [NSString stringWithFormat:@"the steps: %@ \"%@\", buttons %@", alert ? @"shown" : @"NOT shown", alert.title ?: @"",
                  [buttons componentsJoinedByString:@", "]]);
    // The checks are made; the page is what the screenshot keeps.
    [alert dismissViewControllerAnimated:NO completion:nil];
    NSLog(@"[harness] keep the screenshot");
    NSLog(@"[harness] airpods checks: %lu of %lu right -- %@", (unsigned long)(checks - failures), (unsigned long)checks,
          failures || checks != 3 ? @"FAIL" : @"PASS");
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(HarnessDelegate.class));
    }
}
