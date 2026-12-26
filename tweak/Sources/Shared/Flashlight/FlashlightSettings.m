#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "Shared/Flashlight/Flashlight.h"
#include <math.h>

UIViewController *SGFlashlightSettingsPage(void) {
    SGModRow *enabled = SGOptionRow(@"Flash with the beat", @"The torch pulses while music plays", SGKeyFlashlight);
    enabled.changed = ^(BOOL on) { SGFlashlightSettingsChanged(); };

    SGModRow *mode = SGChoiceRow(@"Style", nil, SGKeyFlashlightMode,
                                 @[@"Beat pulse", @"Strobe", @"Soft glow"], 0);
    mode.choiceNotes = @[
        @"Short pulses on the beat",
        @"Quick, sharp flashes",
        @"A steady light while music plays"
    ];
    mode.waitsOn = SGKeyFlashlight;
    mode.chosen = ^(NSInteger index) { SGFlashlightSettingsChanged(); };

    SGModRow *intensity = SGSliderRow(@"Brightness", @"How bright the torch gets",
                                      10, 100, 5,
                                      ^double { return SGFlashlightIntensity() * 100.0; },
                                      ^(double value) {
        SGSetInt(SGKeyFlashlightIntensity, (NSInteger)llround(value));
        SGFlashlightSettingsChanged();
    },
                                      ^NSString *(double value) {
        return [NSString stringWithFormat:@"%.0f%%", value];
    });
    intensity.waitsOn = SGKeyFlashlight;

    SGModRow *rate = SGSliderRow(@"Pulse rate", @"For songs whose beat isn't known",
                                 60, 180, 5,
                                 ^double { return (double)SGFlashlightRateBPM(); },
                                 ^(double value) {
        SGSetInt(SGKeyFlashlightRate, (NSInteger)llround(value));
        SGFlashlightSettingsChanged();
    },
                                 ^NSString *(double value) {
        return [NSString stringWithFormat:@"%.0f BPM", value];
    });
    rate.waitsOn = SGKeyFlashlight;

    SGModRow *backgroundRow = SGSwitchRow(@"Keep going in the background", @"With Spotify off the screen",
                                          SGKeyFlashlightKeepInBackground);
    backgroundRow.defaultOn = NO;
    backgroundRow.waitsOn = SGKeyFlashlight;
    backgroundRow.changed = ^(BOOL on) { SGFlashlightSettingsChanged(); };

    SGModRow *statusRow = SGStatRow(@"Status", ^NSString *{ return SGFlashlightStatus(); });
    statusRow.refreshOn = SGFlashlightStatusDidChangeNotification;

    SGModRow *stopRow = SGActionRow(@"Turn the torch off now", nil, ^{
        SGFlashlightStop();
    });

    return [[SGModPage alloc] initWithTitle:@"Flashlight sync"
                                      intro:nil
                                   sections:@[
        SGSection(nil, @[enabled, mode]),
        SGSection(@"Light", @[intensity, rate]),
        SGSection(nil, @[backgroundRow, statusRow, stopRow]),
    ] footer:@"The torch uses more battery and warms the iPhone. It goes off when the music stops."];
}