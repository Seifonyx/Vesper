// Each song's own sound (Shared/AudioEffects/SGSongSound.m, 0.62.0.17), with Audio Lab's real settings and presets. The
// owner asked that every audio edit be the song's own, not every song's, and come back the next time it plays. Checks:
//   1 the move from one sound for every song: what Keep for This Song kept is carried over, and the sound every song
//     had is saved as the preset "My sound"
//   2 a song never edited plays as Spotify made it: every effect off, speed 1, no boost, and nothing stored for it
//   3 edits on song A (equalizer and its curve, speed, boost) are stored with A
//   4 song B, never edited, plays plain again, and A's sound is untouched
//   5 an edit on B is B's even when A starts before it was written, and A comes back whole (curve, speed, boost)
//   6 the headphones' Graphic EQ is no song's: it stays on for a new song (the engine with it) and is in no song's sound
//   7 Reset this song: A's sound is gone and A plays plain, the headphones' curve still on
//   8 a song set back to plain by hand has nothing stored
//   9 a song kept by the old Keep for This Song plays with its speed and reverb
// Logs "songsound checks: n of 9 right -- PASS".
#import <UIKit/UIKit.h>
#import "Shared/AudioEffects/AudioEffects.h"
#import "Shared/AudioEffects/AudioEffectsPresets.h"
#import "Shared/AudioEffects/SGSongSound.h"
#import "Shared/Player/SpeedPitch.h"
#import "Shared/AudioBoost/AudioBoost.h"

static NSString *const A = @"spotify:track:aaaaaaaaaaaaaaaaaaaaaa";
static NSString *const B = @"spotify:track:bbbbbbbbbbbbbbbbbbbbbb";
static NSString *const C = @"spotify:track:cccccccccccccccccccccc";
static NSString *const Kept = @"spotify:track:kkkkkkkkkkkkkkkkkkkkkk";
static NSString *const Curve = @"3;2;1;0;0;0;0;0;0;0;1;2;3;4;5";

static NSUInteger checks, failures;

static void check(BOOL right, NSString *what) {
    checks++;
    if (!right) failures++;
    NSLog(@"[harness] check %lu %@ -- %@", (unsigned long)checks, what, right ? @"ok" : @"WRONG");
}

static NSDictionary *stored(NSString *uri) {
    return [NSUserDefaults.standardUserDefaults dictionaryForKey:SGKeySongSounds][uri];
}

static NSString *state(void) {
    return [NSString stringWithFormat:@"engine %d eq %d reverb %d geq %d speed %.2f pitch %.1f boost %.1f", SGDSPSwitch(SGKeyDSP),
            SGDSPSwitch(SGKeyDSPEqualizer), SGDSPSwitch(SGKeyDSPReverb), SGDSPSwitch(SGKeyDSPGraphicEq), SGPlayerSpeed(),
            SGPlayerPitch(), SGBoostGainDB()];
}

static BOOL plain(void) {
    return !SGDSPSwitch(SGKeyDSPEqualizer) && !SGDSPSwitch(SGKeyDSPReverb) && fabs(SGPlayerSpeed() - 1) < 0.001 &&
           SGBoostGainDB() == 0 && SGPlayerPitch() == 0;
}

// The edits' write waits for a pause in them, so each step gives it one.
static void after(NSTimeInterval seconds, dispatch_block_t block) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(seconds * NSEC_PER_SEC)), dispatch_get_main_queue(), block);
}

static void finish(void) {
    NSLog(@"[harness] songsound checks: %lu of %lu right -- %@", (unsigned long)(checks - failures), (unsigned long)checks,
          failures || checks != 9 ? @"FAIL" : @"PASS");
}

@interface HarnessDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation HarnessDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [UIViewController new];
    self.window.backgroundColor = UIColor.blackColor;
    [self.window makeKeyAndVisible];
    after(0.5, ^{ [self run]; });
    return YES;
}

- (void)run {
    NSArray<NSString *> *presets = SGDSPUserPresetNames();
    NSDictionary *kept = stored(Kept);
    check([presets containsObject:@"My sound"] && [kept[@"speed"] doubleValue] == 0.8,
          [NSString stringWithFormat:@"moved over: presets %@, kept song %@", presets, kept]);

    SGSongSoundTrackChanged(A);
    check(plain() && !stored(A), [NSString stringWithFormat:@"A, never edited: %@, stored %@", state(), stored(A)]);

    SGDSPSetSwitch(SGKeyDSP, YES);
    SGDSPSetSwitch(SGKeyDSPEqualizer, YES);
    SGDSPSetString(SGKeyDSPEqualizerGains, Curve);
    SGSetPlayerSpeed(1.25);
    SGBoostSetGainDB(4);
    after(0.8, ^{
        NSDictionary *a = stored(A);
        check([a[@"dsp"][SGKeyDSPEqualizer] boolValue] && [a[@"dsp"][SGKeyDSPEqualizerGains] isEqual:Curve] &&
              [a[@"speed"] doubleValue] == 1.25 && [a[@"boost"] doubleValue] == 4,
              [NSString stringWithFormat:@"A edited: stored %@", a]);

        SGSongSoundTrackChanged(B);
        check(plain() && !SGDSPSwitch(SGKeyDSP) && !stored(B) && [stored(A) isEqual:a],
              [NSString stringWithFormat:@"B: %@, stored %@, A unchanged %d", state(), stored(B), [stored(A) isEqual:a]]);

        SGSetPlayerSpeed(0.75);
        SGSongSoundTrackChanged(A);
        BOOL bKept = [stored(B)[@"speed"] doubleValue] == 0.75 && [stored(A)[@"speed"] doubleValue] == 1.25;
        BOOL aBack = SGDSPSwitch(SGKeyDSP) && SGDSPSwitch(SGKeyDSPEqualizer) && [SGDSPString(SGKeyDSPEqualizerGains) isEqualToString:Curve] &&
                     fabs(SGPlayerSpeed() - 1.25) < 0.001 && SGBoostGainDB() == 4;
        check(bKept && aBack, [NSString stringWithFormat:@"B's edit stays B's (%@), A back: %@", stored(B)[@"speed"], state()]);

        SGDSPSetString(SGKeyDSPGraphicEqNodes, @"GraphicEQ: 20 -3.0; 1000 0.0; 8000 2.5");
        SGDSPSetSwitch(SGKeyDSPGraphicEq, YES);
        after(0.8, ^{
            SGSongSoundTrackChanged(C);
            NSDictionary *aDSP = stored(A)[@"dsp"];
            BOOL headphones = SGDSPSwitch(SGKeyDSPGraphicEq) && SGDSPSwitch(SGKeyDSP) && plain() && !stored(C) &&
                              !aDSP[SGKeyDSPGraphicEq] && !aDSP[SGKeyDSPGraphicEqNodes];
            check(headphones, [NSString stringWithFormat:@"C with headphones: %@, stored %@, A's keys %@", state(), stored(C),
                                                         [aDSP.allKeys componentsJoinedByString:@","]]);

            SGSongSoundTrackChanged(A);
            SGSongSoundResetCurrent();
            check(plain() && !stored(A) && SGDSPSwitch(SGKeyDSPGraphicEq),
                  [NSString stringWithFormat:@"A reset: %@, stored %@", state(), stored(A)]);

            SGSongSoundTrackChanged(C);
            SGSetPlayerSpeed(1.5);
            after(0.8, ^{
                BOOL had = stored(C) != nil;
                SGSetPlayerSpeed(1);
                after(0.8, ^{
                    check(had && !stored(C), [NSString stringWithFormat:@"C set to 1.5x then back: stored then %d, now %@", had, stored(C)]);

                    SGSongSoundTrackChanged(Kept);
                    check(fabs(SGPlayerSpeed() - 0.8) < 0.001 && SGDSPSwitch(SGKeyDSPReverb) && SGDSPNumber(SGKeyDSPReverbAmount) == 40,
                          [NSString stringWithFormat:@"kept song: %@, reverb amount %.0f", state(), SGDSPNumber(SGKeyDSPReverbAmount)]);
                    finish();
                });
            });
        });
    });
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        // Before SGSongSound's start (a block on the main queue): the state of a phone before 0.62.0.17, one sound for
        // every song (the equalizer and Reverb on) and one song kept by Keep for This Song.
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        for (NSString *key in defaults.dictionaryRepresentation)
            if ([key hasPrefix:@"spotifyglass."]) [defaults removeObjectForKey:key];
        [defaults setBool:YES forKey:SGKeyDSP];
        [defaults setBool:YES forKey:SGKeyDSPEqualizer];
        [defaults setObject:@"6;4;2;0;0;0;0;0;0;0;0;0;0;0;0" forKey:SGKeyDSPEqualizerGains];
        [defaults setObject:@{Kept: @{@"speed": @0.8, @"pitch": @0, @"follows": @NO, @"reverb": @40}} forKey:SGKeySpeedPitchSongs];
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(HarnessDelegate.class));
    }
}
