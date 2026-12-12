// Boost (Shared/AudioBoost/SGBoostDSP.m): songs made louder without crackling, measured on the sound itself at
// 48 kHz, in buffers of 512 as Spotify's output renders. Checks:
//   1 a quiet tone (-20 dB) boosted +12 dB comes out 12 dB louder, untouched by the limiter
//   2 a tone at full scale boosted +12 dB never goes over the ceiling (-1 dB), from its first sample on
//   3 ...and once settled it is still the same clean tone: what is left after taking the tone away is 40 dB under it
//   4 a drum hit out of silence (a full-scale click, then a burst) never goes over the ceiling either
//   5 dragging the gain 0 -> +12 -> 0 dB while a tone plays: no sample-to-sample jump bigger than the tone's own
//     (a jump is a click)
//   6 at 0 dB, once settled, the sound passes exactly as it came (not a bit changed)
//   7 Spotify's program is found by its file under LiveContainer, where it is not the first program image: the
//     image whose file is named is chosen (here a library already loaded), and with none named the first program
// The log ends with "boost checks: n of 7 right -- PASS".
#import <UIKit/UIKit.h>
#import <dlfcn.h>
#import <mach-o/dyld.h>
#import "Core/SGRebind.h"
#import "Shared/AudioBoost/SGBoostDSP.h"

void SGLogMessage(NSString *message) { NSLog(@"[harness] tweak: %@", message); }

static const double kRate = 48000;
static const uint32_t kBuffer = 512;
static NSUInteger checks, failures;

static void check(BOOL right, NSString *what) {
    checks++;
    if (!right) failures++;
    NSLog(@"[harness] check %lu %@ -- %@", (unsigned long)checks, what, right ? @"ok" : @"WRONG");
}

static double db(double value) { return 20 * log10(fmax(value, 1e-12)); }

// `seconds` of a 1 kHz tone at `level` (linear) through the boost, in buffers; the output in `out` (frames long).
static void run(SGBoost *boost, double level, double seconds, float *left, float *right) {
    uint32_t frames = (uint32_t)(seconds * kRate);
    for (uint32_t i = 0; i < frames; i++) left[i] = right[i] = (float)(level * sin(2 * M_PI * 1000 * i / kRate));
    for (uint32_t at = 0; at < frames; at += kBuffer) SGBoostProcess(boost, left + at, right + at, MIN(kBuffer, frames - at));
}

// The loudest sample; a sample that is not a number counts as the loudest there is (fmax would pass over it).
static double peak(const float *samples, uint32_t from, uint32_t to) {
    double most = 0;
    for (uint32_t i = from; i < to; i++) most = isfinite(samples[i]) ? fmax(most, fabs(samples[i])) : INFINITY;
    return most;
}

// Where the loudest sample is, and how many are not numbers, for the check's line.
static NSString *where(const float *samples, uint32_t count) {
    double most = -1;
    uint32_t at = 0, broken = 0;
    for (uint32_t i = 0; i < count; i++) {
        if (!isfinite(samples[i])) { broken++; continue; }
        if (fabs(samples[i]) > most) { most = fabs(samples[i]); at = i; }
    }
    return [NSString stringWithFormat:@"loudest at sample %u (%.4f), %u not numbers", at, most, broken];
}

// How far the samples are from the best-fitting 1 kHz tone, in dB under that tone (whole periods only).
static double residualUnder(const float *samples, uint32_t from, uint32_t count) {
    double s = 0, c = 0;
    for (uint32_t i = 0; i < count; i++) {
        double t = 2 * M_PI * 1000 * (from + i) / kRate;
        s += samples[from + i] * sin(t);
        c += samples[from + i] * cos(t);
    }
    s *= 2.0 / count;
    c *= 2.0 / count;
    double tone = 0, rest = 0;
    for (uint32_t i = 0; i < count; i++) {
        double t = 2 * M_PI * 1000 * (from + i) / kRate, fit = s * sin(t) + c * cos(t);
        tone += fit * fit;
        rest += (samples[from + i] - fit) * (samples[from + i] - fit);
    }
    return 10 * log10(tone / fmax(rest, 1e-20));
}

@interface HarnessDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation HarnessDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [UIViewController new];
    [self.window makeKeyAndVisible];
    [self performSelector:@selector(runChecks) withObject:nil afterDelay:0.5];
    return YES;
}

- (void)runChecks {
    uint32_t n = (uint32_t)(3 * kRate);
    float *left = calloc(n, sizeof(float)), *right = calloc(n, sizeof(float));
    double ceiling = pow(10, SGBoostCeilingDB / 20) + 1e-6;

    // 1: quiet tone, +12 dB.
    SGBoost *boost = SGBoostCreate(kRate);
    SGBoostSetGain(boost, 12);
    run(boost, pow(10, -20 / 20.0), 1, left, right);
    double settled = db(peak(left, (uint32_t)(0.5 * kRate), (uint32_t)kRate));
    double reduction = SGBoostTakeReductionDB(boost);
    check(fabs(settled - (-8)) < 0.2 && reduction < 0.01,
          [NSString stringWithFormat:@"a -20 dB tone boosted +12 dB comes out at %.2f dB (want -8), the limiter took %.2f dB", settled, reduction]);
    SGBoostDestroy(boost);

    // 2 and 3: full-scale tone, +12 dB.
    boost = SGBoostCreate(kRate);
    SGBoostSetGain(boost, 12);
    run(boost, 1.0, 2, left, right);
    double loudest = fmax(peak(left, 0, (uint32_t)(2 * kRate)), peak(right, 0, (uint32_t)(2 * kRate)));
    check(loudest <= ceiling, [NSString stringWithFormat:@"a full-scale tone boosted +12 dB: loudest sample %.3f dB (ceiling %.1f dB); %@",
                                                        db(loudest), SGBoostCeilingDB, where(left, (uint32_t)(2 * kRate))]);
    double clean = residualUnder(left, (uint32_t)kRate, (uint32_t)(0.5 * kRate));
    double level = db(peak(left, (uint32_t)kRate, (uint32_t)(1.5 * kRate)));
    check(clean > 40, [NSString stringWithFormat:@"settled, it is the same clean tone at %.2f dB: what is not the tone is %.1f dB under it (want over 40)",
                                                 level, clean]);
    SGBoostDestroy(boost);

    // 4: silence, then a full-scale click and a burst of noise.
    boost = SGBoostCreate(kRate);
    SGBoostSetGain(boost, 12);
    uint32_t frames = (uint32_t)kRate;
    srand48(7);
    for (uint32_t i = 0; i < frames; i++) {
        double value = 0;
        if (i == 24000) value = 1;
        else if (i == 24001) value = -1;
        else if (i > 30000 && i < 36000) value = (drand48() * 2 - 1) * exp(-(i - 30000) / 2000.0);
        left[i] = (float)value;
        right[i] = (float)(-value);
    }
    for (uint32_t at = 0; at < frames; at += kBuffer) SGBoostProcess(boost, left + at, right + at, MIN(kBuffer, frames - at));
    loudest = fmax(peak(left, 0, frames), peak(right, 0, frames));
    check(loudest <= ceiling, [NSString stringWithFormat:@"a click and a burst out of silence boosted +12 dB: loudest sample %.3f dB; left %@; right %@",
                                                        db(loudest), where(left, frames), where(right, frames)]);
    SGBoostDestroy(boost);

    // 5: the gain dragged while a -12 dB tone plays.
    boost = SGBoostCreate(kRate);
    double amplitude = pow(10, -12 / 20.0);
    frames = (uint32_t)(3 * kRate);
    for (uint32_t i = 0; i < frames; i++) left[i] = right[i] = (float)(amplitude * sin(2 * M_PI * 1000 * i / kRate));
    double steps[] = {0, 3, 6, 12, 12, 8, 4, 0, 0, 0, 12, 0};
    uint32_t perStep = frames / (uint32_t)(sizeof steps / sizeof *steps);
    for (uint32_t at = 0; at < frames; at += kBuffer) {
        SGBoostSetGain(boost, steps[MIN(at / perStep, (uint32_t)(sizeof steps / sizeof *steps) - 1)]);
        SGBoostProcess(boost, left + at, right + at, MIN(kBuffer, frames - at));
    }
    double jump = 0;
    for (uint32_t i = 1; i < frames; i++) jump = fmax(jump, fabs(left[i] - left[i - 1]));
    // The tone's own largest step at the loudest it gets (+12 dB, under the ceiling), with room for the crossfades.
    double natural = 2 * sin(M_PI * 1000 / kRate) * fmin(amplitude * 4, 0.9);
    check(jump <= natural * 1.25, [NSString stringWithFormat:@"the gain dragged 0 -> +12 -> 0 dB and back: largest step %.4f, the tone's own %.4f",
                                                             jump, natural]);

    // 6: back at 0 dB and settled: untouched.
    SGBoostSetGain(boost, 0);
    run(boost, 0.3, 2.5, left, right);
    uint32_t tail = (uint32_t)(0.1 * kRate);
    float *expect = calloc(tail, sizeof(float));
    for (uint32_t i = 0; i < tail; i++) expect[i] = (float)(0.3 * sin(2 * M_PI * 1000 * i / kRate));
    float *probe = calloc(tail, sizeof(float));
    memcpy(probe, expect, tail * sizeof(float));
    SGBoostProcess(boost, probe, probe, tail);
    BOOL same = memcmp(probe, expect, tail * sizeof(float)) == 0;
    check(same && !SGBoostActive(boost), [NSString stringWithFormat:@"at 0 dB once settled the sound passes exactly: identical %d, off %d",
                                                                    same, !SGBoostActive(boost)]);
    SGBoostDestroy(boost);
    free(expect);
    free(probe);

    // 7: the image looked in.
    Dl_info info;
    dladdr((const void *)NSLog, &info);
    int32_t named = SGRebindTargetImage(info.dli_fname);
    int32_t first = SGRebindTargetImage(NULL);
    int32_t mine = SGRebindTargetImage(NSBundle.mainBundle.executablePath.fileSystemRepresentation);
    const char *namedFile = named >= 0 ? _dyld_get_image_name((uint32_t)named) : "none";
    BOOL rightNamed = named >= 0 && strcmp(namedFile, info.dli_fname) == 0 && named != first;
    BOOL rightFirst = first >= 0 && _dyld_get_image_header((uint32_t)first)->filetype == MH_EXECUTE && mine == first;
    check(rightNamed && rightFirst, [NSString stringWithFormat:@"the image named (%s) is image %d (%s); none named, the first program %d; this app's own %d",
                                                               info.dli_fname, named, namedFile, first, mine]);
    free(left);
    free(right);
    NSLog(@"[harness] boost checks: %lu of %lu right -- %@", (unsigned long)(checks - failures), (unsigned long)checks, failures ? @"FAIL" : @"PASS");
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(HarnessDelegate.class));
    }
}
