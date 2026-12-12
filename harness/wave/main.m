// The playing bar's progress as Vesper's wave (Redesigned/Kit/SGRWaveProgress.m), in a bar 386 x 56 as the playing
// bar's card is. Checks:
//   1 playing at 40%: the wave covers the part played (to 40% of the track) and swings the wave's height either side
//   2 ...and moves: a travel animation is on it, and its presentation moves between two moments
//   3 paused: the wave lies flat and stops
//   4 Reduce Motion: playing, it swings but does not move
//   5 drawn: the accent's blue on the part played, none past it (only the faint track there)
//   6 thickness 0: nothing shows
// The log ends with "wave checks: n of 6 right -- PASS".
#import <UIKit/UIKit.h>
#import "Redesigned/Kit/SGRWaveProgress.h"

void SGLogMessage(NSString *message) { NSLog(@"[harness] tweak: %@", message); }
UIColor *SGRAccent(void) { return [UIColor colorWithRed:0x4F / 255.0 green:0x72 / 255.0 blue:0xDB / 255.0 alpha:1]; }
static BOOL HarnessReduceMotion;
BOOL SGRReduceMotion(void) { return HarnessReduceMotion; }

static NSUInteger checks, failures;

static void check(BOOL right, NSString *what) {
    checks++;
    if (!right) failures++;
    NSLog(@"[harness] check %lu %@ -- %@", (unsigned long)checks, what, right ? @"ok" : @"WRONG");
}

@interface HarnessDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) SGRWaveProgress *wave;
@end

@implementation HarnessDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [UIViewController new];
    self.window.rootViewController.view.backgroundColor = UIColor.blackColor;
    [self.window makeKeyAndVisible];
    self.wave = [[SGRWaveProgress alloc] initWithFrame:CGRectMake(8, 300, 386, 56)];
    [self.window.rootViewController.view addSubview:self.wave];
    [self.wave setProgress:0.4 thickness:2 playing:YES];
    [self.wave layoutIfNeeded];
    [self performSelector:@selector(playing) withObject:nil afterDelay:0.6];
    return YES;
}

static CGRect pathBox(CAShapeLayer *layer) {
    return layer.path ? CGPathGetPathBoundingBox(layer.path) : CGRectNull;
}

- (void)playing {
    SGRWaveProgress *wave = self.wave;
    CGFloat track = 386 - 16;
    CGRect clip = wave.playedClip.frame;
    CGRect box = pathBox(wave.waveLayer);
    BOOL covers = fabs(clip.size.width - (track * 0.4 + 2)) < 1 && clip.origin.x <= 8;
    BOOL swings = fabs(box.size.height - 2 * SGRWaveProgressAmplitude) < 0.3;
    check(covers && swings, [NSString stringWithFormat:@"playing at 40%%: played part %.1f pt wide (want %.1f), the wave %.2f pt high (want %.1f)",
                                                       clip.size.width, track * 0.4 + 2, box.size.height, 2 * SGRWaveProgressAmplitude]);
    CGFloat first = wave.waveLayer.presentationLayer.transform.m41;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        CGFloat second = wave.waveLayer.presentationLayer.transform.m41;
        BOOL animated = [wave.waveLayer animationForKey:@"vesper.wave.travel"] != nil;
        check(animated && fabs(second - first) > 0.5, [NSString stringWithFormat:@"it moves: travel animation %d, moved %.2f pt in 0.3 s", animated, second - first]);
        [self pixels];
    });
}

- (void)pixels {
    SGRWaveProgress *wave = self.wave;
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = 2;
    UIImage *image = [[[UIGraphicsImageRenderer alloc] initWithSize:wave.bounds.size format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [UIColor.blackColor setFill];
        UIRectFill(wave.bounds);
        [wave.layer renderInContext:context.CGContext];
    }];
    CGImageRef cg = image.CGImage;
    size_t w = CGImageGetWidth(cg), h = CGImageGetHeight(cg);
    uint8_t *px = calloc(w * h * 4, 1);
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = CGBitmapContextCreate(px, w, h, 8, w * 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    CGContextDrawImage(ctx, CGRectMake(0, 0, w, h), cg);
    CGContextRelease(ctx);
    size_t split = (size_t)((8 + 370 * 0.4 + 4) * 2), blueBefore = 0, blueAfter = 0;
    for (size_t y = 0; y < h; y++) for (size_t x = 0; x < w; x++) {
        uint8_t *p = px + (y * w + x) * 4;
        BOOL blue = p[2] > 150 && p[2] > p[0] + 60;
        if (blue && x < split) blueBefore++;
        if (blue && x > split + 4) blueAfter++;
    }
    free(px);
    check(blueBefore > 200 && blueAfter == 0, [NSString stringWithFormat:@"drawn: %zu blue pixels on the part played, %zu past it", blueBefore, blueAfter]);

    [wave setProgress:0.4 thickness:2 playing:NO];
    [wave layoutIfNeeded];
    CGRect box = pathBox(wave.waveLayer);
    BOOL stopped = [wave.waveLayer animationForKey:@"vesper.wave.travel"] == nil;
    check(box.size.height < 0.01 && stopped, [NSString stringWithFormat:@"paused: the wave %.2f pt high, moving %d", box.size.height, !stopped]);

    HarnessReduceMotion = YES;
    [wave setProgress:0.5 thickness:2 playing:YES];
    [wave layoutIfNeeded];
    box = pathBox(wave.waveLayer);
    BOOL still = [wave.waveLayer animationForKey:@"vesper.wave.travel"] == nil;
    check(fabs(box.size.height - 2 * SGRWaveProgressAmplitude) < 0.3 && still,
          [NSString stringWithFormat:@"Reduce Motion: swings %.2f pt, moving %d", box.size.height, !still]);

    [wave setProgress:0.5 thickness:0 playing:YES];
    check(wave.hidden, [NSString stringWithFormat:@"thickness 0: hidden %d", wave.hidden]);
    NSLog(@"[harness] wave checks: %lu of %lu right -- %@", (unsigned long)(checks - failures), (unsigned long)checks, failures ? @"FAIL" : @"PASS");
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(HarnessDelegate.class));
    }
}
