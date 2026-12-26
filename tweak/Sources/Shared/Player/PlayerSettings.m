// The player's settings that do not depend on the look: everything Vesper shows on the lock screen, on one page.
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "PlayerSettings.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#import "Shared/LiveActivity/LiveActivity.h"
#import "Shared/LockScreenArtwork/LockScreenArtwork.h"
#import "Shared/Lyrics/Lyrics.h"

UIViewController *SGLockScreenSettingsPage(void) {
    NSMutableArray<SGModSection *> *sections = [NSMutableArray array];
    [sections addObject:SGSection(@"Full-screen artwork", SGLockScreenMotionRows())];
    [sections addObject:SGSection(@"Lyrics", [SGLockScreenLyricsViewRows() arrayByAddingObject:SGLockScreenLyricsRow()])];
    [sections addObject:SGNotedSection(@"Moving artwork", SGLockScreenMovingRows(), @"The player's moving background uses these too.")];
    if (@available(iOS 17.0, *)) {
        SGModRow *liveActivity = SGWithSymbol(SGPageRow(@"Live Activity", ^UIViewController *{ return SGLiveActivitySettingsPage(); }), @"platter.filled.top.iphone");
        liveActivity.subtitle = @"The song on the lock screen and Dynamic Island";
        liveActivity.value = ^NSString *{ return SGLiveActivitySummary(); };
        [sections addObject:SGSection(@"Live Activity", @[liveActivity])];
    }
    [sections addObject:SGSection(@"Controls", @[
        SGFlagRow(@"Like and dislike buttons", @"ios-feature-lockscreen.like_dislike_enabled"),
    ])];
    return [[SGModPage alloc] initWithTitle:@"Lock Screen" intro:SGRestartNote sections:sections footer:nil];
}
