#import "SGROptionsGroups.h"

@implementation SGROptionsPlacement
@end

static SGROptionsPlacement *placed(SGROptionsPlace place, NSString *title, NSInteger order, NSString *symbol) {
    SGROptionsPlacement *placement = [SGROptionsPlacement new];
    placement.place = place;
    placement.title = title;
    placement.order = order;
    placement.symbol = symbol;
    return placement;
}

static SGROptionsPlacement *switched(NSString *title, NSInteger order, BOOL on, NSString *symbol) {
    SGROptionsPlacement *placement = placed(SGROptionsPlaceLibrary, title, order, symbol);
    placement.on = @(on);
    return placement;
}

static BOOL has(NSString *text, NSString *part) {
    return [text rangeOfString:part options:NSCaseInsensitiveSearch].location != NSNotFound;
}

static BOOL starts(NSString *text, NSString *start) {
    return [text rangeOfString:start options:NSCaseInsensitiveSearch | NSAnchoredSearch].location != NSNotFound;
}

SGROptionsPlacement *SGROptionsPlaceSongRow(NSString *identifier, NSString *title) {
    // The player's rows by number (9.1.78): Add to playlist, Add to Queue, Share across the top, in the Music app's order.
    if ([identifier isEqualToString:@"19"]) return placed(SGROptionsPlaceTile, @"Add to playlist", 0, @"text.badge.plus");
    if ([identifier isEqualToString:@"11"]) return placed(SGROptionsPlaceTile, @"Add to queue", 1, @"text.line.last.and.arrowtriangle.forward");
    if ([identifier isEqualToString:@"9"]) return placed(SGROptionsPlaceTile, @"Share", 2, @"square.and.arrow.up");
    if ([identifier isEqualToString:@"27"] || starts(title, @"Remove from this playlist"))
        return placed(SGROptionsPlaceDestructive, @"Remove from this playlist", 0, @"minus.circle");
    if ((starts(title, @"Go to") || starts(title, @"View")) && has(title, @"album")) return placed(SGROptionsPlaceGoTo, @"Album", 0, @"smallcircle.filled.circle");
    if ((starts(title, @"Go to") || starts(title, @"View")) && has(title, @"artist")) return placed(SGROptionsPlaceGoTo, @"Artist", 1, @"person");
    if ([identifier isEqualToString:@"59"]) return placed(SGROptionsPlaceMore, @"Exclude from your taste profile", 50, @"hand.thumbsdown");
    if ([identifier isEqualToString:@"28"]) return placed(SGROptionsPlaceMore, title, 40, @"quote.bubble");
    if ([identifier isEqualToString:@"34"]) return placed(SGROptionsPlaceMore, title, 30, @"list.bullet");
    return placed(SGROptionsPlaceMore, title, 10, SGROptionsSymbolFor(title));
}

SGROptionsPlacement *SGROptionsPlacePageRow(NSString *title) {
    if (!title.length) return placed(SGROptionsPlaceMore, title, 10, nil);
    // Across the top: what is done most with a playlist or an album.
    if (has(title, @"queue")) return placed(SGROptionsPlaceTile, @"Add to queue", 0, @"text.line.last.and.arrowtriangle.forward");
    if (has(title, @"Jam")) return placed(SGROptionsPlaceTile, @"Start a Jam", 1, @"person.2");
    if (starts(title, @"Share")) return placed(SGROptionsPlaceTile, @"Share", 2, @"square.and.arrow.up");
    // Alone at the bottom.
    if (starts(title, @"Delete")) return placed(SGROptionsPlaceDestructive, title, 0, @"trash");
    // Edit.
    if (starts(title, @"Add to this playlist")) return placed(SGROptionsPlaceEdit, @"Add songs", 0, @"plus");
    if (starts(title, @"Edit playlist")) return placed(SGROptionsPlaceEdit, @"Edit playlist", 1, @"list.bullet");
    // Name & details is where the name, the description and the cover picture are changed.
    if (starts(title, @"Name") && has(title, @"details")) return placed(SGROptionsPlaceEdit, @"Name, cover and details", 2, @"pencil");
    // Create cover art (Spotify's generator) is rarely used: under More, so the first page keeps to 11 rows.
    if (has(title, @"cover art")) return placed(SGROptionsPlaceMore, title, 20, @"photo");
    if (has(title, @"collaborator")) return placed(SGROptionsPlaceEdit, @"Invite collaborators", 4, @"person.badge.plus");
    // In your library: what is on or off as a switch, each the way round its row says now.
    if (starts(title, @"Remove download")) return switched(@"Downloaded", 0, YES, @"arrow.down.circle");
    if (starts(title, @"Download")) return switched(@"Downloaded", 0, NO, @"arrow.down.circle");
    if (starts(title, @"Make") && has(title, @"private")) return switched(@"Private", 1, NO, @"lock");
    if (starts(title, @"Make") && has(title, @"public")) return switched(@"Private", 1, YES, @"lock");
    if (starts(title, @"Remove from Profile")) return switched(@"On your profile", 2, YES, @"person.crop.circle");
    if (starts(title, @"Add to Profile")) return switched(@"On your profile", 2, NO, @"person.crop.circle");
    if (starts(title, @"Remove from Your Library") || starts(title, @"Remove from Library")) return switched(@"In your library", 3, YES, @"books.vertical");
    if (starts(title, @"Add to Your Library") || starts(title, @"Save to Your Library")) return switched(@"In your library", 3, NO, @"books.vertical");
    if (starts(title, @"Move to folder")) return placed(SGROptionsPlaceLibrary, @"Move to folder", 10, @"folder");
    if (starts(title, @"Add to other playlist") || starts(title, @"Add to another playlist") || starts(title, @"Add to playlist"))
        return placed(SGROptionsPlaceLibrary, @"Add to another playlist", 11, @"text.badge.plus");
    if (starts(title, @"Exclude")) return placed(SGROptionsPlaceMore, @"Exclude from your taste profile", 50, @"hand.thumbsdown");
    return placed(SGROptionsPlaceMore, title, 10, SGROptionsSymbolFor(title));
}

NSString *const SGROptionsFallbackSymbol = @"ellipsis.circle";

// Spotify's rows (9.1.78, a song's, a playlist's, an album's, an artist's, a show's) and Vesper's own, by their words.
// The first match wins, so the narrower words come before the wider ones ("Remove from Liked" before "Liked").
NSString *SGROptionsSymbolFor(NSString *title) {
    if (!title.length) return nil;
    static NSArray<NSArray<NSString *> *> *table;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        table = @[
            // what is said first, whole
            @[@"^Automatic", @"arrow.triangle.branch"], @[@"^Imported LRC", @"doc.text"],
            @[@"^Blur", @"drop.halffull"], @[@"^Replace Video", @"arrow.triangle.2.circlepath"], @[@"^Remove Video", @"trash"],
            @[@"^Still$", @"photo"], @[@"^Colours$", @"paintpalette"], @[@"^Fluid$", @"drop"], @[@"^Animated$", @"film"],
            @[@"^Visualiser$", @"waveform"], @[@"^Fill$", @"square.fill"], @[@"^Shader$", @"circle.hexagongrid"],
            @[@"^Black$", @"circle.fill"], @[@"^Picture$", @"photo.on.rectangle"],
            // taken away
            @[@"Remove from Liked", @"heart.slash"], @[@"Remove from queue", @"minus.circle"], @[@"Clear queue", @"xmark.circle"],
            @[@"Remove download", @"arrow.down.circle"], @[@"Remove from Profile", @"person.crop.circle.badge.minus"],
            @[@"Remove from Your Library", @"books.vertical"], @[@"Remove from Library", @"books.vertical"],
            @[@"Remove from this playlist", @"minus.circle"], @[@"Unfollow", @"person.badge.minus"], @[@"Unpin", @"pin.slash"],
            @[@"^Delete", @"trash"], @[@"^Remove", @"minus.circle"],
            // kept, added, made
            @[@"Liked Songs", @"heart"], @[@"^Like", @"heart"], @[@"queue", @"text.line.last.and.arrowtriangle.forward"],
            @[@"Add to Profile", @"person.crop.circle.badge.plus"], @[@"Your Library", @"books.vertical"], @[@"^Save to", @"books.vertical"],
            @[@"Add to this playlist", @"plus"], @[@"to playlist", @"text.badge.plus"], @[@"other playlist", @"text.badge.plus"],
            @[@"another playlist", @"text.badge.plus"], @[@"^Follow", @"person.badge.plus"], @[@"collaborat", @"person.badge.plus"],
            @[@"^Pin", @"pin"], @[@"folder", @"folder"], @[@"^Duplicate", @"plus.square.on.square"], @[@"similar", @"square.on.square"],
            @[@"cover art", @"photo"], @[@"home screen", @"plus.app"], @[@"Manage downloads", @"arrow.down.circle.dotted"],
            @[@"^Download", @"arrow.down.circle"], @[@"private", @"lock"], @[@"public", @"globe"], @[@"^Rename", @"pencil"],
            @[@"^Name", @"pencil"], @[@"^Edit", @"pencil"], @[@"^Sort", @"arrow.up.arrow.down"],
            // where it goes
            @[@"radio", @"dot.radiowaves.left.and.right"], @[@"album", @"smallcircle.filled.circle"], @[@"artist", @"person"],
            @[@"episode", @"play.circle"], @[@"podcast", @"mic"], @[@"^Go to show", @"mic"], @[@"^Go to song", @"music.note"],
            @[@"^Go to", @"arrow.up.right"], @[@"^View", @"arrow.up.right"],
            // what it is, and what to do about it
            @[@"Share", @"square.and.arrow.up"], @[@"^Copy", @"link"], @[@"Spotify Code", @"barcode"], @[@" Jam", @"person.2"],
            @[@"Sleep timer", @"moon.zzz"], @[@"credits", @"info.circle"], @[@"lyrics", @"quote.bubble"],
            @[@"translat", @"character.bubble"], @[@"video", @"play.rectangle"], @[@"^Hide", @"eye.slash"], @[@"^Don't play", @"nosign"], @[@"^Don’t play", @"nosign"],
            @[@"taste profile", @"hand.thumbsdown"], @[@"^Exclude", @"hand.thumbsdown"], @[@"recommendations", @"hand.thumbsdown"],
            @[@"^Report", @"exclamationmark.bubble"], @[@"^Mark as", @"checkmark.circle"], @[@"^Eat ", @"fork.knife"],
            @[@"^Sound$", @"slider.horizontal.3"], @[@"^Cut a part$", @"scissors"], @[@"Canvas", @"film"], @[@"^More$", @"ellipsis"],
        ];
    });
    for (NSArray<NSString *> *rule in table) {
        NSString *words = rule[0];
        BOOL anchored = [words hasPrefix:@"^"], whole = [words hasSuffix:@"$"];
        if (anchored) words = [words substringFromIndex:1];
        if (whole) words = [words substringToIndex:words.length - 1];
        BOOL match = whole ? [title caseInsensitiveCompare:words] == NSOrderedSame
                   : anchored ? starts(title, words) : has(title, words);
        if (match) return rule[1];
    }
    return nil;
}
