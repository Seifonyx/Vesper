#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGVesperArt.h"
#import "Library.h"
#import "LibraryHide.h"

// Every item Your Library has shown, hidden or not: the hidden ones first, so what was put away is easy to find.
static UIViewController *hiddenItemsPage(void) {
    NSMutableArray<NSString *> *hidden = [NSMutableArray array], *shown = [NSMutableArray array];
    for (NSString *title in SGRLibrarySeenTitles()) [SGRLibraryIsHidden(title) ? hidden : shown addObject:title];
    NSArray<NSString *> *ordered = [hidden arrayByAddingObjectsFromArray:[shown sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)]];
    NSMutableArray<SGModRow *> *rows = [NSMutableArray array];
    for (NSString *title in ordered) {
        SGModRow *row = SGOptionRow(title, nil, [SGRKeyLibraryHiddenPrefix stringByAppendingString:title]);
        row.changed = ^(BOOL on) {
            [NSNotificationCenter.defaultCenter postNotificationName:SGRLibraryHiddenDidChangeNotification object:title];
        };
        [rows addObject:row];
    }
    if (!rows.count) {
        SGModPage *none = [[SGModPage alloc] initWithTitle:@"Hidden items" intro:nil sections:@[] footer:nil];
        none.footerView = SGVesperEmptyState(@"Nothing to hide yet", @"Open Your Library once. What it shows is listed here.", UIScreen.mainScreen.bounds.size.width);
        return none;
    }
    return [[SGModPage alloc] initWithTitle:@"Hidden items"
                                      intro:@"Switch one on to hide it from Your Library. Nothing is deleted."
                                   sections:@[SGSection(nil, rows)]
                                     footer:@"Works when Your Library is a list, not a grid."];
}

UIViewController *SGRLibrarySettingsPage(void) {
    SGModRow *chips = SGOptionRow(@"Hide the filters", @"Playlists, Podcasts, Albums and Artists under the title", SGRKeyLibraryHideChips);
    SGModRow *items = SGWithSymbol(SGPageRow(@"Hidden items", ^UIViewController *{ return hiddenItemsPage(); }), @"eye.slash");
    items.value = ^NSString *{
        NSUInteger count = 0;
        for (NSString *title in SGRLibrarySeenTitles()) if (SGRLibraryIsHidden(title)) count++;
        return count ? [NSString stringWithFormat:@"%lu", (unsigned long)count] : @"None";
    };
    return [[SGModPage alloc] initWithTitle:@"Library"
                                      intro:nil
                                   sections:@[SGSection(nil, @[items]), SGSection(nil, @[chips])]
                                     footer:nil];
}
