// Vesper's options sheet (Redesigned/Player/SGRPlayerMenu.m) and where Spotify's rows go in it
// (SGROptionsGroups.m). On 12 December 2026 the owner found the song's options "cheap" (a narrow card at the edge,
// names wrapping over lines) and a playlist's "unorganised, cluttered and overwhelming" (20 rows, nothing grouped).
// Checks:
//   1 the playlist's 20 rows as the phone showed them: Add to queue, Start a Jam and Share across the top; Edit with
//     its 4; In your library with Downloaded on, Private off, On your profile on, Move to folder and Add to another
//     playlist; Delete playlist alone; the 7 others under More. 11 rows on its first page under the big buttons.
//   2 a song's rows: 19, 11 and 9 across the top in that order, 27 at the bottom in red, Go to album and artist
//   3 the song's sheet on a phone (390 wide): it rises (asked from a layout with animations off, still moving 0.12 s
//     in); at the bottom, 8 in from the edges; the song's name at its top in the serif; every row's name whole on one line, none
//     cut short; the big buttons side by side in one row
//   4 Sound opened: a page of its own named Sound in the serif, with its view on no card of the sheet's, the sheet's height that of the page and its shadow
//     gliding to it with it; back, the first page again at its height
//   5 Lyrics' Source: a choice tapped takes the checkmark from the one before
//   6 a switch turned: its item on, its action run
//   7 every option has its icon (the owner, 12 December 2026): each row drawn, on the Lyrics page and the first page,
//     has a symbol at its start (switches, choices and the red row too); and every row the phone has shown (a
//     playlist's 20, a song's, Vesper's own) has a symbol of its own for its words, not the plain one, and the system
//     has that symbol
// The screenshot is kept. The log ends with "optionsheet checks: n of 7 right -- PASS".
#import <UIKit/UIKit.h>
#import "Redesigned/Player/SGRPlayerMenu.h"
#import "Redesigned/Player/SGROptionsGroups.h"

UIColor *SGRAccentColor(void) { return nil; }

static NSUInteger checks, failures;

static void check(BOOL right, NSString *what) {
    checks++;
    if (!right) failures++;
    NSLog(@"[harness] check %lu %@ -- %@", (unsigned long)checks, what, right ? @"ok" : @"WRONG");
}

static void collect(UIView *view, Class cls, NSMutableArray *out) {
    if ([view isKindOfClass:cls]) [out addObject:view];
    for (UIView *sub in view.subviews) collect(sub, cls, out);
}

static BOOL visible(UIView *view) {
    for (UIView *up = view; up; up = up.superview) if (up.hidden || up.alpha < 0.05) return NO;
    return view.window != nil;
}

// The rows a menu of Spotify's for a playlist had on the phone (the owner's recording, 12 December).
static NSArray<NSString *> *playlistRows(void) {
    return @[@"Start a Jam", @"Add to Queue", @"Remove download from this device", @"Manage downloads", @"Remove from Profile",
             @"Add to other playlist", @"Move to folder", @"Add to this playlist", @"Edit playlist", @"Create cover art",
             @"Invite collaborators", @"Share", @"Show Spotify Code", @"Name & details", @"Switch to video",
             @"Exclude playlist from your taste profile", @"Make playlist private", @"Duplicate Mix", @"Eat this playlist", @"Delete playlist"];
}

@interface HarnessDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) SGRPlayerMenuCard *card;
@property (nonatomic) BOOL switched;
@property (nonatomic) CGFloat firstHeight;
@property (nonatomic) BOOL shadowMoved;
@property (nonatomic) CGFloat risingAt;
@property (nonatomic, strong) NSMutableArray<NSString *> *bare;
@property (nonatomic) NSUInteger drawn;
@end

@implementation HarnessDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    UIViewController *root = [UIViewController new];
    root.view.backgroundColor = [UIColor colorWithRed:0.08 green:0.16 blue:0.10 alpha:1];
    self.window.rootViewController = root;
    [self.window makeKeyAndVisible];
    [self groups];
    [self performSelector:@selector(sheet) withObject:nil afterDelay:0.5];
    return YES;
}

- (void)groups {
    NSMutableDictionary<NSNumber *, NSMutableArray<SGROptionsPlacement *> *> *by = [NSMutableDictionary dictionary];
    for (NSString *title in playlistRows()) {
        SGROptionsPlacement *placement = SGROptionsPlacePageRow(title);
        NSMutableArray *group = by[@(placement.place)] ?: (by[@(placement.place)] = [NSMutableArray array]);
        [group addObject:placement];
    }
    NSArray *(^titles)(SGROptionsPlace) = ^NSArray *(SGROptionsPlace place) {
        NSArray *sorted = [by[@(place)] sortedArrayUsingComparator:^NSComparisonResult(SGROptionsPlacement *a, SGROptionsPlacement *b) {
            return a.order < b.order ? NSOrderedAscending : a.order > b.order ? NSOrderedDescending : NSOrderedSame;
        }];
        return [sorted valueForKey:@"title"] ?: @[];
    };
    NSDictionary<NSString *, NSNumber *> *switches = ({
        NSMutableDictionary *d = [NSMutableDictionary dictionary];
        for (SGROptionsPlacement *p in by[@(SGROptionsPlaceLibrary)]) if (p.on) d[p.title] = p.on;
        d;
    });
    NSArray *tiles = titles(SGROptionsPlaceTile), *edit = titles(SGROptionsPlaceEdit), *library = titles(SGROptionsPlaceLibrary);
    NSArray *more = titles(SGROptionsPlaceMore), *bottom = titles(SGROptionsPlaceDestructive);
    BOOL right = [tiles isEqualToArray:@[@"Add to queue", @"Start a Jam", @"Share"]] &&
        [edit isEqualToArray:@[@"Add songs", @"Edit playlist", @"Name, cover and details", @"Invite collaborators"]] &&
        [library isEqualToArray:@[@"Downloaded", @"Private", @"On your profile", @"Move to folder", @"Add to another playlist"]] &&
        [switches[@"Downloaded"] boolValue] && ![switches[@"Private"] boolValue] && [switches[@"On your profile"] boolValue] &&
        [bottom isEqualToArray:@[@"Delete playlist"]] && more.count == 7 && edit.count + library.count + 1 + bottom.count == 11;
    check(right, [NSString stringWithFormat:@"a playlist's 20 rows: top %@; Edit %@; library %@ (switches %@); More %@; bottom %@",
                  [tiles componentsJoinedByString:@", "], [edit componentsJoinedByString:@", "], [library componentsJoinedByString:@", "],
                  switches, [more componentsJoinedByString:@", "], [bottom componentsJoinedByString:@", "]]);

    SGROptionsPlacement *add = SGROptionsPlaceSongRow(@"19", @"Add to playlist"), *queue = SGROptionsPlaceSongRow(@"11", @"Add to Queue"),
                        *share = SGROptionsPlaceSongRow(@"9", @"Share"), *remove = SGROptionsPlaceSongRow(@"27", @"Remove from this playlist"),
                        *album = SGROptionsPlaceSongRow(@"40", @"Go to album"), *artist = SGROptionsPlaceSongRow(@"41", @"Go to artist"),
                        *other = SGROptionsPlaceSongRow(@"77", @"Sleep timer");
    BOOL song = add.place == SGROptionsPlaceTile && queue.place == SGROptionsPlaceTile && share.place == SGROptionsPlaceTile &&
        add.order < queue.order && queue.order < share.order && remove.place == SGROptionsPlaceDestructive &&
        album.place == SGROptionsPlaceGoTo && [album.title isEqualToString:@"Album"] && artist.place == SGROptionsPlaceGoTo &&
        other.place == SGROptionsPlaceMore;
    check(song, @"a song's rows: Add to playlist, Add to queue, Share across the top in order; Remove at the bottom; Go to album and artist");
}

- (SGRPlayerMenuItem *)item:(NSString *)title symbol:(NSString *)symbol key:(NSString *)key {
    SGRPlayerMenuItem *item = [SGRPlayerMenuItem itemWithTitle:title image:symbol ? [UIImage systemImageNamed:symbol] : nil action:^{}];
    item.key = key;
    return item;
}

- (void)place {
    UIView *host = self.window.rootViewController.view;
    CGRect bounds = host.bounds;
    CGFloat width = MIN(bounds.size.width - 16, SGRPlayerMenuWidth), bottom = bounds.size.height - 8;
    self.card.layoutWidth = width;
    self.card.maxHeight = bottom - host.safeAreaInsets.top - 8;
    CGFloat height = MIN(self.card.preferredHeight, self.card.maxHeight);
    self.card.bounds = CGRectMake(0, 0, width, height);
    self.card.center = CGPointMake(bounds.size.width / 2, bottom - height / 2);
}

- (void)sheet {
    UIView *host = self.window.rootViewController.view;
    SGRPlayerMenuCard *card = [[SGRPlayerMenuCard alloc] initWithFrame:CGRectZero];
    self.card = card;
    __weak HarnessDelegate *weakSelf = self;
    card.sizeChanged = ^(SGRPlayerMenuCard *c) { [weakSelf place]; };
    [host addSubview:card];

    SGRPlayerMenuItem *sound = [self item:@"Sound" symbol:@"slider.horizontal.3" key:@"spotifyglass.speedPitch"];
    sound.subtitle = @"+6.0 dB · 1×";
    sound.expansionHeight = 320;
    sound.ownCards = YES;
    sound.makeExpansion = ^UIView *{
        UIView *panel = [UIView new];
        panel.accessibilityIdentifier = @"harness.soundPanel";
        return panel;
    };
    SGRPlayerMenuItem *lyrics = [self item:@"Lyrics" symbol:@"quote.bubble" key:@"spotifyglass.lyrics"];
    lyrics.subtitle = @"On time · Automatic";
    NSMutableArray *sources = [NSMutableArray array];
    for (NSString *name in @[@"Automatic", @"Musixmatch", @"Apple Music"]) {
        SGRPlayerMenuItem *source = [self item:name symbol:nil key:[@"source." stringByAppendingString:name]];
        source.choice = YES;
        source.selected = [name isEqualToString:@"Automatic"];
        [sources addObject:source];
    }
    SGRPlayerMenuItem *blur = [self item:@"Blur behind the lyrics" symbol:nil key:@"blur"];
    blur.on = @NO;
    blur.action = ^{ weakSelf.switched = YES; };
    lyrics.pageSections = @[[SGRPlayerMenuSection sectionWithTitle:@"Source" items:sources],
                            [SGRPlayerMenuSection sectionWithTitle:@"Background" items:@[blur]]];
    SGRPlayerMenuItem *remove = [self item:@"Remove from this playlist" symbol:nil key:@"27"];
    remove.destructive = YES;
    SGRPlayerMenuItem *album = [self item:@"Album" symbol:@"smallcircle.filled.circle" key:@"40"];
    album.subtitle = @"Lyfë";
    SGRPlayerMenuItem *artist = [self item:@"Artist" symbol:@"person" key:@"41"];
    artist.subtitle = @"Yeat";
    SGRPlayerMenuItem *more = [self item:@"More" symbol:@"ellipsis" key:@"spotifyglass.more"];
    more.subtitle = @"Sleep timer, Show credits…";
    more.pageSections = @[[SGRPlayerMenuSection sectionWithTitle:nil items:@[[self item:@"Sleep timer" symbol:nil key:@"77"],
                                                                             [self item:@"Show credits" symbol:nil key:@"78"]]]];
    [card showHeaderTitle:@"Psycho CEO" subtitle:@"Yeat · Lyfë" image:nil];
    [card showSections:@[
        [SGRPlayerMenuSection sectionWithItems:@[[self item:@"Add to playlist" symbol:@"text.badge.plus" key:@"19"],
                                                 [self item:@"Add to queue" symbol:@"text.line.last.and.arrowtriangle.forward" key:@"11"],
                                                 [self item:@"Share" symbol:@"square.and.arrow.up" key:@"9"]] tiles:YES],
        [SGRPlayerMenuSection sectionWithTitle:@"This song" items:@[sound, lyrics, [self item:@"Edit info" symbol:@"pencil" key:@"edit"]]],
        [SGRPlayerMenuSection sectionWithTitle:@"Go to" items:@[album, artist]],
        [SGRPlayerMenuSection sectionWithTitle:nil items:@[more]],
        [SGRPlayerMenuSection sectionWithTitle:nil items:@[remove]],
    ]];
    [self place];
    [card layoutIfNeeded];
    // Asked to rise from a layout with animations off, as Spotify's sheet lays out (12 December: on the phone it was
    // simply there from one frame to the next): it still rises.
    [UIView performWithoutAnimation:^{ [card growFrom:CGPointZero]; }];
    [self performSelector:@selector(rising) withObject:nil afterDelay:0.12];
    [self performSelector:@selector(firstPage) withObject:nil afterDelay:1.2];
}

- (void)rising {
    CALayer *shown = self.card.layer.presentationLayer;
    self.risingAt = shown ? CATransform3DGetAffineTransform(shown.transform).ty : 0;
}

- (void)firstPage {
    SGRPlayerMenuCard *card = self.card;
    CGRect screen = self.window.bounds;
    CGRect frame = card.frame;
    BOOL bottom = fabs(CGRectGetMaxY(frame) - (screen.size.height - 8)) < 1 && fabs(frame.origin.x - 8) < 1 &&
                  fabs(CGRectGetMaxX(frame) - (screen.size.width - 8)) < 1;
    NSMutableArray<UILabel *> *labels = [NSMutableArray array];
    collect(card, UILabel.class, labels);
    BOOL header = NO;
    NSMutableArray<NSString *> *cut = [NSMutableArray array];
    for (UILabel *label in labels) {
        if (!visible(label) || !label.text.length) continue;
        // A row's value at its right gives way to its name, cut short at its end when it must: not a name.
        if (label.textAlignment == NSTextAlignmentRight) continue;
        if ([label.text isEqualToString:@"Psycho CEO"]) header = [label.font.fontName.lowercaseString containsString:@"newyork"];
        // Whole and on one line: the label's words fit its width (at its smallest allowed size) and it has one line.
        CGFloat need = [label.text sizeWithAttributes:@{NSFontAttributeName: label.font}].width * (label.adjustsFontSizeToFitWidth ? label.minimumScaleFactor : 1);
        if (label.numberOfLines != 1 || need > label.bounds.size.width + 0.5) [cut addObject:[NSString stringWithFormat:@"%@ (%.0f of %.0f)", label.text, need, label.bounds.size.width]];
    }
    NSMutableArray *tiles = [NSMutableArray array];
    collect(card, NSClassFromString(@"SGROptionsTile"), tiles);
    BOOL row = tiles.count == 3;
    for (UIView *tile in tiles) {
        CGRect t = [tile convertRect:tile.bounds toView:card];
        if (fabs(CGRectGetMidY(t) - CGRectGetMidY([tiles[0] convertRect:((UIView *)tiles[0]).bounds toView:card])) > 1 || t.size.width < 90) row = NO;
    }
    BOOL rose = self.risingAt > 20;
    check(bottom && header && !cut.count && row && rose, [NSString stringWithFormat:@"the song's sheet at %@: at the bottom 8 in %d, the song named %d, names cut or wrapped %@, big buttons in a row %d, still rising 0.12 s in (%.0f pt below) %d",
                                                 NSStringFromCGRect(frame), bottom, header, cut.count ? [cut componentsJoinedByString:@"; "] : @"none", row, self.risingAt, rose]);
    NSLog(@"[harness] keep the screenshot");
    self.firstHeight = card.bounds.size.height;
    [card openPageForKey:@"spotifyglass.speedPitch"];
    // The shadow's shape glides with the sheet's height (it jumped on the phone, 12 December).
    self.shadowMoved = [card.layer animationForKey:@"shadowPath"] != nil;
    [self performSelector:@selector(soundOpen) withObject:nil afterDelay:1];
}

- (void)soundOpen {
    SGRPlayerMenuCard *card = self.card;
    NSMutableArray<UIView *> *panels = [NSMutableArray array];
    collect(card, UIView.class, panels);
    UIView *panel = nil;
    for (UIView *view in panels) if ([view.accessibilityIdentifier isEqualToString:@"harness.soundPanel"]) panel = view;
    NSMutableArray<UILabel *> *labels = [NSMutableArray array];
    collect(card, UILabel.class, labels);
    BOOL named = NO;
    for (UILabel *label in labels) if (visible(label) && [label.text isEqualToString:@"Sound"] && [label.font.fontName.lowercaseString containsString:@"newyork"]) named = YES;
    // Sound draws its own cards, so none of the sheet's is under it.
    BOOL bare = panel && CGColorGetAlpha(panel.superview.backgroundColor.CGColor) == 0;
    CGFloat height = card.bounds.size.height;
    BOOL fits = panel && visible(panel) && fabs(panel.bounds.size.height - 320) < 1 && fabs(height - card.preferredHeight) < 1 &&
                [card.openPageKey isEqualToString:@"spotifyglass.speedPitch"];
    check(named && fits && bare && self.shadowMoved, [NSString stringWithFormat:@"Sound opened: named %d, its view %@ (want 320 tall), the sheet %.0f tall (its page wants %.0f), its shadow moving with it %d",
                                                   named, panel ? NSStringFromCGRect(panel.frame) : @"missing", height, card.preferredHeight, self.shadowMoved]);
    [card closePage];
    [self performSelector:@selector(backAgain) withObject:nil afterDelay:1];
}

- (void)backAgain {
    SGRPlayerMenuCard *card = self.card;
    BOOL back = !card.openPageKey && fabs(card.bounds.size.height - self.firstHeight) < 1;
    if (!back) failures++, checks++, NSLog(@"[harness] check %lu back: page %@, height %.0f (was %.0f) -- WRONG", (unsigned long)checks,
                                         card.openPageKey, card.bounds.size.height, self.firstHeight);
    [card openPageForKey:@"spotifyglass.lyrics"];
    [self performSelector:@selector(lyricsOpen) withObject:nil afterDelay:1];
}

- (UIControl *)rowNamed:(NSString *)title {
    NSMutableArray<UIView *> *rows = [NSMutableArray array];
    collect(self.card, NSClassFromString(@"SGROptionsRow"), rows);
    for (UIControl *row in rows) if (visible(row) && [row.accessibilityLabel isEqualToString:title]) return row;
    return nil;
}

- (void)lyricsOpen {
    UIControl *musixmatch = [self rowNamed:@"Musixmatch"], *automatic = [self rowNamed:@"Automatic"];
    [musixmatch sendActionsForControlEvents:UIControlEventTouchUpInside];
    BOOL moved = musixmatch && automatic && (musixmatch.accessibilityTraits & UIAccessibilityTraitSelected) &&
                 !(automatic.accessibilityTraits & UIAccessibilityTraitSelected);
    check(moved, [NSString stringWithFormat:@"a source tapped: the checkmark on Musixmatch %d and off Automatic %d", musixmatch && (musixmatch.accessibilityTraits & UIAccessibilityTraitSelected) ? 1 : 0,
                                           automatic && !(automatic.accessibilityTraits & UIAccessibilityTraitSelected) ? 1 : 0]);
    NSMutableArray<UISwitch *> *switches = [NSMutableArray array];
    collect(self.card, UISwitch.class, switches);
    UISwitch *toggle = nil;
    for (UISwitch *candidate in switches) if (visible(candidate)) toggle = candidate;
    toggle.on = YES;
    [toggle sendActionsForControlEvents:UIControlEventValueChanged];
    [self performSelector:@selector(switchedOn) withObject:nil afterDelay:0.5];
}

- (void)switchedOn {
    NSMutableArray<UIView *> *rows = [NSMutableArray array];
    collect(self.card, NSClassFromString(@"SGROptionsRow"), rows);
    BOOL on = NO;
    for (UIView *row in rows) {
        SGRPlayerMenuItem *item = [row valueForKey:@"item"];
        if ([item.key isEqualToString:@"blur"]) on = item.on.boolValue;
    }
    check(on && self.switched, [NSString stringWithFormat:@"the blur switch turned: on %d, its action run %d", on, self.switched]);
    self.bare = [NSMutableArray array];
    self.drawn = 0;
    [self countIcons];
    [self.card closePage];
    [self performSelector:@selector(firstPageIcons) withObject:nil afterDelay:0.6];
}

// The rows drawn on the page on screen: each with a symbol at its start, left of its name.
- (void)countIcons {
    NSMutableArray<UIView *> *rows = [NSMutableArray array];
    collect(self.card, NSClassFromString(@"SGROptionsRow"), rows);
    for (UIView *row in rows) {
        if (!visible(row)) continue;
        SGRPlayerMenuItem *item = [row valueForKey:@"item"];
        BOOL glyph = NO;
        for (UIView *view in row.subviews) {
            if (![view isKindOfClass:UIImageView.class] || view.hidden || !((UIImageView *)view).image) continue;
            if (view.frame.size.width > 0 && CGRectGetMaxX(view.frame) < 44) glyph = YES;
        }
        self.drawn++;
        if (!glyph) [self.bare addObject:item.title ?: @"?"];
    }
}

- (void)firstPageIcons {
    [self countIcons];
    NSMutableArray<NSString *> *plain = [NSMutableArray array];
    for (NSString *title in playlistRows()) {
        SGROptionsPlacement *placement = SGROptionsPlacePageRow(title);
        if (![UIImage systemImageNamed:placement.symbol ?: @""]) [plain addObject:title];
    }
    NSArray<NSString *> *songRows = @[@"Sleep timer", @"Show credits", @"Go to song radio", @"Hide song", @"Show Spotify Code", @"Report",
                                      @"Add to Liked Songs", @"Remove from Liked Songs", @"Switch to video", @"Don't play this",
                                      @"Go to album", @"Go to artist", @"Remove from this playlist", @"Add to Your Library", @"Download"];
    for (NSString *title in songRows) {
        SGROptionsPlacement *placement = SGROptionsPlaceSongRow(@"77", title);
        if (![UIImage systemImageNamed:placement.symbol ?: @""]) [plain addObject:title];
    }
    for (NSString *title in @[@"Automatic", @"Imported LRC", @"Blur behind the lyrics", @"Choose another", @"Remove it"]) {
        if (![UIImage systemImageNamed:SGROptionsSymbolFor(title) ?: @""]) [plain addObject:title];
    }
    // The Lyrics page's 4 (3 sources, the blur switch) and the first page's 7 under the big buttons.
    BOOL shows = self.drawn == 11 && !self.bare.count;
    check(shows && !plain.count, [NSString stringWithFormat:@"every option has its icon: %lu rows drawn, without one %@; rows known without a symbol of their own %@",
                                                            (unsigned long)self.drawn, self.bare.count ? [self.bare componentsJoinedByString:@", "] : @"none",
                                                            plain.count ? [plain componentsJoinedByString:@", "] : @"none"]);
    NSLog(@"[harness] optionsheet checks: %lu of %lu right -- %@", (unsigned long)(checks - failures), (unsigned long)checks, failures ? @"FAIL" : @"PASS");
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(HarnessDelegate.class));
    }
}
