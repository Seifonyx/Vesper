// Vesper's launch moment (13 December 2026: the owner asked for the mark fading in on black as the app opens). The
// app's first key window (see below) gets a black cover with Vesper's mark in its middle, drawing itself; the cover is
// kept on top while Spotify puts its first screen together under it, then fades away, under a second in all. It never
// takes a touch (Spotify's first screen is usable the moment the cover starts to go) and is skipped when the app comes
// back from the background, only at launch. With Reduce Motion the mark stands whole and the cover simply fades.
// Either look: it is Vesper's, not a screen's.
#import <objc/runtime.h>
#import <limits.h>
#import <stdlib.h>
#import "Core/SGCore.h"
#import "Settings/SGVesperArt.h"
#import "LaunchMark.h"

const NSTimeInterval SGLaunchMarkHold = 0.7, SGLaunchMarkFade = 0.32;
// The mark draws itself in this long, quicker than its waiting sign's second, then stands whole for the rest of the hold.
static const CFTimeInterval kDraw = 0.45;
// One drawn step a frame at 120 Hz.
static const NSUInteger kDrawSteps = 54;

@interface SGLaunchCover : UIView
@property (nonatomic, weak) SGVesperMarkView *mark;
@property (nonatomic) CFTimeInterval start;
@end

@implementation SGLaunchCover
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    return nil;
}

// Spotify adds its first screen above anything already in the window, so the cover comes back to the top each frame
// until it goes. The drawing and the fade are Core Animation's, run by the render server: Spotify's launch keeps the
// main thread busy for most of a second, and drawn from here, frame by frame, the mark stood still and then jumped
// whole, and stayed up past its time (the owner's recording, 16 Dec 2026, 0.62.0.19: "not really smooth").
- (void)tick:(CADisplayLink *)link {
    if (!self.superview) {
        [link invalidate];
        return;
    }
    if (self.superview.subviews.lastObject != self) [self.superview bringSubviewToFront:self];
}
@end

static __weak UIView *sg_cover;

UIView *SGLaunchMarkCover(void) {
    return sg_cover;
}

UIView *SGShowLaunchMark(UIWindow *window) {
    if (!window || sg_cover) return nil;
    SGLaunchCover *cover = [[SGLaunchCover alloc] initWithFrame:window.bounds];
    cover.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    cover.backgroundColor = UIColor.blackColor;
    cover.accessibilityIdentifier = @"vesper.launch";
    cover.isAccessibilityElement = NO;
    SGVesperMarkView *mark = [SGVesperMarkView new];
    mark.tintColor = UIColor.whiteColor;
    mark.isAccessibilityElement = NO;
    CGFloat width = MIN(112, window.bounds.size.width * 0.3), height = width / SGVesperMarkAspect();
    mark.frame = CGRectMake(round((window.bounds.size.width - width) / 2), round((window.bounds.size.height - height) / 2), width, height);
    mark.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin |
                            UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    [cover addSubview:mark];
    [window addSubview:cover];
    sg_cover = cover;
    BOOL still = UIAccessibilityIsReduceMotionEnabled();
    cover.mark = mark;
    cover.start = CACurrentMediaTime();
    mark.progress = 1;
    SGLog(@"identity: launch mark over %@ (%.0fx%.0f), %@", NSStringFromClass(window.class), window.bounds.size.width,
          window.bounds.size.height, still ? @"whole (Reduce Motion)" : @"drawing itself");
    CFTimeInterval now = CACurrentMediaTime();
    if (!still) {
        // Stamp by stamp, eased: one step a frame, each the mark as far as it has got by the step's end. Discrete
        // steps take one more time than values: step i shows from times[i] to times[i + 1].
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
        draw.beginTime = now;
        draw.fillMode = kCAFillModeBackwards;
        [mark.layer addAnimation:draw forKey:@"vesper.launch.draw"];
    }
    // The fade, set now for its time: it starts on the render server however busy Spotify's launch keeps this thread.
    CABasicAnimation *fade = [CABasicAnimation animationWithKeyPath:@"opacity"];
    fade.fromValue = @1;
    fade.toValue = @0;
    fade.beginTime = now + SGLaunchMarkHold;
    fade.duration = SGLaunchMarkFade;
    fade.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
    fade.fillMode = kCAFillModeForwards;
    fade.removedOnCompletion = NO;
    [cover.layer addAnimation:fade forKey:@"vesper.launch.fade"];
    if (!still) {
        CABasicAnimation *grow = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
        grow.fromValue = @1;
        grow.toValue = @1.06;
        grow.beginTime = now + SGLaunchMarkHold;
        grow.duration = SGLaunchMarkFade;
        grow.timingFunction = fade.timingFunction;
        grow.fillMode = kCAFillModeForwards;
        grow.removedOnCompletion = NO;
        [mark.layer addAnimation:grow forKey:@"vesper.launch.grow"];
    }
    CADisplayLink *keep = [CADisplayLink displayLinkWithTarget:cover selector:@selector(tick:)];
    [keep addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)((SGLaunchMarkHold + SGLaunchMarkFade) * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [keep invalidate];
        [cover removeFromSuperview];
    });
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
// window found in the background waits, and gets the mark once the app is in front, still within the first seconds.
// Spotify woken in the background by the system and opened later is past them, and gets none.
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
            SGLog(@"identity: launch mark waits, %@ is key while the app is in the background (app state %ld, scene %ld)",
                  NSStringFromClass(window.class), (long)UIApplication.sharedApplication.applicationState,
                  (long)(window.windowScene ? window.windowScene.activationState : UISceneActivationStateUnattached));
        }
        return;
    }
    settle();
    SGLog(@"identity: launch mark finds %@ (%@, %.2f s after load)", NSStringFromClass(window.class), how,
          CACurrentMediaTime() - sg_loadedAt);
    SGShowLaunchMark(window);
}

static void look(void) {
    if (sg_settled) return;
    if (CACurrentMediaTime() - sg_loadedAt > kLookFor) {
        settle();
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
    sg_launchObserver = [NSNotificationCenter.defaultCenter addObserverForName:UIWindowDidBecomeKeyNotification object:nil
                                                                         queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
        consider(note.object, @"became key");
    }];
    dispatch_async(dispatch_get_main_queue(), ^{ look(); });
}
