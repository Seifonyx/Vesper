#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Album.h"

UIViewController *SGAlbumSettingsPage(void) {
    NSArray<SGModSection *> *sections = @[
        SGSection(@"Header", @[
            SGWithPreview(SGOptionRow(@"Artwork background", @"The cover's colours behind the header", SGKeyAlbumBackdrop), ^(CGRect s, BOOL on) {
                if (on) SGPreviewArtworkFade(SGPreviewRect(s, 0, 0, 1, 0.6), 0.9);
                SGPreviewCover(SGPreviewRect(s, 0.25, 0.08, 0.5, 0.28), 3);
                SGPreviewFill(SGPreviewRect(s, 0.1, 0.42, 0.55, 0.035), 0.9, 1.5);
                for (int i = 0; i < 4; i++) SGPreviewLines(SGPreviewRect(s, 0.1, 0.56 + i * 0.1, 0.7, 0.05), 2, 0.25);
            }),
        ]),
        SGSection(@"In the header", @[
            SGShowRow(@"Explore (video deck)", @"The row of short videos under the cover", SGHideAlbumExplore),
            SGShowRow(@"Add to library", @"The plus button beside the title", SGHideAlbumAddTo),
            SGShowRow(@"Download", @"The download arrow beside the title", SGHideAlbumDownload),
            SGShowRow(@"More options", @"The ⋯ button beside the title", SGHideAlbumMore),
        ]),
        SGNotedSection(@"On the page", @[
            SGShowRow(@"More by the artist", @"The artist's other releases under the tracks", SGHideAlbumMoreBy),
            SGShowRow(@"Related music videos", @"Videos that go with the album", SGHideAlbumVideos),
            SGShowRow(@"Concerts", @"The artist's upcoming shows", SGHideAlbumConcerts),
            SGShowRow(@"Merch", @"The artist's shop items", SGHideAlbumMerch),
            SGShowRow(@"You might also like", @"Albums Spotify suggests at the bottom", SGHideAlbumYouMightLike),
        ], @"Hiding these works only with Spotify in English."),
    ];
    return [[SGModPage alloc] initWithTitle:@"Album" intro:nil sections:sections footer:nil];
}
