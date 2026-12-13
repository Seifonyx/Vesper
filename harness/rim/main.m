// The playing bar's progress along its lower edge (Redesigned/Kit/SGRRimProgress.m), in a card 386 x 56 with corners
// of 24 as the playing bar's is, and Vesper's colour (Redesigned/Kit/SGRAccent.h). Checks:
//   1 playing at 40%: the line runs from the left side, round both lower corners, to the right side, just inside the
//     card's edge; 40% of it played, lit
//   2 drawn: soft white (no blue) on the part played, round the lower left corner and along the bottom to 40% of the
//     line's length, none lit past it; the faint track there
//   3 paused: the part played dims and stays where it was
//   4 a seek eases there; the tick of a playing song does not
//   5 Reduce Motion: a seek jumps there
//   6 at the very start nothing shows (no dot); thickness 0 hides it
//   7 Vesper's colour is a calm pale (low saturation, light), and Spotify's black glyph reads on it
// The log ends with "rim checks: n of 7 right -- PASS".
#import <UIKit/UIKit.h>
#import "Redesigned/Kit/SGRRimProgress.h"
#import "Redesigned/Kit/SGRAccent.h"

void SGLogMessage(NSString *message) { NSLog(@"[harness] tweak: %@", message); }
UIColor *SGRPrimary(void) { return UIColor.whiteColor; }
static BOOL HarnessReduceMotion;
BOOL SGRReduceMotion(void) { return HarnessReduceMotion; }
BOOL SGRIncreaseContrast(void) { return NO; }

static NSUInteger checks, failures;

static void check(BOOL right, NSString *what) {
    checks++;
    if (!right) failures++;
    NSLog(@"[harness] check %lu %@ -- %@", (unsigned long)checks, what, right ? @"ok" : @"WRONG");
}

static UIColor *accent(void) {
    return [UIColor colorWithRed:((SGRVesperAccentRGB >> 16) & 0xFF) / 255.0 green:((SGRVesperAccentRGB >> 8) & 0xFF) / 255.0
                            blue:(SGRVesperAccentRGB & 0xFF) / 255.0 alpha:1];
}

static CGFloat luminance(UIColor *color) {
    CGFloat c[4] = {0};
    [color getRed:&c[0] green:&c[1] blue:&c[2] alpha:&c[3]];
    for (int i = 0; i < 3; i++) c[i] = c[i] <= 0.03928 ? c[i] / 12.92 : pow((c[i] + 0.055) / 1.055, 2.4);
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
}

static const CGFloat W = 386, H = 56, R = 24;

@interface HarnessDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) SGRRimProgress *rim;
@end

@implementation HarnessDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [UIViewController new];
    UIView *root = self.window.rootViewController.view;
    root.backgroundColor = UIColor.blackColor;
    [self.window makeKeyAndVisible];
    // The bar as the phone has it: graphite glass, a cover, two lines.
    self.card = [[UIView alloc] initWithFrame:CGRectMake(8, 300, W, H)];
    self.card.backgroundColor = [UIColor colorWithRed:0x26 / 255.0 green:0x28 / 255.0 blue:0x2E / 255.0 alpha:1];
    self.card.layer.cornerRadius = R;
    self.card.layer.cornerCurve = kCACornerCurveContinuous;
    [root addSubview:self.card];
    UIView *cover = [[UIView alloc] initWithFrame:CGRectMake(8, 8, 40, 40)];
    cover.backgroundColor = [UIColor colorWithRed:0.42 green:0.30 blue:0.26 alpha:1];
    cover.layer.cornerRadius = 9;
    [self.card addSubview:cover];
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(60, 9, 240, 20)];
    title.text = @"Psycho CEO";
    title.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    title.textColor = UIColor.whiteColor;
    [self.card addSubview:title];
    UILabel *artist = [[UILabel alloc] initWithFrame:CGRectMake(60, 28, 240, 18)];
    artist.text = @"Yeat";
    artist.font = [UIFont systemFontOfSize:14];
    artist.textColor = [UIColor colorWithWhite:1 alpha:0.65];
    [self.card addSubview:artist];
    self.rim = [[SGRRimProgress alloc] initWithFrame:self.card.bounds];
    self.rim.radius = R;
    [self.card addSubview:self.rim];
    [self.rim setProgress:0.4 thickness:2 playing:YES];
    [self.rim layoutIfNeeded];

    // Vesper's colour where Spotify had its green: a play button with Spotify's black glyph, and a switch.
    UIView *play = [[UIView alloc] initWithFrame:CGRectMake(24, 200, 56, 56)];
    play.backgroundColor = accent();
    play.layer.cornerRadius = 28;
    UIImageView *glyph = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"play.fill" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:22]]];
    glyph.tintColor = UIColor.blackColor;
    glyph.center = CGPointMake(29, 28);
    [play addSubview:glyph];
    [root addSubview:play];
    UISwitch *toggle = [[UISwitch alloc] initWithFrame:CGRectMake(100, 212, 51, 31)];
    toggle.onTintColor = accent();
    toggle.on = YES;
    [root addSubview:toggle];
    [self performSelector:@selector(playing) withObject:nil afterDelay:0.5];
    return YES;
}

- (void)playing {
    SGRRimProgress *rim = self.rim;
    CGRect box = CGPathGetPathBoundingBox(rim.playedLayer.path);
    CGFloat inset = SGRRimProgressInset + 1;
    BOOL edge = fabs(CGRectGetMinX(box) - inset) < 0.5 && fabs(CGRectGetMaxX(box) - (W - inset)) < 0.5 &&
                fabs(CGRectGetMaxY(box) - (H - inset)) < 0.5 && fabs(CGRectGetMinY(box) - (H - R)) < 0.5;
    BOOL same = CGPathEqualToPath(rim.playedLayer.path, rim.trackLayer.path);
    BOOL lit = fabs(rim.playedLayer.strokeEnd - 0.4) < 0.001 && fabs(rim.playedLayer.opacity - SGRRimProgressLit) < 0.01 && !rim.playedLayer.hidden;
    check(edge && same && lit, [NSString stringWithFormat:@"playing at 40%%: the line spans %@ (want x %.0f to %.0f, y %.0f to %.0f), on the track's path %d, played to %.3f at %.2f",
                                                          NSStringFromCGRect(box), inset, W - inset, H - R, H - inset, same, rim.playedLayer.strokeEnd, rim.playedLayer.opacity]);
    [self pixels];
}

- (void)pixels {
    SGRRimProgress *rim = self.rim;
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = 2;
    UIImage *image = [[[UIGraphicsImageRenderer alloc] initWithSize:rim.bounds.size format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [UIColor.blackColor setFill];
        UIRectFill(rim.bounds);
        [rim.layer renderInContext:context.CGContext];
    }];
    CGImageRef cg = image.CGImage;
    size_t w = CGImageGetWidth(cg), h = CGImageGetHeight(cg);
    uint8_t *px = calloc(w * h * 4, 1);
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = CGBitmapContextCreate(px, w, h, 8, w * 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    CGContextDrawImage(ctx, CGRectMake(0, 0, w, h), cg);
    CGContextRelease(ctx);
    // 40% of the line's length: round the corner (a quarter circle of 24 - 3), then along the bottom.
    CGFloat r = R - (SGRRimProgressInset + 1), corner = M_PI_2 * r, length = 2 * corner + (W - 2 * R);
    CGFloat split = R + (0.4 * length - corner);
    size_t lit = 0, litCorner = 0, litPast = 0, blue = 0, faint = 0;
    for (size_t y = 0; y < h; y++) for (size_t x = 0; x < w; x++) {
        uint8_t *p = px + (y * w + x) * 4;
        CGFloat px_x = x / 2.0, px_y = y / 2.0;
        BOOL bright = p[0] > 160 && p[1] > 160 && p[2] > 160;
        if (bright) {
            lit++;
            if (abs((int)p[2] - (int)p[0]) > 12) blue++;
            if (px_x < R && px_y < H - 8) litCorner++;
            if (px_x > split + 3) litPast++;
        }
        if (px_x > split + 20 && px_x < W - R && px_y > H - 4 && px_y < H - 2 && p[0] > 12 && p[0] < 70) faint++;
    }
    free(px);
    check(lit > 400 && litCorner > 20 && !litPast && !blue && faint > 100,
          [NSString stringWithFormat:@"drawn: %zu lit pixels (%zu up the left corner, %zu past 40%% at %.0f pt, %zu blue), the faint track %zu pixels past it",
                                     lit, litCorner, litPast, split, blue, faint]);

    [rim setProgress:0.4 thickness:2 playing:NO];
    [rim layoutIfNeeded];
    BOOL dims = fabs(rim.playedLayer.opacity - SGRRimProgressDimmed) < 0.01 && [rim.playedLayer animationForKey:@"vesper.rim.fade"] != nil;
    check(dims && fabs(rim.playedLayer.strokeEnd - 0.4) < 0.001, [NSString stringWithFormat:@"paused: the part played at %.2f, fading %d, still at %.3f",
                                                                  rim.playedLayer.opacity, [rim.playedLayer animationForKey:@"vesper.rim.fade"] != nil, rim.playedLayer.strokeEnd]);

    [rim.playedLayer removeAllAnimations];
    [rim setProgress:0.9 thickness:2 playing:YES];
    BOOL eased = [rim.playedLayer animationForKey:@"vesper.rim.ease"] != nil;
    [rim.playedLayer removeAllAnimations];
    [rim setProgress:0.905 thickness:2 playing:YES];
    BOOL ticked = [rim.playedLayer animationForKey:@"vesper.rim.ease"] == nil && fabs(rim.playedLayer.strokeEnd - 0.905) < 0.001;
    check(eased && ticked, [NSString stringWithFormat:@"a seek to 90%% eases %d; the tick to 90.5%% goes straight there %d", eased, ticked]);

    HarnessReduceMotion = YES;
    [rim setProgress:0.2 thickness:2 playing:YES];
    BOOL jumped = [rim.playedLayer animationForKey:@"vesper.rim.ease"] == nil && fabs(rim.playedLayer.strokeEnd - 0.2) < 0.001;
    check(jumped, [NSString stringWithFormat:@"Reduce Motion: a seek to 20%% jumps there %d", jumped]);
    HarnessReduceMotion = NO;

    [rim setProgress:0 thickness:2 playing:YES];
    BOOL noDot = rim.playedLayer.hidden && !rim.hidden;
    [rim setProgress:0.5 thickness:0 playing:YES];
    BOOL gone = rim.hidden;
    check(noDot && gone, [NSString stringWithFormat:@"at the start the part played hidden %d (the track shown %d); thickness 0 hides it %d", rim.playedLayer.hidden, !rim.hidden, gone]);

    CGFloat hue = 0, saturation = 0, brightness = 0, alpha = 0;
    [accent() getHue:&hue saturation:&saturation brightness:&brightness alpha:&alpha];
    CGFloat contrast = (luminance(accent()) + 0.05) / 0.05;
    check(saturation < 0.35 && brightness > 0.8 && contrast >= 7,
          [NSString stringWithFormat:@"Vesper's colour #%06X: saturation %.2f (under 0.35), brightness %.2f (over 0.80), black on it %.1f:1 (7 at least)",
                                     (unsigned)SGRVesperAccentRGB, saturation, brightness, contrast]);

    [rim.playedLayer removeAllAnimations];
    [rim setProgress:0.4 thickness:2 playing:YES];
    [rim layoutIfNeeded];
    NSLog(@"[harness] keep the screenshot");
    NSLog(@"[harness] rim checks: %lu of %lu right -- %@", (unsigned long)(checks - failures), (unsigned long)checks, failures ? @"FAIL" : @"PASS");
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(HarnessDelegate.class));
    }
}
