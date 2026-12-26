#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Home.h"
#import "Native/Playlist/Playlist.h"
#import "Native/Artist/Artist.h"
#import "Native/Album/Album.h"

static SGModRow *choiceRow(NSString *title, NSString *subtitle, SGHomeChoice choice) {
    return SGChoiceRow(title, subtitle, SGHomeChoiceKey(choice), SGHomeChoiceNames(choice),
                       SGHomeChoiceDefault(choice));
}

UIViewController *SGHomeGradientPage(void) {
    return [[SGModPage alloc] initWithTitle:@"Gradient"
                                      intro:@"Turning it on or off applies after you restart Spotify."
                                   sections:@[
        SGSection(@"Gradient", @[
            SGWithPreview(SGOptionRow(@"Show", @"A soft colour fade behind the top of Home", SGKeyHomeGradient), ^(CGRect s, BOOL on) {
                if (on) SGPreviewArtworkFade(SGPreviewRect(s, 0, 0, 1, 0.45), 0.7);
                SGPreviewFill(SGPreviewRect(s, 0.08, 0.06, 0.5, 0.04), 0.9, 1.5);
                for (int i = 0; i < 6; i++) SGPreviewFill(SGPreviewRect(s, 0.08 + (i % 2) * 0.44, 0.14 + (i / 2) * 0.08, 0.4, 0.06), 0.16, 1.5);
                for (int i = 0; i < 3; i++) SGPreviewCover(SGPreviewRect(s, 0.08 + i * 0.3, 0.44, 0.26, 0.15), 2);
            }),
            choiceRow(@"Colour", nil, SGHomeChoiceTint),
            choiceRow(@"Strength", nil, SGHomeChoiceStrength),
            choiceRow(@"Height", nil, SGHomeChoiceHeight),
        ]),
    ] footer:nil];
}

static UIViewController *libraryPage(void) {
    // Spotify's own unfinished settings: a line each on what turning one on does.
    SGModRow *(^flag)(NSString *, NSString *, NSString *) = ^SGModRow *(NSString *title, NSString *subtitle, NSString *key) {
        SGModRow *row = SGFlagRow(title, key);
        row.subtitle = subtitle;
        return row;
    };
    return [[SGModPage alloc] initWithTitle:@"Library" intro:nil sections:@[
        SGNotedSection(nil, @[
            flag(@"Denser rows", @"More of your library on the screen", @"ios-feature-yourlibaryx.denser_rows_enabled"),
            flag(@"Sort playlists by last change", nil, @"ios-feature-yourlibaryx.recently_updated_playlists_sort_enabled"),
            flag(@"Sort artists by last release", nil, @"ios-feature-yourlibaryx.recently_updated_artists_sort_enabled"),
            flag(@"Recents", @"What you played last, at the top", @"ios-feature-yourlibaryx.recents_enabled"),
            flag(@"Sort Recents", @"Choose the order Recents is in", @"ios-feature-yourlibaryx.recents_sort_order_enabled"),
            flag(@"Library settings", @"Spotify's own page for how it looks", @"ios-feature-yourlibaryx.library_settings_enabled"),
            flag(@"Library Pro", @"Spotify's newer, still unfinished library", @"ios-feature-yourlibaryx.your_library_pro_enabled"),
        ], @"Spotify is still working on these: some may do nothing in this version."),
    ] footer:nil];
}

UIViewController *SGHomeSettingsPage(void) {
    // The row reads its own state out, so the section says which colour is set without being opened.
    SGModRow *gradient = SGPageRow(@"Gradient", ^UIViewController *{ return SGHomeGradientPage(); });
    gradient.value = ^NSString *{
        if (!SGFlag(SGKeyHomeGradient, NO)) return @"Off";
        return SGHomeChoiceNames(SGHomeChoiceTint)[(NSUInteger)SGHomeChoiceValue(SGHomeChoiceTint)];
    };

    NSArray<SGModSection *> *sections = @[
        SGSection(nil, @[
            SGWithSymbol(SGPageRow(@"Playlists", ^UIViewController *{ return SGPlaylistSettingsPage(); }), @"music.note.list"),
            SGWithSymbol(SGPageRow(@"Library", ^UIViewController *{ return libraryPage(); }), @"books.vertical"),
            SGWithSymbol(SGPageRow(@"Album", ^UIViewController *{ return SGAlbumSettingsPage(); }), @"square.stack"),
            SGWithSymbol(SGPageRow(@"Artist", ^UIViewController *{ return SGArtistSettingsPage(); }), @"music.mic"),
        ]),
        SGSection(@"Home", @[
            SGWithSymbol(gradient, @"rectangle.tophalf.inset.filled"),
            SGFlagRow(@"Pull to refresh", @"ios-home-evopage-impl.pull_to_refresh_enabled"),
        ]),
        SGSection(@"On Home", @[
            SGShowRow(@"Filters", @"Music, Podcasts and the other chips at the top", SGHideHomePills),
            SGShowRow(@"Shortcuts grid", @"The grid of recent playlists", SGHideHomeShortcuts),
            SGShowRow(@"Promo cards", @"Spotify's ads for its own features", SGHideHomePromo),
            SGShowRow(@"Preview cards", @"The cards that play a clip as you scroll", SGHideHomePreviews),
            SGShowRow(@"DJ card", @"The card that starts Spotify's DJ", SGHideHomeDJ),
            SGShown(SGKillRow(@"DJ button", @"ios-home-evopage-impl.idj_show_dj_button")),
            SGShown(SGKillRow(@"DJ beta badge", @"ios-home-evopage-impl.dj_mdc_beta_badge_enabled")),
        ]),
    ];
    return [[SGModPage alloc] initWithTitle:@"Home & Library" intro:nil sections:sections footer:nil];
}
