// Vesper's look, Vesper's choice (Core/SGPrefs.m SGLookFixed; the owner asked on 12 December 2026 for fewer knobs and
// one look). Before the code starts, an earlier build's choices are stored: an orange accent, the playing sign off,
// a shader, a lyrics font, Spotify's green in the native look; and one setting that stays a choice (the tab bar's
// profile photo). Checks:
//   1 at launch those look choices are cleared from the store, and the log names them
//   2 read, they give the app's defaults: the accent reads as the default asked for, the playing sign on
//   3 set again, they are ignored
//   4 a setting that is not about the look is stored and read as before
// The log ends with "fixedlook checks: n of 4 right -- PASS".
#import <UIKit/UIKit.h>
#import "Core/SGPrefs.h"

static NSMutableArray<NSString *> *Logged;

void SGLogMessage(NSString *message) {
    NSLog(@"[harness] tweak: %@", message);
    if (!Logged) Logged = [NSMutableArray array];
    [Logged addObject:message];
}

static NSString *const kProfile = @"spotifyglass.redesign.navbar.profilePhoto";

__attribute__((constructor(101))) static void storeEarlierChoices(void) {
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    [store setInteger:0xFF8800 forKey:@"spotifyglass.redesign.accent"];
    [store setBool:NO forKey:@"spotifyglass.redesign.playingsign"];
    [store setInteger:3 forKey:@"spotifyglass.redesign.player.shader"];
    [store setObject:@"Avenir" forKey:@"spotifyglass.redesign.lyricsFont"];
    [store setInteger:-1 forKey:@"spotifyglass.accent"];
    [store setBool:NO forKey:kProfile];
    [store removeObjectForKey:SGKeyStock];
}

static NSUInteger checks, failures;

static void check(BOOL right, NSString *what) {
    checks++;
    if (!right) failures++;
    NSLog(@"[harness] check %lu %@ -- %@", (unsigned long)checks, what, right ? @"ok" : @"WRONG");
}

@interface HarnessDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation HarnessDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [UIViewController new];
    [self.window makeKeyAndVisible];
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;

    NSArray<NSString *> *earlier = @[@"spotifyglass.redesign.accent", @"spotifyglass.redesign.playingsign", @"spotifyglass.redesign.player.shader",
                                     @"spotifyglass.redesign.lyricsFont", @"spotifyglass.accent"];
    NSMutableArray<NSString *> *left = [NSMutableArray array];
    for (NSString *key in earlier) if ([store objectForKey:key]) [left addObject:key];
    NSString *line = nil;
    for (NSString *logged in Logged) if ([logged hasPrefix:@"look: 5 choices of an earlier build cleared"]) line = logged;
    BOOL named = YES;
    for (NSString *key in earlier) named = named && [line containsString:key];
    check(!left.count && named, [NSString stringWithFormat:@"an earlier build's look choices cleared at launch: still stored %@; logged %@",
                                                           left.count ? [left componentsJoinedByString:@", "] : @"none", line ?: @"nothing"]);

    NSInteger accent = SGInt(@"spotifyglass.redesign.accent", 0x4F72DB);
    BOOL sign = SGFlag(@"spotifyglass.redesign.playingsign", YES);
    check(accent == 0x4F72DB && sign && SGLookFixed(@"spotifyglass.redesign.accent") && SGLookFixed(@"spotifyglass.amoled"),
          [NSString stringWithFormat:@"read, they give the defaults: accent #%06lX, playing sign %d", (long)accent, sign]);

    SGSetInt(@"spotifyglass.redesign.accent", 0x00FF00);
    SGSetEnabled(@"spotifyglass.redesign.playingsign", NO);
    BOOL ignored = ![store objectForKey:@"spotifyglass.redesign.accent"] && ![store objectForKey:@"spotifyglass.redesign.playingsign"] &&
                   SGInt(@"spotifyglass.redesign.accent", 0x4F72DB) == 0x4F72DB && SGFlag(@"spotifyglass.redesign.playingsign", YES);
    check(ignored, [NSString stringWithFormat:@"set again, ignored: accent stored %@, playing sign stored %@",
                                              [store objectForKey:@"spotifyglass.redesign.accent"] ?: @"nothing",
                                              [store objectForKey:@"spotifyglass.redesign.playingsign"] ?: @"nothing"]);

    BOOL before = SGFlag(kProfile, YES);
    SGSetEnabled(kProfile, YES);
    BOOL after = SGFlag(kProfile, NO);
    check(!before && after && !SGLookFixed(kProfile), [NSString stringWithFormat:@"a choice that is not the look still works: stored off %d, set on %d",
                                                                                  !before, after]);
    NSLog(@"[harness] fixedlook checks: %lu of %lu right -- %@", (unsigned long)(checks - failures), (unsigned long)checks, failures ? @"FAIL" : @"PASS");
    return YES;
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(HarnessDelegate.class));
    }
}
