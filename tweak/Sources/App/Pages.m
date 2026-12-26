#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "Pages.h"
#import "Shared/AlphaIndex/AlphaIndex.h"
#import "Shared/ArtistBlock/ArtistBlock.h"
#import "Shared/Concerts/Concerts.h"
#import "Shared/Gestures/Gestures.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/LyricsMeanings/Meanings.h"
#import "Shared/LyricsTranslation/LyricsTranslation.h"
#import "Shared/Fonts/Fonts.h"
#import "Shared/ListeningStats/ListeningStats.h"
#import "Shared/Lossless/SGLossless.h"
#import "Shared/Navigation/KeyCommands.h"
#import "Shared/Player/PlayerSettings.h"
#import "Native/Appearance/Appearance.h"
#import "Native/Navbar/Navbar.h"
#import "Native/NowPlayingBar/NowPlayingBar.h"
#import "Native/Player/NowPlaying.h"
#import "Shared/Haptics/Haptics.h"
#import "Shared/LiveActivity/LiveActivity.h"
#import "Shared/LastFM/LastFM.h"
#import "Redesigned/Lyrics/LyricsText.h"
#import "Redesigned/Lyrics/LyricsLook.h"
#import "Redesigned/Home/Home.h"
#import "Redesigned/Navbar/Navbar.h"
#import "Redesigned/NowPlayingBar/NowPlayingBar.h"
#import "Redesigned/Player/Player.h"
#import "Redesigned/Kit/SGRAccent.h"
#import "Redesigned/Album/Album.h"
#import "Redesigned/Artist/Artist.h"
#import "Redesigned/Playlist/Playlist.h"

NSString *const SGRedesignedUIInfo = @"Vesper's redesigned look, leaning towards Apple Music's style. The classic look's own settings do nothing in it.\n\nThe classic look keeps Spotify's screens and gives you more to change on them.";
NSNotificationName const SGSidebarBadgeTextDidChangeNotification = @"spotifyglass.sidebarBadgeTextDidChange";

static NSString *sidebarBadgeText(void) {
    NSString *text = [NSUserDefaults.standardUserDefaults stringForKey:SGKeySidebarBadgeText];
    return text.length ? text : @"Vesper";
}

static SGModRow *sidebarBadgeTextRow(void) {
    SGModRow *row = SGStatActionRow(@"Sidebar badge text", @"Change the text shown in Spotify's sidebar badge",
        ^NSString *{ return sidebarBadgeText(); }, ^{
            UIViewController *top = SGTopController();
            UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Sidebar badge text"
                message:@"Leave the field empty to use Vesper." preferredStyle:UIAlertControllerStyleAlert];
            [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
                field.text = sidebarBadgeText();
                field.clearButtonMode = UITextFieldViewModeWhileEditing;
                field.returnKeyType = UIReturnKeyDone;
            }];
            [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
            [alert addAction:[UIAlertAction actionWithTitle:@"Save" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
                NSString *text = [alert.textFields.firstObject.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
                if (text.length) [NSUserDefaults.standardUserDefaults setObject:text forKey:SGKeySidebarBadgeText];
                else [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeySidebarBadgeText];
                [NSNotificationCenter.defaultCenter postNotificationName:SGSidebarBadgeTextDidChangeNotification object:nil];
            }]];
            [top presentViewController:alert animated:YES completion:nil];
        });
    row.refreshOn = SGSidebarBadgeTextDidChangeNotification;
    return SGWithSymbol(row, @"tag");
}

void SGSetRedesignedUI(BOOL on) {
    SGSetEnabled(SGKeyRedesign, on);
}

static void offerRestart(BOOL on) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Restart Spotify"
        message:on ? @"The redesign takes over when Spotify starts again. Spotify closes now; open it again to see it." : @"Spotify's own look comes back when Spotify starts again. Spotify closes now; open it again to see it."
        preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Later" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Restart now" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) { SGRestartSpotify(); }]];
    [SGTopController() presentViewController:alert animated:YES completion:nil];
}

static SGModRow *unavailableRow(void) {
    SGModRow *row = SGStatActionRow(@"Redesigned UI", nil, ^NSString *{ return @"Needs iOS 26"; }, ^{
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Redesigned UI"
            message:[NSString stringWithFormat:@"The redesign is built on Liquid Glass, which iOS 26 draws and no earlier version can. This phone runs iOS %@, so Vesper gives you its classic look instead: Spotify's own screens with everything else Vesper adds on them.", UIDevice.currentDevice.systemVersion]
            preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
        [SGTopController() presentViewController:alert animated:YES completion:nil];
    });
    return SGWithSymbol(row, @"circle.lefthalf.filled");
}

// The look itself, a switch at the head of Screens on Vesper's page (13 December 2026: Appearance folded away, its
// rows where they act: this switch on the page, Home's own on Home, colour and type on their page).
SGModRow *SGLookRow(void) {
    if (!SGRedesignAvailable()) return unavailableRow();
    SGModRow *redesign = SGOptionRow(@"Redesigned UI", @"Vesper's own Liquid Glass look", SGKeyRedesign);
    redesign.info = SGRedesignedUIInfo;
    redesign.changed = ^(BOOL on) {
        SGSetRedesignedUI(on);
        offerRestart(on);
    };
    return SGWithSymbol(redesign, @"circle.lefthalf.filled");
}

// What was left of Appearance: icons and type, and the classic look's colour.
UIViewController *SGAppearanceSettingsPage(void) {
    NSMutableArray<SGModRow *> *rows = [NSMutableArray array];
    if (SGRedesignedUIStored()) [rows addObjectsFromArray:SGRAppearanceRows()];
    else [rows addObjectsFromArray:SGNativeAppearanceRows()];
    [rows addObjectsFromArray:SGAppFontRows()];
    [rows addObject:sidebarBadgeTextRow()];
    SGModSection *section = SGSection(nil, rows);
    return [[SGModPage alloc] initWithTitle:SGRedesignedUIStored() ? @"Font & icons" : @"Colour, font & icons" intro:nil sections:@[section] footer:nil];
}

// Playlists, albums and artists on one page (13 December 2026: the owner asked for one Pages page), each page's own
// sections under its name: a section without a title takes the page's, one with a title gets the page's before it.
UIViewController *SGPagesSettingsPage(void) {
    NSMutableArray<SGModSection *> *sections = [NSMutableArray array];
    NSArray *parts = @[@[@"Playlists", SGRPlaylistSettingsPage()], @[@"Albums", SGRAlbumSettingsPage()], @[@"Artists", SGRArtistSettingsPage()]];
    for (NSArray *part in parts) {
        SGModPage *page = part[1];
        if (![page isKindOfClass:SGModPage.class]) continue;
        for (SGModSection *section in page.sections) {
            NSString *title = section.title.length ? [NSString stringWithFormat:@"%@ · %@", part[0], section.title] : part[0];
            SGModSection *copy = section.footer.length ? SGNotedSection(title, section.rows, section.footer) : SGSection(title, section.rows);
            [sections addObject:copy];
        }
    }
    SGLog(@"settings: Pages holds %lu sections from Playlists, Albums and Artists", (unsigned long)sections.count);
    return [[SGModPage alloc] initWithTitle:@"Playlists, albums & artists" intro:SGRestartNote sections:sections footer:nil];
}

UIViewController *SGNavbarPage(void) {
    return SGRedesignedUIStored() ? SGRNavbarSettingsPage() : SGNavbarSettingsPage();
}

// Pronunciation, translation, word sweeping and line meanings exist only in the redesign's lyrics.
UIViewController *SGLyricsSettingsPage(void) {
    BOOL redesigned = SGRedesignedUIStored();
    NSMutableArray<SGModSection *> *sections = [NSMutableArray arrayWithObject:SGLyricsSourcesSection(redesigned)];
    if (redesigned) {
        SGModRow *landscape = SGSwitchRow(@"Landscape lyrics", @"Show lyrics beside the player controls", SGRKeyLandscapeLyrics);
        landscape.changed = ^(BOOL on) { SGRPlayerLyricsOrientationChanged(); };
        [sections addObject:SGSection(@"Display", @[landscape,
            SGLyricsWordTimingRow(), SGLyricsRomanisedRow(), SGLyricsPronunciationScriptRow(), SGRLyricsFuriganaRow(), SGLyricsDelayRow(),
            SGRLyricsTextSizesRow(), SGLyricsTranslationLanguageRow(), SGLyricsMeaningsRow(), SGLyricsMeaningMarkersRow()])];
        [sections addObject:SGSection(@"Translation", @[SGTranslateEverySongRow(), SGGeminiKeyRow(), SGSavedTranslationsRow()])];
    }
    [sections addObject:SGLyricsOfflineCacheSection()];
    if (!redesigned) [sections addObject:SGSection(nil, @[SGGlassLyricsRow()])];
    // The redesign's page leads with a live preview of the lyrics, a glass pill to search the song it plays,
    // the presets and the sliders and font behind the Adjust button; every change applies to the app's lyrics at once.
    if (redesigned) return SGRLyricsSettingsPage(@"Lyrics", SGRestartNote, sections);
    return [[SGModPage alloc] initWithTitle:@"Lyrics" intro:SGRestartNote sections:sections footer:nil];
}

UIViewController *SGPlayerSettingsPage(void) {
    SGModRow *blocked = SGPageRow(@"Blocked artists", ^UIViewController *{ return SGArtistBlockSettingsPage(); });
    blocked.value = ^NSString *{
        return SGFlag(SGKeyArtistBlock, NO) ? @(SGBlockedArtists().count).stringValue : @"Off";
    };
    BOOL native = !SGRedesignedUIStored();

    NSMutableArray<SGModSection *> *sections = [NSMutableArray arrayWithObject:SGSection(nil, @[
        SGWithSymbol(SGPageRow(@"Gestures", ^UIViewController *{ return SGGesturesSettingsPage(); }), @"hand.tap"),
        SGWithSymbol(blocked, @"person.crop.circle.badge.xmark"),
        SGWithSymbol(SGKeyboardShortcutsRow(), @"command"),
    ])];
    NSMutableArray<SGModRow *> *pages = [NSMutableArray array];
    if (native) {
        [pages addObject:SGWithSymbol(SGPageRow(@"Now playing bar", ^UIViewController *{ return SGNowPlayingBarSettingsPage(); }), @"rectangle.bottomthird.inset.filled")];
        [pages addObject:SGWithSymbol(SGPageRow(@"Queue & devices", ^UIViewController *{ return SGQueueSettingsPage(); }), @"text.line.first.and.arrowtriangle.forward")];
        [sections addObject:SGSection(nil, pages)];
    }
    // Playlists and artist pages: the alphabet index works with either look, the concerts card is the redesign's.
    NSMutableArray<SGModRow *> *browsing = [NSMutableArray arrayWithObject:SGWithSymbol(SGAlphaIndexRow(), @"textformat.abc")];
    if (!native) {
        [browsing addObject:SGWithSymbol(SGSwitchRow(@"Upcoming concerts", @"Show an artist's tour dates under their name", SGKeyConcerts), @"ticket")];
    }
    [sections addObject:SGSection(@"Browsing", browsing)];
    [sections addObject:SGNotedSection(@"Last.fm", SGLastFMRows(),
        @"Uses your own Last.fm API account. The key and sign-in stay on this iPhone.")];
    [sections addObject:SGNotedSection(@"Lossless", @[
        SGOptionRow(@"Lossless files", @"Play your own FLAC or ALAC copy when there is one", SGKeyLossless),
    ], @"Put them in Files › Spotify › Lossless.")];
    if (!native) return SGRPlayerSettingsPage(sections);
    if (native) [sections addObjectsFromArray:SGNativePlayerScreenSections()];
    return [[SGModPage alloc] initWithTitle:@"Player" intro:SGRestartNote sections:sections footer:nil];
}
