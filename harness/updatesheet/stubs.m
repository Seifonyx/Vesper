// What App/About/Update.m calls outside itself: the page colours, the top controller, LiveContainer, the log.
#import <UIKit/UIKit.h>

void SGLogMessage(NSString *message) { NSLog(@"[harness] tweak: %@", message); }
void SGBlackBoxLeaving(NSString *why) {}
UIColor *SGGrey(void) { return [UIColor colorWithWhite:0.7 alpha:1]; }
UIColor *SGGreen(void) { return [UIColor colorWithRed:0.12 green:0.84 blue:0.38 alpha:1]; }
UIColor *SGOnAccent(void) { return UIColor.blackColor; }
UIColor *SGRed(void) { return UIColor.systemRedColor; }
UIColor *SGCardBackground(void) { return [UIColor colorWithWhite:0.09 alpha:1]; }
void SGOpenURL(NSString *url) {}
UIViewController *SGTopController(void) {
    UIViewController *top = UIApplication.sharedApplication.connectedScenes.allObjects.firstObject
        ? ((UIWindowScene *)UIApplication.sharedApplication.connectedScenes.allObjects.firstObject).windows.firstObject.rootViewController : nil;
    while (top.presentedViewController) top = top.presentedViewController;
    return top;
}
// LiveContainer, as main.m sets it: whether it can open the app again, whether its signer succeeds, and what was
// signed and reopened.
BOOL gHarnessInLiveContainer, gHarnessSignWorks;
NSArray<NSString *> *gHarnessSigned;
NSUInteger gHarnessRelaunches;
BOOL SGCanRelaunch(void) { return gHarnessInLiveContainer; }
BOOL SGRelaunch(void) { gHarnessRelaunches++; return gHarnessInLiveContainer; }
BOOL SGRelaunchToList(void) { return NO; }
NSURL *SGRelaunchURL(void) { return [NSURL URLWithString:@"livecontainer://livecontainer-launch?bundle-name=harness"]; }
void SGSignForLiveContainer(NSArray<NSString *> *paths, void (^done)(BOOL ok, NSString *why)) {
    gHarnessSigned = [paths copy];
    BOOL works = gHarnessSignWorks;
    dispatch_async(dispatch_get_main_queue(), ^{ if (done) done(works, works ? nil : @"no LiveContainer certificate"); });
}
NSArray<NSString *> *SGTweakLibraries(BOOL unloadedOnly) { return @[]; }
