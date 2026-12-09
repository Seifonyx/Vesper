// Vesper's sign of playing, the native look's copy (the redesign's is Redesigned/Kit/SGRPlayingSign.x): Spotify's
// moving bars beside what is playing swapped for Vesper's mark, its wave swinging while a song plays and still while
// it is paused. Off under Appearance > Vesper's playing sign.
//
// Spotify draws the bars everywhere the same way (phone run vesper-62-0-1-playing-sign2, 9 December 2026): a
// Lottie.LottieAnimationView inside a StatefulAnimationView<PlayIndicator.State>, inside a view whose
// accessibilityIdentifier is Components.UI.PlayIndicator. A playlist row's is 16x12 before the title with a 12x12
// animation; a Home shortcut's sits in its ShortcutCardHomePlayingIndicatorView, 12x12, under a 0x0 holder; the
// playing bar's Jam badge has a 10x10 one. The animation goes clear (alpha, so Lottie's own state keeps running and
// nothing in Spotify's stacks is hidden), and the mark stands over it in the same box, showing as Spotify shows its
// animation.
#import <objc/runtime.h>
#import "Core/SGCore.h"
#import "Settings/SGVesperArt.h"
#import "Shared/Player/PlayerState.h"
#import "Native/Appearance/Appearance.h"

#define SGKeyPlayingSign @"spotifyglass.playingsign"

static char kSGSignKey, kSGWantedAlphaKey;

static BOOL sg_signOn(void) {
    static BOOL on;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ on = SGFlag(SGKeyPlayingSign, YES); });
    return on;
}

// Every sign made, to set going or still when the song is played or paused.
static NSHashTable<SGVesperMarkView *> *sg_signs(void) {
    static NSHashTable *signs;
    if (!signs) signs = [NSHashTable weakObjectsHashTable];
    return signs;
}

static BOOL sg_playing(void) {
    SPTPlayerState *state = SGPlayerState();
    return state && !state.isPaused;
}

// The animation is Spotify's play indicator: its holder two views up carries the indicator's identifier.
static BOOL sg_isPlayIndicator(UIView *animation) {
    return [animation.superview.superview.accessibilityIdentifier isEqualToString:@"Components.UI.PlayIndicator"];
}

// The alpha Spotify last gave the animation (1 until it gives one), which the mark shows instead.
static CGFloat sg_wantedAlpha(UIView *animation) {
    NSNumber *wanted = objc_getAssociatedObject(animation, &kSGWantedAlphaKey);
    return wanted ? wanted.doubleValue : 1;
}

static void sg_place(UIView *animation) {
    UIView *holder = animation.superview;
    if (!holder || animation.bounds.size.height < 4) return;
    SGVesperMarkView *sign = objc_getAssociatedObject(animation, &kSGSignKey);
    if (!sign) {
        sign = [SGVesperMarkView new];
        sign.isAccessibilityElement = NO;
        sign.accessibilityIdentifier = @"vesper.playing";
        objc_setAssociatedObject(animation, &kSGSignKey, sign, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [sg_signs() addObject:sign];
        static int logged;
        if (logged++ < 3) SGLog(@"identity: Vesper's playing sign over Spotify's bars, %.0fx%.0f pt, %@",
                                animation.bounds.size.width, animation.bounds.size.height, sg_playing() ? @"swinging" : @"still");
    }
    if (sign.superview != holder) [holder insertSubview:sign aboveSubview:animation];
    // The mark a little shorter than the bars' box, so its width (a third more) stays near it.
    CGRect box = animation.frame;
    CGFloat height = round(box.size.height * 0.85 * 2) / 2, width = round(height * SGVesperMarkAspect() * 2) / 2;
    CGRect frame = CGRectMake(CGRectGetMidX(box) - width / 2, CGRectGetMidY(box) - height / 2, width, height);
    if (!CGRectEqualToRect(sign.frame, frame)) sign.frame = frame;
    // The accent of Appearance, else Spotify's green, as Spotify colours the bars.
    UIColor *ink = SGAccentColor() ?: [UIColor colorWithRed:0x1E / 255.0 green:0xD7 / 255.0 blue:0x60 / 255.0 alpha:1];
    if (![sign.tintColor isEqual:ink]) sign.tintColor = ink;
    // Alpha only: the mark may sit in one of Encore's stacks, where hiding views crashes.
    sign.alpha = animation.hidden ? 0 : sg_wantedAlpha(animation);
    sign.beating = sg_playing();
}

@interface SGPlayingSignWatcher : NSObject <SGPlayerStateObserver>
@end

@implementation SGPlayingSignWatcher
- (void)playerStateDidChange:(SPTPlayerState *)state {
    BOOL playing = state && !state.isPaused;
    for (SGVesperMarkView *sign in sg_signs().allObjects) sign.beating = playing;
}
@end

%group SGPlayingSignHooks
%hook SGLottieView
- (void)layoutSubviews {
    %orig;
    UIView *view = (UIView *)self;
    if (!sg_isPlayIndicator(view)) return;
    sg_place(view);
    // Through the hook below: Spotify's alpha kept for the mark, the bars clear.
    if (view.alpha != 0) view.alpha = view.alpha;
}

- (void)didMoveToWindow {
    %orig;
    UIView *view = (UIView *)self;
    if (view.window && sg_isPlayIndicator(view)) [view setNeedsLayout];
}

- (void)setAlpha:(CGFloat)alpha {
    UIView *view = (UIView *)self;
    if (!sg_isPlayIndicator(view)) {
        %orig;
        return;
    }
    objc_setAssociatedObject(view, &kSGWantedAlphaKey, @(alpha), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    SGVesperMarkView *sign = objc_getAssociatedObject(view, &kSGSignKey);
    if (sign) sign.alpha = view.hidden ? 0 : alpha;
    %orig(0);
}

- (void)setHidden:(BOOL)hidden {
    %orig;
    UIView *view = (UIView *)self;
    SGVesperMarkView *sign = objc_getAssociatedObject(view, &kSGSignKey);
    if (sign) sign.alpha = hidden ? 0 : sg_wantedAlpha(view);
}
%end
%end

%ctor {
    if (!SGNativeUI() || !sg_signOn()) return;
    // Lottie's class is looked up once the app runs, when every image's classes are there.
    dispatch_async(dispatch_get_main_queue(), ^{
        Class lottie = objc_getClass("Lottie.LottieAnimationView");
        if (!lottie) {
            SGLog(@"identity: no Lottie.LottieAnimationView, Spotify's playing bars left as they are");
            return;
        }
        %init(SGPlayingSignHooks, SGLottieView = lottie);
        static SGPlayingSignWatcher *watcher;
        watcher = [SGPlayingSignWatcher new];
        SGAddPlayerStateObserver(watcher);
    });
}
