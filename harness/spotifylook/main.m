// Vesper's look on Spotify's own screens (the owner's yes to the five pictures, 26 December 2026), on stand-ins with
// the frames and identifiers recorded on the phone (3 December). Checks:
//   1 a shelf's name on Home in the serif, at the size it had, on Spotify's baseline and leading edge
//   2 Your Library: a folder and Local Files on graphite with a starlight glyph of their own, covering Spotify's
//     picture; a playlist and an artist keep theirs, the artist's round
//   3 no line drawn between the rows
//   4 the Local Files row given to a playlist (its cover arrives, then its name): the cover shows again
//   5 Local Files named only after its row is laid out: drawn all the same
//   6 the player's song name in the serif, for short, long and Arabic names: Spotify's frame untouched, no name wider
//     than it, none smaller than 80% of Spotify's size
//   7 the next song's name, set by Spotify in its own font: in the serif again; nothing done twice
// The log ends with "spotifylook checks: n of 7 right -- PASS".
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Home/Home.h"
#import "Settings/SGSheetStyle.h"
#import "PlayerTitle.h"

@interface _TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton : UIControl @end
@implementation _TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton
- (void)layoutSubviews { [super layoutSubviews]; }
@end
@interface _TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer : UIView @end
@implementation _TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer
- (void)layoutSubviews { [super layoutSubviews]; }
@end

UIColor *SGRAccentColor(void) { return nil; }
BOOL SGRHomeGlassStyle(void) { return YES; }
CFTimeInterval SGRHomeProbeBegin(void) { return 0; }
void SGRHomeProbeEnd(SGRHomeProbe probe, CFTimeInterval began) {}

static NSUInteger checks, failures;

static void check(NSString *name, NSArray<NSString *> *wrong, NSString *detail) {
    checks++;
    if (wrong.count) failures++;
    NSLog(@"[harness] check %lu %@: %@ -- %@", (unsigned long)checks, name, detail, wrong.count ? [@"WRONG: " stringByAppendingString:[wrong componentsJoinedByString:@"; "]] : @"ok");
}

static BOOL serif(UIFont *font) {
    return [font.fontName.lowercaseString containsString:@"newyork"];
}

static UIView *box(UIView *parent, Class cls, CGRect frame, NSString *identifier) {
    UIView *view = [[cls alloc] initWithFrame:frame];
    view.accessibilityIdentifier = identifier;
    [parent addSubview:view];
    return view;
}

static UIImage *solid(UIColor *color) {
    return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(64, 64)] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [color setFill];
        [context fillRect:CGRectMake(0, 0, 64, 64)];
    }];
}

#pragma mark Your Library

static char kArtworkKey;

static UIView *makeRow(UIView *page, CGFloat y, NSString *kind, NSString *name, NSString *about, UIColor *cover) {
    UIView *row = box(page, _TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer.class, CGRectMake(0, y, 390, 88), nil);
    UIView *content = box(row, UIView.class, row.bounds, [kind stringByAppendingString:@".Row.Library"]);
    // As on the phone: a playlist's and an artist's picture has the recorded name; a folder's has Spotify's other name
    // and Local Files' none. A button the row isn't showing is a square too.
    NSString *named = [kind isEqualToString:@"Folder"] ? @"Components.UI.RowLibrary.Artwork" : [name isEqualToString:@"Local Files"] ? nil : @"Artwork.Row.Library";
    UIView *unseen = box(content, UIView.class, CGRectMake(12, 20, 48, 48), @"Components.UI.ClearButton");
    unseen.hidden = YES;
    UIView *artwork = box(content, UIView.class, CGRectMake(16, 12, 64, 64), named);
    objc_setAssociatedObject(row, &kArtworkKey, artwork, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    artwork.clipsToBounds = YES;
    artwork.layer.cornerRadius = [kind isEqualToString:@"Artist"] ? 32 : 4;
    UIImageView *image = (UIImageView *)box(artwork, UIImageView.class, artwork.bounds, nil);
    image.image = solid(cover);
    UILabel *title = (UILabel *)box(content, UILabel.class, CGRectMake(92, 22, 280, 24), @"Encore.Label-internal");
    title.text = name;
    title.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    title.textColor = UIColor.whiteColor;
    UILabel *under = (UILabel *)box(content, UILabel.class, CGRectMake(92, 46, 280, 20), @"Encore.Label-internal");
    under.text = about;
    under.font = [UIFont systemFontOfSize:14];
    under.textColor = [UIColor colorWithWhite:1 alpha:0.65];
    [row setNeedsLayout];
    [row layoutIfNeeded];
    return row;
}

static UIView *artworkOf(UIView *row) { return objc_getAssociatedObject(row, &kArtworkKey); }

static UIImageView *pictureOf(UIView *row) {
    UIImageView *picture = (UIImageView *)SGRFindByIdentifier(row, @"vesper.library.picture", NULL);
    return picture.hidden ? nil : picture;
}

static NSString *drawnWrong(UIView *row, NSString *glyph) {
    UIImageView *picture = pictureOf(row);
    if (!picture) return @"Spotify's picture still shown";
    if (!CGRectEqualToRect(picture.frame, artworkOf(row).bounds) || artworkOf(row).subviews.lastObject != picture) return @"not over the whole picture";
    if (![picture.backgroundColor isEqual:SGRGraphite()] || ![picture.tintColor isEqual:SGStarlight()]) return @"not graphite and starlight";
    UIImage *want = [UIImage systemImageNamed:glyph withConfiguration:picture.image.symbolConfiguration];
    if (!picture.image.isSymbolImage || ![[picture.image description] containsString:glyph] || !want) return [@"glyph is " stringByAppendingString:picture.image.description ?: @"none"];
    return nil;
}

#pragma mark the player

static UIView *makeMarquee(UIView *page, CGFloat y, NSString *name) {
    UIView *marquee = box(page, UIView.class, CGRectMake(24, y, 292, 32), @"now-playing-title-label");
    marquee.clipsToBounds = YES;
    [marquee addSubview:[UILabel new]];
    return marquee;
}

// As Spotify sets it: its own font and colour in the text, the label as wide as the words.
static void setName(UIView *marquee, NSString *name) {
    UILabel *label = marquee.subviews.firstObject;
    label.attributedText = [[NSAttributedString alloc] initWithString:name attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:27 weight:UIFontWeightBold],
                                                                                        NSForegroundColorAttributeName: UIColor.whiteColor}];
    CGSize size = label.attributedText.size;
    label.frame = CGRectMake(0, 0, ceil(size.width), 32);
}

@interface HarnessDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation HarnessDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.window.rootViewController = [UIViewController new];
    self.window.rootViewController.view.backgroundColor = UIColor.blackColor;
    [self.window makeKeyAndVisible];
    [self performSelector:@selector(run) withObject:nil afterDelay:0.4];
    return YES;
}

- (void)heading:(UIView *)page {
    UIView *heading = box(page, UIView.class, CGRectMake(16, 70, 360, 48), @"Components.UI.SectionHeadingHome");
    UIView *button = box(heading, _TtCOOOE11Home_ECMKitO19LegacyUI_ECMCoreKit10Components18SectionHeadingHome2UI7Private28NoIntrinsicContentSizeButton.class, heading.bounds, nil);
    UILabel *theirs = [UILabel new];
    theirs.text = @"Jump back in";
    theirs.textColor = UIColor.whiteColor;
    theirs.font = [UIFont systemFontOfSize:20 weight:UIFontWeightBold];
    theirs.translatesAutoresizingMaskIntoConstraints = NO;
    [button addSubview:theirs];
    [NSLayoutConstraint activateConstraints:@[[theirs.leadingAnchor constraintEqualToAnchor:button.leadingAnchor],
                                              [theirs.centerYAnchor constraintEqualToAnchor:button.centerYAnchor]]];
    [button setNeedsLayout];
    [heading layoutIfNeeded];
    [button setNeedsLayout];
    [heading layoutIfNeeded];
    UILabel *mine = nil;
    for (UIView *view in button.subviews) if (view != theirs && [view isKindOfClass:UILabel.class] && [((UILabel *)view).text isEqualToString:@"Jump back in"]) mine = (UILabel *)view;
    CGFloat had = SGRFont(UIFontTextStyleTitle2, UIFontWeightBold, UIContentSizeCategoryLarge).pointSize;
    CGFloat ours = CGRectGetMinY(mine.frame) + mine.font.ascender, base = CGRectGetMinY(theirs.frame) + theirs.font.ascender;
    NSMutableArray *wrong = [NSMutableArray array];
    if (!mine || mine.hidden || theirs.alpha != 0) [wrong addObject:@"the name is not Vesper's"];
    if (!serif(mine.font) || fabs(mine.font.pointSize - had) > 0.1) [wrong addObject:@"not the serif at the size it had"];
    if (fabs(ours - base) > 1 || fabs(CGRectGetMinX(mine.frame) - CGRectGetMinX(theirs.frame)) > 0.5) [wrong addObject:@"moved"];
    check(@"a shelf's name", wrong, [NSString stringWithFormat:@"%@ %.0f pt, baseline %.1f (Spotify's %.1f)", mine.font.fontName, mine.font.pointSize, ours, base]);
}

- (void)library:(UIView *)page {
    UIView *folder = makeRow(page, 130, @"Folder", @"Gym", @"4 playlists", [UIColor colorWithWhite:0.2 alpha:1]);
    UIView *local = makeRow(page, 218, @"Playlist", @"Local Files", @"Playlist", UIColor.blueColor);
    UIView *playlist = makeRow(page, 306, @"Playlist", @"English", @"Playlist", UIColor.brownColor);
    UIView *artist = makeRow(page, 394, @"Artist", @"Yeat", @"Artist", UIColor.purpleColor);
    NSMutableArray *wrong = [NSMutableArray array];
    NSString *folderWrong = drawnWrong(folder, @"folder"), *localWrong = drawnWrong(local, @"music.note");
    if (folderWrong) [wrong addObject:[@"the folder: " stringByAppendingString:folderWrong]];
    if (localWrong) [wrong addObject:[@"Local Files: " stringByAppendingString:localWrong]];
    if (pictureOf(playlist) || pictureOf(artist)) [wrong addObject:@"a cover drawn over"];
    if (artworkOf(playlist).layer.cornerRadius != SGRRadiusThumb || artworkOf(artist).layer.cornerRadius != 32) [wrong addObject:@"corners"];
    check(@"folders and Local Files", wrong, [NSString stringWithFormat:@"corners %.0f, an artist's %.0f", artworkOf(folder).layer.cornerRadius, artworkOf(artist).layer.cornerRadius]);

    NSUInteger lines = 0;
    for (UIView *row in @[folder, local, playlist, artist]) for (CALayer *layer in row.layer.sublayers) if (layer.bounds.size.height < 2) lines++;
    check(@"no lines between rows", lines ? @[@"lines drawn"] : @[], [NSString stringWithFormat:@"%lu lines", (unsigned long)lines]);

    // The row given to a playlist while the list scrolls: its cover is there first, its name after, and no layout pass.
    UIView *reused = makeRow(page, 482, @"Playlist", @"Local Files", @"Playlist", UIColor.blueColor);
    BOOL drawn = pictureOf(reused) != nil;
    UIImageView *cover = nil;
    for (UIView *view in artworkOf(reused).subviews) if ([view isKindOfClass:UIImageView.class] && !view.accessibilityIdentifier) cover = (UIImageView *)view;
    cover.image = solid(UIColor.orangeColor);
    ((UILabel *)SGRFindByIdentifier(reused, @"Encore.Label-internal", NULL)).text = @"Arabi";
    // A row laid out before Spotify gives it its name, and not laid out again.
    UIView *late = makeRow(page, 700, @"Playlist", @"", @"Playlist", UIColor.blueColor);
    artworkOf(late).accessibilityIdentifier = nil;
    ((UILabel *)SGRFindByIdentifier(late, @"Encore.Label-internal", NULL)).text = @"Local Files";
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        NSString *lateWrong = drawnWrong(late, @"music.note");
        check(@"Local Files named after its layout", lateWrong ? @[lateWrong] : @[], @"drawn");
        [late removeFromSuperview];
        NSMutableArray *kept = [NSMutableArray array];
        if (!drawn) [kept addObject:@"not drawn at first"];
        if (pictureOf(reused)) [kept addObject:@"the playlist's cover hidden"];
        check(@"a row given to a playlist", kept, @"cover shown again");
        [self player:page];
    });
}

- (void)player:(UIView *)page {
    NSMutableArray *wrong = [NSMutableArray array], *said = [NSMutableArray array];
    CGFloat y = 570;
    UIView *last = nil;
    for (NSString *name in @[@"Mad bout that", @"We Are The People - southstar Remix (Extended)", @"WWW.MMM", @"illicit little", @"Lil Tjay: ill", @"1:11", @"\u0623\u0646\u062A \u0639\u0645\u0631\u064A"]) {
        UIView *marquee = makeMarquee(page, y, name);
        y += 34;
        setName(marquee, name);
        UILabel *label = marquee.subviews.firstObject;
        CGRect frame = label.frame, around = marquee.frame;
        BOOL changed = SGRPlayerTitleDress(marquee);
        CGFloat wide = label.attributedText.size.width;
        if (!changed || !serif(label.font)) [wrong addObject:[name stringByAppendingString:@" not in the serif"]];
        if (!CGRectEqualToRect(frame, label.frame) || !CGRectEqualToRect(around, marquee.frame)) [wrong addObject:[name stringByAppendingString:@" moved"]];
        if (wide > frame.size.width + 0.01) [wrong addObject:[NSString stringWithFormat:@"%@ %.1f wide in %.1f", name, wide, frame.size.width]];
        if (label.font.pointSize < 27 * 0.8) [wrong addObject:[NSString stringWithFormat:@"%@ at %.1f pt", name, label.font.pointSize]];
        if (![label.textColor isEqual:UIColor.whiteColor]) [wrong addObject:[name stringByAppendingString:@" lost its colour"]];
        [said addObject:[NSString stringWithFormat:@"%.1f pt", label.font.pointSize]];
        if (!last) last = marquee;
    }
    check(@"the player's song name", wrong, [said componentsJoinedByString:@", "]);

    wrong = [NSMutableArray array];
    if (SGRPlayerTitleDress(last)) [wrong addObject:@"dressed twice"];
    setName(last, @"Psycho CEO");
    if (serif(((UILabel *)last.subviews.firstObject).font)) [wrong addObject:@"the stand-in is not Spotify's"];
    BOOL again = SGRPlayerTitleDress(last);
    if (!again || !serif(((UILabel *)last.subviews.firstObject).font)) [wrong addObject:@"the next song's name not in the serif"];
    check(@"the next song", wrong, [((UILabel *)last.subviews.firstObject) font].fontName);
    NSLog(@"[harness] keep the screenshot");
    NSLog(@"[harness] spotifylook checks: %lu of %lu right -- %@", (unsigned long)(checks - failures), (unsigned long)checks, failures ? @"FAIL" : @"PASS");
}

- (void)run {
    UIView *page = self.window.rootViewController.view;
    [self heading:page];
    [self library:page];
}

@end

__attribute__((constructor(101))) static void redesigned(void) {
    [NSUserDefaults.standardUserDefaults setBool:YES forKey:@"spotifyglass.redesign"];
}

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(HarnessDelegate.class));
    }
}
