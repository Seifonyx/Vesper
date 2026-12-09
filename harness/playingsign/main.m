// Vesper's playing sign over a stand-in for Spotify's play indicators, as the phone showed them (run
// vesper-62-0-1-playing-sign2, 9 December 2026): a Lottie.LottieAnimationView (here a class of that name painting
// magenta, Spotify's bars) in a state view, under a holder identified Components.UI.PlayIndicator. A playlist row's
// holder is 16x12 before the title with a 12x12 animation; a Home shortcut's is 0x0 inside a 12x12 indicator, its
// animation at -6,-6. Another Lottie view outside any indicator (an Add button's) must be left alone.
// HARNESS_SCENARIO native or redesign picks the look. Checks: the look's hooks are on; the row's and the shortcut's
// mark sit over the bars in the look's accent, a little shorter than them; the other animation is untouched; on
// screen the mark's colour shows and no magenta; the mark swings while playing, stands still when paused, swings
// again; Spotify fading or hiding its bars fades the mark. Logs "playingsign checks: n of m right -- PASS".
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "Core/SGUIMode.h"
#import "Settings/SGVesperArt.h"
#import "Shared/Player/PlayerState.h"

void SGLogMessage(NSString *message) { NSLog(@"[harness] tweak: %@", message); }

// The player, as Shared/Player/PlayerState.x reports it.
@interface HarnessState : NSObject
@property (nonatomic) BOOL isPaused;
@end
@implementation HarnessState
@end
static HarnessState *sg_state;
static NSHashTable *sg_observers;
SPTPlayerState *SGPlayerState(void) { return (SPTPlayerState *)sg_state; }
void SGAddPlayerStateObserver(id<SGPlayerStateObserver> observer) {
    if (!sg_observers) sg_observers = [NSHashTable weakObjectsHashTable];
    [sg_observers addObject:observer];
}
static void report(BOOL paused) {
    sg_state.isPaused = paused;
    for (id<SGPlayerStateObserver> observer in sg_observers.allObjects) [observer playerStateDidChange:(SPTPlayerState *)sg_state];
}

// The looks' accents: the native look keeps Spotify's green (no accent picked); the redesign's is navy.
UIColor *SGAccentColor(void) { return nil; }
UIColor *SGRAccent(void) { return [UIColor colorWithRed:0x4F / 255.0 green:0x72 / 255.0 blue:0xDB / 255.0 alpha:1]; }

static BOOL redesignScenario(void) {
    const char *scenario = getenv("HARNESS_SCENARIO");
    return scenario && strcmp(scenario, "redesign") == 0;
}

static Class sg_lottie;

__attribute__((constructor(101))) static void harnessSetUp(void) {
    [NSUserDefaults.standardUserDefaults setBool:redesignScenario() forKey:@"spotifyglass.redesign"];
    [NSUserDefaults.standardUserDefaults removeObjectForKey:@"spotifyglass.playingsign"];
    [NSUserDefaults.standardUserDefaults removeObjectForKey:@"spotifyglass.redesign.playingsign"];
    sg_lottie = objc_allocateClassPair(UIView.class, "Lottie.LottieAnimationView", 0);
    objc_registerClassPair(sg_lottie);
    sg_state = [HarnessState new];
}

@interface HarnessDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

static NSUInteger checks, failures;
static void check(BOOL right, NSString *what) {
    checks++;
    if (!right) failures++;
    NSLog(@"[harness] check %lu %@ -- %@", (unsigned long)checks, what, right ? @"ok" : @"WRONG");
}

static UIView *lottieView(CGRect frame) {
    UIView *view = [[sg_lottie alloc] initWithFrame:frame];
    view.backgroundColor = UIColor.magentaColor;   // Spotify's bars, which must not show
    return view;
}

static SGVesperMarkView *signIn(UIView *holder) {
    for (UIView *child in holder.subviews)
        if ([child isKindOfClass:SGVesperMarkView.class]) return (SGVesperMarkView *)child;
    return nil;
}

static BOOL sameColour(UIColor *a, UIColor *b) {
    CGFloat r1, g1, b1, a1, r2, g2, b2, a2;
    if (![a getRed:&r1 green:&g1 blue:&b1 alpha:&a1] || ![b getRed:&r2 green:&g2 blue:&b2 alpha:&a2]) return NO;
    return fabs(r1 - r2) < 0.02 && fabs(g1 - g2) < 0.02 && fabs(b1 - b2) < 0.02;
}

@implementation HarnessDelegate {
    UIView *_rowLottie, *_rowState, *_homeLottie, *_homeState, *_otherLottie, *_card;
    UIViewController *_root;
}

- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    _root = [UIViewController new];
    _root.view.backgroundColor = UIColor.blackColor;
    self.window.rootViewController = _root;
    [self.window makeKeyAndVisible];
    // After the hooks' own start, which waits for the app to run.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ [self build]; });
    return YES;
}

- (void)build {
    UIView *root = _root.view;
    // A playlist row.
    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(20, 140, 350, 72)];
    [root addSubview:row];
    UIView *rowHolder = [[UIView alloc] initWithFrame:CGRectMake(60, 30, 16, 12)];
    rowHolder.accessibilityIdentifier = @"Components.UI.PlayIndicator";
    _rowState = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12, 12)];
    _rowLottie = lottieView(CGRectMake(0, 0, 12, 12));
    [_rowState addSubview:_rowLottie];
    [rowHolder addSubview:_rowState];
    [row addSubview:rowHolder];
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(76, 24, 200, 24)];
    title.text = @"Cali Man";
    title.textColor = redesignScenario() ? SGRAccent() : UIColor.greenColor;
    title.font = [UIFont systemFontOfSize:20];
    [row addSubview:title];

    // A Home shortcut: the indicator at its right, a 0x0 holder in its middle, the animation round that.
    _card = [[UIView alloc] initWithFrame:CGRectMake(20, 260, 170, 56)];
    _card.backgroundColor = [UIColor colorWithWhite:0.15 alpha:1];
    _card.layer.cornerRadius = 6;
    [root addSubview:_card];
    UIView *indicator = [[UIView alloc] initWithFrame:CGRectMake(146, 22, 12, 12)];
    UIView *homeHolder = [[UIView alloc] initWithFrame:CGRectMake(6, 6, 0, 0)];
    homeHolder.accessibilityIdentifier = @"Components.UI.PlayIndicator";
    _homeState = [[UIView alloc] initWithFrame:CGRectMake(-6, -6, 12, 12)];
    _homeLottie = lottieView(CGRectMake(0, 0, 12, 12));
    [_homeState addSubview:_homeLottie];
    [homeHolder addSubview:_homeState];
    [indicator addSubview:homeHolder];
    [_card addSubview:indicator];

    // An Add button's animation: not a play indicator.
    UIView *button = [[UIView alloc] initWithFrame:CGRectMake(220, 270, 32, 32)];
    UIView *buttonState = [[UIView alloc] initWithFrame:button.bounds];
    _otherLottie = lottieView(CGRectMake(4, 4, 24, 24));
    [buttonState addSubview:_otherLottie];
    [button addSubview:buttonState];
    [root addSubview:button];

    report(NO);   // a song playing
    [root layoutIfNeeded];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ [self look]; });
}

- (void)look {
    BOOL redesign = redesignScenario();
    UIColor *accent = redesign ? SGRAccent() : [UIColor colorWithRed:0x1E / 255.0 green:0xD7 / 255.0 blue:0x60 / 255.0 alpha:1];
    SGVesperMarkView *rowSign = signIn(_rowState), *homeSign = signIn(_homeState);

    // 1: the look asked for is the one running, and its hooks are on.
    check(SGRedesignedUI() == redesign && rowSign && _rowLottie.alpha == 0,
          [NSString stringWithFormat:@"%@ look running (%@), the row's sign %@, Spotify's bars at alpha %.2f",
           redesign ? @"redesign" : @"native", SGRedesignedUI() ? @"redesigned" : @"native", rowSign ? @"made" : @"missing", _rowLottie.alpha]);

    // 2: the row's mark over the bars: its middle on theirs, 10 pt tall, a third wider, in the look's accent.
    CGRect r = rowSign.frame;
    BOOL rowPlaced = rowSign && fabs(CGRectGetMidX(r) - 6) <= 0.5 && fabs(CGRectGetMidY(r) - 6) <= 0.5 && r.size.height == 10 &&
                     fabs(r.size.width - round(10 * SGVesperMarkAspect() * 2) / 2) < 0.01 && rowSign.alpha == 1 && sameColour(rowSign.tintColor, accent);
    check(rowPlaced, [NSString stringWithFormat:@"row sign: %.1fx%.1f pt at %.1f,%.1f (bars 12x12 at 0,0), alpha %.2f, in the accent %@",
                      r.size.width, r.size.height, r.origin.x, r.origin.y, rowSign.alpha, sameColour(rowSign.tintColor, accent) ? @"yes" : @"no"]);

    // 3: the Home shortcut's mark, inside its card.
    CGRect h = homeSign ? [homeSign convertRect:homeSign.bounds toView:_card] : CGRectZero;
    check(homeSign && _homeLottie.alpha == 0 && CGRectContainsRect(_card.bounds, h) && fabs(CGRectGetMidX(h) - 152) <= 0.5 && homeSign.alpha == 1,
          [NSString stringWithFormat:@"Home shortcut sign: %.1fx%.1f pt at %.1f,%.1f of the card (bars' middle 152,28), bars at %.2f",
           h.size.width, h.size.height, h.origin.x, h.origin.y, _homeLottie.alpha]);

    // 4: an animation that is not a play indicator is left as it is.
    check(_otherLottie.alpha == 1 && !signIn(_otherLottie.superview),
          [NSString stringWithFormat:@"the Add button's animation untouched: alpha %.2f, %@", _otherLottie.alpha, signIn(_otherLottie.superview) ? @"a sign added" : @"no sign"]);

    // 5: on screen: the accent where the row's bars were, no magenta in the row or the card, magenta on the button.
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithBounds:_root.view.bounds];
    UIImage *shot = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [self->_root.view drawViewHierarchyInRect:self->_root.view.bounds afterScreenUpdates:YES];
    }];
    CGImageRef image = shot.CGImage;
    size_t width = CGImageGetWidth(image), height = CGImageGetHeight(image);
    uint8_t *bytes = calloc(width * height * 4, 1);
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(bytes, width, height, 8, width * 4, space, kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(space);
    CGContextDrawImage(context, CGRectMake(0, 0, width, height), image);
    CGContextRelease(context);
    CGFloat scale = width / _root.view.bounds.size.width;
    CGFloat ar, ag, ab, aa;
    [accent getRed:&ar green:&ag blue:&ab alpha:&aa];
    NSUInteger (^count)(CGRect, BOOL) = ^NSUInteger(CGRect area, BOOL magenta) {
        NSUInteger n = 0;
        for (NSInteger y = (NSInteger)(CGRectGetMinY(area) * scale); y < (NSInteger)(CGRectGetMaxY(area) * scale); y++)
            for (NSInteger x = (NSInteger)(CGRectGetMinX(area) * scale); x < (NSInteger)(CGRectGetMaxX(area) * scale); x++) {
                if (x < 0 || y < 0 || x >= (NSInteger)width || y >= (NSInteger)height) continue;
                const uint8_t *p = bytes + (y * width + x) * 4;
                if (magenta) { if (p[0] > 200 && p[1] < 60 && p[2] > 200) n++; }
                else if (fabs(p[0] / 255.0 - ar) < 0.08 && fabs(p[1] / 255.0 - ag) < 0.08 && fabs(p[2] / 255.0 - ab) < 0.08) n++;
            }
        return n;
    };
    CGRect rowArea = [_rowState convertRect:CGRectInset(_rowState.bounds, -4, -2) toView:_root.view];
    CGRect cardArea = _card.frame;
    CGRect buttonArea = [_otherLottie convertRect:_otherLottie.bounds toView:_root.view];
    NSUInteger inked = count(rowArea, NO), rowMagenta = count(rowArea, YES), cardMagenta = count(cardArea, YES), buttonMagenta = count(buttonArea, YES);
    free(bytes);
    check(inked >= 12 && rowMagenta == 0 && cardMagenta == 0 && buttonMagenta > 100,
          [NSString stringWithFormat:@"on screen: %lu accent pixels where the row's bars were, magenta %lu in the row, %lu in the card, %lu on the button",
           (unsigned long)inked, (unsigned long)rowMagenta, (unsigned long)cardMagenta, (unsigned long)buttonMagenta]);

    // 6: playing swings, paused stands still, playing again swings.
    BOOL first = rowSign.isBeating && homeSign.isBeating;
    report(YES);
    BOOL paused = !rowSign.isBeating && !homeSign.isBeating && [rowSign.layer animationKeys].count == 0;
    report(NO);
    BOOL again = rowSign.isBeating && [rowSign.layer animationKeys].count > 0;
    check(first && paused && again, [NSString stringWithFormat:@"swinging while playing %@, still when paused %@, swinging again %@",
                                     first ? @"yes" : @"no", paused ? @"yes" : @"no", again ? @"yes" : @"no"]);

    // 7: Spotify fading or hiding its bars fades the mark; its bars stay clear.
    _rowLottie.alpha = 0;
    CGFloat faded = rowSign.alpha;
    _rowLottie.alpha = 1;
    CGFloat back = rowSign.alpha, bars = _rowLottie.alpha;
    _rowLottie.hidden = YES;
    CGFloat hidden = rowSign.alpha;
    _rowLottie.hidden = NO;
    CGFloat shown = rowSign.alpha;
    check(faded == 0 && back == 1 && bars == 0 && hidden == 0 && shown == 1 && !rowSign.hidden,
          [NSString stringWithFormat:@"Spotify's fades: bars to 0 -> mark %.0f, to 1 -> mark %.0f (bars %.0f), hidden -> %.0f, shown -> %.0f",
           faded, back, bars, hidden, shown]);

    NSLog(@"[harness] keep the screenshot");
    NSLog(@"[harness] playingsign checks: %lu of %lu right -- %@", (unsigned long)(checks - failures), (unsigned long)checks,
          failures ? @"FAIL" : @"PASS");
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(HarnessDelegate.class));
    }
}
