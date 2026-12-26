#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Artist.h"

UIViewController *SGArtistSettingsPage(void) {
    NSArray<SGModSection *> *sections = @[
        SGSection(@"Photo", @[
            SGWithPreview(SGOptionRow(@"Fade into a blur", @"The photo blurs as you scroll down", SGKeyArtistPhotoFade), ^(CGRect s, BOOL on) {
                SGPreviewCover(SGPreviewRect(s, 0, 0, 1, 0.3), 0);
                if (on) for (int i = 0; i < 6; i++)
                    SGPreviewFillColor(SGPreviewRect(s, 0, 0.3 - 0.04 * (6 - i), 1, 0.04), [UIColor colorWithWhite:0.07 alpha:0.14 * (i + 1)], 0);
                SGPreviewFill(SGPreviewRect(s, 0.08, 0.2, 0.5, 0.04), 0.9, 1.5);
                for (int i = 0; i < 5; i++) SGPreviewLines(SGPreviewRect(s, 0.08, 0.38 + i * 0.11, 0.7, 0.05), 2, 0.25);
            }),
        ]),
        SGSection(@"In the header", @[
            SGShowRow(@"Explore (video deck)", @"The row of short videos under the photo", SGHideArtistExplore),
            SGShowRow(@"Follow", @"The Follow button under the name", SGHideArtistFollow),
            SGShowRow(@"More options", @"The ⋯ button under the name", SGHideArtistMore),
            SGShowRow(@"Shuffle", @"The shuffle button beside Play", SGHideArtistShuffle),
            SGShowRow(@"Verified badge", @"The tick beside the artist's name", SGHideArtistVerified),
            SGShowRow(@"Monthly listeners", @"The listener count under the name", SGHideArtistListeners),
        ]),
        SGSection(@"Tabs", @[
            SGShowRow(@"Tab bar", @"The Music, Events and Merch tabs", SGHideArtistTabBar),
        ]),
        SGNotedSection(@"On the page", @[
            SGShowRow(@"Songs you liked", @"Your liked songs by this artist", SGHideArtistLikedSongs),
            SGShowRow(@"Popular", @"The top tracks list", SGHideArtistPopular),
            SGShowRow(@"Artist pick", @"The release the artist pinned", SGHideArtistPick),
            SGShowRow(@"Popular releases", @"The albums and singles row", SGHideArtistReleases),
            SGShowRow(@"Featuring", @"Playlists the artist is on", SGHideArtistFeaturing),
            SGShowRow(@"Music videos", @"The artist's videos row", SGHideArtistVideos),
            SGShowRow(@"About", @"The biography card", SGHideArtistAbout),
            SGShowRow(@"Artist playlists", @"Playlists the artist made", SGHideArtistPlaylists),
            SGShowRow(@"Fans also like", @"Similar artists", SGHideArtistFansAlsoLike),
            SGShowRow(@"Appears on", @"Other artists' albums they're on", SGHideArtistAppearsOn),
            SGShowRow(@"Discovered on", @"Playlists where listeners found them", SGHideArtistDiscoveredOn),
        ], @"Hiding these works only with Spotify in English."),
        SGSection(@"Spotify's own", @[
            SGFlagRow(@"Share button in the header", @"ios-creator-impl.share_in_action_row_enabled_artist"),
            SGFlagRow(@"More options in the navigation bar", @"ios-creator-impl.context_menu_in_navigation_bar_enabled_artist"),
            SGFlagRow(@"Top collaborators", @"ios-creator-impl.is_top_collaborators_enabled"),
            SGFlagRow(@"Artist facts", @"ios-creator-impl.is_artist_facts_enabled"),
        ]),
    ];
    return [[SGModPage alloc] initWithTitle:@"Artist" intro:nil sections:sections footer:nil];
}
