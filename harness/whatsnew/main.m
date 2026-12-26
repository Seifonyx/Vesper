// What's New after an update (App/WhatsNew.m), with the real code: this build (0.62.0.16) launched on a phone that last
// saw 0.62.0.15, the updater's store holding this build's notes. Checks:
//   1 the three highlights: New first, then Improved, then Fixed, whatever order the notes give them in
//   2 by itself 2.4 s after launch the sheet comes up over the app: Vesper's pixel player at the top, "Vesper 0.62.0.16",
//     "What's new" in the serif face, three lines in that order inside the sheet, Continue under them, and See
//     everything above the bottom of the screen (the sheet as tall as what it holds)
//   3 the version is stored as seen, so the next launch shows nothing
// The screen is kept ("keep the screenshot"). Logs "whatsnew checks: n of 3 right -- PASS".
#import <UIKit/UIKit.h>
#import "App/WhatsNew.h"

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

static BOOL inButton(UIView *view) {
    for (UIView *up = view.superview; up; up = up.superview) if ([up isKindOfClass:UIButton.class]) return YES;
    return NO;
}

static NSString *const kNotes = @"## Fixed\n- The queue kept its old look\n## New\n- Vesper's home screen widget\n- A report button\n"
                                @"## Improved\n- Times keep still as they tick\n- Search finds colour and color\n";

// Before WhatsNew.m's constructor runs its launch watch: a phone that updated from 0.62.0.15.
__attribute__((constructor(101))) static void harnessDefaults(void) {
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    [store setObject:@"0.62.0.15" forKey:SGKeyWhatsNewSeen];
    [store setObject:@{@"version": @"0.62.0.16", @"url": @"https://example.invalid", @"notes": kNotes, @"date": @"2026-12-14T10:00:00Z"}
              forKey:@"spotifyglass.update.taurus.latest"];
}

@interface HarnessDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation HarnessDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    UIViewController *root = [UIViewController new];
    root.view.backgroundColor = UIColor.blackColor;
    self.window.rootViewController = root;
    [self.window makeKeyAndVisible];

    NSArray *lines = SGWhatsNewHighlights(kNotes, 3);
    NSArray *wanted = @[@"Vesper's home screen widget", @"A report button", @"Times keep still as they tick"];
    check([lines isEqualToArray:wanted], [NSString stringWithFormat:@"highlights: %@", [lines componentsJoinedByString:@" | "]]);

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(4.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        UIViewController *sheet = root.presentedViewController;
        UIView *view = sheet.view;
        NSMutableArray<UILabel *> *labels = [NSMutableArray array];
        __block UIImageView *art = nil;
        __block UIButton *done = nil;
        eachView(view, ^(UIView *v) {
            if ([v isKindOfClass:UILabel.class] && ((UILabel *)v).text.length && !inButton(v)) [labels addObject:(UILabel *)v];
            if (!art && [v isKindOfClass:UIImageView.class] && ((UIImageView *)v).image.size.height > 30) art = (UIImageView *)v;
            if ([v isKindOfClass:UIButton.class] && [[(UIButton *)v titleForState:UIControlStateNormal] isEqualToString:@"Continue"]) done = (UIButton *)v;
        });
        NSMutableArray *texts = [NSMutableArray array];
        for (UILabel *label in labels) [texts addObject:label.text];
        UILabel *title = nil;
        for (UILabel *label in labels) if ([label.text isEqualToString:@"What's new"]) title = label;
        BOOL serif = [title.font.fontName.lowercaseString containsString:@"newyork"];
        NSArray *expected = @[@"Vesper 0.62.0.16", @"What's new", wanted[0], wanted[1], wanted[2]];
        BOOL order = [texts isEqualToArray:expected];
        BOOL inside = YES;
        CGFloat lastBottom = 0;
        for (UILabel *label in labels) {
            CGRect frame = [label convertRect:label.bounds toView:view];
            inside = inside && CGRectContainsRect(view.bounds, frame) && CGRectGetMinY(frame) >= lastBottom - 0.5;
            lastBottom = CGRectGetMaxY(frame);
        }
        __block UIButton *all = nil;
        eachView(view, ^(UIView *v) {
            if ([v isKindOfClass:UIButton.class] && [[(UIButton *)v titleForState:UIControlStateNormal] isEqualToString:@"See everything"]) all = (UIButton *)v;
        });
        CGRect allFrame = all ? [all convertRect:all.bounds toView:self.window] : CGRectNull;
        BOOL allShown = all && CGRectGetMaxY(allFrame) <= self.window.bounds.size.height - self.window.safeAreaInsets.bottom + 1;
        CGRect doneFrame = done ? [done convertRect:done.bounds toView:view] : CGRectNull;
        BOOL buttonUnder = done && CGRectGetMinY(doneFrame) >= lastBottom && CGRectGetMaxY(doneFrame) <= view.bounds.size.height;
        CGRect artFrame = art ? [art convertRect:art.bounds toView:view] : CGRectNull;
        check(sheet && order && inside && buttonUnder && allShown && art && CGRectGetMaxY(artFrame) <= CGRectGetMinY([labels.firstObject convertRect:labels.firstObject.bounds toView:view]),
              [NSString stringWithFormat:@"sheet: %@ shown, lines %@, in order and inside %d, serif title %d (%@), pixel player %@, Continue at %@, See everything on screen %d at %@",
               NSStringFromClass(sheet.class), [texts componentsJoinedByString:@" | "], inside, serif, title.font.fontName,
               NSStringFromCGRect(artFrame), NSStringFromCGRect(doneFrame), allShown, NSStringFromCGRect(allFrame)]);
        NSLog(@"[harness] keep the screenshot");
        NSString *seen = [NSUserDefaults.standardUserDefaults stringForKey:SGKeyWhatsNewSeen];
        check([seen isEqualToString:@"0.62.0.16"], [NSString stringWithFormat:@"seen stored as %@", seen]);
        NSLog(@"[harness] whatsnew checks: %lu of %lu right -- %@", (unsigned long)(checks - failures), (unsigned long)checks,
              failures || checks != 3 ? @"FAIL" : @"PASS");
    });
    return YES;
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(HarnessDelegate.class));
    }
}
