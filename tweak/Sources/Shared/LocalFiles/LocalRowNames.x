// A local file's new name in Spotify's song rows too (the owner, 18 December 2026: a local song given a name showed it
// in the now playing bar but not as the song's own name). The edit is laid over SPTPlayerTrack's metadata
// (LocalFileInfo.x), which the player and the bar are built from; the rows of Local Files and of playlists are built from
// the playlist's own items (ListUXPlatform_PlaylistRegistryAPI.ItemListRowData), which carry the file's own name. The
// phone's screen (dumps of 18 December, Local Files, the redesign): each row's title is a UILabel with the identifier
// Track.Row.Content.Title-internal inside an SPTEncoreLabel Track.Row.Content.Title, its second line
// Track.Row.Content.Subtitle-internal; the file renamed "Blank Space" showed "04%20-%20Blank%20Space" there while the
// bar said "Blank Space".
//
// So a row's title label given a renamed file's own title (or its second line, the file's own artist) is given the new
// name instead, whether it comes as text or attributed text, or the label is named after its text was set. Only those
// two labels are looked at, by their identifier, before any name is compared. Rows find their cover by the title they
// show (SGLocalFileCoverForRowTitle), which is the new one for a renamed file, so the two agree.
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Shared/LocalFiles/LocalFiles.h"
#import "Shared/LocalFiles/LocalMatch.h"

static NSString *const kTitleLabel = @"Track.Row.Content.Title-internal";
static NSString *const kSubtitleLabel = @"Track.Row.Content.Subtitle-internal";

static NSDictionary<NSString *, NSString *> *sg_titles;    // own title key -> new title
static NSDictionary<NSString *, NSString *> *sg_artists;   // own artist key -> new artist

void SGLocalRowNamesReload(void) {
    NSDictionary *edits = [NSUserDefaults.standardUserDefaults dictionaryForKey:SGKeyLocalFileEdits];
    NSDictionary *names = SGLocalFileRowNames([edits isKindOfClass:NSDictionary.class] ? edits : @{},
                                              ^NSDictionary *(NSString *uri) { return SGLocalFileTags(uri); });
    NSDictionary *titles = names[@"titles"], *artists = names[@"artists"];
    sg_titles = titles.count ? titles : nil;
    sg_artists = artists.count ? artists : nil;
    SGLog(@"local files: %lu renamed title(s) and %lu artist(s) shown in song rows", (unsigned long)titles.count, (unsigned long)artists.count);
}

static BOOL named(UILabel *label, NSString *identifier) {
    return [label.accessibilityIdentifier isEqualToString:identifier];
}

NSString *SGLocalRowNameFor(UILabel *label, NSString *text) {
    if (!text.length || (!sg_titles && !sg_artists)) return nil;
    NSDictionary *names = sg_titles && named(label, kTitleLabel) ? sg_titles : sg_artists && named(label, kSubtitleLabel) ? sg_artists : nil;
    if (!names) return nil;
    NSString *key = SGLocalFileTitleKey(text);
    NSString *renamed = key ? names[key] : nil;
    if (!renamed || [renamed isEqualToString:text]) return nil;
    static NSUInteger logged;
    if (logged < 8) {
        logged++;
        SGLog(@"local files: a song row's %@ \"%@\" shown as \"%@\"", names == sg_titles ? @"title" : @"artist", text, renamed);
    }
    return renamed;
}

static NSAttributedString *renamedAttributed(UILabel *label, NSAttributedString *text) {
    NSString *renamed = SGLocalRowNameFor(label, text.string);
    if (!renamed) return nil;
    return [[NSAttributedString alloc] initWithString:renamed attributes:[text attributesAtIndex:0 effectiveRange:NULL]];
}

// The label as it stands, named now or shown now: renamed in place, its attributes kept.
static void lookAgain(UILabel *label) {
    if (!sg_titles && !sg_artists) return;
    if (!named(label, kTitleLabel) && !named(label, kSubtitleLabel)) return;
    NSAttributedString *attributed = label.attributedText;
    NSAttributedString *renamed = attributed.length ? renamedAttributed(label, attributed) : nil;
    if (renamed) label.attributedText = renamed;
}

%hook UILabel
- (void)setText:(NSString *)text {
    NSString *renamed = (sg_titles || sg_artists) ? SGLocalRowNameFor(self, text) : nil;
    %orig(renamed ?: text);
}

- (void)setAttributedText:(NSAttributedString *)text {
    NSAttributedString *renamed = (sg_titles || sg_artists) && text.length ? renamedAttributed(self, text) : nil;
    %orig(renamed ?: text);
}

- (void)setAccessibilityIdentifier:(NSString *)identifier {
    %orig;
    if (sg_titles || sg_artists) lookAgain(self);
}

- (void)didMoveToWindow {
    %orig;
    if (self.window && (sg_titles || sg_artists)) lookAgain(self);
}
%end

%ctor {
    %init;
    SGLocalRowNamesReload();
    [NSNotificationCenter.defaultCenter addObserverForName:SGLocalFileEditsDidChangeNotification object:nil queue:NSOperationQueue.mainQueue
                                                usingBlock:^(NSNotification *note) { SGLocalRowNamesReload(); }];
}
