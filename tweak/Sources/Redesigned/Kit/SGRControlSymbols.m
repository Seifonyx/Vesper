// One icon set: the system symbol the redesign draws for one of Spotify's buttons (SGRControlSymbols.h).
#import "SGRControlSymbols.h"

// Spotify's buttons on the redesign's pages, by their words (9.1.78, English) or identifiers: the first match wins.
NSString *SGRSymbolForControl(NSString *word, NSString *identifier) {
    static NSArray<NSArray<NSString *> *> *table;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        table = @[
            @[@"Pause", @"pause.fill"], @[@"Resume", @"play.fill"], @[@"Play", @"play.fill"],
            @[@"Shuffle", @"shuffle"], @[@"Smart Shuffle", @"shuffle"], @[@"More", @"ellipsis"], @[@"options", @"ellipsis"], @[@"Share", @"square.and.arrow.up"],
            @[@"Sort", @"arrow.up.arrow.down"], @[@"Filter", @"line.3.horizontal.decrease"], @[@"Search", @"magnifyingglass"],
            @[@"Jam", @"person.2"], @[@"Edit", @"pencil"], @[@"Settings", @"gearshape"], @[@"Recents", @"clock"],
            @[@"History", @"clock"], @[@"Back", @"chevron.left"], @[@"Close", @"xmark"], @[@"Add songs", @"plus"],
            @[@"Create", @"plus"], @[@"Invite", @"person.badge.plus"], @[@"Enhance", @"wand.and.rays"],
            @[@"Repeat", @"repeat"], @[@"Queue", @"list.bullet"], @[@"Connect", @"hifispeaker"], @[@"Devices", @"hifispeaker"],
            @[@"Lyrics", @"quote.bubble"], @[@"Sleep", @"moon.zzz"], @[@"Previous", @"backward.fill"], @[@"Next", @"forward.fill"],
            @[@"Skip back", @"gobackward.15"], @[@"Skip forward", @"goforward.15"],
        ];
    });
    // A button without words goes by its identifier alone (a nil word would match every rule).
    for (NSArray<NSString *> *rule in word.length ? table : @[]) {
        if ([word rangeOfString:rule[0] options:NSCaseInsensitiveSearch | NSAnchoredSearch].location != NSNotFound) return rule[1];
    }
    NSString *lower = identifier.lowercaseString;
    if ([lower containsString:@"shuffle"]) return @"shuffle";
    if ([lower containsString:@"contextmenu"] || [lower containsString:@"more"]) return @"ellipsis";
    if ([lower containsString:@"share"]) return @"square.and.arrow.up";
    if ([lower containsString:@"sort"]) return @"arrow.up.arrow.down";
    return nil;
}
