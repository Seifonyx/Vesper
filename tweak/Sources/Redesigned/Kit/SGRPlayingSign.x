// Vesper's sign of playing, the redesign's copy (the native look's is Native/Appearance/PlayingSign.x): Spotify's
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
#import "Redesigned/Kit/SGRTokens.h"

#define SGRKeyPlayingSign @"spotifyglass.redesign.playingsign"

static char kSGRSignKey, kSGRWantedAlphaKey;

static BOOL sgr_signOn(void) {
    static BOOL on;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ on = SGFlag(SGRKeyPlayingSign, YES); });
    return on;
}

// Every sign made, to set going or still when the song is played or paused.
static NSHashTable<SGVesperMarkView *> *sgr_signs(void) {
    static NSHashTable *signs;
    if (!signs) signs = [NSHashTable weakObjectsHashTable];
    return signs;
}

static BOOL sgr_playing(void) {
    SPTPlayerState *state = SGPlayerState();
    return state && !state.isPaused;
}

// The animation is Spotify's play indicator: its holder two views up carries the indicator's identifier.
static BOOL sgr_isPlayIndicator(UIView *animation) {
    return [animation.superview.superview.accessibilityIdentifier isEqualToString:@"Components.UI.PlayIndicator"];
}

// The alpha Spotify last gave the animation (1 until it gives one), which the mark shows instead.
static CGFloat sgr_wantedAlpha(UIView *animation) {
    NSNumber *wanted = objc_getAssociatedObject(animation, &kSGRWantedAlphaKey);
    return wanted ? wanted.doubleValue : 1;
}

static void sgr_place(UIView *animation) {
    UIView *holder = animation.superview;
    if (!holder || animation.bounds.size.height < 4) return;
    SGVesperMarkView *sign = objc_getAssociatedObject(animation, &kSGRSignKey);
    if (!sign) {
        sign = [SGVesperMarkView new];
        sign.isAccessibilityElement = NO;
        sign.accessibilityIdentifier = @"vesper.playing";
        objc_setAssociatedObject(animation, &kSGRSignKey, sign, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [sgr_signs() addObject:sign];
        static int logged;
        if (logged++ < 3) SGLog(@"identity: Vesper's playing sign over Spotify's bars, %.0fx%.0f pt, %@",
                                animation.bounds.size.width, animation.bounds.size.height, sgr_playing() ? @"swinging" : @"still");
    }
    if (sign.superview != holder) [holder insertSubview:sign aboveSubview:animation];
    // The mark a little shorter than the bars' box, so its width (a third more) stays near it.
    CGRect box = animation.frame;
    CGFloat height = round(box.size.height * 0.85 * 2) / 2, width = round(height * SGVesperMarkAspect() * 2) / 2;
    CGRect frame = CGRectMake(CGRectGetMidX(box) - width / 2, CGRectGetMidY(box) - height / 2, width, height);
    if (!CGRectEqualToRect(sign.frame, frame)) sign.frame = frame;
    UIColor *ink = SGRAccent();
    if (![sign.tintColor isEqual:ink]) sign.tintColor = ink;
    // Alpha only: the mark may sit in one of Encore's stacks, where hiding views crashes.
    sign.alpha = animation.hidden ? 0 : sgr_wantedAlpha(animation);
    sign.beating = sgr_playing();
}

@interface SGRPlayingSignWatcher : NSObject <SGPlayerStateObserver>
@end

@implementation SGRPlayingSignWatcher
- (void)playerStateDidChange:(SPTPlayerState *)state {
    BOOL playing = state && !state.isPaused;
    for (SGVesperMarkView *sign in sgr_signs().allObjects) sign.beating = playing;
}
@end

%group SGRPlayingSignHooks
%hook SGRLottieView
- (void)layoutSubviews {
    %orig;
    UIView *view = (UIView *)self;
    if (!sgr_isPlayIndicator(view)) return;
    sgr_place(view);
    // Through the hook below: Spotify's alpha kept for the mark, the bars clear.
    if (view.alpha != 0) view.alpha = view.alpha;
}

- (void)didMoveToWindow {
    %orig;
    UIView *view = (UIView *)self;
    if (view.window && sgr_isPlayIndicator(view)) [view setNeedsLayout];
}

- (void)setAlpha:(CGFloat)alpha {
    UIView *view = (UIView *)self;
    if (!sgr_isPlayIndicator(view)) {
        %orig;
        return;
    }
    objc_setAssociatedObject(view, &kSGRWantedAlphaKey, @(alpha), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    SGVesperMarkView *sign = objc_getAssociatedObject(view, &kSGRSignKey);
    if (sign) sign.alpha = view.hidden ? 0 : alpha;
    %orig(0);
}

- (void)setHidden:(BOOL)hidden {
    %orig;
    UIView *view = (UIView *)self;
    SGVesperMarkView *sign = objc_getAssociatedObject(view, &kSGRSignKey);
    if (sign) sign.alpha = hidden ? 0 : sgr_wantedAlpha(view);
}
%end
%end

%ctor {
    if (!SGRedesignedUI() || !sgr_signOn()) return;
    // Lottie's class is looked up once the app runs, when every image's classes are there.
    dispatch_async(dispatch_get_main_queue(), ^{
        Class lottie = objc_getClass("Lottie.LottieAnimationView");
        if (!lottie) {
            SGLog(@"identity: no Lottie.LottieAnimationView, Spotify's playing bars left as they are");
            return;
        }
        %init(SGRPlayingSignHooks, SGRLottieView = lottie);
        static SGRPlayingSignWatcher *watcher;
        watcher = [SGRPlayingSignWatcher new];
        SGAddPlayerStateObserver(watcher);
    });
}
