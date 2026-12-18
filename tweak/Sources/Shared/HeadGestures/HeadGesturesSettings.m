// The AirPods gestures page: first the taps (left and right), then the head gestures: the switch, a pull-down of
// what each gesture does, then fitting them to the user: the teaching sheet, the sensitivity, Try it, which listens a
// few seconds and names what it picked up in its own row without doing anything to the song, and Forget.
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "HeadGestures.h"

// Long enough to get the AirPods' attention and make a slow double nod.
static const double kTrySeconds = 6;

// SGHeadAction's names, in its order.
static NSArray<NSString *> *actionNames(void) {
    return @[@"Nothing", @"Back 15 seconds", @"Forward 15 seconds", @"Play or pause", @"Next track", @"Previous track",
             @"Shuffle", @"Repeat", @"Like"];
}

static void say(NSString *title, NSString *message) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
    [SGTopController() presentViewController:alert animated:YES completion:nil];
}

static BOOL headTracking(void) {
    if (SGHeadGesturesAvailable()) return YES;
    say(@"No head tracking", @"This iPhone cannot read the motion of headphones.");
    return NO;
}

static NSString *learnedValue(void) {
    BOOL nod = SGInt(SGKeyHeadNod, 0) > 0, shake = SGInt(SGKeyHeadShake, 0) > 0;
    return nod && shake ? @"Learned" : nod ? @"Nod learned" : shake ? @"Shake learned" : @"";
}

static BOOL anythingLearned(void) {
    return SGInt(SGKeyHeadNod, 0) > 0 || SGInt(SGKeyHeadShake, 0) > 0;
}

// Both learned sizes back to the defaults, asked first; `done` runs once they are.
static void forget(void (^done)(void)) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Forget your nod and shake?"
        message:@"Both go back to the default sizes. You can teach them again." preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Forget" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        SGSetInt(SGKeyHeadNod, 0);
        SGSetInt(SGKeyHeadShake, 0);
        SGHeadGesturesSettingsChanged();
        done();
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [SGTopController() presentViewController:alert animated:YES completion:nil];
}

// The taps. AirPods 1st and 2nd generation set each AirPod's double-tap in iOS (Settings > Bluetooth > the AirPods' (i) >
// Double-Tap on AirPod, Left and Right apart), and Spotify follows Next Track and Previous Track as any player does, so
// the left one can go back a song and the right one forward (asked 18 December 2026, for 1st generation AirPods). An app
// is not told which AirPod was tapped and cannot set this itself: the row says how, and opens Settings.
NSString *const SGAirPodsTapsTitle = @"Double-tap left and right";
NSString *const SGAirPodsTapsSteps =
    @"With your AirPods in your ears:\n\n"
    "1. Open Settings, then Bluetooth.\n"
    "2. Tap (i) beside your AirPods.\n"
    "3. Under Double-Tap on AirPod, set Left to Previous Track and Right to Next Track.\n\n"
    "Double-tap the left AirPod for the song before, the right for the next. This is for AirPods 1st and 2nd "
    "generation; other AirPods skip with a press on the stem, twice for the next song, three times for the one before.";

static void openBluetoothSettings(void) {
    UIApplication *app = UIApplication.sharedApplication;
    [app openURL:[NSURL URLWithString:@"App-prefs:Bluetooth"] options:@{} completionHandler:^(BOOL opened) {
        SGLog(@"airpods taps: Settings > Bluetooth %@", opened ? @"opened" : @"would not open, Settings opened instead");
        if (!opened) [app openURL:[NSURL URLWithString:@"App-prefs:"] options:@{} completionHandler:nil];
    }];
}

static void showTapSteps(void) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:SGAirPodsTapsTitle message:SGAirPodsTapsSteps
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Open Settings" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        openBluetoothSettings();
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Done" style:UIAlertActionStyleCancel handler:nil]];
    alert.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    [SGTopController() presentViewController:alert animated:YES completion:nil];
    SGLog(@"airpods taps: the steps shown");
}

static SGModRow *actionRow(NSString *title, SGHeadGesture gesture) {
    return SGMenuRow(title, actionNames(), ^NSString *{ return actionNames()[(NSUInteger)SGHeadGestureAction(gesture)]; },
                     ^(NSInteger index) { SGSetHeadGestureAction(gesture, index); });
}

UIViewController *SGHeadGesturesSettingsPage(void) {
    SGModRow *toggle = SGOptionRow(@"AirPods gestures", @"Nod twice or shake your head to control the music", SGKeyHeadGestures);
    toggle.changed = ^(BOOL on) { SGHeadGesturesSettingsChanged(); };

    SGModRow *nodAction = SGWithSymbol(actionRow(@"Double nod", SGHeadGestureDoubleNod), @"arrow.up.and.down");
    SGModRow *shakeAction = SGWithSymbol(actionRow(@"Shake", SGHeadGestureShake), @"arrow.left.and.right");

    __block __weak SGModPage *page;
    SGModRow *teach = SGStatActionRow(@"Teach your gestures", @"Five of each, one after each tone", ^NSString *{ return learnedValue(); }, ^{
        if (!headTracking()) return;
        SGPresentHeadGesturesTeaching(page, ^{ [page refreshVisibility]; });
    });

    SGModRow *sensitivity = SGSliderRow(@"Sensitivity", @"Higher counts a smaller move",
        SGHeadSensitivityMin, SGHeadSensitivityMax, SGHeadSensitivityStep,
        ^double { return MAX(SGHeadSensitivityMin, MIN(SGHeadSensitivityMax, SGInt(SGKeyHeadSensitivity, 100))); },
        ^(double value) {
            SGSetInt(SGKeyHeadSensitivity, lround(value));
            SGHeadGesturesSettingsChanged();
        },
        ^NSString *(double value) { return [NSString stringWithFormat:@"%ld%%", lround(value)]; });

    // What the last try picked up, read out on its row until the next; a new page starts blank.
    __block NSString *tried = @"";
    __block BOOL trying = NO;
    SGModRow *tryRow = SGStatActionRow(@"Try it", @"Listens after the tone and says what it picked up", ^NSString *{ return tried; }, ^{
        if (trying || !headTracking()) return;
        trying = YES;
        tried = @"Listening…";
        [page.tableView reloadData];
        SGHeadGesturesCue(SGHeadCueReady);
        SGHeadGesturesTry(kTrySeconds, ^(SGHeadGesture gesture, BOOL heard) {
            trying = NO;
            tried = gesture == SGHeadGestureDoubleNod ? @"Double nod" : gesture == SGHeadGestureShake ? @"Shake" : heard ? @"Nothing" : @"No motion";
            SGHeadGesturesCue(gesture != SGHeadGestureNone ? SGHeadCueWorked : SGHeadCueFailed);
            NSString *spoken = gesture != SGHeadGestureNone ? [@"Picked up: " stringByAppendingString:tried]
                             : heard ? @"Picked up nothing. Try a bigger move, or raise Sensitivity."
                                     : @"No motion came. Put in AirPods that track head motion.";
            UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, spoken);
            [page.tableView reloadData];
        });
    });

    SGModRow *forgetRow = SGActionRow(@"Forget what it learned", nil, ^{ forget(^{ [page refreshVisibility]; }); });
    forgetRow.color = SGRed();
    forgetRow.visible = ^BOOL { return anythingLearned(); };
    for (SGModRow *row in @[nodAction, shakeAction, teach, sensitivity, tryRow, forgetRow]) row.waitsOn = SGKeyHeadGestures;

    SGModRow *taps = SGWithSymbol(SGActionRow(SGAirPodsTapsTitle, @"Left for the song before, right for the next",
                                              ^{ showTapSteps(); }), @"airpods");
    SGModPage *shown = [[SGModPage alloc] initWithTitle:@"AirPods gestures" intro:nil sections:@[
        SGNotedSection(@"Taps", @[taps],
            @"For AirPods 1st and 2nd generation. You set it once in your AirPods' settings, and it works in Spotify "
            "and every other app."),
        SGSection(@"Head gestures", @[SGWithSymbol(toggle, @"airpods.pro")]),
        SGNotedSection(@"Gestures", @[nodAction, shakeAction],
            @"They work while Spotify plays through headphones that track head motion: AirPods Pro, AirPods 3 or later, "
            "AirPods Max and some Beats. Set to Play or pause, they listen with a song paused too. A tone in the music "
            "confirms each, a rising pair when it worked and a low one when it did not, with the iPhone on silent too."),
        SGNotedSection(@"Fit to you", @[teach, sensitivity, tryRow, forgetRow],
            @"Teaching sets how big a move counts from five of your own. Sensitivity scales that for both. Try it does "
            "nothing to the music, so you can tune it while a song plays."),
    ] footer:nil];
    page = shown;
    return shown;
}
