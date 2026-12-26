// The page tour: Vesper's settings, every page photographed, in one look (the scenario: native or redesign).
//
// main() stores the look and the "already seen" marks of the tour and What's New, then loads Vesper (Frameworks/
// spotifyglass.dylib, the whole tweak built for the simulator) the way the injector does before Spotify's main. The app
// then opens Vesper's settings with SGOpenModSettings and walks them: each page is photographed screen by screen as it
// scrolls (up to four screens, side by side in one picture), and each row that opens a page opens it, three levels down.
// The main page must be the nine places, in order, and no page may name two rows the same; pages that do are listed.
// Pages/<look>-<n>.png and pages/index.txt (each picture's path through the settings and its rows) are in the app's
// Documents; test.sh keeps them on harness-shots when the log says "keep the pages".
//
// Nothing is switched or pressed but rows that open pages. A row whose page cannot be made is noted and passed over.
#import <UIKit/UIKit.h>
#import <dlfcn.h>
#import <objc/runtime.h>

static NSString *sg_look;
static NSString *sg_folder;
static NSMutableArray<NSString *> *sg_index;
static NSUInteger sg_pictures, sg_failures, sg_twice;
static const NSUInteger kMostPages = 220, kMostScreens = 4, kDeepest = 3;

static void after(double seconds, dispatch_block_t block) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(seconds * NSEC_PER_SEC)), dispatch_get_main_queue(), block);
}

static UIScrollView *mainScroll(UIView *root) {
    __block UIScrollView *best = nil;
    __block CGFloat area = 0;
    NSMutableArray<UIView *> *queue = [NSMutableArray arrayWithObject:root];
    while (queue.count) {
        UIView *view = queue.firstObject;
        [queue removeObjectAtIndex:0];
        // A list that scrolls, by what the window shows of it: UITableView's own wrapper inside it is a scroll view as
        // tall as all its rows that never scrolls, and was taken for the page's (the sixth tour: one screen of each
        // long page).
        if ([view isKindOfClass:UIScrollView.class] && ((UIScrollView *)view).scrollEnabled && !view.hidden && view.alpha > 0.01 &&
            ![view isKindOfClass:UITextView.class] && ![NSStringFromClass(view.class) hasSuffix:@"WrapperView"] && view.window) {
            CGRect shown = CGRectIntersection([view convertRect:view.bounds toView:nil], view.window.bounds);
            CGFloat a = CGRectIsNull(shown) ? 0 : shown.size.width * shown.size.height;
            if (a > area) { area = a; best = (UIScrollView *)view; }
        }
        [queue addObjectsFromArray:view.subviews];
    }
    return best;
}

static NSArray<NSString *> *rowTitles(id page) {
    NSMutableArray *titles = [NSMutableArray array];
    if (![page respondsToSelector:NSSelectorFromString(@"sections")]) return titles;
    for (id section in [page valueForKey:@"sections"]) {
        NSString *heading = [section valueForKey:@"title"];
        if ([heading isKindOfClass:NSString.class] && heading.length) [titles addObject:[NSString stringWithFormat:@"[%@]", heading]];
        for (id row in [section valueForKey:@"rows"]) {
            NSString *title = [row valueForKey:@"title"];
            if ([title isKindOfClass:NSString.class]) [titles addObject:title];
        }
    }
    return titles;
}

// The window, screen by screen down the page's list, side by side in one picture. The list is measured again at each
// step (its rows are sized as they come on screen), and the chain of steps holds itself until it ends (the fourth tour
// stopped: each next step was held weakly, and gone by the time it was due).
static void flushIndex(void) {
    [[sg_index componentsJoinedByString:@"\n"] writeToFile:[sg_folder stringByAppendingPathComponent:@"index.txt"] atomically:YES
                                                  encoding:NSUTF8StringEncoding error:nil];
}

static void photograph(UIViewController *page, NSString *path, void (^done)(void)) {
    UIWindow *window = page.view.window;
    UIScrollView *scroll = mainScroll(page.view);
    NSMutableArray<UIImage *> *screens = [NSMutableArray array];
    __block void (^shoot)(void) = nil;
    shoot = ^{
        if (!window) {
            shoot = nil;
            done();
            return;
        }
        [window layoutIfNeeded];
        UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
        format.scale = 1;
        UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithBounds:window.bounds format:format];
        [screens addObject:[renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
            [window drawViewHierarchyInRect:window.bounds afterScreenUpdates:YES];
        }]];
        if (scroll && screens.count < kMostScreens) {
            [scroll layoutIfNeeded];
            UIEdgeInsets inset = scroll.adjustedContentInset;
            CGFloat top = -inset.top;
            // The part of the list the window shows: a list taller than the window (one laid out at its rows' height
            // inside another) is scrolled by what the window shows of it.
            CGRect shown = CGRectIntersection([scroll convertRect:scroll.bounds toView:window], window.bounds);
            CGFloat viewport = MIN(scroll.bounds.size.height, shown.size.height) - inset.top - inset.bottom;
            CGFloat bottom = MAX(top, scroll.contentSize.height + inset.bottom - scroll.bounds.size.height);
            CGFloat next = MIN(scroll.contentOffset.y + MAX(viewport * 0.9, 200), bottom);
            if (screens.count == 1)
                NSLog(@"[harness] measured %@: %@ %.0fx%.0f, shown %.0f, content %.0f, insets %.0f/%.0f, offset %.0f, next %.0f, bottom %.0f, scrolls %d",
                      NSStringFromClass(page.class), NSStringFromClass(scroll.class), scroll.bounds.size.width, scroll.bounds.size.height,
                      shown.size.height, scroll.contentSize.height, inset.top, inset.bottom, scroll.contentOffset.y, next, bottom, scroll.scrollEnabled);
            if (viewport > 100 && next > scroll.contentOffset.y + 40) {
                [scroll setContentOffset:CGPointMake(scroll.contentOffset.x, next) animated:NO];
                after(0.45, shoot);
                return;
            }
        }
        CGSize one = window.bounds.size;
        UIGraphicsImageRendererFormat *sheet = [UIGraphicsImageRendererFormat preferredFormat];
        sheet.scale = 1;
        CGFloat gap = 12, width = screens.count * one.width + (screens.count - 1) * gap;
        UIGraphicsImageRenderer *strip = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(width, one.height) format:sheet];
        UIImage *picture = [strip imageWithActions:^(UIGraphicsImageRendererContext *context) {
            [[UIColor colorWithWhite:0.35 alpha:1] setFill];
            UIRectFill(CGRectMake(0, 0, width, one.height));
            for (NSUInteger i = 0; i < screens.count; i++) [screens[i] drawAtPoint:CGPointMake(i * (one.width + gap), 0)];
        }];
        sg_pictures++;
        NSMutableSet *seen = [NSMutableSet set];
        for (NSString *title in rowTitles(page)) {
            if ([title hasPrefix:@"["] || !title.length) continue;
            if ([seen containsObject:title]) {
                sg_twice++;
                NSLog(@"[harness] two rows named \"%@\" on %@", title, path);
            }
            [seen addObject:title];
        }
        NSString *name = [NSString stringWithFormat:@"%@-%03lu.png", sg_look, (unsigned long)sg_pictures];
        [UIImagePNGRepresentation(picture) writeToFile:[sg_folder stringByAppendingPathComponent:name] atomically:YES];
        [sg_index addObject:[NSString stringWithFormat:@"%@\t%@\t%lu screen(s)\t%@\t%@", name, path, (unsigned long)screens.count,
                             NSStringFromClass(page.class), [rowTitles(page) componentsJoinedByString:@" | "]]];
        flushIndex();
        NSLog(@"[harness] page %lu: %@ (%lu screen(s), %@)", (unsigned long)sg_pictures, path, (unsigned long)screens.count, NSStringFromClass(page.class));
        if (scroll) [scroll setContentOffset:CGPointMake(scroll.contentOffset.x, -scroll.adjustedContentInset.top) animated:NO];
        shoot = nil;
        done();
    };
    if (scroll) [scroll setContentOffset:CGPointMake(scroll.contentOffset.x, -scroll.adjustedContentInset.top) animated:NO];
    after(0.3, shoot);
}

static void visit(UINavigationController *nav, UIViewController *page, NSString *path, NSUInteger depth, void (^done)(void));

// The rows of `page` that open a page, one after another: opened, toured, closed.
static void visitRows(UINavigationController *nav, UIViewController *page, NSString *path, NSUInteger depth, void (^done)(void)) {
    NSMutableArray<NSArray *> *rows = [NSMutableArray array];   // [title, row]
    if (depth < kDeepest && [page respondsToSelector:NSSelectorFromString(@"sections")]) {
        for (id section in [page valueForKey:@"sections"]) {
            for (id row in [section valueForKey:@"rows"]) {
                id opens = [row valueForKey:@"page"];
                BOOL (^visible)(void) = [row valueForKey:@"visible"];
                if (!opens || (visible && !visible())) continue;
                NSString *title = [row valueForKey:@"title"];
                [rows addObject:@[[title isKindOfClass:NSString.class] ? title : @"?", row]];
            }
        }
    }
    __block NSUInteger next = 0;
    __block void (^one)(void) = nil;
    one = ^{
        if (next >= rows.count || sg_pictures >= kMostPages) {
            one = nil;
            done();
            return;
        }
        NSArray *item = rows[next++];
        NSString *childPath = [NSString stringWithFormat:@"%@ > %@", path, item[0]];
        UIViewController *child = nil;
        @try {
            UIViewController *(^make)(void) = [item[1] valueForKey:@"page"];
            child = make();
        } @catch (NSException *exception) {
            sg_failures++;
            [sg_index addObject:[NSString stringWithFormat:@"-\t%@\tnot made: %@", childPath, exception.reason]];
            NSLog(@"[harness] %@ could not be made: %@", childPath, exception.reason);
        }
        if (![child isKindOfClass:UIViewController.class] || [child isKindOfClass:UINavigationController.class] ||
            [child isKindOfClass:UIAlertController.class] || child.parentViewController || child.presentingViewController) {
            if (child) [sg_index addObject:[NSString stringWithFormat:@"-\t%@\tpassed over (%@)", childPath, NSStringFromClass(child.class)]];
            after(0.05, one);
            return;
        }
        @try {
            [nav pushViewController:child animated:NO];
        } @catch (NSException *exception) {
            sg_failures++;
            NSLog(@"[harness] %@ could not be opened: %@", childPath, exception.reason);
            after(0.05, one);
            return;
        }
        after(1.1, ^{
            visit(nav, child, childPath, depth + 1, ^{
                // Anything the page put over itself goes with it.
                if (nav.presentedViewController) [nav dismissViewControllerAnimated:NO completion:nil];
                [nav popToViewController:page animated:NO];
                after(0.35, one);
            });
        });
    };
    after(0.01, one);
}

static void visit(UINavigationController *nav, UIViewController *page, NSString *path, NSUInteger depth, void (^done)(void)) {
    if (nav.presentedViewController) [nav dismissViewControllerAnimated:NO completion:nil];
    photograph(page, path, ^{ visitRows(nav, page, path, depth, done); });
}

// Spotify's page protocol, which Vesper's pages take so Spotify's stack pushes them; without it they are presented as a
// sheet (Settings/SGPage.m). Made here so the tour sees them as on the phone, full screen on the stack.
@protocol SPTPageController <NSObject>
@end

@interface HarnessDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) UINavigationController *nav;
@end

@implementation HarnessDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    UIViewController *host = [UIViewController new];
    host.view.backgroundColor = UIColor.blackColor;
    self.nav = [[UINavigationController alloc] initWithRootViewController:host];
    self.window.rootViewController = self.nav;
    self.window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    [self.window makeKeyAndVisible];
    NSString *documents = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    sg_folder = [documents stringByAppendingPathComponent:@"pages"];
    [NSFileManager.defaultManager removeItemAtPath:sg_folder error:nil];
    [NSFileManager.defaultManager createDirectoryAtPath:sg_folder withIntermediateDirectories:YES attributes:nil error:nil];
    sg_index = [NSMutableArray array];
    NSLog(@"[harness] keep the pages (%@)", sg_look);
    after(2.5, ^{ [self open:host]; });
    return YES;
}

- (void)open:(UIViewController *)host {
    void (*openSettings)(UIView *) = (void (*)(UIView *))dlsym(RTLD_DEFAULT, "SGOpenModSettings");
    if (!openSettings) {
        NSLog(@"[harness] pages: SGOpenModSettings not found (%s) -- FAIL", dlerror() ?: "");
        return;
    }
    // Anything Vesper put over the app at launch goes first.
    if (self.nav.presentedViewController) [self.nav dismissViewControllerAnimated:NO completion:nil];
    openSettings(host.view);
    after(1.5, ^{
        UINavigationController *nav = self.nav;
        UIViewController *root = nav.topViewController;
        if (root == host && [self.nav.presentedViewController isKindOfClass:UINavigationController.class]) {
            nav = (UINavigationController *)self.nav.presentedViewController;
            root = nav.viewControllers.firstObject;
        }
        if (!root || root == host) {
            NSLog(@"[harness] pages: Vesper's settings did not open (top %@, presented %@) -- FAIL", nav.topViewController,
                  self.nav.presentedViewController);
            return;
        }
        NSLog(@"[harness] pages: Vesper's settings open (%@), the tour starts", NSStringFromClass(root.class));
        NSArray *places = @[@"Sound", @"Player", @"Lyrics", @"Screens", @"Lock Screen", @"Your music", @"Listen together", @"Privacy & ads", @"About Vesper"];
        NSMutableArray *found = [NSMutableArray array];
        for (NSString *title in rowTitles(root)) if ([places containsObject:title]) [found addObject:title];
        NSLog(@"[harness] pages: the nine places in order: %@ (%@)", [found componentsJoinedByString:@", "], [found isEqualToArray:places] ? @"right" : @"WRONG");
        BOOL nine = [found isEqualToArray:places];   // test.sh ends the app at the first PASS or FAIL, so only the end says it
        NSDate *from = NSDate.date;
        visit(nav, root, @"Vesper", 0, ^{
            flushIndex();
            NSLog(@"[harness] pages: %lu page(s) photographed in %.0f s, %lu could not be made, %lu row name(s) twice on a page -- %@", (unsigned long)sg_pictures,
                  -from.timeIntervalSinceNow, (unsigned long)sg_failures, (unsigned long)sg_twice, sg_pictures >= 10 && nine ? @"PASS" : @"FAIL");
        });
    });
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        NSString *scenario = NSProcessInfo.processInfo.environment[@"HARNESS_SCENARIO"];
        sg_look = [scenario isEqualToString:@"native"] ? @"native" : @"redesign";
        NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
        [store setBool:[sg_look isEqualToString:@"redesign"] forKey:@"spotifyglass.redesign"];
        [store setBool:YES forKey:@"spotifyglass.onboarding.seen"];
        [store setObject:@PAGES_VERSION forKey:@"spotifyglass.whatsNew.seen"];
        [store synchronize];
        (void)@protocol(SPTPageController);
        NSString *dylib = [NSBundle.mainBundle.privateFrameworksPath stringByAppendingPathComponent:@"spotifyglass.dylib"];
        NSDate *from = NSDate.date;
        void *handle = dlopen(dylib.fileSystemRepresentation, RTLD_NOW | RTLD_GLOBAL);
        NSLog(@"[harness] pages: Vesper %s in %.0f ms%s%s", handle ? "loaded" : "NOT loaded", -from.timeIntervalSinceNow * 1000,
              handle ? "" : ": ", handle ? "" : (dlerror() ?: ""));
        if (!handle) NSLog(@"[harness] pages: nothing to tour -- FAIL");
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(HarnessDelegate.class));
    }
}
