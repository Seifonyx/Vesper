// Vesper's settings kit of 0.62.0.16, with the real code, read back from what is drawn. Checks:
//   1 the restart bar: a switch changed on a settings page brings a glass bar over the bottom of the page, "1 change
//     waits for a restart", inside the screen and above the home indicator; a second change counts 2
//   2 a setting that applies at once (SGLiveSetting) is not counted; switching the first back takes it off the count,
//     and with none left the bar goes
//   3 the before and after: a row with a preview has the two small screens right under it, ringed on the side the
//     switch is at, and turning the switch moves the ring
//   4 search: every word must match (title, line or section), in any case or accent, with the other words people use
//     (colour for color, dark for AMOLED); a word in no row finds nothing
//   5 the report's settings: Vesper's switches, numbers, short words and list sizes, sorted, and nothing under a name
//     about a token, account or password, nothing of other apps' and no long text
//   6 Home's greeting: a line from the right part of the day for each hour, the same all that part of the day, and
//     not the same line every day
//   7 a page opens quickly: each row's icon is drawn once and kept (the same picture the second time, for both looks
//     of row), and opening a page logs how long it took and how many rows it made (on the phone pages took over 100 ms)
//   8 a switch named for a thing on a screen (SGShowRow): on at first, off stores the hide, on clears it
//   9 an empty page's words and mark stay in the middle and whole at a width other than the one they were made at
//  10 a page built by hand has the same gaps between its cards as every other
// The screen is kept ("keep the screenshot"). Logs "settingskit checks: n of 10 right -- PASS".
#import <UIKit/UIKit.h>
#import "Settings/SGModPage.h"
#import "Settings/SGRestartBar.h"
#import "Settings/SGPreview.h"
#import "Core/SGPrefs.h"
#import "App/SettingsSearch.h"
#import "App/About/ReportText.h"
#import "Redesigned/Home/Home.h"
#import "Settings/SGPageStyle.h"
#import "Settings/SGVesperArt.h"
#import "Core/SGLog.h"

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

static UILabel *labelIn(UIView *root, NSString *text) {
    __block UILabel *found = nil;
    eachView(root, ^(UIView *view) {
        if (!found && [view isKindOfClass:UILabel.class] && [((UILabel *)view).text isEqualToString:text]) found = (UILabel *)view;
    });
    return found;
}

static void after(NSTimeInterval seconds, dispatch_block_t block) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(seconds * NSEC_PER_SEC)), dispatch_get_main_queue(), block);
}

static NSString *const kCover = @"spotifyglass.redesign.harness.fullCover";
static NSString *const kGlass = @"spotifyglass.redesign.harness.glassTop";
static NSString *const kLabels = @"spotifyglass.redesign.harness.hideLabels";

// A page built by hand that says nothing of its gaps.
@interface HarnessPlainPage : SGPage
@end

@implementation HarnessPlainPage

- (NSInteger)numberOfSectionsInTableView:(UITableView *)table { return 2; }
- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section { return 1; }

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    UITableViewCell *cell = SGDequeueCell(table, @"row");
    SGFillCell(cell, @"A row", nil, nil, nil);
    return cell;
}

@end

@interface HarnessDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation HarnessDelegate {
    UINavigationController *_nav;
    SGModPage *_page;
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    for (NSString *key in @[kCover, kGlass, kLabels]) [NSUserDefaults.standardUserDefaults removeObjectForKey:key];
    SGLiveSetting(kLabels);
    SGModRow *cover = SGWithPreview(SGOptionRow(@"Full screen cover", @"The cover fills the top of the page", kCover), ^(CGRect screen, BOOL on) {
        SGPreviewFill(SGPreviewRect(screen, 0, 0, 1, on ? 0.5 : 0.3), on ? 0.9 : 0.18, 0);
        SGPreviewLines(SGPreviewRect(screen, 0.1, 0.6, 0.8, 0.2), 3, 0.18);
    });
    _page = [[SGModPage alloc] initWithTitle:@"Playlists" intro:nil sections:@[
        SGSection(@"Look", @[cover, SGOptionRow(@"Glass behind the top bar", @"A pane of glass under the title", kGlass),
                             SGShowRow(@"Labels", @"Each tab's name under its icon", kLabels)]),
    ] footer:nil];
    _nav = [[UINavigationController alloc] initWithRootViewController:_page];
    _nav.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = _nav;
    [self.window makeKeyAndVisible];
    after(0.8, ^{ [self checkBar]; });
    return YES;
}

- (UISwitch *)switchFor:(NSString *)title {
    UILabel *label = labelIn(_page.view, title);
    UIView *cell = label;
    while (cell && ![cell isKindOfClass:UITableViewCell.class]) cell = cell.superview;
    __block UISwitch *found = nil;
    eachView(cell, ^(UIView *view) { if (!found && [view isKindOfClass:UISwitch.class]) found = (UISwitch *)view; });
    return found;
}

- (void)flip:(NSString *)title to:(BOOL)on {
    UISwitch *toggle = [self switchFor:title];
    [toggle setOn:on animated:NO];
    [toggle sendActionsForControlEvents:UIControlEventValueChanged];
}

#pragma mark - 1, 2 the restart bar

- (void)checkBar {
    [self flip:@"Full screen cover" to:YES];
    after(0.6, ^{
        UIView *bar = SGRestartBarView();
        UILabel *said = labelIn(bar, @"1 change waits for a restart");
        CGRect frame = bar ? [bar convertRect:bar.bounds toView:self.window] : CGRectNull;
        CGFloat floor = self.window.bounds.size.height - self.window.safeAreaInsets.bottom;
        BOOL one = bar.superview && bar.alpha > 0.9 && said && CGRectContainsRect(self.window.bounds, frame) && CGRectGetMaxY(frame) <= floor;
        [self flip:@"Glass behind the top bar" to:YES];
        after(0.4, ^{
            BOOL two = labelIn(bar, @"2 changes wait for a restart") != nil && SGPendingRestartKeys().count == 2;
            check(one && two, [NSString stringWithFormat:@"restart bar: one change shows it (%@, said \"%@\", bottom %.0f over %.0f), a second counts 2 %d",
                                                         NSStringFromCGRect(frame), said.text, CGRectGetMaxY(frame), floor, two]);
            NSLog(@"[harness] keep the screenshot");
            // Named for the thing: on shows it, and off stores the hide.
            BOOL shownFirst = [self switchFor:@"Labels"].on;
            [self flip:@"Labels" to:NO];
            BOOL hides = SGFlag(kLabels, NO) && ![self switchFor:@"Labels"].on;
            [self flip:@"Labels" to:YES];
            BOOL shows = !SGFlag(kLabels, NO);
            [self flip:@"Labels" to:NO];
            check(shownFirst && hides && shows, [NSString stringWithFormat:@"a thing's own switch: on at first %d, off hides it %d, on shows it %d", shownFirst, hides, shows]);
            [self checkEmpty];
            after(0.4, ^{
                BOOL liveIgnored = SGPendingRestartKeys().count == 2;
                [self flip:@"Glass behind the top bar" to:NO];
                [self flip:@"Full screen cover" to:NO];
                after(0.8, ^{
                    BOOL none = SGPendingRestartKeys().count == 0;
                    UIView *gone = SGRestartBarView();
                    BOOL away = !gone.superview || gone.alpha < 0.05;
                    check(liveIgnored && none && away, [NSString stringWithFormat:@"restart bar: a live setting not counted %d, both switched back leaves %lu, bar gone %d",
                                                                                   liveIgnored, (unsigned long)SGPendingRestartKeys().count, away]);
                    [self checkPreview];
                });
            });
        });
    });
}

// The empty state made at another width than the table's keeps to the middle, whole (26 December: off the right edge).
- (void)checkEmpty {
    CGFloat width = 320;
    UITableView *table = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, width, 600) style:UITableViewStyleInsetGrouped];
    table.tableFooterView = SGVesperEmptyState(@"Nothing played yet", @"Songs count once they have run for 30 seconds, or half of a shorter one.", 440);
    [self.window insertSubview:table atIndex:0];
    [table layoutIfNeeded];
    [table.tableFooterView layoutIfNeeded];
    NSMutableArray<NSString *> *off = [NSMutableArray array];
    eachView(table.tableFooterView, ^(UIView *view) {
        if (view == table.tableFooterView) return;
        CGRect frame = [view convertRect:view.bounds toView:table];
        if (fabs(CGRectGetMidX(frame) - width / 2) > 1 || CGRectGetMinX(frame) < 0 || CGRectGetMaxX(frame) > width) [off addObject:NSStringFromCGRect(frame)];
    });
    check(!off.count && table.tableFooterView.subviews.count == 3, [NSString stringWithFormat:@"empty state: made for 440, shown at %.0f, off the middle: %@", table.tableFooterView.bounds.size.width,
                                                                                      off.count ? [off componentsJoinedByString:@" "] : @"none"]);
    [table removeFromSuperview];

    HarnessPlainPage *page = [[HarnessPlainPage alloc] initWithStyle:UITableViewStyleInsetGrouped];
    page.view.frame = self.window.bounds;
    [self.window insertSubview:page.view atIndex:0];
    [page.view layoutIfNeeded];
    CGRect first = [page.tableView rectForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:0]];
    CGRect second = [page.tableView rectForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:1]];
    CGFloat over = CGRectGetMinY(first), between = CGRectGetMinY(second) - CGRectGetMaxY(first);
    check(fabs(over - SGFirstSectionGap) < 1 && fabs(between - SGSectionGap) < 1,
          [NSString stringWithFormat:@"gaps of a page built by hand: %.0f over its first card, %.0f to the next", over, between]);
    [page.view removeFromSuperview];
}

#pragma mark - 3 the before and after

- (SGPreviewPair *)pair {
    __block SGPreviewPair *found = nil;
    eachView(_page.view, ^(UIView *view) { if (!found && [view isKindOfClass:SGPreviewPair.class]) found = (SGPreviewPair *)view; });
    return found;
}

- (void)checkPreview {
    SGPreviewPair *pair = [self pair];
    UILabel *title = labelIn(_page.view, @"Full screen cover"), *next = labelIn(_page.view, @"Glass behind the top bar");
    CGRect pairFrame = pair ? [pair convertRect:pair.bounds toView:self.window] : CGRectNull;
    CGFloat titleBottom = CGRectGetMaxY([title convertRect:title.bounds toView:self.window]);
    CGFloat nextTop = CGRectGetMinY([next convertRect:next.bounds toView:self.window]);
    BOOL placed = pair && CGRectGetMinY(pairFrame) > titleBottom && CGRectGetMaxY(pairFrame) < nextTop && pairFrame.size.height >= 100;
    BOOL offFirst = pair && !pair.on;
    [self flip:@"Full screen cover" to:YES];
    after(0.5, ^{
        BOOL moved = [self pair].on;
        [self flip:@"Full screen cover" to:NO];
        check(placed && offFirst && moved, [NSString stringWithFormat:@"preview: two screens at %@ between the row (ends %.0f) and the next (starts %.0f), "
                                                                       "ringed Off first %d, On after the switch %d",
                                                                       NSStringFromCGRect(pairFrame), titleBottom, nextTop, offFirst, moved]);
        after(0.5, ^{ [self checkPure]; });
    });
}

#pragma mark - 4, 5, 6

static SGModRow *row(NSString *title, NSString *subtitle) {
    SGModRow *r = [SGModRow new];
    r.title = title;
    r.subtitle = subtitle;
    return r;
}

- (void)checkPure {
    SGModRow *accent = row(@"Accent color", @"The colour of what is on");
    SGModRow *amoled = row(@"AMOLED black", @"Pure black behind every page");
    SGModRow *shortcuts = row(@"Hide shortcuts", @"The grid of eight at the top");
    SGModRow *cafe = row(@"Café mode", nil);
    NSDictionary *cases = @{
        @"colour": @[accent, @YES, @""], @"COLOR": @[accent, @YES, @""], @"dark": @[amoled, @YES, @""],
        @"hide home": @[shortcuts, @YES, @"Home"], @"home hide": @[shortcuts, @YES, @"Home"], @"hide search": @[shortcuts, @NO, @"Home"],
        @"cafe": @[cafe, @YES, @""], @"zebra": @[accent, @NO, @""],
    };
    NSMutableArray *wrong = [NSMutableArray array];
    for (NSString *query in cases) {
        NSArray *c = cases[query];
        if (SGSettingsSearchMatches(query, c[0], c[2]) != [c[1] boolValue]) [wrong addObject:query];
    }
    check(!wrong.count, [NSString stringWithFormat:@"search: %lu queries, wrong: %@", (unsigned long)cases.count,
                                                    wrong.count ? [wrong componentsJoinedByString:@", "] : @"none"]);

    NSString *text = SGReportSettingsText(@{
        @"spotifyglass.redesign.accent": @3, @"spotifyglass.lyrics.source": @"lrclib", @"spotifyglass.tabs": @[@1, @2, @3],
        @"spotifyglass.test.token": @"ghp_secret", @"spotifyglass.soulseek.user": @"me", @"spotifyglass.account.email": @"a@b.c",
        @"spotifyglass.note": [@"" stringByPaddingToLength:120 withString:@"x" startingAtIndex:0], @"com.other.app": @1,
    });
    NSArray *lines = [text componentsSeparatedByString:@"\n"];
    BOOL kept = [lines isEqualToArray:@[@"lyrics.source = \"lrclib\"", @"redesign.accent = 3", @"tabs = (3 items)"]];
    check(kept, [NSString stringWithFormat:@"report settings: %@", [lines componentsJoinedByString:@" | "]]);

    NSCalendar *calendar = NSCalendar.currentCalendar;
    NSDateComponents *parts = [NSDateComponents new];
    parts.year = 2026; parts.month = 12; parts.day = 14;
    NSDictionary<NSNumber *, NSArray *> *expected = @{
        @2: @[@"Late one tonight", @"Still up", @"The small hours"], @6: @[@"Early start", @"Up with the light", @"Morning, quietly"],
        @10: @[@"Good morning", @"Morning listening", @"A fresh start"], @14: @[@"Good afternoon", @"Afternoon set", @"Halfway through the day"],
        @19: @[@"Good evening", @"The evening star is up", @"Evening listening"], @23: @[@"Late evening", @"Night listening", @"Winding down"],
    };
    NSMutableArray *said = [NSMutableArray array];
    BOOL right = YES;
    for (NSNumber *hour in [expected.allKeys sortedArrayUsingSelector:@selector(compare:)]) {
        parts.hour = hour.integerValue;
        NSString *line = SGRHomeGreeting([calendar dateFromComponents:parts]);
        parts.hour = hour.integerValue + (hour.integerValue == 23 ? 0 : 1);
        NSString *later = SGRHomeGreeting([calendar dateFromComponents:parts]);
        right = right && [expected[hour] containsObject:line] && (hour.integerValue == 23 || hour.integerValue == 2 ? YES : [later isEqualToString:line]);
        [said addObject:[NSString stringWithFormat:@"%@h \"%@\"", hour, line]];
    }
    NSMutableSet *days = [NSMutableSet set];
    parts.hour = 20;
    for (NSInteger day = 14; day < 17; day++) {
        parts.day = day;
        [days addObject:SGRHomeGreeting([calendar dateFromComponents:parts])];
    }
    check(right && days.count > 1, [NSString stringWithFormat:@"greeting: %@; three evenings give %lu lines", [said componentsJoinedByString:@", "],
                                                             (unsigned long)days.count]);

    // 7: icons kept, and the page's opening logged.
    UIImage *tile = SGTileImage(@"gearshape"), *spotify = SGSpotifyIcon(@"gearshape");
    BOOL iconsKept = tile && spotify && tile == SGTileImage(@"gearshape") && spotify == SGSpotifyIcon(@"gearshape") && tile != spotify &&
                SGTileImage(@"music.note") != tile;
    NSString *opened = nil;
    for (NSString *line in [SGLogContents() componentsSeparatedByString:@"\n"])
        if ([line containsString:@"settings: Playlists opened in "]) opened = line;
    BOOL logged = [opened containsString:@" rows made in "] && ![opened containsString:@", 0 rows made"];
    check(iconsKept && logged, [NSString stringWithFormat:@"icons kept %d; the page's opening: %@", iconsKept,
                           opened ? [opened substringFromIndex:[opened rangeOfString:@"settings: "].location] : @"not logged"]);
    NSLog(@"[harness] settingskit checks: %lu of %lu right -- %@", (unsigned long)(checks - failures), (unsigned long)checks,
          failures || checks != 10 ? @"FAIL" : @"PASS");
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(HarnessDelegate.class));
    }
}
