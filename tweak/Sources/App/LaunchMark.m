// Vesper's launch moment (13 December 2026: the owner asked for the mark fading in on black as the app opens). The
// first window that becomes key gets a black cover with Vesper's mark in its middle, drawing itself; the cover is
// kept on top while Spotify puts its first screen together under it, then fades away, under a second in all. It never
// takes a touch (Spotify's first screen is usable the moment the cover starts to go) and is skipped when the app comes
// back from the background, only at launch. With Reduce Motion the mark stands whole and the cover simply fades.
// Either look: it is Vesper's, not a screen's.
#import "Core/SGCore.h"
#import "Settings/SGVesperArt.h"
#import "LaunchMark.h"

const NSTimeInterval SGLaunchMarkHold = 0.7, SGLaunchMarkFade = 0.32;
// The mark draws itself in this long, quicker than its waiting sign's second, then stands whole for the rest of the hold.
static const CFTimeInterval kDraw = 0.45;

@interface SGLaunchCover : UIView
@property (nonatomic, weak) SGVesperMarkView *mark;
@property (nonatomic) CFTimeInterval start;
@end

@implementation SGLaunchCover
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    return nil;
}

// Spotify adds its first screen above anything already in the window, so the cover comes back to the top each frame
// until it goes; and the mark is drawn a little further each frame, eased, until it is whole.
- (void)tick:(CADisplayLink *)link {
    if (!self.superview) {
        [link invalidate];
        return;
    }
    if (self.superview.subviews.lastObject != self) [self.superview bringSubviewToFront:self];
    double t = MIN(1, (CACurrentMediaTime() - self.start) / kDraw);
    double eased = 1 - pow(1 - t, 3);
    if (self.mark.progress < 1) self.mark.progress = eased;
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
    mark.progress = still ? 1 : 0;
    SGLog(@"identity: launch mark over %@ (%.0fx%.0f), %@", NSStringFromClass(window.class), window.bounds.size.width,
          window.bounds.size.height, still ? @"whole (Reduce Motion)" : @"drawing itself");
    CADisplayLink *keep = [CADisplayLink displayLinkWithTarget:cover selector:@selector(tick:)];
    [keep addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(SGLaunchMarkHold * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [UIView animateWithDuration:SGLaunchMarkFade delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
            cover.alpha = 0;
            if (!still) mark.transform = CGAffineTransformMakeScale(1.06, 1.06);
        } completion:^(BOOL finished) {
            [keep invalidate];
            [cover removeFromSuperview];
        }];
    });
    return cover;
}

static id sg_launchObserver;

__attribute__((constructor)) static void launchMark(void) {
    sg_launchObserver = [NSNotificationCenter.defaultCenter addObserverForName:UIWindowDidBecomeKeyNotification object:nil
                                                                         queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
        if (!sg_launchObserver) return;
        [NSNotificationCenter.defaultCenter removeObserver:sg_launchObserver];
        sg_launchObserver = nil;
        UIWindow *window = note.object;
        if (![window isKindOfClass:UIWindow.class] || UIApplication.sharedApplication.applicationState == UIApplicationStateBackground) return;
        SGShowLaunchMark(window);
    }];
}
