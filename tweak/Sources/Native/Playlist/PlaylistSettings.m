#import "Settings/SGModPage.h"
#import "Playlist.h"

UIViewController *SGPlaylistSettingsPage(void) {
    return [[SGModPage alloc] initWithTitle:@"Playlists" intro:nil sections:@[
        SGSection(@"Header", @[
            SGWithPreview(SGOptionRow(@"Artwork background", @"The cover's colours behind the header", SGKeyPlaylistBackdrop), ^(CGRect s, BOOL on) {
                if (on) SGPreviewArtworkFade(SGPreviewRect(s, 0, 0, 1, 0.6), 0.9);
                SGPreviewCover(SGPreviewRect(s, 0.25, 0.08, 0.5, 0.28), 3);
                SGPreviewFill(SGPreviewRect(s, 0.1, 0.42, 0.55, 0.035), 0.9, 1.5);
                for (int i = 0; i < 4; i++) SGPreviewLines(SGPreviewRect(s, 0.1, 0.56 + i * 0.1, 0.7, 0.05), 2, 0.25);
            }),
        ]),
        SGSection(@"In the header", @[
            SGShowRow(@"Cover artwork", @"The big cover at the top", SGHidePlaylistArtwork),
            SGShowRow(@"Description", @"The text under the title", SGHidePlaylistDescription),
            SGShowRow(@"Creator and collaborators", @"Who made the playlist", SGHidePlaylistCreator),
            SGShowRow(@"Length and saves", @"Its length and how many saved it", SGHidePlaylistLength),
        ]),
        SGSection(@"Buttons", @[
            SGShowRow(@"Video", @"The video button in the header", SGHidePlaylistVideo),
            SGShowRow(@"Add to library", @"The plus button in the header", SGHidePlaylistAddTo),
            SGShowRow(@"Download", @"The download arrow in the header", SGHidePlaylistDownload),
            SGShowRow(@"Share", @"The share button in the header", SGHidePlaylistShare),
            SGShowRow(@"More", @"The ⋯ button in the header", SGHidePlaylistMore),
        ]),
        SGSection(@"Above the tracks", @[
            SGShowRow(@"Curation pills", @"The chips that filter the tracks", SGHidePlaylistPills),
            SGShowRow(@"Find and sort bar", @"Search and sort above the tracks", SGHidePlaylistFind),
        ]),
    ] footer:nil];
}
