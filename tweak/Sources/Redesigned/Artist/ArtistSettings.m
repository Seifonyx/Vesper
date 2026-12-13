// The redesign's artist page settings.
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Artist.h"

UIViewController *SGRArtistSettingsPage(void) {
    return [[SGModPage alloc] initWithTitle:@"Artists" intro:SGRestartNote sections:@[
        SGNotedSection(@"Apple Music", @[
            SGSwitchRow(@"Apple Music artist photo", @"Editorial portrait in place of Spotify's", SGRKeyArtistApplePhoto),
            SGSwitchRow(@"Animated artist artwork", @"Apple Music's motion video at the top of the page", SGRKeyArtistMotion),
            SGSwitchRow(@"Artist logo", @"In place of the name when a logo is available", SGRKeyArtistLogo),
        ], @"Only the artist's name is sent to Apple Music. Nothing is downloaded in Low Data or Low Power Mode."),
        SGSection(@"Tabs", @[
            SGWithPreview(SGHideRow(@"Video, Events and Merch tabs", @"The tabs under the artist's name", SGRKeyArtistHideTabs), ^(CGRect s, BOOL on) {
                SGPreviewCover(SGPreviewRect(s, 0, 0, 1, 0.38), 0);
                SGPreviewFill(SGPreviewRect(s, 0.08, 0.3, 0.5, 0.04), 0.9, 1.5);
                CGFloat y = 0.44;
                if (!on) {
                    for (int i = 0; i < 4; i++) SGPreviewFill(SGPreviewRect(s, 0.08 + i * 0.22, y, 0.18, 0.04), i ? 0.9 : 0.9, 2);
                    y += 0.09;
                }
                for (int i = 0; i < 4; i++) SGPreviewLines(SGPreviewRect(s, 0.08, y + i * 0.11, 0.7, 0.05), 2, 0.25);
            }),
        ]),
        SGSection(@"On the page", @[
            SGHideRow(@"Music videos", @"The artist's videos row", SGRKeyArtistHideVideos),
            SGHideRow(@"Artist pick", @"The release the artist pinned", SGRKeyArtistHidePick),
            SGHideRow(@"Release countdown", @"The timer for a coming release", SGRKeyArtistHideCountdown),
            SGHideRow(@"About", @"The biography card", SGRKeyArtistHideAbout),
        ]),
    ] footer:nil];
}
