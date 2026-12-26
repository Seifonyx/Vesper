#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "NowPlayingBar.h"
#import "BarLyricLine.h"
#import "Redesigned/Player/Player.h"

// The Mini player section on the redesign's Player page: Spotify's own flag for the bar moving in between
// the tabs as the page scrolls (the Apple Music style transition the section's footer describes).
NSArray<SGModRow *> *SGRNowPlayingBarRows(void) {
    SGModRow *roundedArtwork = SGOptionRow(@"Square cover", @"With rounded corners, not a circle",
                                            SGRKeyNowPlayingRoundedArtwork);
    roundedArtwork.changed = ^(BOOL on) { SGRNowPlayingBarRefresh(); };
    SGModRow *progressThickness = SGSliderRow(@"Progress bar thickness", nil, 0, 5, 0.25,
        ^double {
            NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
            return [defaults objectForKey:SGRKeyNowPlayingProgressThickness]
                ? [defaults doubleForKey:SGRKeyNowPlayingProgressThickness] : 2;
        },
        ^(double value) {
            [NSUserDefaults.standardUserDefaults setDouble:MIN(5, MAX(0, value)) forKey:SGRKeyNowPlayingProgressThickness];
            SGRNowPlayingBarRefresh();
        },
        ^NSString *(double value) { return [NSString stringWithFormat:@"%.2g pt", value]; });
    return @[
        SGWithPreview(SGHideRow(@"Hide the device button", @"The speaker button on the mini player", SGRHideBarConnect), ^(CGRect r, BOOL on) {
            for (int i = 0; i < 3; i++) SGPreviewFill(SGPreviewRect(r, 0.08, 0.08 + i * 0.2, 0.84, 0.15), 0.12, 2);
            SGPreviewMiniPlayer(r, !on, NO);
            SGPreviewTabBar(r);
        }),
        SGWithPreview(SGSwitchRow(@"Moving background", @"The cover's colours drift behind it", SGRKeyPlayerMotion), ^(CGRect r, BOOL on) {
            for (int i = 0; i < 3; i++) SGPreviewFill(SGPreviewRect(r, 0.08, 0.08 + i * 0.2, 0.84, 0.15), 0.12, 2);
            SGPreviewMiniPlayer(r, YES, on);
            SGPreviewTabBar(r);
        }),
        SGSwitchRow(@"Sung line in the bar", @"The line being sung in place of the artist", SGRKeyBarLyricLine),
        roundedArtwork,
        SGFixedBy(progressThickness, SGRKeyNowPlayingProgressThickness),
        SGFlagRow(@"Moves between the tabs", @"ios-feature-nowplaying.miniplayer_transition_animations"),
    ];
}
