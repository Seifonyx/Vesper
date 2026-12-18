#import "Shared/SongCuts/SGSongCutsEditor.h"
#import "Shared/Audio/SGAudioPipeline.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Shared/Player/SpeedPitch.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "Shared/AnimatedArtwork/AnimatedArtwork.h"
#import "Shared/LocalFiles/LocalFiles.h"
#import "Shared/SGRLocalCanvasStore.h"
#import "PlayerLocalCanvas.h"
#import "Player.h"
#import "SGRPlayerMenu.h"
#import "PlayerLyricsShift.h"
#import "SGROptionsGroups.h"

// A sheet this soon after the ⋯'s tap is the player's.
static const NSTimeInterval kMenuAfterTap = 3;
static const NSTimeInterval kRowsWait = 4;
// The black behind the card; Spotify's dimming is 0.7, which is a sheet's and not a menu's.
static const CGFloat kDimming = 0.42;   // the veil under the options sheet
// How long the sheet waits for all of Spotify's rows before it rises with what it has.
static const NSTimeInterval kRiseWait = 0.6;
// A sheet hidden as its presentation begins and still without a menu taken over by then is shown again.
static const NSTimeInterval kClaimWait = 1;
// How often the table is looked at while the card waits for Spotify's rows.
static const NSTimeInterval kRowsPoll = 0.05;
// The rows of the last menu, for the next one to open on.
static NSString *const kLastRowsKey = @"spotifyglass.redesign.player.menuRows";

// Whether the hooks are in, so the ⋯ is watched only when a menu can be taken over.
static BOOL sgr_menuOn;
static __weak UIView *sgr_moreButton;
static NSTimeInterval sgr_moreTappedAt;
static char kTakeoverKey, kWatchedKey, kDimmingKey, kMaskKey, kSavedMaskKey, kClaimKey, kTakenKey, kHiddenDimmingsKey;

#pragma mark - local canvas video picker

@interface SGRLocalCanvasPickerCoordinator : NSObject <UIDocumentPickerDelegate>
@property (nonatomic, copy) NSString *trackKey;
@end

static SGRLocalCanvasPickerCoordinator *sgr_activeCanvasPicker;

@implementation SGRLocalCanvasPickerCoordinator

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *picked = urls.firstObject;
    NSString *key = self.trackKey;
    sgr_activeCanvasPicker = nil;
    if (!picked || !key.length) return;

    NSError *error = nil;
    BOOL saved = [[SGRLocalCanvasStore sharedStore] saveVideoFromURL:picked forTrackKey:key error:&error];
    if (saved) {
        SGLog(@"redesign player menu: saved local canvas video for key %@", key);
        SGRRefreshActiveLocalCanvas();
    } else {
        SGLog(@"redesign player menu: failed saving local canvas video (%@)", error.localizedDescription);
    }
}

- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)controller {
    sgr_activeCanvasPicker = nil;
}

@end

static void SGRPresentLocalCanvasPicker(UIViewController *presenter, NSString *trackKey) {
    if (!presenter || !trackKey.length) return;
    UIDocumentPickerViewController *picker = nil;
    if (@available(iOS 14.0, *)) {
        picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeMovie, UTTypeVideo] asCopy:YES];
    } else {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
        picker = [[UIDocumentPickerViewController alloc] initWithDocumentTypes:@[@"public.movie", @"public.video"] inMode:UIDocumentPickerModeImport];
#pragma clang diagnostic pop
    }
    SGRLocalCanvasPickerCoordinator *coordinator = [SGRLocalCanvasPickerCoordinator new];
    coordinator.trackKey = trackKey;
    sgr_activeCanvasPicker = coordinator;
    picker.delegate = coordinator;
    picker.allowsMultipleSelection = NO;
    [presenter presentViewController:picker animated:YES completion:nil];
}

// The key a song's Local Canvas video is kept under; the player's cover finds it by the same (PlayerArtwork.x).
NSString *SGRLocalCanvasKeyFor(SPTPlayerTrack *track) {
    if (!track) return nil;

    NSString *uri = SGURIString(track.URI);
    NSDictionary *metadata = SGTrackOriginalMetadata(track) ?: ([track respondsToSelector:@selector(metadata)] ? track.metadata : nil);

    BOOL isLocal = SGLocalFileIs(uri)
        || [uri hasPrefix:@"spotify:local:"]
        || [uri hasPrefix:@"file://"]
        || (uri.length && ![uri hasPrefix:@"spotify:track:"] && ![uri hasPrefix:@"spotify:episode:"]);
    if (!isLocal && [metadata isKindOfClass:NSDictionary.class]) {
        NSString *localFlag = [metadata[@"is_local"] isKindOfClass:NSString.class] ? metadata[@"is_local"] : nil;
        if ([localFlag isEqualToString:@"true"] || [localFlag isEqualToString:@"1"]) {
            isLocal = YES;
        }
    }
    if (!isLocal) return nil;

    NSString *title = nil;
    if ([metadata isKindOfClass:NSDictionary.class] && [metadata[@"title"] isKindOfClass:NSString.class]) {
        title = metadata[@"title"];
    }
    if (!title.length && [track respondsToSelector:@selector(name)]) {
        id nameValue = ((id (*)(id, SEL))objc_msgSend)(track, @selector(name));
        if ([nameValue isKindOfClass:NSString.class]) title = nameValue;
    }

    NSString *artist = nil;
    if ([metadata isKindOfClass:NSDictionary.class] && [metadata[@"artist_name"] isKindOfClass:NSString.class]) {
        artist = metadata[@"artist_name"];
    } else if ([track respondsToSelector:@selector(artistName)]) {
        id artistValue = ((id (*)(id, SEL))objc_msgSend)(track, @selector(artistName));
        if ([artistValue isKindOfClass:NSString.class]) artist = artistValue;
    }

    NSString *album = ([metadata isKindOfClass:NSDictionary.class] && [metadata[@"album_title"] isKindOfClass:NSString.class]) ? metadata[@"album_title"] : nil;

    long long durationMs = 0;
    if ([metadata isKindOfClass:NSDictionary.class] && [metadata[@"duration"] respondsToSelector:@selector(longLongValue)]) {
        durationMs = [metadata[@"duration"] longLongValue];
    }

    NSString *key = [[SGRLocalCanvasStore sharedStore] trackKeyForTitle:title
                                                                artist:artist
                                                                 album:album
                                                        durationMillis:durationMs
                                                           isLocalFile:YES];
    if (key.length) return key;
    return uri.length ? [NSString stringWithFormat:@"local_uri_%@", uri] : @"local_track_fallback";
}

static NSString *SGRLocalCanvasKeyForCurrentTrack(void) {
    return SGRLocalCanvasKeyFor(SGPlayerState().track);
}

#pragma mark - where each of Spotify's rows goes

// Where each of Spotify's rows goes, by its number or its words: SGROptionsGroups.m.

static UIImage *symbol(NSString *name) {
    UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:17 weight:UIImageSymbolWeightRegular];
    return name ? [UIImage systemImageNamed:name withConfiguration:config] : nil;
}

#pragma mark - the player's ⋯

@interface SGRPlayerMoreTapWatcher : NSObject <UIGestureRecognizerDelegate>
@end

@implementation SGRPlayerMoreTapWatcher
- (void)tapped:(id)sender {
    UIView *button = [sender isKindOfClass:UIGestureRecognizer.class] ? ((UIGestureRecognizer *)sender).view : sender;
    sgr_moreButton = button;
    sgr_moreTappedAt = CACurrentMediaTime();
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)recognizer shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    return YES;
}
@end

void SGRPlayerMenuWatchMoreButton(UIView *button) {
    if (!sgr_menuOn || !button || objc_getAssociatedObject(button, &kWatchedKey)) return;
    static SGRPlayerMoreTapWatcher *watcher;
    if (!watcher) watcher = [SGRPlayerMoreTapWatcher new];
    objc_setAssociatedObject(button, &kWatchedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if ([button isKindOfClass:UIControl.class]) {
        [(UIControl *)button addTarget:watcher action:@selector(tapped:) forControlEvents:UIControlEventTouchUpInside | UIControlEventPrimaryActionTriggered];
    }
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:watcher action:@selector(tapped:)];
    tap.cancelsTouchesInView = NO;
    tap.delaysTouchesEnded = NO;
    tap.delegate = watcher;
    [button addGestureRecognizer:tap];
}

#pragma mark - Spotify's rows, read

@interface SGRPlayerMenuSpotifyRow : NSObject
@property (nonatomic, strong) NSIndexPath *indexPath;
@property (nonatomic, copy) NSString *identifier, *title, *subtitle;
@property (nonatomic, strong) UIImage *image;
@property (nonatomic) BOOL disabled;
@end

@implementation SGRPlayerMenuSpotifyRow
@end

static UITableView *tableIn(UIView *root, int depth) {
    if ([root isKindOfClass:UITableView.class]) return (UITableView *)root;
    if (!root || depth > 6) return nil;
    for (UIView *child in root.subviews) {
        UITableView *table = tableIn(child, depth + 1);
        if (table) return table;
    }
    return nil;
}

static NSInteger rowCount(UITableView *table) {
    NSInteger rows = 0;
    for (NSInteger section = 0; section < table.numberOfSections; section++) rows += [table numberOfRowsInSection:section];
    return rows;
}

// The ListRow of a cell: the control that carries the item's number.
static UIControl *listRowIn(UITableViewCell *cell) {
    __block UIControl *found = nil;
    SGForEachView(cell.contentView, ^(UIView *v) {
        if (!found && [v isKindOfClass:UIControl.class] && v.accessibilityIdentifier.length) found = (UIControl *)v;
    });
    return found;
}

static BOOL shown(UIView *view, UIView *within) {
    for (UIView *v = view; v && v != within; v = v.superview) {
        if (v.hidden || v.alpha < 0.01) return NO;
    }
    return YES;
}

static SGRPlayerMenuSpotifyRow *readRow(UITableViewCell *cell, NSIndexPath *indexPath) {
    UIControl *control = listRowIn(cell);
    if (!control) return nil;
    NSMutableArray<UILabel *> *labels = [NSMutableArray array];
    __block UIImageView *glyph = nil;
    SGForEachView(control, ^(UIView *v) {
        if ([v isKindOfClass:UILabel.class] && ((UILabel *)v).text.length && shown(v, control)) [labels addObject:(UILabel *)v];
        if (!glyph && [v isKindOfClass:UIImageView.class] && ((UIImageView *)v).image && v.bounds.size.width <= 40 && shown(v, control)) glyph = (UIImageView *)v;
    });
    if (!labels.count) return nil;
    [labels sortUsingComparator:^NSComparisonResult(UILabel *a, UILabel *b) {
        CGPoint pa = [a convertPoint:CGPointZero toView:control], pb = [b convertPoint:CGPointZero toView:control];
        if (fabs(pa.y - pb.y) > 1) return pa.y < pb.y ? NSOrderedAscending : NSOrderedDescending;
        return pa.x < pb.x ? NSOrderedAscending : NSOrderedDescending;
    }];
    SGRPlayerMenuSpotifyRow *row = [SGRPlayerMenuSpotifyRow new];
    row.indexPath = indexPath;
    // Spotify's number for the row. A page's rows share some (12 December, a playlist: Edit playlist, Switch to video
    // and Delete playlist were all "0", three more "Components.UI.ContextMenuRow"), so those are known by their words
    // too, or a tap on one would fire another.
    NSString *tag = control.accessibilityIdentifier;
    BOOL number = tag.length && ![tag isEqualToString:@"0"] &&
                  [tag rangeOfCharacterFromSet:NSCharacterSet.decimalDigitCharacterSet.invertedSet].location == NSNotFound;
    row.identifier = number ? tag : [NSString stringWithFormat:@"%@|%@", tag, labels[0].text];
    row.title = labels[0].text;
    if (labels.count > 1) row.subtitle = labels[1].text;
    // "Lyrics • Off" is one label of Spotify's: its state goes under the words, the way the Music app puts it.
    NSRange dot = [row.title rangeOfString:@" • "];
    if (!row.subtitle && dot.location != NSNotFound && dot.location > 0) {
        row.subtitle = [row.title substringFromIndex:NSMaxRange(dot)];
        row.title = [row.title substringToIndex:dot.location];
    }
    row.image = glyph.image;
    row.disabled = !control.enabled || !shown(control, cell);
    return row;
}

static void withEveryCell(UITableView *table, void (^block)(void)) {
    CGRect saved = table.bounds;
    [table layoutIfNeeded];
    UIEdgeInsets insets = table.adjustedContentInset;
    BOOL grown = NO;
    for (int round = 0; round < 3; round++) {
        NSInteger sections = table.numberOfSections;
        CGFloat content = table.contentSize.height;
        if (sections) content = MAX(content, CGRectGetMaxY([table rectForSection:sections - 1]));
        CGRect wanted = CGRectMake(saved.origin.x, -insets.top, saved.size.width, MAX(content + insets.top + insets.bottom, saved.size.height));
        if (CGRectEqualToRect(table.bounds, wanted)) break;
        table.bounds = wanted;
        grown = YES;
        [table layoutIfNeeded];
    }
    block();
    if (grown) {
        table.bounds = saved;
        [table layoutIfNeeded];
    }
}

static NSArray<SGRPlayerMenuSpotifyRow *> *readRows(UITableView *table, BOOL *complete) {
    NSInteger count = rowCount(table);
    *complete = NO;
    if (!count) return @[];
    NSMutableArray<SGRPlayerMenuSpotifyRow *> *rows = [NSMutableArray array];
    __block NSInteger cells = 0;
    withEveryCell(table, ^{
        for (NSInteger section = 0; section < table.numberOfSections; section++) {
            for (NSInteger item = 0; item < [table numberOfRowsInSection:section]; item++) {
                NSIndexPath *indexPath = [NSIndexPath indexPathForRow:item inSection:section];
                UITableViewCell *cell = [table cellForRowAtIndexPath:indexPath];
                if (cell) cells++;
                SGRPlayerMenuSpotifyRow *row = cell ? readRow(cell, indexPath) : nil;
                if (row) [rows addObject:row];
            }
        }
    });
    *complete = cells == count;
    if (!*complete) {
        static int logged;
        if (logged++ < 3) SGLog(@"redesign player menu: %ld of the table's %ld rows had a cell to read", (long)cells, (long)count);
    }
    return rows;
}

static NSString *signatureOf(NSArray<SGRPlayerMenuSpotifyRow *> *rows) {
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    for (SGRPlayerMenuSpotifyRow *row in rows) [parts addObject:[NSString stringWithFormat:@"%@=%@|%@|%d", row.identifier, row.title, row.subtitle ?: @"", row.disabled]];
    return [parts componentsJoinedByString:@", "];
}

// Every number once, with its words and where it went, so kKnown can grow from the log.
static void logNumbers(NSArray<SGRPlayerMenuSpotifyRow *> *rows) {
    static NSMutableSet<NSString *> *seen;
    if (!seen) seen = [NSMutableSet set];
    NSMutableArray<NSString *> *fresh = [NSMutableArray array];
    for (SGRPlayerMenuSpotifyRow *row in rows) {
        if ([seen containsObject:row.identifier]) continue;
        [seen addObject:row.identifier];
        SGROptionsPlacement *placement = SGROptionsPlaceSongRow(row.identifier, row.title);
        [fresh addObject:[NSString stringWithFormat:@"%@ \"%@\"%@", row.identifier, row.title,
                          placement.place == SGROptionsPlaceMore ? @" (under More)" : @""]];
    }
    if (fresh.count) SGLog(@"redesign player menu: Spotify's rows %@", [fresh componentsJoinedByString:@", "]);
}

#pragma mark - the rows of the last menu

static NSArray<SGRPlayerMenuSpotifyRow *> *sgr_lastRows;
static NSString *sgr_lastSignature;

static NSArray<SGRPlayerMenuSpotifyRow *> *lastRows(void) {
    if (sgr_lastRows) return sgr_lastRows;
    NSData *data = [NSUserDefaults.standardUserDefaults dataForKey:kLastRowsKey];
    if (!data) return nil;
    NSSet *classes = [NSSet setWithObjects:NSArray.class, NSDictionary.class, NSString.class, NSNumber.class, UIImage.class, nil];
    id stored = [NSKeyedUnarchiver unarchivedObjectOfClasses:classes fromData:data error:nil];
    NSMutableArray<SGRPlayerMenuSpotifyRow *> *rows = [NSMutableArray array];
    for (NSDictionary *entry in [stored isKindOfClass:NSArray.class] ? stored : @[]) {
        if (![entry isKindOfClass:NSDictionary.class] || ![entry[@"id"] isKindOfClass:NSString.class] || ![entry[@"title"] isKindOfClass:NSString.class]) continue;
        SGRPlayerMenuSpotifyRow *row = [SGRPlayerMenuSpotifyRow new];
        row.identifier = entry[@"id"];
        row.title = entry[@"title"];
        row.subtitle = [entry[@"subtitle"] isKindOfClass:NSString.class] ? entry[@"subtitle"] : nil;
        row.image = [entry[@"image"] isKindOfClass:UIImage.class] ? entry[@"image"] : nil;
        row.disabled = [entry[@"disabled"] boolValue];
        [rows addObject:row];
    }
    sgr_lastRows = rows.count ? rows : nil;
    sgr_lastSignature = sgr_lastRows ? signatureOf(sgr_lastRows) : nil;
    return sgr_lastRows;
}

// Kept only when they differ from what is kept. A row the card draws with a glyph of its own keeps no picture.
static void keepRows(NSArray<SGRPlayerMenuSpotifyRow *> *rows, NSString *signature) {
    if ([signature isEqualToString:sgr_lastSignature]) return;
    sgr_lastRows = rows;
    sgr_lastSignature = signature;
    NSMutableArray *stored = [NSMutableArray array], *bare = [NSMutableArray array];
    for (SGRPlayerMenuSpotifyRow *row in rows) {
        NSMutableDictionary *entry = [@{@"id": row.identifier, @"title": row.title, @"disabled": @(row.disabled)} mutableCopy];
        if (row.subtitle) entry[@"subtitle"] = row.subtitle;
        [bare addObject:[entry copy]];
        if (row.image && !SGROptionsPlaceSongRow(row.identifier, row.title).symbol) entry[@"image"] = row.image;
        [stored addObject:entry];
    }
    // A picture that does not archive costs the pictures, not the rows.
    NSData *data = [NSKeyedArchiver archivedDataWithRootObject:stored requiringSecureCoding:YES error:nil]
        ?: [NSKeyedArchiver archivedDataWithRootObject:bare requiringSecureCoding:YES error:nil];
    if (data) [NSUserDefaults.standardUserDefaults setObject:data forKey:kLastRowsKey];
}

#pragma mark - the takeover of one sheet

@interface SGRPlayerMenuTakeover : NSObject
@property (nonatomic, weak) UIViewController *menu;
@property (nonatomic, weak) UIViewController *sheet;   // the presented container the menu is in
@property (nonatomic, strong) SGRPlayerMenuCard *card;
@property (nonatomic, strong) UIControl *catcher;      // under the card: the dimming, and a tap outside
@property (nonatomic, weak) UIView *button;
// A page's ⋯ (a playlist, an album), not the player's: its rows are placed by their words, its header is the page's.
@property (nonatomic) BOOL page;
@property (nonatomic, weak) UIView *pageView;
@property (nonatomic, copy) NSString *signature;
@property (nonatomic) BOOL hasRows, complete, revealed, closing, grown;
// Showing the last menu's rows until Spotify's are in; a row tapped meanwhile, fired once they are.
@property (nonatomic) BOOL provisional;
@property (nonatomic, copy) NSString *pendingIdentifier;
@property (nonatomic) NSTimeInterval pendingAt;
// Spotify's rows as last read, by number, for a row of the card made from the last menu's to fire.
@property (nonatomic, copy) NSDictionary<NSString *, SGRPlayerMenuSpotifyRow *> *rowsByIdentifier;
@property (nonatomic) NSTimeInterval tappedAt;
@property (nonatomic, strong) NSTimer *poll;
@property (nonatomic, strong) id speedObserver;
@end

static void closeCard(SGRPlayerMenuTakeover *t);
static void closeCardThen(SGRPlayerMenuTakeover *t, NSTimeInterval after, void (^then)(void));

@implementation SGRPlayerMenuTakeover
- (void)dealloc {
    if (_speedObserver) [NSNotificationCenter.defaultCenter removeObserver:_speedObserver];
    [_poll invalidate];
}

- (void)catcherTapped {
    UIViewController *sheet = self.sheet;
    SGLog(@"redesign player menu: a tap outside the card closes it");
    // The sheet slides down, and then Spotify's, hidden under it, goes: gone first, it would take the sheet with it.
    closeCardThen(self, -1, ^{ [sheet dismissViewControllerAnimated:NO completion:nil]; });
}
@end

static void fire(SGRPlayerMenuTakeover *t, SGRPlayerMenuSpotifyRow *row);

static UIViewController *presentedSheet(UIViewController *menu) {
    UIViewController *top = menu;
    while (top.parentViewController) top = top.parentViewController;
    return top.presentingViewController ? top : nil;
}

static UIView *sheetViewOf(UIViewController *sheet) {
    return sheet.presentationController.presentedView ?: sheet.viewIfLoaded;
}

static UIView *dimmingIn(UIView *container) {
    return SGRFindByIdentifier(container, @"Components.UI.SheetPresentation.Dimming", &kDimmingKey);
}

static void hideSystemDimming(UIView *container) {
    static Class dimmingClass;
    if (!dimmingClass) dimmingClass = NSClassFromString(@"UIDimmingView");
    UIWindow *window = container.window;
    if (!dimmingClass || !window) return;
    NSHashTable *hidden = objc_getAssociatedObject(container, &kHiddenDimmingsKey);
    NSMutableArray<UIView *> *level = [window.subviews mutableCopy];
    for (int depth = 0; depth < 3 && level.count; depth++) {
        NSMutableArray<UIView *> *next = [NSMutableArray array];
        for (UIView *view in level) {
            if ([view isKindOfClass:dimmingClass]) {
                if (view.hidden) continue;
                view.hidden = YES;
                if (view.superview != container) {
                    if (!hidden) {
                        hidden = [NSHashTable weakObjectsHashTable];
                        objc_setAssociatedObject(container, &kHiddenDimmingsKey, hidden, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                    }
                    [hidden addObject:view];
                }
            } else {
                [next addObjectsFromArray:view.subviews];
            }
        }
        level = next;
    }
}

static void showSystemDimming(UIView *container) {
    NSHashTable *hidden = objc_getAssociatedObject(container, &kHiddenDimmingsKey);
    for (UIView *view in hidden) view.hidden = NO;
    objc_setAssociatedObject(container, &kHiddenDimmingsKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void hidePresentation(UIView *sheet, UIView *container) {
    CALayer *mask = objc_getAssociatedObject(sheet, &kMaskKey);
    if (sheet && !mask) {
        mask = [CALayer layer];
        mask.frame = CGRectMake(0, 0, 1, 1);
        mask.backgroundColor = UIColor.clearColor.CGColor;
        objc_setAssociatedObject(sheet, &kMaskKey, mask, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(sheet, &kSavedMaskKey, sheet.layer.mask ?: (id)NSNull.null, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (sheet.layer.mask != mask) sheet.layer.mask = mask;
    if (!sheet.hidden) sheet.hidden = YES;
    if (sheet.userInteractionEnabled) sheet.userInteractionEnabled = NO;
    sheet.accessibilityElementsHidden = YES;
    UIView *dimming = dimmingIn(container);
    if (dimming && !dimming.hidden) dimming.hidden = YES;
    hideSystemDimming(container);
}

static void showPresentation(UIView *sheet, UIView *container) {
    dimmingIn(container).hidden = NO;
    showSystemDimming(container);
    id saved = objc_getAssociatedObject(sheet, &kSavedMaskKey);
    sheet.alpha = 0;
    sheet.hidden = NO;
    sheet.layer.mask = saved == NSNull.null ? nil : saved;
    objc_setAssociatedObject(sheet, &kMaskKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(sheet, &kSavedMaskKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    sheet.userInteractionEnabled = YES;
    sheet.accessibilityElementsHidden = NO;
    [UIView animateWithDuration:0.25 animations:^{ sheet.alpha = 1; }];
}

static void hideSheet(SGRPlayerMenuTakeover *t, UIView *container) {
    hidePresentation(sheetViewOf(t.sheet), container);
}

// The options sheet floats at the bottom of the screen, 8 points in from its edges, as wide as the screen allows (an
// iPad's or a phone on its side no wider than SGRPlayerMenuWidth), as tall as what it shows up to the status bar.
static void placeCard(SGRPlayerMenuTakeover *t, UIView *container) {
    if (!t.revealed) hideSheet(t, container);
    CGRect bounds = container.bounds;
    CGFloat margin = 8;
    CGFloat width = MIN(bounds.size.width - 2 * margin, SGRPlayerMenuWidth);
    CGFloat bottom = bounds.size.height - margin, top = container.safeAreaInsets.top + SGRGrid;
    t.card.layoutWidth = width;
    t.card.maxHeight = MAX(160, bottom - top);
    CGFloat height = MIN(t.card.preferredHeight, t.card.maxHeight);
    // Bounds and centre, not the frame: the sheet may be rising or dragged, under a transform.
    t.card.bounds = CGRectMake(0, 0, width, height);
    t.card.center = CGPointMake(bounds.size.width / 2, bottom - height / 2);
    t.catcher.frame = bounds;
}

static CGPoint anchorInCard(SGRPlayerMenuTakeover *t) {
    UIView *button = t.button;
    if (!button.window) return CGPointMake(t.card.bounds.size.width - SGRGlassCircleSize / 2, SGRGlassCircleSize / 2);
    return [button convertPoint:CGPointMake(CGRectGetMidX(button.bounds), CGRectGetMidY(button.bounds)) toView:t.card];
}

// The sheet slides down and the veil fades; `then` runs `after` seconds in (a pick, once the sheet is nearly gone), or
// when it is gone when `after` is negative (closing Spotify's sheet, which takes its container and the sheet with it:
// on 12 December the sheet was moved into the window first and jumped up before going).
static void closeCardThen(SGRPlayerMenuTakeover *t, NSTimeInterval after, void (^then)(void)) {
    if (t.closing) {
        if (then) then();
        return;
    }
    t.closing = YES;
    SGRPlayerMenuCard *card = t.card;
    UIControl *catcher = t.catcher;
    catcher.userInteractionEnabled = NO;
    [UIView animateWithDuration:0.32 delay:0 options:UIViewAnimationOptionBeginFromCurrentState animations:^{ catcher.alpha = 0; }
                     completion:^(BOOL finished) { [catcher removeFromSuperview]; }];
    __block BOOL ran = NO;
    void (^once)(void) = ^{
        if (ran) return;
        ran = YES;
        if (then) then();
    };
    [card shrinkAway:^{
        [card removeFromSuperview];
        once();
    }];
    if (after >= 0) dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(after * NSEC_PER_SEC)), dispatch_get_main_queue(), once);
}

static void closeCard(SGRPlayerMenuTakeover *t) {
    closeCardThen(t, 0, nil);
}

// Spotify's sheet as Spotify draws it, and the card gone.
static void reveal(SGRPlayerMenuTakeover *t, NSString *why) {
    if (t.revealed || t.closing) return;
    t.revealed = YES;
    SGLog(@"redesign player menu: Spotify's sheet shown, %@", why);
    objc_setAssociatedObject(t.sheet, &kClaimKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    showPresentation(sheetViewOf(t.sheet), t.sheet.presentationController.containerView);
    closeCard(t);
    t.closing = NO;
}

static void hold(SGRPlayerMenuTakeover *t, SGRPlayerMenuSpotifyRow *row) {
    NSTimeInterval at = CACurrentMediaTime();
    t.pendingIdentifier = row.identifier;
    t.pendingAt = at;
    SGLog(@"redesign player menu: \"%@\" (%@) tapped %.2f s after the ⋯, before Spotify's rows are in, held", row.title, row.identifier, at - t.tappedAt);
    __weak SGRPlayerMenuTakeover *weak = t;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kRowsWait * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        SGRPlayerMenuTakeover *strong = weak;
        if (!strong || !strong.pendingIdentifier || strong.pendingAt != at) return;
        reveal(strong, [NSString stringWithFormat:@"a row was tapped and Spotify's rows are still not in %.0f s later", kRowsWait]);
    });
}

#pragma mark building the card

static SGRPlayerMenuItem *itemFor(SGRPlayerMenuTakeover *t, SGRPlayerMenuSpotifyRow *row, SGROptionsPlacement *placement) {
    __weak SGRPlayerMenuTakeover *weak = t;
    UIImage *image = (placement.symbol ? symbol(placement.symbol) : nil) ?: row.image;
    NSString *identifier = row.identifier;
    void (^pick)(void) = ^{
        SGRPlayerMenuTakeover *strong = weak;
        if (!strong) return;
        if (strong.provisional) {
            hold(strong, row);
            return;
        }
        SGRPlayerMenuSpotifyRow *now = strong.rowsByIdentifier[identifier] ?: row;
        closeCardThen(strong, 0.2, ^{ fire(strong, now); });
    };
    SGRPlayerMenuItem *item = [SGRPlayerMenuItem itemWithTitle:placement.title ?: row.title
                                                         image:image action:pick];
    if (placement.on) {
        // A switch: it turns, then Spotify's row is picked, which closes the sheet the way the row does.
        item.on = placement.on;
        item.action = ^{
            SGLog(@"options sheet: \"%@\" switched %@ (%@)", row.title, placement.on.boolValue ? @"off" : @"on", identifier);
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), pick);
        };
    }
    item.subtitle = placement.place == SGROptionsPlaceMore ? nil : row.subtitle;
    item.disabled = row.disabled;
    item.key = row.identifier;
    item.destructive = placement.place == SGROptionsPlaceDestructive;
    return item;
}

static SGRPlayerMenuItem *speedAndPitchItem(void) {
    SGRPlayerMenuItem *item = [SGRPlayerMenuItem itemWithTitle:@"Sound" image:symbol(@"slider.horizontal.3") action:nil];
    item.key = @"spotifyglass.speedPitch";
    item.subtitle = SGSpeedPitchSummary();
    item.makeExpansion = ^UIView *{ return SGSpeedPitchPanelMake(); };
    item.expansionHeight = SGSpeedPitchPanelHeight();
    return item;
}

static SGRPlayerMenuItem *backgroundStyleItem(SGRPlayerMenuTakeover *takeover) {
    NSArray<NSString *> *names = SGRPlayerBackgroundNames();
    SGRPlayerBackgroundKind current = SGRPlayerBackground();
    __weak SGRPlayerMenuTakeover *weak = takeover;
    SGRPlayerMenuItem *item = [SGRPlayerMenuItem itemWithTitle:@"Background Style"
                                                         image:symbol(@"circle.lefthalf.filled") action:nil];
    item.key = @"spotifyglass.playerBackground";
    item.subtitle = names[(NSUInteger)current];
    NSMutableArray<SGRPlayerMenuItem *> *choices = [NSMutableArray arrayWithCapacity:names.count];
    for (NSUInteger index = 0; index < names.count; index++) {
        SGRPlayerBackgroundKind kind = (SGRPlayerBackgroundKind)index;
        if (kind == SGRPlayerBackgroundVisualiser && !SGAudioPipelineReachable()) continue;
        SGRPlayerMenuItem *choice = [SGRPlayerMenuItem itemWithTitle:names[index] image:nil action:^{
            SGRPlayerMenuSetBackground(kind);
            [weak.card setSubtitle:SGRPlayerBackgroundNames()[(NSUInteger)kind] forKey:@"spotifyglass.playerBackground"];
        }];
        choice.key = [NSString stringWithFormat:@"spotifyglass.playerBackground.%lu", (unsigned long)index];
        [choices addObject:choice];
    }
    item.children = choices;
    return item;
}

// Lyrics' value on its row: when they run (On time, 0.3 s earlier) and where they come from.
static NSString *lyricsSummary(void) {
    NSString *track = SGKaraokePlayingTrack();
    SGLyricsProvider *provider = SGLyricsProviderFor(SGLyricsProviderForTrack(track));
    NSString *source = provider.name ?: @"Automatic";
    NSString *timing = track.length ? SGLyricsShiftText(SGLyricsSongShiftMs(track)) : nil;
    return timing.length ? [NSString stringWithFormat:@"%@ · %@", timing, source] : source;
}

// A lyrics source's symbol: its first letter in a circle (Musixmatch: m.circle), so each is told apart without
// anyone's logo; Imported LRC and Automatic take theirs by their words (SGROptionsGroups.m).
static UIImage *sourceSymbol(NSString *name) {
    if (!name.length) return nil;
    if ([name isEqualToString:@"Imported LRC"]) return symbol(SGROptionsSymbolFor(name));
    unichar first = [name.lowercaseString characterAtIndex:0];
    return first >= 'a' && first <= 'z' ? symbol([NSString stringWithFormat:@"%C.circle", first]) : nil;
}

// Lyrics, one page (was three rows: Timing, Background Blur, Source): Timing moves this song's lyrics earlier or
// later (PlayerLyricsShift.h), Source picks where they come from, Background turns the blur behind them on or off.
static SGRPlayerMenuItem *lyricsItem(SGRPlayerMenuTakeover *takeover) {
    __weak SGRPlayerMenuTakeover *weak = takeover;
    NSString *track = SGKaraokePlayingTrack();
    SGRPlayerMenuItem *item = [SGRPlayerMenuItem itemWithTitle:@"Lyrics" image:symbol(@"quote.bubble") action:nil];
    item.key = @"spotifyglass.lyrics";
    item.subtitle = lyricsSummary();
    item.disabled = !track.length;
    NSMutableArray<SGRPlayerMenuSection *> *sections = [NSMutableArray array];

    if (track.length && SGKaraokeLinesForTrack(track).count) {
        SGRPlayerMenuItem *timing = [SGRPlayerMenuItem new];
        timing.key = @"spotifyglass.lyricsTiming";
        timing.expansionHeight = SGRLyricsShiftPanelHeight();
        timing.makeExpansion = ^UIView *{
            SGRLyricsShiftPanel *panel = SGRLyricsShiftPanelMake(track);
            panel.changed = ^(NSString *summary) { [weak.card setSubtitle:lyricsSummary() forKey:@"spotifyglass.lyrics"]; };
            return panel;
        };
        [sections addObject:[SGRPlayerMenuSection sectionWithTitle:@"Timing" items:@[timing]]];
    }

    NSString *chosen = SGLyricsProviderForTrack(track);
    NSMutableArray<SGRPlayerMenuItem *> *sources = [NSMutableArray array];
    void (^pickSource)(NSString *, NSString *) = ^(NSString *key, NSString *name) {
        NSString *now = SGKaraokePlayingTrack();
        if (!now.length) {
            SGLog(@"options sheet: cannot change the lyrics' source without a playing song");
            return;
        }
        SGKaraokeSetProviderForTrack(now, key);
        SGRPlayerLyricsChanged();
        SGLog(@"options sheet: lyrics from %@", name);
        [weak.card setSubtitle:lyricsSummary() forKey:@"spotifyglass.lyrics"];
    };
    SGRPlayerMenuItem *automatic = [SGRPlayerMenuItem itemWithTitle:@"Automatic" image:nil action:^{ pickSource(nil, @"Automatic"); }];
    automatic.key = @"spotifyglass.lyricsSource.automatic";
    automatic.choice = YES;
    automatic.selected = !SGLyricsProviderFor(chosen);
    [sources addObject:automatic];
    for (SGLyricsProvider *provider in SGLyricsAllProviders()) {
        NSString *key = provider.key, *name = provider.name;
        SGRPlayerMenuItem *source = [SGRPlayerMenuItem itemWithTitle:name image:sourceSymbol(name) action:^{ pickSource(key, name); }];
        source.key = [@"spotifyglass.lyricsSource." stringByAppendingString:key];
        source.choice = YES;
        source.selected = [chosen isEqualToString:key];
        [sources addObject:source];
    }
    [sections addObject:[SGRPlayerMenuSection sectionWithTitle:@"Source" items:sources]];

    SGRPlayerMenuItem *blur = [SGRPlayerMenuItem itemWithTitle:@"Blur behind the lyrics" image:nil action:nil];
    blur.key = @"spotifyglass.lyricsBlur";
    blur.on = @(SGRPlayerMotionLyricsBlurEnabled());
    __weak SGRPlayerMenuItem *weakBlur = blur;
    blur.action = ^{
        if (!SGKaraokePlayingTrack().length) {
            SGLog(@"options sheet: cannot change the lyrics' blur without a playing song");
            return;
        }
        SGRPlayerMotionSetLyricsBlurEnabled(weakBlur.on.boolValue);
    };
    [sections addObject:[SGRPlayerMenuSection sectionWithTitle:@"Background" items:@[blur]]];
    item.pageSections = sections;
    return item;
}

static SGRPlayerMenuItem *editInfoItem(SGRPlayerMenuTakeover *takeover) {
    // Capture the track represented by this menu so a later track change cannot redirect the edit.
    SPTPlayerTrack *track = SGPlayerState().track;
    NSString *uri = SGURIString(track.URI);
    if (![uri hasPrefix:@"spotify:track:"] && !SGLocalFileIs(uri)) return nil;
    NSDictionary *metadata = SGTrackOriginalMetadata(track) ?: track.metadata;
    NSString *albumURI = [metadata[@"album_uri"] isKindOfClass:NSString.class] ? metadata[@"album_uri"] : nil;
    __weak SGRPlayerMenuTakeover *weak = takeover;
    SGRPlayerMenuItem *item = [SGRPlayerMenuItem itemWithTitle:@"Edit info" image:symbol(@"pencil") action:^{
        SGRPlayerMenuTakeover *strong = weak;
        UIViewController *sheet = strong.sheet;
        UIViewController *presenter = sheet.presentingViewController;
        if (!strong || !sheet || !presenter) {
            SGLog(@"redesign player menu: cannot open Edit info without its presenting player");
            return;
        }
        closeCardThen(strong, -1, ^{
            [sheet dismissViewControllerAnimated:NO completion:^{
                SGTrackPresentEditor(presenter, uri, albumURI, metadata);
            }];
        });
    }];
    item.key = @"spotifyglass.editInfo";
    return item;
}

// Cut a part of the playing song (Shared/SongCuts): the editor opens over the player once the sheet has closed.
static SGRPlayerMenuItem *songCutsItem(SGRPlayerMenuTakeover *takeover) {
    if (!SGURIString(SGPlayerState().track.URI).length || SGPlayerState().duration <= 0) return nil;
    __weak SGRPlayerMenuTakeover *weak = takeover;
    SGRPlayerMenuItem *item = [SGRPlayerMenuItem itemWithTitle:@"Cut a part" image:symbol(@"scissors") action:^{
        SGRPlayerMenuTakeover *strong = weak;
        UIViewController *sheet = strong.sheet;
        UIViewController *presenter = sheet.presentingViewController;
        if (!strong || !sheet || !presenter) {
            SGLog(@"redesign player menu: cannot open Cut a part without its presenting player");
            return;
        }
        closeCardThen(strong, -1, ^{
            [sheet dismissViewControllerAnimated:NO completion:^{ SGSongCutsPresentEditor(presenter); }];
        });
    }];
    item.subtitle = SGSongCutsSummaryForPlaying();
    item.key = @"spotifyglass.songCuts";
    return item;
}

static SGRPlayerMenuItem *localCanvasItem(SGRPlayerMenuTakeover *takeover) {
    NSString *trackKey = SGRLocalCanvasKeyForCurrentTrack();
    SGLog(@"redesign player menu: localCanvasItem trackKey=%@", trackKey ?: @"<nil>");
    if (!trackKey.length) return nil;

    BOOL hasExisting = ([[SGRLocalCanvasStore sharedStore] videoURLForTrackKey:trackKey] != nil);
    __weak SGRPlayerMenuTakeover *weak = takeover;

    if (!hasExisting) {
        SGRPlayerMenuItem *importItem = [SGRPlayerMenuItem itemWithTitle:@"Import Local Canvas"
                                                                   image:symbol(@"film")
                                                                  action:^{
            SGRPlayerMenuTakeover *strong = weak;
            UIViewController *sheet = strong.sheet;
            UIViewController *presenter = sheet.presentingViewController;
            if (!strong || !sheet || !presenter) return;
            closeCardThen(strong, -1, ^{
                [sheet dismissViewControllerAnimated:NO completion:^{
                    SGRPresentLocalCanvasPicker(presenter, trackKey);
                }];
            });
        }];
        importItem.key = @"spotifyglass.localCanvas";
        return importItem;
    }

    SGRPlayerMenuItem *parent = [SGRPlayerMenuItem itemWithTitle:@"Local Canvas"
                                                           image:symbol(@"film.fill")
                                                          action:nil];
    parent.key = @"spotifyglass.localCanvas";
    parent.subtitle = @"Active";

    SGRPlayerMenuItem *replaceChoice = [SGRPlayerMenuItem itemWithTitle:@"Replace Video" image:nil action:^{
        SGRPlayerMenuTakeover *strong = weak;
        UIViewController *sheet = strong.sheet;
        UIViewController *presenter = sheet.presentingViewController;
        if (!strong || !sheet || !presenter) return;
        closeCardThen(strong, -1, ^{
            [sheet dismissViewControllerAnimated:NO completion:^{
                SGRPresentLocalCanvasPicker(presenter, trackKey);
            }];
        });
    }];
    replaceChoice.key = @"spotifyglass.localCanvas.replace";

    SGRPlayerMenuItem *removeChoice = [SGRPlayerMenuItem itemWithTitle:@"Remove Video" image:nil action:^{
        SGRPlayerMenuTakeover *strong = weak;
        [[SGRLocalCanvasStore sharedStore] removeVideoForTrackKey:trackKey error:nil];
        SGRRefreshActiveLocalCanvas();
        if (strong.sheet) {
            UIViewController *sheet = strong.sheet;
            closeCardThen(strong, -1, ^{ [sheet dismissViewControllerAnimated:NO completion:nil]; });
        }
    }];
    removeChoice.key = @"spotifyglass.localCanvas.remove";
    removeChoice.destructive = YES;

    parent.children = @[replaceChoice, removeChoice];
    return parent;
}

// Spotify's rows placed (SGROptionsGroups.m), each group in its order.
static NSMutableDictionary<NSNumber *, NSMutableArray<SGRPlayerMenuItem *> *> *placeRows(SGRPlayerMenuTakeover *t,
                                                                                       NSArray<SGRPlayerMenuSpotifyRow *> *rows) {
    NSMutableDictionary<NSNumber *, NSMutableArray<NSArray *> *> *placed = [NSMutableDictionary dictionary];
    for (SGRPlayerMenuSpotifyRow *row in rows) {
        SGROptionsPlacement *placement = t.page ? SGROptionsPlacePageRow(row.title) : SGROptionsPlaceSongRow(row.identifier, row.title);
        NSMutableArray *group = placed[@(placement.place)] ?: (placed[@(placement.place)] = [NSMutableArray array]);
        [group addObject:@[@(placement.order), @(group.count), itemFor(t, row, placement)]];
    }
    NSMutableDictionary<NSNumber *, NSMutableArray<SGRPlayerMenuItem *> *> *groups = [NSMutableDictionary dictionary];
    [placed enumerateKeysAndObjectsUsingBlock:^(NSNumber *place, NSMutableArray<NSArray *> *entries, BOOL *stop) {
        [entries sortUsingComparator:^NSComparisonResult(NSArray *a, NSArray *b) {
            NSComparisonResult order = [a[0] compare:b[0]];
            return order != NSOrderedSame ? order : [a[1] compare:b[1]];
        }];
        NSMutableArray<SGRPlayerMenuItem *> *items = [NSMutableArray array];
        for (NSArray *entry in entries) [items addObject:entry[2]];
        groups[place] = items;
    }];
    return groups;
}

// More: the rows done least, as a page of their own; its value names the first of them.
static SGRPlayerMenuItem *moreItem(NSArray<SGRPlayerMenuItem *> *rows) {
    SGRPlayerMenuItem *item = [SGRPlayerMenuItem itemWithTitle:@"More" image:symbol(@"ellipsis") action:nil];
    item.key = @"spotifyglass.more";
    NSMutableArray<NSString *> *names = [NSMutableArray array];
    for (SGRPlayerMenuItem *row in rows) {
        if (names.count == 2) break;
        if (row.title.length) [names addObject:row.title];
    }
    item.subtitle = rows.count > names.count ? [[names componentsJoinedByString:@", "] stringByAppendingString:@"…"]
                                             : [names componentsJoinedByString:@", "];
    item.pageSections = @[[SGRPlayerMenuSection sectionWithTitle:nil items:rows]];
    return item;
}

static NSArray<SGRPlayerMenuSection *> *sectionsFor(SGRPlayerMenuTakeover *t, NSArray<SGRPlayerMenuSpotifyRow *> *rows) {
    NSMutableDictionary<NSNumber *, NSMutableArray<SGRPlayerMenuItem *> *> *groups = placeRows(t, rows);
    NSArray<SGRPlayerMenuItem *> *(^group)(SGROptionsPlace) = ^NSArray<SGRPlayerMenuItem *> *(SGROptionsPlace place) {
        return groups[@(place)] ?: @[];
    };
    NSMutableArray<SGRPlayerMenuSection *> *sections = [NSMutableArray array];
    NSArray<SGRPlayerMenuItem *> *tiles = group(SGROptionsPlaceTile);
    if (tiles.count > 3) tiles = [tiles subarrayWithRange:NSMakeRange(0, 3)];
    [sections addObject:[SGRPlayerMenuSection sectionWithItems:tiles tiles:YES]];
    NSMutableArray<SGRPlayerMenuItem *> *more = [group(SGROptionsPlaceMore) mutableCopy];
    // A fourth big button of Spotify's would be lost: it goes under More.
    if (group(SGROptionsPlaceTile).count > 3) [more addObjectsFromArray:[group(SGROptionsPlaceTile) subarrayWithRange:NSMakeRange(3, group(SGROptionsPlaceTile).count - 3)]];

    if (t.page) {
        [sections addObject:[SGRPlayerMenuSection sectionWithTitle:@"Edit" items:group(SGROptionsPlaceEdit)]];
        [sections addObject:[SGRPlayerMenuSection sectionWithTitle:@"In your library" items:group(SGROptionsPlaceLibrary)]];
    } else {
        NSMutableArray<SGRPlayerMenuItem *> *song = [NSMutableArray arrayWithObjects:speedAndPitchItem(), lyricsItem(t), nil];
        if (!SGLookFixed(SGRKeyPlayerBackground)) [song addObject:backgroundStyleItem(t)];   // Vesper's choice now
        SGRPlayerMenuItem *localCanvas = localCanvasItem(t);
        if (localCanvas) [song addObject:localCanvas];
        SGRPlayerMenuItem *editInfo = editInfoItem(t);
        if (editInfo) [song addObject:editInfo];
        SGRPlayerMenuItem *songCuts = songCutsItem(t);
        if (songCuts) [song addObject:songCuts];
        [sections addObject:[SGRPlayerMenuSection sectionWithTitle:@"This song" items:song]];
        // Go to: the album and the artist by name.
        NSDictionary *metadata = SGPlayerState().track.metadata;
        for (SGRPlayerMenuItem *item in group(SGROptionsPlaceGoTo)) {
            NSString *name = [item.title isEqualToString:@"Album"] ? metadata[@"album_title"] : metadata[@"artist_name"];
            if ([name isKindOfClass:NSString.class]) item.subtitle = name;
        }
        NSMutableArray<SGRPlayerMenuItem *> *goTo = [NSMutableArray array];
        NSMutableSet<NSString *> *named = [NSMutableSet set];
        for (SGRPlayerMenuItem *item in group(SGROptionsPlaceGoTo)) {
            if ([named containsObject:item.title]) continue;
            [named addObject:item.title];
            [goTo addObject:item];
        }
        [sections addObject:[SGRPlayerMenuSection sectionWithTitle:@"Go to" items:goTo]];
        // Lock Screen Style is the same for every song: Settings › Lock Screen.
    }
    if (more.count == 1) [sections addObject:[SGRPlayerMenuSection sectionWithTitle:nil items:more]];
    else if (more.count) [sections addObject:[SGRPlayerMenuSection sectionWithTitle:nil items:@[moreItem(more)]]];
    [sections addObject:[SGRPlayerMenuSection sectionWithTitle:nil items:group(SGROptionsPlaceDestructive)]];
    return sections;
}

#pragma mark what the sheet is about

// A page's own header (SGRHeaderInfo): its biggest words are its name, the line under them who made it; its biggest
// picture its cover.
static void pageHeader(UIView *page, NSString **title, NSString **subtitle, UIImage **image) {
    __block SGRHeaderInfo *info = nil;
    if (page) SGForEachView(page, ^(UIView *view) {
        if (!info && [view isKindOfClass:SGRHeaderInfo.class] && view.window && !view.hidden) info = (SGRHeaderInfo *)view;
    });
    NSMutableArray<UILabel *> *labels = [NSMutableArray array];
    if (info) SGForEachView(info, ^(UIView *view) {
        if ([view isKindOfClass:UILabel.class] && ((UILabel *)view).text.length && !view.hidden && view.alpha > 0.05) [labels addObject:(UILabel *)view];
    });
    [labels sortUsingComparator:^NSComparisonResult(UILabel *a, UILabel *b) {
        CGFloat ay = [a convertPoint:CGPointZero toView:nil].y, by = [b convertPoint:CGPointZero toView:nil].y;
        return ay < by ? NSOrderedAscending : ay > by ? NSOrderedDescending : NSOrderedSame;
    }];
    UILabel *name = nil;
    for (UILabel *label in labels) if (!name || label.font.pointSize > name.font.pointSize) name = label;
    *title = name.text;
    NSUInteger at = name ? [labels indexOfObject:name] : NSNotFound;
    *subtitle = at != NSNotFound && at + 1 < labels.count ? labels[at + 1].text : nil;
    __block UIImageView *cover = nil;
    __block CGFloat area = 0;
    if (page) SGForEachView(page, ^(UIView *view) {
        if (![view isKindOfClass:UIImageView.class] || !((UIImageView *)view).image || view.hidden || view.alpha < 0.05 || !view.window) return;
        CGRect onScreen = [view convertRect:view.bounds toView:nil];
        CGFloat size = onScreen.size.width * onScreen.size.height;
        if (onScreen.size.width >= 60 && size > area) {
            area = size;
            cover = (UIImageView *)view;
        }
    });
    *image = cover.image;
}

static void showHeader(SGRPlayerMenuTakeover *t) {
    NSString *title = nil, *subtitle = nil;
    UIImage *image = nil;
    if (t.page) {
        pageHeader(t.pageView, &title, &subtitle, &image);
    } else {
        NSDictionary *metadata = SGPlayerState().track.metadata;
        title = [metadata[@"title"] isKindOfClass:NSString.class] ? metadata[@"title"] : nil;
        NSString *artist = [metadata[@"artist_name"] isKindOfClass:NSString.class] ? metadata[@"artist_name"] : nil;
        NSString *album = [metadata[@"album_title"] isKindOfClass:NSString.class] ? metadata[@"album_title"] : nil;
        subtitle = artist.length && album.length ? [NSString stringWithFormat:@"%@ · %@", artist, album] : (artist ?: album);
        image = SGRNowPlayingArtwork(NULL, NULL);
    }
    SGLog(@"options sheet: for %@ \"%@\" (%@)%@", t.page ? @"a page" : @"the song", title ?: @"?", subtitle ?: @"", image ? @", with its cover" : @"");
    [t.card showHeaderTitle:title subtitle:subtitle image:image];
}

#pragma mark firing a row

static void fire(SGRPlayerMenuTakeover *t, SGRPlayerMenuSpotifyRow *row) {
    UITableView *table = tableIn(t.menu.viewIfLoaded, 0);
    __block BOOL fired = NO;
    if (table) {
        withEveryCell(table, ^{
            UITableViewCell *cell = row.indexPath ? [table cellForRowAtIndexPath:row.indexPath] : nil;
            // The rows may have moved since they were read: the row is what it is read as (its number, or its words
            // where the number is shared), not where it was.
            UIControl *control = cell && [readRow(cell, row.indexPath).identifier isEqualToString:row.identifier] ? listRowIn(cell) : nil;
            if (!control) {
                for (UITableViewCell *visible in table.visibleCells)
                    if ([readRow(visible, nil).identifier isEqualToString:row.identifier]) control = listRowIn(visible);
            }
            if (!control) return;
            SGLog(@"redesign player menu: \"%@\" (%@) fired", row.title, row.identifier);
            SGRActivate(control);
            fired = YES;
        });
    }
    if (!fired) {
        SGLog(@"redesign player menu: \"%@\" (%@) is not in the sheet any more", row.title, row.identifier);
        // Picked once the options sheet had gone: Spotify's sheet is shown all the same, so nothing is left hidden.
        t.closing = NO;
        reveal(t, @"a row could not be fired");
    }
}

#pragma mark the pass

static void pass(SGRPlayerMenuTakeover *t) {
    if (t.revealed || t.closing) return;
    UIViewController *menu = t.menu;
    if (!t.sheet) t.sheet = presentedSheet(menu);
    UIView *container = t.sheet.presentationController.containerView;
    if (!container) return;
    hideSheet(t, container);

    if (!t.card) {
        t.catcher = [UIControl new];
        t.catcher.backgroundColor = [UIColor colorWithWhite:0 alpha:kDimming];
        t.catcher.alpha = 0;
        t.catcher.isAccessibilityElement = NO;
        [t.catcher addTarget:t action:@selector(catcherTapped) forControlEvents:UIControlEventTouchDown];
        t.card = [[SGRPlayerMenuCard alloc] initWithFrame:CGRectZero];
        __weak SGRPlayerMenuTakeover *weak = t;
        t.card.sizeChanged = ^(SGRPlayerMenuCard *card) {
            SGRPlayerMenuTakeover *strong = weak;
            UIView *host = card.superview;
            if (strong && host) placeCard(strong, host);
        };
        t.card.onEscape = ^{ [weak catcherTapped]; };
        // Unseen until it rises.
        t.card.alpha = 0;
        showHeader(t);
        NSArray<SGRPlayerMenuSpotifyRow *> *last = t.page ? nil : lastRows();
        if (last.count) {
            t.provisional = YES;
            t.signature = signatureOf(last);
            [t.card showSections:sectionsFor(t, last)];
        } else {
            [t.card showLoading];
        }
    }
    if (t.catcher.superview != container) [container addSubview:t.catcher];
    if (t.card.superview != container) [container addSubview:t.card];
    if (container.subviews.lastObject != t.card) {
        [container bringSubviewToFront:t.catcher];
        [container bringSubviewToFront:t.card];
    }

    UITableView *table = tableIn(menu.viewIfLoaded, 0);
    BOOL complete = NO;
    NSArray<SGRPlayerMenuSpotifyRow *> *rows = table ? readRows(table, &complete) : @[];
    BOOL changed = NO;
    if (rows.count) {
        BOOL first = !t.hasRows;
        t.hasRows = YES;
        t.provisional = NO;
        NSMutableDictionary<NSString *, SGRPlayerMenuSpotifyRow *> *byIdentifier = [NSMutableDictionary dictionary];
        for (SGRPlayerMenuSpotifyRow *row in rows) byIdentifier[row.identifier] = row;
        t.rowsByIdentifier = byIdentifier;
        NSString *signature = signatureOf(rows);
        t.complete = complete;
        if (first) {
            SGLog(@"redesign player menu: Spotify's rows in %.2f s after the tap, %@%@", CACurrentMediaTime() - t.tappedAt,
                  [signature isEqualToString:t.signature] ? @"the last menu's" : t.signature ? @"not the last menu's" : @"none shown before",
                  complete ? @"" : @" (not all of them read yet)");
        }
        if (complete) {
            [t.poll invalidate];
            if (!t.page) keepRows(rows, signature);
        }
        SGRPlayerMenuSpotifyRow *pending = t.pendingIdentifier ? byIdentifier[t.pendingIdentifier] : nil;
        if (pending || complete) t.pendingIdentifier = nil;
        if (pending) {
            closeCardThen(t, 0.2, ^{ fire(t, pending); });
            return;
        }
        changed = ![signature isEqualToString:t.signature];
        if (changed) {
            t.signature = signature;
            if (t.page) SGLog(@"options sheet: a page's rows %@", signature);
            else logNumbers(rows);
            [t.card showSections:sectionsFor(t, rows)];
        }
    }

    if (!t.grown) {
        // Up once it has its rows, so it rises whole rather than growing as they come (12 December: a playlist's
        // sheet rose small with Vesper's mark turning, then jumped taller); rows slow to come, it rises with the mark.
        BOOL ready = (t.hasRows && t.complete) || t.provisional || CACurrentMediaTime() - t.tappedAt > kRiseWait;
        if (!ready) {
            placeCard(t, container);
            return;
        }
        t.grown = YES;
        placeCard(t, container);
        [t.card layoutIfNeeded];
        [UIView animateWithDuration:0.2 animations:^{ t.catcher.alpha = 1; }];
        [t.card growFrom:anchorInCard(t)];
    } else if (changed) {
        [t.card layoutIfNeeded];
        SGRAnimate(SGRMotionLayout, ^{
            placeCard(t, container);
            [t.card layoutIfNeeded];
        }, nil);
    } else {
        placeCard(t, container);
    }
}

static BOOL moreTappedRecently(void) {
    return sgr_moreTappedAt && CACurrentMediaTime() - sgr_moreTappedAt < kMenuAfterTap;
}

// A page's ⋯ (a playlist, an album; not an artist's, which keeps Spotify's own) tapped this recently: its sheet is the
// options sheet too (12 December: a playlist's options were the system's menu, 20 rows with nothing grouped).
static UIView *pageMoreTapped(void) {
    UIView *page = SGRPinnedMoreRecentPage();
    if (!page.window || [page.accessibilityIdentifier isEqualToString:@"creator-page"]) return nil;
    return page;
}

BOOL SGROptionsSheetTakesPages(void) {
    return sgr_menuOn;
}

// Whether `controller` or one of its children is Spotify's context menu.
static BOOL holdsContextMenu(UIViewController *controller, int depth) {
    if ([NSStringFromClass(controller.class) containsString:@"ContextMenu"]) return YES;
    if (depth > 5) return NO;
    for (UIViewController *child in controller.childViewControllers) {
        if (holdsContextMenu(child, depth + 1)) return YES;
    }
    return NO;
}

static SGRPlayerMenuTakeover *takeoverFor(UIViewController *menu) {
    id existing = objc_getAssociatedObject(menu, &kTakeoverKey);
    if (existing) return existing == NSNull.null ? nil : existing;
    BOOL claimed = [objc_getAssociatedObject(presentedSheet(menu), &kClaimKey) boolValue];
    UIView *page = moreTappedRecently() ? nil : pageMoreTapped();
    if (!moreTappedRecently() && !claimed && !page) {
        objc_setAssociatedObject(menu, &kTakeoverKey, NSNull.null, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return nil;
    }
    SGRPlayerMenuTakeover *t = [SGRPlayerMenuTakeover new];
    t.tappedAt = sgr_moreTappedAt ?: CACurrentMediaTime();
    sgr_moreTappedAt = 0;
    t.menu = menu;
    t.button = sgr_moreButton;
    t.page = page != nil;
    t.pageView = page;
    if (page) SGRPinnedMoreConsume();
    UIViewController *sheet = presentedSheet(menu);
    if (sheet) objc_setAssociatedObject(sheet, &kTakenKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(menu, &kTakeoverKey, t, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    __weak SGRPlayerMenuTakeover *weak = t;
    t.speedObserver = [NSNotificationCenter.defaultCenter addObserverForName:SGSpeedPitchChangedNotification object:nil
                                                                      queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
        [weak.card setSubtitle:note.userInfo[@"summary"] forKey:@"spotifyglass.speedPitch"];
        // Pitch following speed folds its slider away, and the panel with it.
        [weak.card setExpansionHeight:SGSpeedPitchPanelHeight() forKey:@"spotifyglass.speedPitch"];
    }];
    t.poll = [NSTimer timerWithTimeInterval:kRowsPoll repeats:YES block:^(NSTimer *timer) {
        SGRPlayerMenuTakeover *strong = weak;
        if (!strong || strong.complete || strong.closing || strong.revealed) {
            [timer invalidate];
            return;
        }
        UITableView *table = tableIn(strong.menu.viewIfLoaded, 0);
        if (table && rowCount(table) > 0) pass(strong);
    }];
    [NSRunLoop.mainRunLoop addTimer:t.poll forMode:NSRunLoopCommonModes];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kRowsWait * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        SGRPlayerMenuTakeover *strong = weak;
        if (!strong || strong.hasRows || strong.closing || strong.revealed) return;
        UITableView *table = tableIn(strong.menu.viewIfLoaded, 0);
        if (table && rowCount(table) > 0) {
            reveal(strong, [NSString stringWithFormat:@"the table has %ld rows and none could be read", (long)rowCount(table)]);
            return;
        }
        SGLog(@"redesign player menu: no rows of Spotify's %.0f s after the tap, still waiting with %@", kRowsWait,
              strong.provisional ? @"the last menu's rows" : @"a spinner");
    });
    SGLog(@"redesign player menu: the ⋯'s sheet taken over");
    return t;
}

#pragma mark - what darkens the screen as the menu opens

static NSString *darkness(UIColor *color) {
    CGFloat white = 1, alpha = 0;
    if (!color || ![color getWhite:&white alpha:&alpha]) {
        CGFloat r, g, b;
        if (![color getRed:&r green:&g blue:&b alpha:&alpha]) return nil;
        white = (r + g + b) / 3;
    }
    return alpha >= 0.3 && white < 0.15 ? [NSString stringWithFormat:@"%.2f@%.2f", white, alpha] : nil;
}

static void findDark(UIView *view, UIView *window, CGFloat alpha, int depth, NSMutableArray<NSString *> *out) {
    if (view.hidden || view.alpha < 0.01 || depth > 40 || out.count > 20) return;
    alpha *= view.alpha;
    CGRect frame = [view convertRect:view.bounds toView:window];
    CGRect screen = CGRectIntersection(frame, window.bounds);
    BOOL covers = !CGRectIsNull(screen) && screen.size.width * screen.size.height > 0.6 * window.bounds.size.width * window.bounds.size.height;
    if (!covers) return;
    NSString *dark = darkness(view.backgroundColor) ?: (view.layer.backgroundColor ? darkness([UIColor colorWithCGColor:view.layer.backgroundColor]) : nil);
    if (dark && alpha > 0.05) {
        [out addObject:[NSString stringWithFormat:@"%@%@ bg %@ alpha %.2f", NSStringFromClass(view.class),
                        view.accessibilityIdentifier.length ? [@" id=" stringByAppendingString:view.accessibilityIdentifier] : @"", dark, alpha]];
    }
    for (UIView *child in view.subviews) findDark(child, window, alpha, depth + 1, out);
}

static void logDarkness(UIView *anyView) {
    static int menus;
    if (menus++ >= 2) return;
    for (NSNumber *after in @[@0, @0.02, @0.05, @0.1, @0.2, @0.4]) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(after.doubleValue * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            UIWindowScene *scene = anyView.window.windowScene;
            NSMutableArray<NSString *> *lines = [NSMutableArray array];
            for (UIWindow *window in scene.windows) {
                if (window.hidden) continue;
                NSMutableArray<NSString *> *dark = [NSMutableArray array];
                findDark(window, window, 1, 0, dark);
                [lines addObject:[NSString stringWithFormat:@"%@ level %.0f: %@", NSStringFromClass(window.class), window.windowLevel,
                                  dark.count ? [dark componentsJoinedByString:@"; "] : @"nothing dark over it"]];
            }
            SGLog(@"redesign player menu: %.2f s after the sheet began: %@", after.doubleValue, [lines componentsJoinedByString:@" | "]);
        });
    }
}

%hook _TtC22NavigationUI_SheetImpl27SheetPresentationController

- (void)presentationTransitionWillBegin {
    %orig;
    UIPresentationController *presentation = (UIPresentationController *)self;
    UIViewController *sheet = presentation.presentedViewController;
    if ((!moreTappedRecently() && !pageMoreTapped()) || !holdsContextMenu(sheet, 0)) return;
    objc_setAssociatedObject(sheet, &kClaimKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    hidePresentation(presentation.presentedView, presentation.containerView);
    logDarkness(presentation.containerView ?: presentation.presentingViewController.view);
    // A claimed sheet whose menu is never taken over would stay out of sight with nothing in its place.
    __weak UIPresentationController *weak = presentation;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kClaimWait * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        UIPresentationController *strong = weak;
        UIViewController *presented = strong.presentedViewController;
        if (!presented || objc_getAssociatedObject(presented, &kTakenKey) || ![objc_getAssociatedObject(presented, &kClaimKey) boolValue]) return;
        SGLog(@"redesign player menu: no menu taken over in the ⋯'s sheet within %.0f s, the sheet shown", kClaimWait);
        objc_setAssociatedObject(presented, &kClaimKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        showPresentation(strong.presentedView, strong.containerView);
    });
}

- (void)containerViewDidLayoutSubviews {
    %orig;
    UIPresentationController *presentation = (UIPresentationController *)self;
    if ([objc_getAssociatedObject(presentation.presentedViewController, &kClaimKey) boolValue]) {
        hidePresentation(presentation.presentedView, presentation.containerView);
    }
}

%end

%hook _TtC24ContextMenu_InternalImpl25ContextMenuViewController

- (void)viewWillAppear:(BOOL)animated {
    %orig;
    SGRPlayerMenuTakeover *t = takeoverFor((UIViewController *)self);
    if (t) pass(t);
}

- (void)viewDidLayoutSubviews {
    %orig;
    SGRPlayerMenuTakeover *t = takeoverFor((UIViewController *)self);
    if (t) pass(t);
}

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    SGRPlayerMenuTakeover *t = objc_getAssociatedObject(self, &kTakeoverKey);
    if ([t isKindOfClass:SGRPlayerMenuTakeover.class]) pass(t);
}

// The sheet going away takes the card with it; a page of Spotify's pushed over the menu shows the sheet.
- (void)viewWillDisappear:(BOOL)animated {
    %orig;
    SGRPlayerMenuTakeover *t = objc_getAssociatedObject(self, &kTakeoverKey);
    if (![t isKindOfClass:SGRPlayerMenuTakeover.class]) return;
    UINavigationController *navigation = ((UIViewController *)self).navigationController;
    UIViewController *sheet = t.sheet;
    BOOL leaving = !sheet.presentingViewController || sheet.isBeingDismissed || sheet.presentingViewController.isBeingDismissed;
    if (!leaving && navigation.viewControllers.count > 1) reveal(t, @"Spotify opened a page of its own on it");
    else closeCard(t);
}

%end

%ctor {
    if (!SGRedesignedUI()) return;
    sgr_menuOn = YES;
    %init;
    SGRequireClasses(@[@"_TtC24ContextMenu_InternalImpl25ContextMenuViewController", @"_TtC22NavigationUI_SheetImpl27SheetPresentationController"]);
}
