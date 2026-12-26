#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Album.h"

UIViewController *SGRAlbumSettingsPage(void) {
    SGModRow *fullCover = SGWithPreview(SGSwitchRow(@"Full screen cover", @"Spread the album cover edge to edge behind the title", SGRKeyAlbumFullCover),
        ^(CGRect s, BOOL on) {
        if (on) {
            SGPreviewCover(SGPreviewRect(s, 0, 0, 1, 0.5), 0);
            SGPreviewFillColor(SGPreviewRect(s, 0, 0.36, 1, 0.14), [UIColor colorWithWhite:0.07 alpha:0.6], 0);
        } else {
            SGPreviewCover(SGPreviewRect(s, 0.25, 0.08, 0.5, 0.28), 3);
        }
        SGPreviewFill(SGPreviewRect(s, 0.1, 0.42, 0.55, 0.035), 0.9, 1.5);
        for (int i = 0; i < 4; i++) SGPreviewLines(SGPreviewRect(s, 0.1, 0.56 + i * 0.1, 0.7, 0.05), 2, 0.25);
    });
    SGModRow *notesPlace = SGChoiceRow(@"Album notes", @"What Apple Music's editors say about it", SGRKeyAlbumNotesPlace,
                                       @[@"Under the buttons", @"Below the tracks", @"Off"], 0);
    // Off here was a second switch of the same name too (until 26 December): one that was on reads as Off, and choosing
    // a place puts it away.
    NSArray<NSString *> *places = @[@"Under the buttons", @"Below the tracks", @"Off"];
    if (SGHidden(SGRKeyAlbumHideNotes)) notesPlace.value = ^NSString *{
        NSInteger index = SGHidden(SGRKeyAlbumHideNotes) ? 2 : SGInt(SGRKeyAlbumNotesPlace, 0);
        return places[(NSUInteger)MAX(0, MIN(2, index))];
    };
    notesPlace.chosen = ^(NSInteger index) { [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyAlbumHideNotes]; };
    SGModRow *trackArtists = SGShowRow(@"Artists under each song", nil, SGRKeyHideAllAlbumArtists);
    SGModRow *albumArtist = SGShowRow(@"The album's own artist too", @"Off leaves only featured artists", SGRKeyHideAlbumArtists);
    albumArtist.visible = ^BOOL { return !SGFlag(SGRKeyHideAllAlbumArtists, NO); };
    NSArray<SGModSection *> *sections = @[
        SGNotedSection(@"Header", @[
            fullCover,
            SGSwitchRow(@"Animated cover", @"Apple Music's, where the album has one", SGRKeyAnimatedCovers),
            notesPlace,
        ], @"Apple Music gets only the artist and album name. Nothing is downloaded in Low Data or Low Power Mode."),
        SGNotedSection(@"Track list", @[
            trackArtists,
            albumArtist,
            SGShowRow(@"Explicit tags", @"Beside the artists", SGRKeyHideExplicitAlbumTags),
        ], nil),
        SGSection(@"Under the tracks", @[
            SGShowRow(@"More by the artist", @"The artist's other releases under the tracks", SGRKeyAlbumHideMoreBy),
            SGShowRow(@"Music videos", @"Videos that go with the album", SGRKeyAlbumHideVideos),
            SGShowRow(@"On tour", @"The artist's upcoming shows", SGRKeyAlbumHideConcerts),
            SGShowRow(@"Merch", @"The artist's shop items", SGRKeyAlbumHideMerch),
            SGShowRow(@"You might also like", @"Albums Spotify suggests at the bottom", SGRKeyAlbumHideYouMightLike),
        ]),
    ];
    return [[SGModPage alloc] initWithTitle:@"Albums" intro:nil sections:sections footer:nil];
}
