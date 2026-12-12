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

static SGROptionsPlacement *switched(NSString *title, NSInteger order, BOOL on) {
    SGROptionsPlacement *placement = placed(SGROptionsPlaceLibrary, title, order, nil);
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
        return placed(SGROptionsPlaceDestructive, @"Remove from this playlist", 0, nil);
    if ((starts(title, @"Go to") || starts(title, @"View")) && has(title, @"album")) return placed(SGROptionsPlaceGoTo, @"Album", 0, @"smallcircle.filled.circle");
    if ((starts(title, @"Go to") || starts(title, @"View")) && has(title, @"artist")) return placed(SGROptionsPlaceGoTo, @"Artist", 1, @"person");
    if ([identifier isEqualToString:@"59"]) return placed(SGROptionsPlaceMore, @"Exclude from your taste profile", 50, @"hand.thumbsdown");
    if ([identifier isEqualToString:@"28"]) return placed(SGROptionsPlaceMore, title, 40, @"quote.bubble");
    if ([identifier isEqualToString:@"34"]) return placed(SGROptionsPlaceMore, title, 30, @"list.bullet");
    return placed(SGROptionsPlaceMore, title, 10, nil);
}

SGROptionsPlacement *SGROptionsPlacePageRow(NSString *title) {
    if (!title.length) return placed(SGROptionsPlaceMore, title, 10, nil);
    // Across the top: what is done most with a playlist or an album.
    if (has(title, @"queue")) return placed(SGROptionsPlaceTile, @"Add to queue", 0, @"text.line.last.and.arrowtriangle.forward");
    if (has(title, @"Jam")) return placed(SGROptionsPlaceTile, @"Start a Jam", 1, @"person.2");
    if (starts(title, @"Share")) return placed(SGROptionsPlaceTile, @"Share", 2, @"square.and.arrow.up");
    // Alone at the bottom.
    if (starts(title, @"Delete")) return placed(SGROptionsPlaceDestructive, title, 0, nil);
    // Edit.
    if (starts(title, @"Add to this playlist")) return placed(SGROptionsPlaceEdit, @"Add songs", 0, @"plus");
    if (starts(title, @"Edit playlist")) return placed(SGROptionsPlaceEdit, @"Edit playlist", 1, @"list.bullet");
    // Name & details is where the name, the description and the cover picture are changed.
    if (starts(title, @"Name") && has(title, @"details")) return placed(SGROptionsPlaceEdit, @"Name, cover and details", 2, @"pencil");
    // Create cover art (Spotify's generator) is rarely used: under More, so the first page keeps to 11 rows.
    if (has(title, @"cover art")) return placed(SGROptionsPlaceMore, title, 20, @"photo");
    if (has(title, @"collaborator")) return placed(SGROptionsPlaceEdit, @"Invite collaborators", 4, @"person.badge.plus");
    // In your library: what is on or off as a switch, each the way round its row says now.
    if (starts(title, @"Remove download")) return switched(@"Downloaded", 0, YES);
    if (starts(title, @"Download")) return switched(@"Downloaded", 0, NO);
    if (starts(title, @"Make") && has(title, @"private")) return switched(@"Private", 1, NO);
    if (starts(title, @"Make") && has(title, @"public")) return switched(@"Private", 1, YES);
    if (starts(title, @"Remove from Profile")) return switched(@"On your profile", 2, YES);
    if (starts(title, @"Add to Profile")) return switched(@"On your profile", 2, NO);
    if (starts(title, @"Remove from Your Library") || starts(title, @"Remove from Library")) return switched(@"In your library", 3, YES);
    if (starts(title, @"Add to Your Library") || starts(title, @"Save to Your Library")) return switched(@"In your library", 3, NO);
    if (starts(title, @"Move to folder")) return placed(SGROptionsPlaceLibrary, @"Move to folder", 10, @"folder");
    if (starts(title, @"Add to other playlist") || starts(title, @"Add to another playlist") || starts(title, @"Add to playlist"))
        return placed(SGROptionsPlaceLibrary, @"Add to another playlist", 11, @"text.badge.plus");
    if (starts(title, @"Exclude")) return placed(SGROptionsPlaceMore, @"Exclude from your taste profile", 50, @"hand.thumbsdown");
    return placed(SGROptionsPlaceMore, title, 10, nil);
}
