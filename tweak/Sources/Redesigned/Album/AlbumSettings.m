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
    SGModRow *notesPlace = SGChoiceRow(@"Album notes", @"Where Apple Music's editorial notes appear", SGRKeyAlbumNotesPlace,
                                       @[@"Under the buttons", @"Below tracks", @"Off"], 0);
    NSArray<SGModSection *> *sections = @[
        SGNotedSection(@"Header", @[
            fullCover,
            SGSwitchRow(@"Animated cover", @"Apple Music's, where the album has one", SGRKeyAnimatedCovers),
            notesPlace,
            SGHideRow(@"Album notes", @"Apple Music's editorial notes under the buttons", SGRKeyAlbumHideNotes),
        ], @"Apple Music gets only the artist and album name. Nothing is downloaded in Low Data or Low Power Mode."),
        SGNotedSection(@"Track list", @[
            SGHideRow(@"Hide album artists", @"Featured artists stay visible", SGRKeyHideAlbumArtists),
            SGHideRow(@"Hide all track artists", @"Including featured artists", SGRKeyHideAllAlbumArtists),
            SGHideRow(@"Hide explicit tags", @"Next to track artists", SGRKeyHideExplicitAlbumTags),
        ], nil),
        SGSection(@"Under the tracks", @[
            SGHideRow(@"More by the artist", @"The artist's other releases under the tracks", SGRKeyAlbumHideMoreBy),
            SGHideRow(@"Music videos", @"Videos that go with the album", SGRKeyAlbumHideVideos),
            SGHideRow(@"On tour", @"The artist's upcoming shows", SGRKeyAlbumHideConcerts),
            SGHideRow(@"Merch", @"The artist's shop items", SGRKeyAlbumHideMerch),
            SGHideRow(@"You might also like", @"Albums Spotify suggests at the bottom", SGRKeyAlbumHideYouMightLike),
        ]),
    ];
    return [[SGModPage alloc] initWithTitle:@"Albums" intro:nil sections:sections footer:nil];
}
