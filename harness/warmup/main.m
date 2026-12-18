// Shared/Performance/SGSwiftWarmup.m over real Swift types (types.swift, in Frameworks/WarmupTypes.framework):
//   1. which images it takes: the app's own binary and frameworks, not Vesper's libraries or anything outside the app;
//   2. run over the framework: the 35 non-generic conformances looked up, the 2 generic ones left out, in one image;
//   3. out of time: stopped, and said so;
//   4. the crash guard: one unfinished warm-up is let go, a second in a row turns the switch off; off, it does nothing;
//   5. it runs off the main thread as the app opens, which keeps going (a frame comes while it works).
#import <UIKit/UIKit.h>
#import <dlfcn.h>
#import <QuartzCore/QuartzCore.h>
#import "Shared/Performance/SGSwiftWarmup.h"

NSMutableArray<NSString *> *HarnessLog;
static NSUInteger sg_checks, sg_failures;

static void check(NSString *name, BOOL ok, NSString *detail) {
    sg_checks++;
    if (!ok) sg_failures++;
    NSLog(@"[harness] check %lu %@: %@ -- %@", (unsigned long)sg_checks, name, detail, ok ? @"ok" : @"WRONG");
}

static NSString *lastLog(NSString *prefix) {
    NSString *found = nil;
    @synchronized (HarnessLog) {
        for (NSString *line in HarnessLog) if ([line hasPrefix:prefix]) found = line;
    }
    return found;
}

@interface HarnessDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation HarnessDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [UIViewController new];
    self.window.rootViewController.view.backgroundColor = UIColor.blackColor;
    [self.window makeKeyAndVisible];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ [self run]; });
    return YES;
}

- (void)run {
    NSString *bundle = NSBundle.mainBundle.bundlePath;
    NSString *app = @"/var/containers/Bundle/Application/X/Spotify.app";
    BOOL takes = SGSwiftWarmupTakesImage([app stringByAppendingString:@"/Spotify"], app) &&
                 SGSwiftWarmupTakesImage([app stringByAppendingString:@"/Frameworks/SpotifyShared.framework/SpotifyShared"], app) &&
                 !SGSwiftWarmupTakesImage([app stringByAppendingString:@"/Frameworks/spotifyglass.dylib"], app) &&
                 !SGSwiftWarmupTakesImage([app stringByAppendingString:@"/Frameworks/TaurusX.dylib"], app) &&
                 !SGSwiftWarmupTakesImage(@"/usr/lib/swift/libswiftCore.dylib", app) &&
                 !SGSwiftWarmupTakesImage(@"/var/containers/Bundle/Application/X/Spotify.apps/Other", app);
    check(@"the images it takes", takes, @"the app's binary and frameworks, not Vesper's libraries or others");

    NSString *types = [bundle stringByAppendingPathComponent:@"Frameworks/WarmupTypes.framework/WarmupTypes"];
    void *handle = dlopen(types.fileSystemRepresentation, RTLD_NOW);
    check(@"the Swift types loaded", handle != NULL, handle ? types.lastPathComponent : @(dlerror() ?: "?"));

    SGSwiftWarmupResult result = SGSwiftWarmupRun(bundle, 30);
    NSString *line = lastLog(@"warmup: ") ?: @"no line";
    check(@"looked up over the framework", result.finished && result.images == 1 && result.records == 37 && result.primed == 35 &&
              result.generic == 2 && result.failed == 0 && [line containsString:@"35 conformance(s) looked up"] &&
              [line containsString:@"WarmupTypes"],
          line);

    SGSwiftWarmupResult late = SGSwiftWarmupRun(bundle, -1);
    NSString *lateLine = lastLog(@"warmup: ") ?: @"no line";
    check(@"out of time", !late.finished && late.primed == 0 && [lateLine containsString:@"stopped at the"], lateLine);

    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults removeObjectForKey:SGKeySwiftWarmup];
    [defaults removeObjectForKey:SGKeySwiftWarmupUnfinished];
    [defaults removeObjectForKey:SGKeySwiftWarmupRunning];
    BOOL fresh = SGSwiftWarmupShouldStart();
    BOOL marked = [[defaults stringForKey:SGKeySwiftWarmupRunning] isEqualToString:@"starting"];
    [defaults setObject:@"WarmupTypes record 3 of 37" forKey:SGKeySwiftWarmupRunning];   // a launch ended in it
    BOOL again = SGSwiftWarmupShouldStart();
    NSString *againLine = lastLog(@"warmup: ") ?: @"";
    [defaults setObject:@"WarmupTypes record 3 of 37" forKey:SGKeySwiftWarmupRunning];   // and the next
    BOOL third = SGSwiftWarmupShouldStart();
    NSString *offLine = lastLog(@"warmup: ") ?: @"";
    BOOL switchedOff = ![defaults boolForKey:SGKeySwiftWarmup] && [defaults objectForKey:SGKeySwiftWarmup] != nil;
    BOOL stillOff = SGSwiftWarmupShouldStart();
    check(@"the crash guard", fresh && marked && again && [againLine containsString:@"running again"] && !third && switchedOff &&
              [offLine containsString:@"turned off, the last 2 did not finish"] && [offLine containsString:@"record 3 of 37"] && !stillOff,
          [NSString stringWithFormat:@"fresh %d marked %d again %d third %d off %d still %d | %@ | %@", fresh, marked, again, third,
           switchedOff, stillOff, againLine, offLine]);

    // As the app opens: switched on again, started, and the main thread free meanwhile.
    [defaults removeObjectForKey:SGKeySwiftWarmup];
    [defaults removeObjectForKey:SGKeySwiftWarmupUnfinished];
    [defaults removeObjectForKey:SGKeySwiftWarmupRunning];
    @synchronized (HarnessLog) { [HarnessLog removeAllObjects]; }
    CFTimeInterval began = CACurrentMediaTime();
    SGSwiftWarmupStart();
    CFTimeInterval returned = CACurrentMediaTime() - began;
    [self waitForStart:began returnedIn:returned tries:40];
}

- (void)waitForStart:(CFTimeInterval)began returnedIn:(CFTimeInterval)returned tries:(NSUInteger)tries {
    NSString *line = lastLog(@"warmup: ");
    BOOL cleared = [NSUserDefaults.standardUserDefaults stringForKey:SGKeySwiftWarmupRunning] == nil;
    if ((!line || !cleared) && tries > 0) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [self waitForStart:began returnedIn:returned tries:tries - 1];
        });
        return;
    }
    check(@"started as the app opens, off the main thread", line && [line containsString:@"35 conformance(s)"] && cleared &&
              returned < 0.05,
          [NSString stringWithFormat:@"returned in %.1f ms, done after %.0f ms, running mark cleared %d: %@", returned * 1000,
           (CACurrentMediaTime() - began) * 1000, cleared, line ?: @"no line"]);
    NSLog(@"[harness] warmup checks: %lu of %lu right -- %@", (unsigned long)(sg_checks - sg_failures), (unsigned long)sg_checks,
          sg_failures ? @"FAIL" : @"PASS");
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        HarnessLog = [NSMutableArray array];
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(HarnessDelegate.class));
    }
}
