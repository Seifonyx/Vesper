#import "Places.h"
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Pages.h"
#import "App/About/About.h"
#import "Native/Home/Home.h"
#import "Redesigned/Home/Home.h"
#import "Redesigned/Library/Library.h"
#import "Redesigned/Lyrics/Sing.h"
#import "Redesigned/Search/Search.h"
#import "Shared/AdBlock/AdBlock.h"
#import "Shared/Ambient/Ambient.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#import "Shared/Audio/SGAudioPipeline.h"
#import "Shared/AutoMix/AutoMix.h"
#import "Shared/Downloads/Downloads.h"
#import "Shared/Flashlight/Flashlight.h"
#import "Shared/Haptics/Haptics.h"
#import "Shared/HeadGestures/HeadGestures.h"
#import "Shared/Jam/Jam.h"
#import "Shared/Jam/LocalJam.h"
#import "Shared/Jam/WebJam.h"
#import "Shared/Listen/VSListenPages.h"
#import "Shared/ListeningStats/ListeningStats.h"
#import "Shared/LocalFiles/LocalFiles.h"
#import "Shared/Player/PlayerSettings.h"
#import "Shared/PlaylistImport/PlaylistImport.h"
#import "Shared/Sing/SGSingModel.h"
#import "Shared/SongCuts/SGSongCuts.h"
#import "Shared/SongCuts/SGSongCutsEditor.h"
#import "Shared/Themes3D/SGThemes3DPage.h"

static SGModRow *pageRow(NSString *title, NSString *subtitle, NSString *symbol, UIViewController *(^page)(void)) {
    SGModRow *row = SGWithSymbol(SGPageRow(title, page), symbol);
    row.subtitle = subtitle;
    return row;
}

#pragma mark - Sound

static UIViewController *soundPage(void) {
    SGModRow *autoMix = pageRow(@"AutoMix", @"Blends one song into the next", @"arrow.triangle.merge", ^UIViewController *{ return SGAutoMixSettingsPage(); });
    autoMix.value = ^NSString *{ return SGFlag(SGKeyAutoMix, NO) ? SGAutoMixStatus() : @"Off"; };
    autoMix.refreshOn = SGAutoMixStatusDidChangeNotification;
    SGModRow *ambient = pageRow(@"Ambient", @"Rain, fire and the sea under your music", @"cloud.rain", ^UIViewController *{ return SGAmbientSettingsPage(); });
    ambient.value = ^NSString *{ return SGAmbientSummary(); };
    ambient.refreshOn = SGAmbientDidChangeNotification;
    SGModRow *songCuts = pageRow(@"Cut parts", @"Skip a part of a song every time", @"scissors", ^UIViewController *{ return SGSongCutsSettingsPage(); });
    songCuts.value = ^NSString *{ return SGSongCutsSettingsSummary(); };
    songCuts.refreshOn = SGSongCutsDidChangeNotification;

    NSMutableArray<SGModRow *> *songs = [NSMutableArray arrayWithObject:autoMix];
    // Sing's microphone is the redesigned player's and works on Spotify's sound, so Karaoke is there only with both.
    if (SGRedesignedUIStored() && SGAudioPipelineReachable()) {
        SGModRow *karaoke = pageRow(@"Karaoke", @"Turn the singer down and sing", @"music.mic", ^UIViewController *{ return SGRKaraokeSettingsPage(); });
        karaoke.value = ^NSString *{ return SGRKaraokeSummary(); };
        karaoke.refreshOn = SGSingModelDidChangeNotification;
        [songs addObject:karaoke];
    }
    [songs addObjectsFromArray:@[ambient, songCuts]];

    // Flashlight sync comes from the Taurus 2 fork (gitlab.com/useriscoolb/taurus-3).
    SGModRow *flashlight = pageRow(@"Flashlight sync", @"The torch flashes with the beat", @"flashlight.on.fill", ^UIViewController *{ return SGFlashlightSettingsPage(); });
    flashlight.value = ^NSString *{ return SGFlashlightEnabled() ? SGFlashlightStatus() ?: @"On" : @"Off"; };
    flashlight.refreshOn = SGFlashlightStatusDidChangeNotification;
    return [[SGModPage alloc] initWithTitle:@"Sound" intro:nil sections:@[
        SGSection(@"In your songs", songs),
        SGSection(@"With your phone", @[
            pageRow(@"Vibrations", @"Feel the beat and the buttons", @"iphone.radiowaves.left.and.right", ^UIViewController *{ return SGVibrationsSettingsPage(); }),
            pageRow(@"AirPods gestures", @"Nod or shake your head to control music", @"airpods", ^UIViewController *{ return SGHeadGesturesSettingsPage(); }),
            flashlight,
        ]),
    ] footer:nil];
}

#pragma mark - Screens

static UIViewController *screensPage(void) {
    BOOL redesigned = SGRedesignedUIStored();
    // 3D Themes comes from the Taurus 2 fork too.
    NSArray<SGModRow *> *look = @[
        SGLookRow(),
        pageRow(redesigned ? @"Font & icons" : @"Colour, font & icons", nil, @"textformat", ^UIViewController *{ return SGAppearanceSettingsPage(); }),
        pageRow(@"3D Themes", nil, @"snowflake", ^UIViewController *{ return [SGThemes3DMenu makePageViewController]; }),
    ];
    NSMutableArray<SGModRow *> *screens = [NSMutableArray arrayWithObject:
        pageRow(@"Tab bar", nil, @"dock.rectangle", ^UIViewController *{ return SGNavbarPage(); })];
    if (redesigned) {
        [screens addObjectsFromArray:@[
            pageRow(@"Home", nil, @"house", ^UIViewController *{ return SGRHomeSettingsPage(); }),
            pageRow(@"Search", nil, @"magnifyingglass", ^UIViewController *{ return SGRSearchSettingsPage(); }),
            pageRow(@"Library", nil, @"books.vertical", ^UIViewController *{ return SGRLibrarySettingsPage(); }),
            pageRow(@"Playlists, albums & artists", nil, @"rectangle.stack", ^UIViewController *{ return SGPagesSettingsPage(); }),
        ]];
    } else {
        [screens addObject:pageRow(@"Home & Library", nil, @"house", ^UIViewController *{ return SGHomeSettingsPage(); })];
    }
    return [[SGModPage alloc] initWithTitle:@"Screens" intro:nil sections:@[
        SGSection(@"Look", look),
        SGSection(@"Spotify's screens", screens),
    ] footer:nil];
}

#pragma mark - Your music

static UIViewController *yourMusicPage(void) {
    SGModRow *downloads = pageRow(@"Downloads", nil, @"arrow.down.circle", ^UIViewController *{ return SGDownloadsSettingsPage(); });
    downloads.value = ^NSString *{ return SGDownloadsRowSummary(); };
    downloads.refreshOn = SGDownloadsDidChangeNotification;
    return [[SGModPage alloc] initWithTitle:@"Your music" intro:nil sections:@[
        SGSection(@"Listen", @[
            pageRow(@"Radio", @"Stations from around the world", @"dot.radiowaves.left.and.right", ^UIViewController *{ return VSRadioPage(); }),
            pageRow(@"Podcasts", @"Any show, with no account", @"mic", ^UIViewController *{ return VSPodcastsPage(); }),
        ]),
        SGSection(@"Your own", @[
            pageRow(@"Your files", @"Songs from Files, with names and covers", @"folder", ^UIViewController *{ return SGLocalFilesSettingsPage(); }),
            downloads,
            pageRow(@"Import a playlist", @"From another music app", @"square.and.arrow.down.on.square", ^UIViewController *{ return SGPlaylistImportPage(); }),
        ]),
        SGSection(@"Look back", @[
            pageRow(@"Listening stats", @"Your top songs, artists and recaps", @"chart.bar", ^UIViewController *{ return SGListeningStatsPage(); }),
        ]),
    ] footer:nil];
}

#pragma mark - the main page

NSArray<SGModSection *> *SGPlacesSections(void) {
    SGModRow *screens = pageRow(@"Screens", @"Look, tab bar, Home", @"rectangle.on.rectangle.angled", ^UIViewController *{ return screensPage(); });
    screens.value = ^NSString *{ return SGRedesignedUIStored() ? @"Redesign" : @"Classic"; };
    SGModRow *lockScreen = pageRow(@"Lock Screen", @"Artwork, lyrics, Live Activity", @"lock.iphone", ^UIViewController *{ return SGLockScreenSettingsPage(); });
    lockScreen.value = ^NSString *{ return SGLockScreenLyricsViewEnabled() ? @"Lyrics" : @"Artwork"; };
    SGModRow *together = pageRow(@"Listen together", @"Jam on this Wi-Fi or in a browser", @"person.2", ^UIViewController *{ return SGListenTogetherPage(); });
    together.value = ^NSString *{ return SGLocalJamHubShared().joined ? @"In a Jam" : @""; };
    together.refreshOn = SGLocalJamDidChangeNotification;
    SGModRow *about = pageRow(@"About Vesper", @"Updates, help, backup", @"info.circle", ^UIViewController *{ return SGAboutPage(); });
    about.value = ^NSString *{ return SGUpdateVersion() ? @"Update ready" : @"Up to date"; };
    about.refreshOn = SGUpdateCheckedNotification;
    BOOL sings = SGRedesignedUIStored() && SGAudioPipelineReachable();
    return @[
        SGSection(nil, @[
            pageRow(@"Sound", sings ? @"AutoMix, ambient, karaoke, vibrations" : @"AutoMix, ambient, vibrations", @"waveform", ^UIViewController *{ return soundPage(); }),
            pageRow(@"Player", @"Controls, gestures, mini player", @"play.circle", ^UIViewController *{ return SGPlayerSettingsPage(); }),
            pageRow(@"Lyrics", @"Sources, translation, saved lyrics", @"text.quote", ^UIViewController *{ return SGLyricsSettingsPage(); }),
        ]),
        SGSection(nil, @[screens, lockScreen]),
        SGSection(nil, @[
            pageRow(@"Your music", @"Radio, podcasts, files, stats", @"music.note.list", ^UIViewController *{ return yourMusicPage(); }),
            together,
        ]),
        SGSection(nil, @[
            pageRow(@"Privacy & ads", @"Ads, tracking, Premium", @"hand.raised", ^UIViewController *{ return SGAdsSettingsPage(); }),
            about,
        ]),
    ];
}
