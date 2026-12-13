// What App/WhatsNew.m and App/About/Update.m call outside themselves: the page colours, the top controller, LiveContainer,
// the log, the display face and the text page.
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
BOOL SGCanRelaunch(void) { return NO; }
BOOL SGRelaunch(void) { return NO; }
BOOL SGRelaunchToList(void) { return NO; }
NSURL *SGRelaunchURL(void) { return nil; }
void SGSignForLiveContainer(NSArray<NSString *> *paths, void (^done)(BOOL ok, NSString *why)) { if (done) done(NO, @"harness"); }
NSArray<NSString *> *SGTweakLibraries(BOOL unloadedOnly) { return @[]; }
UIFont *SGRDisplayFont(UIFontTextStyle style, UIFontWeight weight, UIContentSizeCategory largest) {
    UIFontDescriptor *serif = [[UIFont systemFontOfSize:28 weight:weight].fontDescriptor fontDescriptorWithDesign:UIFontDescriptorSystemDesignSerif];
    return [UIFont fontWithDescriptor:serif size:28];
}
UIViewController *SGTextLogPage(NSString *title, NSString *(^source)(void)) {
    UIViewController *page = [UIViewController new];
    page.title = title;
    return page;
}
