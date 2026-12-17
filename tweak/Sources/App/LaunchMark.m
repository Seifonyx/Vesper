// Vesper's launch moment (13 December 2026: the owner asked for the mark fading in on black as the app opens). The
// app's first key window (see below) gets a black cover with Vesper's mark in its middle, drawing itself; the cover is
// kept on top while Spotify puts its first screen together under it, and goes once Spotify's own launch screen (its
// green logo) has gone, never sooner than SGLaunchMarkHold and never later than SGLaunchMarkLongest. It never takes a
// touch and is only at launch, not when the app comes back from the background. With Reduce Motion the mark stands
// whole and the cover simply fades. Spotify's launch screen itself loses its logo too (17 Dec 2026: the owner asked
// for Spotify's launch icon gone completely), so it is black wherever it shows. Either look: it is Vesper's, not a
// screen's.
#import <objc/runtime.h>
#import <limits.h>
#import <stdlib.h>
#import "Core/SGCore.h"
#import "Settings/SGVesperArt.h"
#import "LaunchMark.h"

const NSTimeInterval SGLaunchMarkHold = 0.7, SGLaunchMarkFade = 0.32, SGLaunchMarkLongest = 4;
// The mark draws itself in this long, quicker than its waiting sign's second, then stands whole for the rest of the hold.
static const CFTimeInterval kDraw = 0.45;
// One drawn step a frame at 120 Hz.
static const NSUInteger kDrawSteps = 54;

#pragma mark - Spotify's launch screen

// Spotify's own launch screen, the green logo on black, is ContainerUI_RootUIInternalImpl.LaunchViewController (in the
// binary, 9.1.78: _TtC30ContainerUI_RootUIInternalImpl20LaunchViewController, in the same module as MainWindow). It
// stays up until Spotify's Home is ready, longer than a fixed hold: with the fade timed alone (0.62.0.20), the mark went
// and Spotify's logo showed under it before Home (the owner's recording, 17 Dec 2026).
static Class launchScreenClass(void) {
    static Class cls;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ cls = NSClassFromString(@"_TtC30ContainerUI_RootUIInternalImpl20LaunchViewController"); });
    return cls;
}

// Whether the view is in a window and seen: neither it nor a view it sits in hidden or (by its model) clear. Spotify
// fading its launch screen out sets the model alpha at the start of the fade, so that counts as going.
static BOOL seen(UIView *view) {
    if (!view.window) return NO;
    for (UIView *each = view; each; each = each.superview) {
        if (each.hidden || each.alpha < 0.01) return NO;
    }
    return YES;
}

static UIViewController *launchScreenUnder(UIViewController *controller, NSUInteger depth) {
    if (!controller || depth > 12) return nil;
    Class cls = launchScreenClass();
    if ([controller isKindOfClass:cls] && seen(controller.viewIfLoaded)) return controller;
    for (UIViewController *child in controller.childViewControllers) {
        UIViewController *found = launchScreenUnder(child, depth + 1);
        if (found) return found;
    }
    return launchScreenUnder(controller.presentedViewController, depth + 1);
}

// Spotify's launch screen while it shows in any of the scene's windows, else nil.
static UIViewController *launchScreenShowing(UIWindow *window) {
    if (!launchScreenClass() || !window) return nil;
    NSArray<UIWindow *> *windows = window.windowScene ? window.windowScene.windows : @[window];
    for (UIWindow *each in windows) {
        UIViewController *found = launchScreenUnder(each.rootViewController, 0);
        if (found) return found;
    }
    return nil;
}

// Spotify's logo off its launch screen: its pictures and words (the launch storyboard it draws holds a UIImageView and
// a UILabel), and a Lottie animation if a later Spotify has one, made clear, so the screen is plain black. Only the
// launch screen's own views: a view belonging to another controller (Spotify's first screen, should it come inside)
// is left alone, with all in it. Alpha, not hidden, as everywhere in Spotify's views.
static BOOL logoPart(UIView *view) {
    if ([view isKindOfClass:UIImageView.class] || [view isKindOfClass:UILabel.class]) return YES;
    NSString *name = NSStringFromClass(view.class);
    return [name rangeOfString:@"Lottie"].location != NSNotFound || [name rangeOfString:@"AnimationView"].location != NSNotFound;
}

static void clearIn(UIView *view, UIViewController *launch, NSUInteger depth, NSMutableArray<NSString *> *cleared) {
    if (depth > 6) return;
    for (UIView *sub in view.subviews) {
        if ([sub.nextResponder isKindOfClass:UIViewController.class] && sub.nextResponder != launch) continue;
        if (logoPart(sub)) {
            if (sub.alpha > 0) {
                sub.alpha = 0;
                [cleared addObject:NSStringFromClass(sub.class)];
            }
            continue;
        }
        clearIn(sub, launch, depth + 1, cleared);
    }
}

static void clearLogo(UIViewController *launch) {
    UIView *view = launch.viewIfLoaded;
    if (!view) return;
    NSMutableArray<NSString *> *cleared = [NSMutableArray array];
    clearIn(view, launch, 0, cleared);
    static NSUInteger told;
    if (cleared.count && told++ < 3) SGLog(@"identity: Spotify's launch logo cleared (%@)", [cleared componentsJoinedByString:@", "]);
}

// Each time Spotify's launch screen lays itself out, its logo is cleared: before it is ever drawn.
static void hookLaunchScreen(void) {
    static BOOL hooked;
    Class cls = launchScreenClass();
    if (hooked || !cls) return;
    hooked = YES;
    SEL sel = @selector(viewDidLayoutSubviews);
    Method method = class_getInstanceMethod(cls, sel);
    if (!method) return;
    void (*before)(id, SEL) = (void (*)(id, SEL))method_getImplementation(method);
    IMP after = imp_implementationWithBlock(^(UIViewController *launch) {
        before(launch, sel);
        clearLogo(launch);
    });
    // Its own method replaced, or, when it has only UIViewController's, one of its own added that calls that first.
    if (!class_addMethod(cls, sel, after, method_getTypeEncoding(method))) method_setImplementation(method, after);
    SGLog(@"identity: Spotify's launch screen will show without its logo");
}

static NSString *placeOf(UIViewController *controller) {
    NSMutableArray<NSString *> *chain = [NSMutableArray array];
    for (UIViewController *each = controller.parentViewController; each && chain.count < 4; each = each.parentViewController) {
        [chain addObject:NSStringFromClass(each.class)];
    }
    if (controller.presentingViewController) [chain addObject:[@"presented by " stringByAppendingString:NSStringFromClass(controller.presentingViewController.class)]];
    return chain.count ? [chain componentsJoinedByString:@" < "] : @"the window's root";
}

#pragma mark - the cover

@interface SGLaunchCover : UIView
@property (nonatomic, weak) SGVesperMarkView *mark;
@property (nonatomic) CFTimeInterval start;
@property (nonatomic) BOOL began, leaving, sawLaunchScreen;
@property (nonatomic, strong) CADisplayLink *keep;
@end

@implementation SGLaunchCover
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    return nil;
}

// Spotify adds its first screen above anything already in the window, so the cover comes back to the top each frame
// until it goes. The drawing and the fade are Core Animation's, run by the render server: Spotify's launch keeps the
// main thread busy for most of a second, and drawn from here, frame by frame, the mark stood still and then jumped
// whole (the owner's recording, 16 Dec 2026, 0.62.0.19: "not really smooth"). Here, each frame the main thread is
// free, the cover only stays on top and looks whether Spotify's launch screen has gone.
- (void)tick:(CADisplayLink *)link {
    if (!self.superview) {
        [link invalidate];
        return;
    }
    if (self.superview.subviews.lastObject != self) [self.superview bringSubviewToFront:self];
    if (self.leaving) return;
    UIViewController *showing = launchScreenShowing(self.window);
    if (showing) clearLogo(showing);
    if (!self.began) return;
    CFTimeInterval up = CACurrentMediaTime() - self.start;
    if (up < SGLaunchMarkHold) return;
    UIViewController *launch = showing;
    if (launch && up < SGLaunchMarkLongest) return;
    if (launch) [self leave:[NSString stringWithFormat:@"Spotify's launch screen still up after %.1f s, going anyway", up]];
    else if (self.sawLaunchScreen) [self leave:[NSString stringWithFormat:@"Spotify's launch screen gone, %.2f s after the mark came", up]];
    else [self leave:[NSString stringWithFormat:@"no launch screen of Spotify's seen, after %.2f s", up]];
}

// Draws the mark, now that the app is in front.
- (void)begin {
    if (self.began) return;
    self.began = YES;
    self.start = CACurrentMediaTime();
    SGVesperMarkView *mark = self.mark;
    BOOL still = UIAccessibilityIsReduceMotionEnabled();
    UIViewController *launch = launchScreenShowing(self.window);
    self.sawLaunchScreen = launch != nil;
    SGLog(@"identity: launch mark over %@ (%.0fx%.0f), %@; Spotify's launch screen %@", NSStringFromClass(self.window.class),
          self.bounds.size.width, self.bounds.size.height, still ? @"whole (Reduce Motion)" : @"drawing itself",
          launch ? [@"up, in " stringByAppendingString:placeOf(launch)]
                 : (launchScreenClass() ? @"not up" : @"class not in this Spotify"));
    mark.progress = 1;
    if (still) return;
    // Stamp by stamp, eased: one step a frame, each the mark as far as it has got by the step's end. Discrete steps
    // take one more time than values: step i shows from times[i] to times[i + 1].
    NSMutableArray *paths = [NSMutableArray arrayWithCapacity:kDrawSteps];
    NSMutableArray<NSNumber *> *times = [NSMutableArray arrayWithCapacity:kDrawSteps + 1];
    for (NSUInteger i = 0; i < kDrawSteps; i++) {
        double t = (double)(i + 1) / kDrawSteps;
        CGPathRef path = SGVesperMarkCreatePath(mark.bounds, 1 - pow(1 - t, 3));
        [paths addObject:(__bridge id)path];
        CGPathRelease(path);
        [times addObject:@((double)i / kDrawSteps)];
    }
    [times addObject:@1];
    CAKeyframeAnimation *draw = [CAKeyframeAnimation animationWithKeyPath:@"path"];
    draw.values = paths;
    draw.keyTimes = times;
    draw.calculationMode = kCAAnimationDiscrete;
    draw.duration = kDraw;
    draw.beginTime = self.start;
    draw.fillMode = kCAFillModeBackwards;
    [mark.layer addAnimation:draw forKey:@"vesper.launch.draw"];
}

// The fade, on the render server from the moment it is set.
- (void)leave:(NSString *)why {
    if (self.leaving) return;
    self.leaving = YES;
    SGLog(@"identity: launch mark goes, %@", why);
    CFTimeInterval now = CACurrentMediaTime();
    CABasicAnimation *fade = [CABasicAnimation animationWithKeyPath:@"opacity"];
    fade.fromValue = @1;
    fade.toValue = @0;
    fade.beginTime = now;
    fade.duration = SGLaunchMarkFade;
    fade.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
    fade.fillMode = kCAFillModeForwards;
    fade.removedOnCompletion = NO;
    [self.layer addAnimation:fade forKey:@"vesper.launch.fade"];
    if (!UIAccessibilityIsReduceMotionEnabled()) {
        CABasicAnimation *grow = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
        grow.fromValue = @1;
        grow.toValue = @1.06;
        grow.beginTime = now;
        grow.duration = SGLaunchMarkFade;
        grow.timingFunction = fade.timingFunction;
        grow.fillMode = kCAFillModeForwards;
        grow.removedOnCompletion = NO;
        [self.mark.layer addAnimation:grow forKey:@"vesper.launch.grow"];
    }
    __weak SGLaunchCover *weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(SGLaunchMarkFade * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [weakSelf remove];
    });
}

- (void)remove {
    [self.keep invalidate];
    self.keep = nil;
    [self removeFromSuperview];
}
@end

static __weak SGLaunchCover *sg_cover;

// The cover counts only while it is in a window: one taken away is done with, whoever still holds it.
static SGLaunchCover *coverUp(void) {
    SGLaunchCover *cover = sg_cover;
    return cover.superview ? cover : nil;
}

UIView *SGLaunchMarkCover(void) {
    return coverUp();
}

// The black cover over window, the mark in its middle not drawn yet: up as soon as the app's window is, so nothing of
// Spotify's launch screen shows before the mark (it did for a frame, the recording of 17 Dec 2026).
static SGLaunchCover *coverWindow(UIWindow *window) {
    if (!window || coverUp()) return nil;
    SGLaunchCover *cover = [[SGLaunchCover alloc] initWithFrame:window.bounds];
    cover.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    cover.backgroundColor = UIColor.blackColor;
    cover.accessibilityIdentifier = @"vesper.launch";
    cover.isAccessibilityElement = NO;
    SGVesperMarkView *mark = [SGVesperMarkView new];
    mark.tintColor = UIColor.whiteColor;
    mark.isAccessibilityElement = NO;
    mark.progress = 0;
    CGFloat width = MIN(112, window.bounds.size.width * 0.3), height = width / SGVesperMarkAspect();
    mark.frame = CGRectMake(round((window.bounds.size.width - width) / 2), round((window.bounds.size.height - height) / 2), width, height);
    mark.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin |
                            UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    [cover addSubview:mark];
    cover.mark = mark;
    [window addSubview:cover];
    sg_cover = cover;
    cover.keep = [CADisplayLink displayLinkWithTarget:cover selector:@selector(tick:)];
    [cover.keep addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    return cover;
}

UIView *SGShowLaunchMark(UIWindow *window) {
    SGLaunchCover *cover = coverWindow(window);
    [cover begin];
    return cover;
}

#pragma mark - which window, and when

// The mark goes over Spotify's own first window. In LiveContainer that is not the first window to become key:
// LiveContainer's own window is key while it hands over, and run from inside the app (Frameworks/spotifyglass.dylib,
// not the Tweaks folder) Vesper starts early enough to see it. Taking the first key window then put the cover nowhere
// it could be seen, and the mark never showed (16 Dec 2026, 0.62.0.17: Spotify's green logo instead). So a window is
// taken only when it, or its root controller, comes from inside the app's bundle; and the key window is also looked
// for every few frames, in case Spotify's became key before this started listening. LiveContainer also makes
// Spotify's window key while the app still reads as in the background (0.62.0.18 skipped it then, the same 16 Dec): a
// window found in the background is covered in black at once and gets the mark drawn once the app is in front, still
// within the first seconds. Spotify woken in the background by the system and opened later is past them: its cover
// is taken away unseen, and it gets no mark.
static const NSTimeInterval kLookFor = 6;     // after this long from launch, the mark would land on a screen in use
static const NSTimeInterval kLookEvery = 0.05;

static id sg_launchObserver;
static CFTimeInterval sg_loadedAt;
static BOOL sg_settled;
static BOOL sg_waitedInBackground;   // the app's window was found while the app was still in the background

static NSString *appPath(void) {
    static NSString *path;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSString *bundle = NSBundle.mainBundle.bundlePath;
        char resolved[PATH_MAX];
        if (bundle && realpath(bundle.fileSystemRepresentation, resolved)) bundle = @(resolved);
        path = bundle ? [bundle stringByAppendingString:@"/"] : nil;
    });
    return path;
}

// Whether the class, or one it inherits from, was loaded from inside the app (Spotify.app and its frameworks), and not
// from UIKit or from LiveContainer.
static BOOL fromTheApp(Class cls) {
    NSString *app = appPath();
    if (!app) return NO;
    for (Class each = cls; each; each = class_getSuperclass(each)) {
        const char *image = class_getImageName(each);
        if (!image) continue;
        char resolved[PATH_MAX];
        NSString *path = realpath(image, resolved) ? @(resolved) : @(image);
        if ([path hasPrefix:app]) return YES;
    }
    return NO;
}

static BOOL appsWindow(UIWindow *window) {
    return fromTheApp(window.class) || (window.rootViewController && fromTheApp(window.rootViewController.class));
}

static BOOL inBackground(UIWindow *window) {
    UIApplicationState app = UIApplication.sharedApplication.applicationState;
    UISceneActivationState scene = window.windowScene ? window.windowScene.activationState : UISceneActivationStateUnattached;
    return app == UIApplicationStateBackground &&
        (scene == UISceneActivationStateBackground || scene == UISceneActivationStateUnattached);
}

BOOL (*SGLaunchMarkInBackground)(UIWindow *window) = inBackground;

static void settle(void) {
    sg_settled = YES;
    if (sg_launchObserver) [NSNotificationCenter.defaultCenter removeObserver:sg_launchObserver];
    sg_launchObserver = nil;
}

static void consider(UIWindow *window, NSString *how) {
    if (sg_settled || ![window isKindOfClass:UIWindow.class]) return;
    if (!appsWindow(window)) {
        static NSMutableSet<NSString *> *passed;
        if (!passed) passed = [NSMutableSet set];
        NSString *name = [NSString stringWithFormat:@"%@/%@", NSStringFromClass(window.class),
                          window.rootViewController ? NSStringFromClass(window.rootViewController.class) : @"none"];
        if (![passed containsObject:name]) {
            [passed addObject:name];
            SGLog(@"identity: launch mark waits, the key window %@ is not the app's", name);
        }
        return;
    }
    if (SGLaunchMarkInBackground(window)) {
        if (!sg_waitedInBackground) {
            sg_waitedInBackground = YES;
            coverWindow(window);
            SGLog(@"identity: launch mark covers %@ and waits, it is key while the app is in the background (app state %ld, scene %ld)",
                  NSStringFromClass(window.class), (long)UIApplication.sharedApplication.applicationState,
                  (long)(window.windowScene ? window.windowScene.activationState : UISceneActivationStateUnattached));
        }
        return;
    }
    settle();
    SGLog(@"identity: launch mark finds %@ (%@, %.2f s after load)", NSStringFromClass(window.class), how,
          CACurrentMediaTime() - sg_loadedAt);
    if (coverUp()) [coverUp() begin];
    else SGShowLaunchMark(window);
}

static void look(void) {
    if (sg_settled) return;
    if (CACurrentMediaTime() - sg_loadedAt > kLookFor) {
        settle();
        if (coverUp() && !coverUp().began) [coverUp() remove];
        SGLog(sg_waitedInBackground ? @"identity: the app stayed in the background for %.0f s after launch, no launch mark"
                                    : @"identity: no window of the app's became key within %.0f s of launch, no launch mark", kLookFor);
        return;
    }
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            if (window.isKeyWindow) consider(window, @"key when looked for");
        }
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kLookEvery * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ look(); });
}

__attribute__((constructor)) static void launchMark(void) {
    sg_loadedAt = CACurrentMediaTime();
    hookLaunchScreen();
    sg_launchObserver = [NSNotificationCenter.defaultCenter addObserverForName:UIWindowDidBecomeKeyNotification object:nil
                                                                         queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
        consider(note.object, @"became key");
    }];
    dispatch_async(dispatch_get_main_queue(), ^{
        hookLaunchScreen();   // in case Spotify's classes were not to be had yet
        look();
    });
}
