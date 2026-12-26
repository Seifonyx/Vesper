// Vesper's identity across the app (0.62.0.15), with the real code, read back from what is drawn. Checks:
//   1 launch: as in LiveContainer, a window not the app's (UIKit's own window and controller) is key first and gets
//     nothing; the app's window, key 0.15 s later with Spotify's launch screen (its LaunchViewController, by its
//     runtime name) in it while the app still reads as in the background (for 0.2 s), is covered in black at once,
//     the mark not drawn; once the app is in front, the mark in its middle draws itself on the render server (discrete
//     steps, part way 0.08 s in) and the main thread held 0.4 s (as Spotify's launch holds it) finds it whole after;
//     the cover stays on top of a view added after it and takes no touch; it is still up and whole 1.1 s in, past its
//     hold, with Spotify's launch screen up, and gone 0.6 s after that screen goes; a launch screen that never goes
//     has the mark up at 2 s and gone by SGLaunchMarkLongest and its fade. Spotify's logo on its launch screen (a
//     picture and a word) is clear (alpha 0) from its first layout; a picture in another controller's view inside it
//     keeps its alpha
//   2 loading pictures: Encore's placeholder turns graphite, its glyph goes (alpha 0), Vesper's faint mark sits in its
//     middle at 42% of its side; a placeholder under 28 pt gets none; once the picture has an image, the placeholder
//     is as Spotify had it again (its colour, its glyph) and the mark gone
//   3 the save check: a brushed tick in its tint, inside its box and centred, its short leg heavier; drawIn animates
//     both strokes
//   4 Vesper's words: Spotify's "No internet connection" reads "You're offline" with the unplugged pixel player above
//     it, Spotify's picture just above steps aside; a sentence not known stays as it was and gets no art
//   5 the share sign: the picture keeps its size; the lower right corner carries the mark and "Vesper" in light ink,
//     the rest of the picture is untouched
//   6 vibrations: a save is soft then firm 70 ms later, a skip two light ticks 45 ms apart; other taps are single
//   7 one icon set: Spotify's buttons by word or identifier get system symbols that exist; Follow keeps Spotify's
//   8 empty lists: the pixel player above an empty list, gone when it fills, a page's own header left alone
//   9 figures that keep still: a label given a time (1:11, then 0:00) or a count keeps its width as the digits change,
//     an attributed time too; a label of words keeps its font
// The screen is kept ("keep the screenshot"). Logs "identity checks: n of 9 right -- PASS".
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "Settings/SGVesperArt.h"
#import "App/LaunchMark.h"
#import "Redesigned/Kit/SGRLoadingMark.h"
#import "Redesigned/Kit/SGRSaveCheck.h"
#import "Redesigned/Kit/SGRWords.h"
#import "Redesigned/Kit/SGRTabular.h"
#import "Redesigned/Kit/SGRControlSymbols.h"
#import "Shared/Haptics/Haptics.h"

void SGLogMessage(NSString *message) { NSLog(@"[harness] tweak: %@", message); }
UIColor *SGGrey(void) { return [UIColor colorWithWhite:0.6 alpha:1]; }
UIColor *SGRGraphite(void) { return [UIColor colorWithRed:0x1B / 255.0 green:0x1D / 255.0 blue:0x22 / 255.0 alpha:1]; }
BOOL SGRedesignedUI(void) { return YES; }
BOOL SGEnabled(NSString *key) { return YES; }
double SGHapticsStrength(NSString *key) { return 1; }

@interface EncorePlaceholderView : UIView
@end
@implementation EncorePlaceholderView
@end

static NSUInteger checks, failures;

static void check(BOOL right, NSString *what) {
    checks++;
    if (!right) failures++;
    NSLog(@"[harness] check %lu %@ -- %@", (unsigned long)checks, what, right ? @"ok" : @"WRONG");
}

typedef struct { NSInteger width, height; uint8_t *bytes; } Bitmap;

static Bitmap bitmapOfView(UIView *view) {
    CGSize size = view.bounds.size;
    Bitmap map = {(NSInteger)ceil(size.width * 2), (NSInteger)ceil(size.height * 2), NULL};
    map.bytes = calloc(map.width * map.height * 4, 1);
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(map.bytes, map.width, map.height, 8, map.width * 4, space,
                                                 kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(space);
    CGContextTranslateCTM(context, 0, map.height);
    CGContextScaleCTM(context, 2, -2);
    [view.layer renderInContext:context];
    CGContextRelease(context);
    return map;
}

static Bitmap bitmapOfImage(UIImage *image) {
    Bitmap map = {(NSInteger)CGImageGetWidth(image.CGImage), (NSInteger)CGImageGetHeight(image.CGImage), NULL};
    map.bytes = calloc(map.width * map.height * 4, 1);
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(map.bytes, map.width, map.height, 8, map.width * 4, space,
                                                 kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(space);
    CGContextDrawImage(context, CGRectMake(0, 0, map.width, map.height), image.CGImage);
    CGContextRelease(context);
    return map;
}

static const uint8_t *pixel(Bitmap map, NSInteger x, NSInteger y) {
    return map.bytes + (y * map.width + x) * 4;
}

@interface HarnessDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

// The app's own first screen: a class from the harness itself, as Spotify's window comes from Spotify.app.
@interface HarnessRootController : UIViewController
@end
@implementation HarnessRootController
@end

// Spotify's launch screen, the green logo on black, by the name it has in Spotify (9.1.78's binary).
__attribute__((objc_runtime_name("_TtC30ContainerUI_RootUIInternalImpl20LaunchViewController")))
@interface HarnessLaunchScreen : UIViewController
@property (nonatomic, strong) UIImageView *logo, *picture;
@property (nonatomic, strong) UILabel *word;
@property (nonatomic, strong) UIViewController *inside;
@end
@implementation HarnessLaunchScreen
- (void)loadView {
    self.view = [UIView new];
    self.view.backgroundColor = UIColor.blackColor;
    UIView *holder = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 80, 100)];
    holder.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin |
                              UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    [self.view addSubview:holder];
    self.logo = [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, 80, 80)];
    self.logo.image = [UIImage systemImageNamed:@"circle.fill"];
    self.logo.tintColor = UIColor.systemGreenColor;
    [holder addSubview:self.logo];
    self.word = [[UILabel alloc] initWithFrame:CGRectMake(0, 80, 80, 20)];
    self.word.text = @"Spotify";
    self.word.textColor = UIColor.whiteColor;
    [holder addSubview:self.word];
    // Another controller's screen inside it: its pictures are not the logo.
    self.inside = [UIViewController new];
    [self addChildViewController:self.inside];
    self.inside.view.frame = CGRectMake(0, 0, 60, 60);
    self.picture = [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, 60, 60)];
    self.picture.image = [UIImage systemImageNamed:@"music.note"];
    [self.inside.view addSubview:self.picture];
    [self.view addSubview:self.inside.view];
    [self.inside didMoveToParentViewController:self];
}
@end

static HarnessLaunchScreen *showLaunchScreen(UIViewController *root) {
    HarnessLaunchScreen *launch = [HarnessLaunchScreen new];
    [root addChildViewController:launch];
    launch.view.frame = root.view.bounds;
    launch.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [root.view addSubview:launch.view];
    [launch didMoveToParentViewController:root];
    return launch;
}

static void endLaunchScreen(HarnessLaunchScreen *launch) {
    [launch willMoveToParentViewController:nil];
    [launch.view removeFromSuperview];
    [launch removeFromParentViewController];
}

static SGVesperMarkView *markIn(UIView *cover) {
    for (UIView *view in cover.subviews) if ([view isKindOfClass:SGVesperMarkView.class]) return (SGVesperMarkView *)view;
    return nil;
}

// LiveContainer hands Spotify its window while the app still reads as in the background; the simulator cannot, so
// the background is reported until the harness brings the app to the front, step by step rather than by the clock (a
// Mac busy building ran the steps late, and a clock let the app be in front before its window came).
static BOOL sg_inFront;
static BOOL backgroundAtFirst(UIWindow *window) {
    return !sg_inFront;
}

// How much of the mark is on screen: its stamps in the presentation layer's path against the whole mark's.
static void countStamp(void *info, const CGPathElement *element) {
    if (element->type == kCGPathElementMoveToPoint) (*(NSUInteger *)info)++;
}
static double drawnShown(SGVesperMarkView *mark) {
    if (!mark) return 0;
    CAShapeLayer *shown = (CAShapeLayer *)(mark.layer.presentationLayer ?: mark.layer);
    NSUInteger now = 0, whole = 0;
    if (shown.path) CGPathApply(shown.path, &now, countStamp);
    CGPathRef full = SGVesperMarkCreatePath(mark.bounds, 1);
    CGPathApply(full, &whole, countStamp);
    CGPathRelease(full);
    return whole ? (double)now / whole : 0;
}

@implementation HarnessDelegate {
    UIWindow *_host;
    double _progressHeld;
    BOOL _scheduled;
    NSString *_scheduledWhat;
    BOOL _coverWhileBackground, _drawingWhileBackground;
    double _drawnWhileBackground;
    HarnessLaunchScreen *_launchScreen;
    BOOL _upForLaunchScreen, _goneAfterLaunchScreen, _upAt2, _goneAtLongest;
    double _opacityForLaunchScreen;
    BOOL _logoClearAtFirst, _logoClear, _pictureKept;
    UIView *_root, *_cover, *_late, *_coverWindow;
    BOOL _hostCovered;
    SGVesperMarkView *_launchMark;
    double _progressEarly, _progressLate;
    BOOL _coverOnTop, _coverTakesNoTouch;
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    SGLaunchMarkInBackground = backgroundAtFirst;
    // LiveContainer's window is key while it hands over to the app: UIKit's own classes, nothing of the app's.
    _host = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    _host.rootViewController = [UIViewController new];
    _host.rootViewController.view.backgroundColor = UIColor.systemBlueColor;
    [_host makeKeyAndVisible];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        for (UIView *view in self->_host.subviews) self->_hostCovered |= [view.accessibilityIdentifier isEqualToString:@"vesper.launch"];
        self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
        self.window.rootViewController = [HarnessRootController new];
        self->_root = self.window.rootViewController.view;
        self->_root.backgroundColor = UIColor.blackColor;
        self->_launchScreen = showLaunchScreen(self.window.rootViewController);
        [self.window makeKeyAndVisible];
        // 0.2 s with the app's window key and the app in the background: covered, the mark not drawn. Then in front:
        // the mark draws itself.
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            UIView *cover = SGLaunchMarkCover();
            self->_coverWhileBackground = cover && cover.superview == self.window;
            self->_drawnWhileBackground = drawnShown(markIn(cover));
            self->_drawingWhileBackground = [markIn(cover).layer animationForKey:@"vesper.launch.draw"] != nil;
            self->_logoClearAtFirst = self->_launchScreen.logo.alpha < 0.01 && self->_launchScreen.word.alpha < 0.01;
            sg_inFront = YES;
            [self waitForCover:0];
        });
    });
    return YES;
}

#pragma mark - 1 launch

// The mark, once it draws (looked for every 10 ms, for up to 2 s), read 0.08 s on: part way drawn.
- (void)waitForCover:(NSUInteger)tries {
    if ([markIn(SGLaunchMarkCover()).layer animationForKey:@"vesper.launch.draw"] || tries >= 200) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.08 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ [self launchEarly]; });
        return;
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.01 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self waitForCover:tries + 1];
    });
}

- (void)launchEarly {
    _cover = SGLaunchMarkCover();
    _coverWindow = _cover.superview;
    _launchMark = markIn(_cover);
    _progressEarly = drawnShown(_launchMark);
    // The drawing handed to the render server as the mark comes, step by step; nothing of it waits on this thread. No
    // fade yet: it waits for Spotify's launch screen.
    CAKeyframeAnimation *draw = (CAKeyframeAnimation *)[_launchMark.layer animationForKey:@"vesper.launch.draw"];
    CAAnimation *fade = [_cover.layer animationForKey:@"vesper.launch.fade"];
    _scheduled = [draw isKindOfClass:CAKeyframeAnimation.class] && [draw.calculationMode isEqualToString:kCAAnimationDiscrete] &&
        draw.values.count >= 30 && fabs(draw.duration - 0.45) < 0.01 && !fade;
    _scheduledWhat = [NSString stringWithFormat:@"drawing %@ (%lu steps, %.2f s), fade set already %d",
                      draw ? @"handed over" : @"MISSING", (unsigned long)draw.values.count, draw.duration, fade != nil];
    // Spotify's launch holds the main thread: the drawing has gone on regardless. Read 30 ms on, once a frame has been
    // committed: the presentation layer is the one of the last commit, and a block queued at once can run in the same
    // pass of the run loop, before one (it read 0.77 both before and after the hold on a busy Mac, 17 Dec). Drawn from
    // the main thread, the mark would have got one frame further, not whole.
    usleep(400000);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.03 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        self->_progressHeld = drawnShown(self->_launchMark);
    });
    // Spotify's first screen arrives after the cover.
    _late = [[UIView alloc] initWithFrame:self.window.bounds];
    _late.backgroundColor = UIColor.darkGrayColor;
    [self.window addSubview:_late];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        self->_progressLate = drawnShown(self->_launchMark);
        self->_coverOnTop = self.window.subviews.lastObject == self->_cover;
        CGPoint middle = CGPointMake(CGRectGetMidX(self.window.bounds), CGRectGetMidY(self.window.bounds));
        UIView *hit = [self.window hitTest:middle withEvent:nil];
        self->_coverTakesNoTouch = hit && hit != self->_cover && ![hit isDescendantOfView:self->_cover];
    });
    // Past the hold, Spotify's launch screen still up: so is the mark, whole. Then the launch screen goes.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        CALayer *shown = self->_cover.layer.presentationLayer ?: self->_cover.layer;
        self->_opacityForLaunchScreen = self->_cover.superview ? shown.opacity : 0;
        self->_upForLaunchScreen = self->_cover.superview && ![self->_cover.layer animationForKey:@"vesper.launch.fade"] &&
            self->_opacityForLaunchScreen > 0.99;
        [self->_launchScreen.view setNeedsLayout];
        [self->_launchScreen.view layoutIfNeeded];
        self->_logoClear = self->_launchScreen.logo.alpha < 0.01 && self->_launchScreen.word.alpha < 0.01;
        self->_pictureKept = self->_launchScreen.picture.alpha > 0.99;
        endLaunchScreen(self->_launchScreen);
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.6 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            self->_goneAfterLaunchScreen = !self->_cover.superview;
            [self launchScreenNeverGoes];
        });
    });
}

// A launch screen that stays: the mark waits for it SGLaunchMarkLongest at most.
- (void)launchScreenNeverGoes {
    HarnessLaunchScreen *stays = showLaunchScreen(self.window.rootViewController);
    UIView *cover = SGShowLaunchMark(self.window);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        self->_upAt2 = cover && cover.superview;
    });
    NSTimeInterval end = SGLaunchMarkLongest + SGLaunchMarkFade + 0.5;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(end * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        self->_goneAtLongest = cover && !cover.superview;
        endLaunchScreen(stays);
        [self launchDone];
    });
}

- (void)launchDone {
    BOOL black = [_cover.backgroundColor isEqual:UIColor.blackColor];
    CGPoint markMiddle = CGPointMake(CGRectGetMidX(_launchMark.frame), CGRectGetMidY(_launchMark.frame));
    BOOL centred = _cover && fabs(markMiddle.x - CGRectGetMidX(_cover.bounds)) < 1 && fabs(markMiddle.y - CGRectGetMidY(_cover.bounds)) < 1;
    check(!_hostCovered && _coverWhileBackground && _drawnWhileBackground < 0.001 && !_drawingWhileBackground &&
          _coverWindow == self.window && _cover && black && centred && _coverOnTop && _coverTakesNoTouch &&
          _progressEarly > 0.02 && _progressEarly < 0.95 && _progressHeld >= 0.999 && _scheduled && _progressLate >= 0.999 &&
          _upForLaunchScreen && _goneAfterLaunchScreen && _upAt2 && _goneAtLongest && _logoClearAtFirst && _logoClear && _pictureKept,
          [NSString stringWithFormat:@"launch: Spotify's logo clear at first %d, after a layout %d, a picture of another controller kept %d; "
                                     "with Spotify's launch screen up past the hold %d (opacity %.2f), gone 0.6 s after it went %d; "
                                     "one that stays: up at 2 s %d, gone by %.1f s %d; drawn %.2f 0.08 s in, %.2f after 0.4 s held, %.2f at 0.8 s, "
                                     "%@; in the background covered %d (drawn %.2f, drawing %d); first key window covered %d; over the app's "
                                     "window %d, cover %@, black %d, mark %.0fx%.0f centred %d, on top %d, no touch %d",
                                     _logoClearAtFirst, _logoClear, _pictureKept,
                                     _upForLaunchScreen, _opacityForLaunchScreen, _goneAfterLaunchScreen, _upAt2,
                                     SGLaunchMarkLongest + SGLaunchMarkFade + 0.5, _goneAtLongest, _progressEarly, _progressHeld,
                                     _progressLate, _scheduledWhat, _coverWhileBackground, _drawnWhileBackground, _drawingWhileBackground,
                                     _hostCovered, _coverWindow == self.window, _cover ? @"shown" : @"MISSING", black,
                                     _launchMark.frame.size.width, _launchMark.frame.size.height, centred, _coverOnTop, _coverTakesNoTouch]);
    [_late removeFromSuperview];
    [self checkLoading];
}

#pragma mark - 2 loading pictures

- (void)checkLoading {
    UIView *imageView = [[UIView alloc] initWithFrame:CGRectMake(16, 70, 120, 120)];
    [_root addSubview:imageView];
    EncorePlaceholderView *placeholder = [[EncorePlaceholderView alloc] initWithFrame:imageView.bounds];
    placeholder.backgroundColor = [UIColor colorWithWhite:0.25 alpha:1];
    UIImageView *note = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"music.note"]];
    note.frame = CGRectMake(48, 48, 24, 24);
    [placeholder addSubview:note];
    [imageView addSubview:placeholder];
    SGRStyleLoadingPictures(imageView);

    UIView *small = [[UIView alloc] initWithFrame:CGRectMake(150, 70, 20, 20)];
    [_root addSubview:small];
    EncorePlaceholderView *tiny = [[EncorePlaceholderView alloc] initWithFrame:small.bounds];
    [small addSubview:tiny];
    SGRStyleLoadingPictures(small);

    SGVesperMarkView *mark = SGRLoadingMarkIn(placeholder);
    BOOL graphite = CGColorEqualToColor(placeholder.layer.backgroundColor, SGRGraphite().CGColor);
    CGFloat expected = 120 * SGRLoadingMarkShare;
    BOOL sized = mark && fabs(mark.frame.size.width - expected) <= 1 && fabs(CGRectGetMidX(mark.frame) - 60) <= 1 && fabs(CGRectGetMidY(mark.frame) - 60) <= 1;
    CGFloat white = 0, alpha = 0;
    [mark.tintColor getWhite:&white alpha:&alpha];
    BOOL faint = alpha > 0.1 && alpha < 0.35;
    // Drawn: some faint light inside the mark's box, none at the box's corner.
    Bitmap map = bitmapOfView(imageView);
    NSInteger lit = 0;
    for (NSInteger y = (NSInteger)(CGRectGetMinY(mark.frame) * 2); y < (NSInteger)(CGRectGetMaxY(mark.frame) * 2); y++)
        for (NSInteger x = (NSInteger)(CGRectGetMinX(mark.frame) * 2); x < (NSInteger)(CGRectGetMaxX(mark.frame) * 2); x++)
            if (pixel(map, x, y)[0] > 0x30) lit++;
    const uint8_t *corner = pixel(map, 4, 4);
    BOOL cornerGraphite = abs(corner[0] - 0x1B) < 4 && abs(corner[2] - 0x22) < 4;
    free(map.bytes);
    BOOL tinyPlain = !SGRLoadingMarkIn(tiny) || SGRLoadingMarkIn(tiny).alpha == 0;
    CGFloat glyphWhileLoading = note.alpha;
    // The picture comes.
    UIImageView *picture = [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, 60, 60)];
    picture.image = [UIImage systemImageNamed:@"square.fill"];
    [imageView insertSubview:picture atIndex:0];
    SGRStyleLoadingPictures(imageView);
    CGFloat back = 0, backAlpha = 0;
    [[UIColor colorWithCGColor:placeholder.layer.backgroundColor] getWhite:&back alpha:&backAlpha];
    BOOL putBack = fabs(back - 0.25) < 0.01 && note.alpha == 1 && mark.alpha == 0;
    [picture removeFromSuperview];
    SGRStyleLoadingPictures(imageView);
    check(graphite && glyphWhileLoading == 0 && sized && faint && lit > 40 && cornerGraphite && tinyPlain && putBack,
          [NSString stringWithFormat:@"loading picture: graphite %d, Spotify's glyph alpha %.0f, mark %@ (expected %.0f wide, centred), "
                                     "ink alpha %.2f, %ld lit pixels in it, corner graphite %d, 20 pt box without one %d, "
                                     "picture loaded: colour %.2f, glyph %.0f, mark %.0f (as Spotify had it %d)",
                                     graphite, glyphWhileLoading, NSStringFromCGRect(mark.frame), expected, alpha, (long)lit, cornerGraphite, tinyPlain,
                                     back, note.alpha, mark.alpha, putBack]);
    [self checkSaveCheck];
}

#pragma mark - 3 save check

- (void)checkSaveCheck {
    UIColor *starlight = [UIColor colorWithRed:0xA6 / 255.0 green:0xBB / 255.0 blue:0xED / 255.0 alpha:1];
    SGRSaveCheck *tick = [[SGRSaveCheck alloc] initWithFrame:CGRectMake(190, 80, 40, 40)];
    tick.tintColor = starlight;
    [_root addSubview:tick];
    [tick layoutIfNeeded];
    Bitmap map = bitmapOfView(tick);
    NSInteger minX = map.width, maxX = 0, minY = map.height, maxY = 0, inked = 0;
    BOOL tinted = YES;
    for (NSInteger y = 0; y < map.height; y++) {
        for (NSInteger x = 0; x < map.width; x++) {
            const uint8_t *p = pixel(map, x, y);
            if (p[3] < 200) continue;
            inked++;
            minX = MIN(minX, x); maxX = MAX(maxX, x); minY = MIN(minY, y); maxY = MAX(maxY, y);
            // Colour read where the stroke is solid, not on its soft edge.
            if (p[3] == 255 && (abs(p[2] - 0xED) > 12 || abs(p[0] - 0xA6) > 12)) tinted = NO;
        }
    }
    free(map.bytes);
    CGFloat width = (maxX - minX) / 2.0, height = (maxY - minY) / 2.0;
    CGFloat middleX = (minX + maxX) / 4.0, middleY = (minY + maxY) / 4.0;
    BOOL shape = inked > 60 && width > 11 && width < 19 && height > 8 && height < 16 && fabs(middleX - 20) < 3 && fabs(middleY - 20) < 3;
    CAShapeLayer *line = tick.lineLayer, *leg = nil;
    for (CALayer *layer in tick.layer.sublayers) if ([layer isKindOfClass:CAShapeLayer.class] && layer != line) leg = (CAShapeLayer *)layer;
    BOOL heavier = leg.lineWidth > line.lineWidth;
    [tick drawIn];
    BOOL animates = [line animationForKey:@"vesper.check.draw"] && [leg animationForKey:@"vesper.check.draw"];
    check(shape && tinted && heavier && animates,
          [NSString stringWithFormat:@"save check: %ld inked pixels, %.1fx%.1f pt about %.1f,%.1f in a 40 pt box, starlight %d, "
                                     "leg %.1f pt against %.1f, draws itself %d", (long)inked, width, height, middleX, middleY, tinted,
                                     leg.lineWidth, line.lineWidth, animates]);
    [self checkWords];
}

#pragma mark - 4 Vesper's words

- (void)checkWords {
    UIView *stack = [[UIView alloc] initWithFrame:CGRectMake(16, 200, 358, 260)];
    [_root addSubview:stack];
    UIImageView *spotifyPicture = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"wifi.slash"]];
    spotifyPicture.frame = CGRectMake(159, 120, 40, 40);
    [stack addSubview:spotifyPicture];
    UILabel *heading = [[UILabel alloc] initWithFrame:CGRectMake(0, 180, 358, 28)];
    heading.textAlignment = NSTextAlignmentCenter;
    heading.textColor = UIColor.whiteColor;
    heading.font = [UIFont systemFontOfSize:22 weight:UIFontWeightBold];
    heading.text = @"No internet connection";
    [stack addSubview:heading];
    UILabel *body = [[UILabel alloc] initWithFrame:CGRectMake(0, 212, 358, 40)];
    body.numberOfLines = 2;
    body.textAlignment = NSTextAlignmentCenter;
    body.textColor = SGGrey();
    body.font = [UIFont systemFontOfSize:15];
    body.text = @"Check your connection and try again.";
    [stack addSubview:body];
    UILabel *other = [UILabel new];
    other.text = @"Liked Songs by someone";
    [stack layoutIfNeeded];
    [heading setNeedsLayout];
    [heading layoutIfNeeded];
    [stack layoutIfNeeded];
    UIImageView *art = SGRWordsArtOf(heading);
    CGRect artInStack = [heading convertRect:art.frame toView:stack];
    BOOL artAbove = art && art.alpha == 1 && CGRectGetMaxY(artInStack) <= CGRectGetMinY(heading.frame) && fabs(CGRectGetMidX(artInStack) - 179) < 1;
    BOOL words = [heading.text isEqualToString:@"You’re offline"] && [body.text hasPrefix:@"Your music picks up again"];
    BOOL untouched = [other.text isEqualToString:@"Liked Songs by someone"] && !SGRWordsArtOf(other) && !SGRWordsArtOf(body);
    NSInteger artKind = -2;
    SGRVesperWords(@"No internet connection", &artKind);
    check(words && artAbove && spotifyPicture.alpha == 0 && untouched && artKind == SGVesperArtUnplugged,
          [NSString stringWithFormat:@"words: heading \"%@\", body \"%@\", pixel player %@ above it %d, Spotify's picture alpha %.0f, "
                                     "unknown text kept %d", heading.text, body.text, NSStringFromCGRect(artInStack), artAbove,
                                     spotifyPicture.alpha, untouched]);
    [self checkShareSign];
}

#pragma mark - 5 share sign

- (void)checkShareSign {
    CGSize size = CGSizeMake(360, 640);
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = 2;
    UIImage *card = [[[UIGraphicsImageRenderer alloc] initWithSize:size format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [[UIColor colorWithRed:0.75 green:0.2 blue:0.25 alpha:1] setFill];
        UIRectFill(CGRectMake(0, 0, size.width, size.height));
    }];
    UIImage *signedCard = SGVesperSigned(card);
    CGRect sign = SGVesperSignFrame(size);
    Bitmap map = bitmapOfImage(signedCard);
    NSInteger light = 0;
    for (NSInteger y = (NSInteger)(CGRectGetMinY(sign) * 2); y < (NSInteger)(CGRectGetMaxY(sign) * 2); y++)
        for (NSInteger x = (NSInteger)(CGRectGetMinX(sign) * 2); x < (NSInteger)(CGRectGetMaxX(sign) * 2); x++) {
            const uint8_t *p = pixel(map, x, y);
            if (p[1] > 150 && p[2] > 150) light++;
        }
    const uint8_t *top = pixel(map, 20, 20);
    BOOL topUntouched = abs(top[0] - 191) < 3 && abs(top[1] - 51) < 3;
    free(map.bytes);
    BOOL corner = CGRectGetMaxX(sign) < size.width - 8 && CGRectGetMaxY(sign) < size.height - 8 && CGRectGetMinX(sign) > size.width / 2 &&
                  CGRectGetMinY(sign) > size.height * 0.85;
    BOOL kept = CGSizeEqualToSize(signedCard.size, size) && signedCard.scale == 2;
    check(kept && corner && light > 150 && topUntouched,
          [NSString stringWithFormat:@"share sign: %.0fx%.0f @%.0fx kept %d, sign %@ in the lower right %d, %ld light pixels in it, top untouched %d",
                                     signedCard.size.width, signedCard.size.height, signedCard.scale, kept, NSStringFromCGRect(sign), corner,
                                     (long)light, topUntouched]);
    UIImageView *shown = [[UIImageView alloc] initWithImage:signedCard];
    shown.frame = CGRectMake(250, 70, 90, 160);
    shown.layer.cornerRadius = 8;
    shown.clipsToBounds = YES;
    [_root addSubview:shown];
    [self checkVibrations];
}

#pragma mark - 6 vibrations

- (void)checkVibrations {
    NSInteger firstStyle = -9, secondStyle = -9;
    CGFloat first = 0, second = 0;
    double gap = 0;
    BOOL save = SGFeedbackSignature(SGFeedbackAdd, &firstStyle, &first, &secondStyle, &second, &gap) &&
                firstStyle == UIImpactFeedbackStyleSoft && secondStyle == UIImpactFeedbackStyleRigid && second > first && fabs(gap - 0.07) < 0.001;
    NSString *saveSaid = [NSString stringWithFormat:@"save %ld %.2f then %ld %.2f after %.0f ms", (long)firstStyle, first, (long)secondStyle, second, gap * 1000];
    BOOL skip = SGFeedbackSignature(SGFeedbackSkip, &firstStyle, &first, &secondStyle, &second, &gap) &&
                firstStyle == UIImpactFeedbackStyleLight && secondStyle == UIImpactFeedbackStyleLight && second > first && fabs(gap - 0.045) < 0.001;
    NSString *skipSaid = [NSString stringWithFormat:@"skip %ld %.2f then %ld %.2f after %.0f ms", (long)firstStyle, first, (long)secondStyle, second, gap * 1000];
    BOOL single = !SGFeedbackSignature(SGFeedbackPlay, NULL, NULL, NULL, NULL, NULL) && !SGFeedbackSignature(SGFeedbackToggle, NULL, NULL, NULL, NULL, NULL);
    SGPlayFeedback(SGFeedbackAdd);
    SGPlayFeedback(SGFeedbackPlay);
    check(save && skip && single, [NSString stringWithFormat:@"vibrations: %@; %@; play and toggle single %d", saveSaid, skipSaid, single]);
    [self checkSymbols];
}

#pragma mark - 7 one icon set

- (void)checkSymbols {
    NSArray<NSArray *> *cases = @[
        @[@"Play", @"", @"play.fill"], @[@"Pause", @"", @"pause.fill"], @[@"Shuffle", @"Components.UI.ShuffleButton", @"shuffle"],
        @[@"", @"Components.UI.ContextMenuButton-7n2wHs1TKAczGzO7Dd2rGr", @"ellipsis"], @[@"More options for Album", @"", @"ellipsis"],
        @[@"Share", @"", @"square.and.arrow.up"], @[@"Sort by", @"", @"arrow.up.arrow.down"],
    ];
    NSMutableArray<NSString *> *wrong = [NSMutableArray array];
    for (NSArray *c in cases) {
        NSString *got = SGRSymbolForControl([c[0] length] ? c[0] : nil, [c[1] length] ? c[1] : nil);
        if (![got isEqualToString:c[2]] || ![UIImage systemImageNamed:got]) [wrong addObject:[NSString stringWithFormat:@"%@/%@ gave %@", c[0], c[1], got]];
    }
    NSString *follow = SGRSymbolForControl(@"Follow", @"Components.UI.FollowButton");
    check(!wrong.count && !follow, [NSString stringWithFormat:@"icons: %lu buttons, wrong: %@; Follow gives %@ (keeps Spotify's)",
                                                              (unsigned long)cases.count, wrong.count ? [wrong componentsJoinedByString:@", "] : @"none", follow]);
    [self checkEmptyPage];
}

#pragma mark - 8 empty lists

- (void)checkEmptyPage {
    UITableView *table = [[UITableView alloc] initWithFrame:CGRectMake(0, 470, 390, 300) style:UITableViewStyleInsetGrouped];
    table.backgroundColor = UIColor.clearColor;
    [_root addSubview:table];
    UITableView *own = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, 390, 300) style:UITableViewStylePlain];
    UIView *ownFooter = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 390, 60)];
    [ownFooter addSubview:[UILabel new]];
    own.tableFooterView = ownFooter;
    SGVesperShowEmpty(table, YES, @"Nothing here yet", @"Add one and it shows here.");
    SGVesperShowEmpty(own, YES, @"Nothing here yet", @"Add one and it shows here.");
    dispatch_async(dispatch_get_main_queue(), ^{
        UIView *empty = table.tableFooterView;
        BOOL shown = [empty.accessibilityIdentifier isEqualToString:@"vesper.empty"] && empty.bounds.size.height > 100;
        BOOL centred = YES, words = NO;
        for (UIView *part in empty.subviews) {
            centred &= fabs(CGRectGetMidX(part.frame) - empty.bounds.size.width / 2) <= 1;
            if ([part isKindOfClass:UILabel.class] && [((UILabel *)part).text isEqualToString:@"Nothing here yet"]) words = part.bounds.size.height > 20;
        }
        BOOL ownKept = own.tableFooterView == ownFooter;
        SGVesperShowEmpty(table, NO, nil, nil);
        dispatch_async(dispatch_get_main_queue(), ^{
            BOOL goneWhenFilled = ![table.tableFooterView.accessibilityIdentifier isEqualToString:@"vesper.empty"];
            SGVesperShowEmpty(table, YES, @"Nothing here yet", @"Add one and it shows here.");
            dispatch_async(dispatch_get_main_queue(), ^{
                BOOL back = [table.tableFooterView.accessibilityIdentifier isEqualToString:@"vesper.empty"];
                check(shown && centred && words && ownKept && goneWhenFilled && back,
                      [NSString stringWithFormat:@"empty page: mark and words shown %d, centred %d, titled %d, gone once filled %d, back %d, a page's own footer kept %d",
                                                 shown, centred, words, goneWhenFilled, back, ownKept]);
                [self checkFigures];
            });
        });
    });
}

#pragma mark - 9 figures

static CGFloat widthOf(UILabel *label, NSString *text) {
    label.text = text;
    [label sizeToFit];
    return label.bounds.size.width;
}

- (void)checkFigures {
    UILabel *time = [UILabel new];
    time.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    CGFloat ones = widthOf(time, @"1:11"), zeros = widthOf(time, @"0:00");
    UILabel *plain = [UILabel new];
    UIFont *plainFont = [UIFont systemFontOfSize:15];
    plain.font = plainFont;
    plain.text = @"Good morning 2";
    UILabel *rich = [UILabel new];
    rich.attributedText = [[NSAttributedString alloc] initWithString:@"-1:11" attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:13]}];
    [rich sizeToFit];
    CGFloat richOnes = rich.bounds.size.width;
    rich.attributedText = [[NSAttributedString alloc] initWithString:@"-0:00" attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:13]}];
    [rich sizeToFit];
    CGFloat richZeros = rich.bounds.size.width;
    BOOL kinds = SGRIsFigure(@"2:47") && SGRIsFigure(@"12%") && SGRIsFigure(@"1,204") && !SGRIsFigure(@"3 songs") && !SGRIsFigure(@"Queue");
    check(fabs(ones - zeros) < 0.5 && fabs(richOnes - richZeros) < 0.5 && plain.font == plainFont && kinds,
          [NSString stringWithFormat:@"figures: 1:11 %.1f pt and 0:00 %.1f pt wide, attributed %.1f and %.1f, words keep their font %d, "
                                     "figures told from words %d", ones, zeros, richOnes, richZeros, plain.font == plainFont, kinds]);
    [self finish];
}

- (void)finish {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        NSLog(@"[harness] keep the screenshot");
        NSLog(@"[harness] identity checks: %lu of %lu right -- %@", (unsigned long)(checks - failures), (unsigned long)checks,
              failures || checks != 9 ? @"FAIL" : @"PASS");
    });
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(HarnessDelegate.class));
    }
}
