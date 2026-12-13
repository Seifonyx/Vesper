#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "NowPlaying.h"

NSArray<SGModSection *> *SGNativePlayerScreenSections(void) {
    return @[
        SGSection(@"Player screen", @[
            SGWithPreview(SGOptionRow(@"Artwork background", @"The cover's colours behind the player", SGKeyPlayerBackdrop), ^(CGRect s, BOOL on) {
                if (on) SGPreviewArtworkFade(s, 0.85);
                SGPreviewCover(SGPreviewRect(s, 0.14, 0.12, 0.72, 0.4), 4);
                SGPreviewFill(SGPreviewRect(s, 0.1, 0.57, 0.5, 0.035), 0.9, 1.5);
                SGPreviewFill(SGPreviewRect(s, 0.1, 0.69, 0.8, 0.012), 0.3, 0.5);
                SGPreviewControls(s, 0.8, YES, nil);
            }),
            SGWithPreview(SGOptionRow(@"Glass header buttons", @"Liquid Glass behind the close and ⋯ buttons", SGKeyPlayer), ^(CGRect s, BOOL on) {
                SGPreviewArtworkFade(s, 0.85);
                SGPreviewCover(SGPreviewRect(s, 0.14, 0.12, 0.72, 0.4), 4);
                SGPreviewFill(SGPreviewRect(s, 0.1, 0.57, 0.5, 0.035), 0.9, 1.5);
                SGPreviewControls(s, 0.8, YES, nil);
                CGFloat y = s.origin.y + 0.05 * s.size.height;
                if (on) {
                    SGPreviewCircle(CGPointMake(s.origin.x + 8, y), 5, 0.3);
                    SGPreviewCircle(CGPointMake(CGRectGetMaxX(s) - 8, y), 5, 0.3);
                }
                SGPreviewFill(CGRectMake(s.origin.x + 6, y - 1, 4, 2), 0.9, 1);
                SGPreviewFill(CGRectMake(CGRectGetMaxX(s) - 10, y - 1, 4, 2), 0.9, 1);
            }),
            SGKillRow(@"Disable Canvas", @"ios-feature-canvas.canvas_enabled"),
            SGFlagRow(@"Sheet style player", @"ios-feature-nowplaying.sheet_style_npv"),
            SGFlagRow(@"Redesigned header", @"ios-feature-nowplaying.new_redesign_header_with_context_menu_enabled"),
            SGFlagRow(@"New progress slider", @"ios-feature-encoreexperiments.new_npv_slider_enabled"),
            SGFlagRow(@"Expand the sticky header on tap", @"ios-feature-nowplaying.expand_sticky_header_on_tap"),
        ]),
        SGSection(@"Hide cards below the player", @[
            SGHideRow(@"Lyrics", @"The lyrics card under the player", SGHideLyricsCard),
            SGHideRow(@"About the artist", @"The artist card under the player", SGHideAboutArtist),
            SGHideRow(@"Related videos", @"The videos card under the player", SGHideRelatedVideos),
            SGHideRow(@"SongDNA", @"The samples and covers card", SGHideSongDNA),
            SGHideRow(@"Live events", @"The concerts card under the player", SGHideLiveEvents),
            SGHideRow(@"Explore the artist", @"The artist's clips under the player", SGHideExploreArtist),
            SGHideRow(@"Credits", @"The writers and producers card", SGHideCredits),
            SGHideRow(@"Merch", @"The shop card under the player", SGHideMerch),
            SGHideRow(@"Recommendations", @"The songs Spotify suggests under the player", SGHideRecommendations),
        ]),
        SGSection(@"Hide on the player", @[
            SGHideRow(@"Lyrics preview", @"The lines under the cover as the song plays", SGHideLyricsInline),
            SGHideRow(@"Shuffle", @"The shuffle button left of the controls", SGHideShuffle),
            SGHideRow(@"Repeat", @"The repeat button right of the controls", SGHideRepeat),
            SGHideRow(@"Add to playlist", @"The plus beside the title", SGHideAddTo),
            SGHideRow(@"Queue", @"The queue button at the bottom", SGHideQueue),
            SGHideRow(@"Share", @"The share button at the bottom", SGHideShare),
            SGHideRow(@"Connect to a device", @"The device button at the bottom", SGHideConnect),
        ]),
    ];
}

SGModRow *SGGlassLyricsRow(void) {
    return SGOptionRow(@"Glass lyrics", @"The lyrics card on Liquid Glass", SGKeyLyricsCard);
}

UIViewController *SGQueueSettingsPage(void) {
    return [[SGModPage alloc] initWithTitle:@"Queue & devices" intro:SGRestartNote sections:@[
        SGSection(@"Bottom sheets", @[
            SGFlagRow(@"Queue as a bottom sheet", @"ios-feature-nowplaying.bottom_sheet_queue_enabled"),
            SGFlagRow(@"Connect as a bottom sheet", @"ios-feature-nowplaying-elements.enable_connect_bottom_sheet"),
            SGFlagRow(@"Connect sheet from the video switcher", @"ios-playbackcontrol-audiovideoswitcher-impl.enable_connect_bottom_sheet"),
        ]),
        SGSection(@"Queue", @[
            SGFlagRow(@"Queue flip transition", @"ios-feature-nowplaying.queue_flip_transition_enabled"),
            SGFlagRow(@"Play next in the context menu", @"ios-feature-queue.is_play_next_context_menu_enabled"),
        ]),
    ] footer:nil];
}
