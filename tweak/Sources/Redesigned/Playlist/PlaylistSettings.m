#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Playlist.h"

UIViewController *SGRPlaylistSettingsPage(void) {
    SGModRow *fullCover = SGWithPreview(SGSwitchRow(@"Full screen cover", @"The cover fills the top of the page", SGRKeyPlaylistFullCover),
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
    fullCover.info = @"Spreads the playlist's cover edge to edge behind the title, with a fade at the foot and a blur as you scroll. Off, the cover stays a card above the title.";
    return [[SGModPage alloc] initWithTitle:@"Playlists"
                                      intro:nil
                                   sections:@[SGSection(nil, @[fullCover])]
                                     footer:nil];
}
