// Shared/SongCuts, parts of a song cut out:
//   1. tidied: sorted, overlapping and touching parts joined, kept inside the song, too short ones left out, at most 12;
//   2. where the song goes: inside a part to its end, before it on, parts back to back followed along, to the end next;
//   3. in words; 4. stored per song, and taken away; 5. the watcher against a stand-in player: a jump over a part, not
//   again at once, the end of the song to the next one, a repeated song back to its start, a paused song left alone;
//   6. the editor sheet: the part made, cut, listed, put back (screenshot kept).
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Shared/SongCuts/SGSongCuts.h"
#import "Shared/SongCuts/SGSongCutsEditor.h"

@interface HarnessOptions : NSObject
@property (nonatomic) BOOL repeatingTrack;
@end
@interface HarnessTrack : NSObject
@property (nonatomic, strong) id URI;
@property (nonatomic, copy) NSString *trackTitle, *artistName;
@end
@interface HarnessState : NSObject
@property (nonatomic, strong) HarnessTrack *track;
@property (nonatomic, strong) HarnessOptions *options;
@property (nonatomic) BOOL isPaused, isPlaying;
@property (nonatomic) double position, duration;
@end
@interface HarnessPlayer : NSObject
@property (nonatomic, strong) NSMutableArray<NSString *> *asked;
@end
extern HarnessState *HarnessPlaying;
extern HarnessPlayer *HarnessThePlayer;
void HarnessTellObservers(void);

static NSUInteger sg_checks, sg_failures;
static void check(NSString *name, BOOL ok, NSString *detail) {
    sg_checks++;
    if (!ok) sg_failures++;
    NSLog(@"[harness] check %lu %@: %@ -- %@", (unsigned long)sg_checks, name, detail, ok ? @"ok" : @"WRONG");
}

static void after(double seconds, dispatch_block_t block) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(seconds * NSEC_PER_SEC)), dispatch_get_main_queue(), block);
}

static NSString *words(NSArray *cuts) {
    NSMutableArray *parts = [NSMutableArray array];
    for (NSArray<NSNumber *> *cut in cuts) [parts addObject:[NSString stringWithFormat:@"%g-%g", cut[0].doubleValue, cut[1].doubleValue]];
    return [parts componentsJoinedByString:@" "];
}

static void collect(UIView *view, NSMutableArray<NSString *> *texts) {
    if ([view isKindOfClass:UILabel.class] && ((UILabel *)view).text.length && !view.hidden) [texts addObject:((UILabel *)view).text];
    if ([view isKindOfClass:UIButton.class] && ((UIButton *)view).configuration.title.length) [texts addObject:((UIButton *)view).configuration.title];
    for (UIView *sub in view.subviews) collect(sub, texts);
}

@interface HarnessDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation HarnessDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [UIViewController new];
    self.window.rootViewController.view.backgroundColor = UIColor.blackColor;
    self.window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    [self.window makeKeyAndVisible];
    [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeySongCuts];
    HarnessThePlayer = [HarnessPlayer new];
    HarnessPlaying = [HarnessState new];
    HarnessPlaying.options = [HarnessOptions new];
    HarnessPlaying.track = [HarnessTrack new];
    HarnessPlaying.track.URI = @"spotify:track:harness1";
    HarnessPlaying.track.trackTitle = @"Headlights";
    HarnessPlaying.track.artistName = @"The Drivers";
    HarnessPlaying.duration = 200;
    HarnessPlaying.position = 61.2;
    HarnessPlaying.isPlaying = YES;
    after(0.4, ^{ [self rules]; });
    return YES;
}

- (void)rules {
    NSArray *tidy = SGSongCutsTidy(@[@[@50, @40], @[@10, @20], @[@20, @25], @[@30, @30.2], @[@-5, @2], @[@190, @199.5], @[@"x", @1]], 200);
    check(@"tidied", [words(tidy) isEqualToString:@"0-2 10-25 40-50 190-200"], words(tidy));
    NSMutableArray *many = [NSMutableArray array];
    for (int i = 0; i < 20; i++) [many addObject:@[@(i * 5), @(i * 5 + 2)]];
    check(@"at most 12 parts", SGSongCutsTidy(many, 0).count == 12, [NSString stringWithFormat:@"%lu", (unsigned long)SGSongCutsTidy(many, 0).count]);

    NSArray *cuts = SGSongCutsTidy(@[@[@0, @8], @[@60, @70], @[@70.04, @80], @[@180, @200]], 200);
    double inside = SGSongCutsJumpFrom(cuts, 62, 200), before = SGSongCutsJumpFrom(cuts, 59, 200), atStart = SGSongCutsJumpFrom(cuts, 0, 200);
    double nearEnd = SGSongCutsJumpFrom(cuts, 79.9, 200), outro = SGSongCutsJumpFrom(cuts, 181, 200), afterAll = SGSongCutsJumpFrom(cuts, 100, 200);
    check(@"where the song goes", inside == 80 && before == -1 && atStart == 8 && nearEnd == -1 && outro >= 200 && afterAll == -1,
          [NSString stringWithFormat:@"62 -> %g, 59 -> %g, 0 -> %g, 79.9 -> %g, 181 -> %g, 100 -> %g", inside, before, atStart, nearEnd, outro, afterAll]);

    NSString *described = SGSongCutsDescribe(cuts, 200);
    check(@"in words", [described isEqualToString:@"the start to 0:08, 1:00 to 1:20, 3:00 to the end"] && [SGSongCutsTime(3725) isEqualToString:@"1:02:05"],
          described);

    __block NSUInteger told = 0;
    id observer = [NSNotificationCenter.defaultCenter addObserverForName:SGSongCutsDidChangeNotification object:@"spotify:track:harness1" queue:nil
                                                              usingBlock:^(NSNotification *note) { told++; }];
    SGSongCutsSet(@"spotify:track:harness1", @[@[@60, @70]], 200);
    BOOL stored = [words(SGSongCutsFor(@"spotify:track:harness1")) isEqualToString:@"60-70"] && SGSongCutsAll().count == 1 &&
                  [SGSongCutsTitleFor(@"spotify:track:harness1") isEqualToString:@"Headlights · The Drivers"] &&
                  [SGSongCutsSettingsSummary() isEqualToString:@"1 song"];
    SGSongCutsSet(@"spotify:track:harness1", @[], 200);
    BOOL removed = SGSongCutsFor(@"spotify:track:harness1").count == 0 && SGSongCutsAll().count == 0 && [SGSongCutsSettingsSummary() isEqualToString:@"None"];
    [NSNotificationCenter.defaultCenter removeObserver:observer];
    check(@"stored per song, and taken away", stored && removed && told == 2,
          [NSString stringWithFormat:@"stored %d removed %d told %lu", stored, removed, (unsigned long)told]);
    [self watcher];
}

// Run for real: the watcher's own timer, ten times a second, with the stand-in player's position moved as a seek would.
- (void)watcher {
    SGSongCutsStart();
    SGSongCutsSet(@"spotify:track:harness1", @[@[@60, @70], @[@190, @200]], 200);
    [HarnessThePlayer.asked removeAllObjects];
    HarnessPlaying.position = 61.2;
    HarnessTellObservers();
    after(0.5, ^{
        // Still inside: one jump only, the seek given time to land.
        NSArray *jumped = [HarnessThePlayer.asked copy];
        HarnessPlaying.position = 70.2;
        after(0.4, ^{
            NSArray *afterLanding = [HarnessThePlayer.asked copy];
            HarnessPlaying.position = 191;
            after(0.5, ^{
                NSString *atEnd = HarnessThePlayer.asked.lastObject;
                // The next song, with no parts cut: nothing looked at.
                HarnessPlaying.track.URI = @"spotify:track:harness2";
                HarnessPlaying.position = 1;
                HarnessTellObservers();
                after(0.3, ^{
                    NSUInteger beforeRepeat = HarnessThePlayer.asked.count;
                    // Back to the first, repeated, at its end part: back to its start.
                    HarnessPlaying.track.URI = @"spotify:track:harness1";
                    HarnessPlaying.options.repeatingTrack = YES;
                    HarnessPlaying.position = 192;
                    HarnessTellObservers();
                    NSString *repeat = HarnessThePlayer.asked.lastObject;
                    HarnessPlaying.position = 0.4;
                    HarnessPlaying.options.repeatingTrack = NO;
                    after(0.3, ^{
                        // Paused inside a part: left alone.
                        NSUInteger beforePause = HarnessThePlayer.asked.count;
                        HarnessPlaying.isPaused = YES;
                        HarnessPlaying.position = 65;
                        HarnessTellObservers();
                        after(1.0, ^{
                            BOOL pausedAlone = HarnessThePlayer.asked.count == beforePause;
                            HarnessPlaying.isPaused = NO;
                            HarnessPlaying.position = 61.2;
                            HarnessTellObservers();
                            HarnessPlaying.position = 70.2;
                            NSString *log = SGLogContents();
                            check(@"the watcher keeps to the parts", [jumped isEqualToArray:@[@"seek 70.0"]] && afterLanding.count == 1 &&
                                      [atEnd isEqualToString:@"next"] && beforeRepeat == afterLanding.count + 1 && [repeat isEqualToString:@"seek 0.0"] &&
                                      pausedAlone && [log containsString:@"song cuts: jumped from 1:01 to 1:10 (Headlights)"] &&
                                      [log containsString:@"to the end: the next song"],
                                  [NSString stringWithFormat:@"jumped %@, after landing %lu, at the end %@, before repeat %lu, repeat %@, paused alone %d",
                                   jumped, (unsigned long)afterLanding.count, atEnd, (unsigned long)beforeRepeat, repeat, pausedAlone]);
                            after(1.0, ^{ [self editor]; });
                        });
                    });
                });
            });
        });
    });
}

- (void)editor {
    SGSongCutsSet(@"spotify:track:harness1", @[@[@190, @200]], 200);
    HarnessPlaying.position = 61.2;
    UIViewController *root = self.window.rootViewController;
    BOOL presented = SGSongCutsPresentEditor(root);
    after(1.2, ^{
        SGSongCutsEditor *editor = (SGSongCutsEditor *)root.presentedViewController;
        BOOL isEditor = [editor isKindOfClass:SGSongCutsEditor.class];
        NSMutableArray<NSString *> *texts = [NSMutableArray array];
        collect(editor.view, texts);
        // The part starts where the song is (1:01), ten seconds long.
        BOOL startsHere = isEditor && editor.start == 61 && editor.end == 71;
        BOOL shows = [texts containsObject:@"Cut a part"] && [texts containsObject:@"Headlights · The Drivers"] && [texts containsObject:@"1:01"] &&
                     [texts containsObject:@"1:11"] && [texts containsObject:@"Cut this part"] && [texts containsObject:@"Listen"] &&
                     [texts containsObject:@"3:10 to the end"];
        check(@"the editor shows the song and its part", presented && isEditor && startsHere && shows,
              [NSString stringWithFormat:@"editor %d, %g to %g: %@", isEditor, editor.start, editor.end, [texts componentsJoinedByString:@" | "]]);
        [editor cutThisPart];
        after(0.4, ^{
            NSMutableArray<NSString *> *listed = [NSMutableArray array];
            collect(editor.view, listed);
            NSString *stored = words(SGSongCutsFor(@"spotify:track:harness1"));
            BOOL cut = [stored isEqualToString:@"61-71 190-200"] && [listed containsObject:@"1:01 to 1:11"] && [listed containsObject:@"0:10 cut"];
            NSLog(@"[harness] keep the screenshot");
            after(0.6, ^{
                [editor removeCutAt:0];
                NSString *left = words(SGSongCutsFor(@"spotify:track:harness1"));
                check(@"a part cut, listed, put back", cut && [left isEqualToString:@"190-200"],
                      [NSString stringWithFormat:@"stored %@, then %@; listed %@", stored, left, [listed componentsJoinedByString:@" | "]]);
                [editor cutThisPart];   // back for the screenshot: two parts listed
                after(1.5, ^{
                    NSLog(@"[harness] songcuts checks: %lu of %lu right -- %@", (unsigned long)(sg_checks - sg_failures), (unsigned long)sg_checks,
                          sg_failures ? @"FAIL" : @"PASS");
                });
            });
        });
    });
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(HarnessDelegate.class));
    }
}
