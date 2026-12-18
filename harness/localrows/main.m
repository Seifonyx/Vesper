// A renamed local file's new name in Spotify's song rows (Shared/LocalFiles/LocalRowNames.x). The rows are built as the
// phone's Local Files has them (screen dump of 18 December 2026): an SPTEncoreLabel-like view Track.Row.Content.Title
// holding the UILabel Track.Row.Content.Title-internal, and Track.Row.Content.Subtitle-internal under it. Checks:
//   1 the table: a renamed title and artist found by the file's own names, folded; a file not renamed, and an own title
//     two renamed files share under different new names, left out; a URI with Spotify's "#..." finds its file
//   2 a row's title given the file's own name shows the new one, as text, as attributed text (its colour kept), and when
//     the label is named after its text was set
//   3 the second line shows the new artist; a label with the same text that is not a row's title (no identifier, the
//     now playing bar's) and a song not renamed are left alone
//   4 put back: the row shows the file's own name again; renamed again: the new name, with no restart
// The log ends with "localrows checks: n of 4 right -- PASS".
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Shared/LocalFiles/LocalFiles.h"
#import "Shared/LocalFiles/LocalMatch.h"

static NSString *const kBlank = @"spotify:local:::04%2520-%2520Blank%2520Space:53";
static NSString *const kCsm = @"spotify:local:Old+Artist::Csm:60";
static NSString *const kOwnBlank = @"04%20-%20Blank%20Space";

static NSUInteger sg_checks, sg_failures;
static void check(NSString *name, BOOL ok, NSString *detail) {
    sg_checks++;
    if (!ok) sg_failures++;
    NSLog(@"[harness] check %lu %@: %@ -- %@", (unsigned long)sg_checks, name, detail, ok ? @"ok" : @"WRONG");
}

@interface HarnessDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) UIStackView *list;
@end

@implementation HarnessDelegate

// One row: the outer Encore label, the inner UILabel, and the second line, named before or after their text.
- (NSArray<UILabel *> *)rowWithTitle:(NSString *)title subtitle:(NSString *)subtitle nameFirst:(BOOL)nameFirst attributed:(BOOL)attributed {
    UIView *row = [UIView new];
    row.accessibilityIdentifier = @"Encore.ListRow";
    [row.heightAnchor constraintEqualToConstant:64].active = YES;
    UIView *outer = [[UIView alloc] initWithFrame:CGRectMake(76, 10, 280, 24)];
    outer.accessibilityIdentifier = @"Track.Row.Content.Title";
    UILabel *label = [[UILabel alloc] initWithFrame:outer.bounds];
    label.font = [UIFont systemFontOfSize:17 weight:UIFontWeightRegular];
    label.textColor = UIColor.whiteColor;
    if (nameFirst) label.accessibilityIdentifier = @"Track.Row.Content.Title-internal";
    if (attributed)
        label.attributedText = [[NSAttributedString alloc] initWithString:title attributes:@{
            NSForegroundColorAttributeName: [UIColor colorWithRed:0.65 green:0.73 blue:0.93 alpha:1],
            NSFontAttributeName: [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold]}];
    else label.text = title;
    if (!nameFirst) label.accessibilityIdentifier = @"Track.Row.Content.Title-internal";
    [outer addSubview:label];
    [row addSubview:outer];
    UILabel *second = [[UILabel alloc] initWithFrame:CGRectMake(76, 36, 280, 18)];
    second.font = [UIFont systemFontOfSize:14];
    second.textColor = [UIColor colorWithWhite:1 alpha:0.65];
    second.accessibilityIdentifier = @"Track.Row.Content.Subtitle-internal";
    second.text = subtitle;
    [row addSubview:second];
    UIView *art = [[UIView alloc] initWithFrame:CGRectMake(16, 8, 48, 48)];
    art.backgroundColor = [UIColor colorWithRed:0.11 green:0.12 blue:0.14 alpha:1];
    art.layer.cornerRadius = 6;
    [row addSubview:art];
    [self.list addArrangedSubview:row];
    return @[label, second];
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [UIViewController new];
    self.window.rootViewController.view.backgroundColor = UIColor.blackColor;
    self.window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    [self.window makeKeyAndVisible];
    self.list = [UIStackView new];
    self.list.axis = UILayoutConstraintAxisVertical;
    self.list.frame = CGRectMake(0, 120, self.window.bounds.size.width, 600);
    self.list.translatesAutoresizingMaskIntoConstraints = YES;
    [self.window.rootViewController.view addSubview:self.list];
    UILabel *heading = [[UILabel alloc] initWithFrame:CGRectMake(16, 60, 300, 40)];
    heading.text = @"Local Files";
    heading.font = [UIFont systemFontOfSize:28 weight:UIFontWeightBold];
    heading.textColor = UIColor.whiteColor;
    [self.window.rootViewController.view addSubview:heading];

    [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeyLocalFileEdits];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ [self run]; });
    return YES;
}

- (void)run {
    // 1
    NSDictionary *edits = @{kBlank: @{@"title": @"Blank Space", @"number": @1},
                            kCsm: @{@"artist": @"New Artist", @"number": @2},
                            @"spotify:local:::Death+Metal:59": @{@"album": @"Scream Bloody Gore", @"artist": @"Death"},
                            @"spotify:local:::Intro:30": @{@"title": @"Intro (One)"},
                            @"spotify:local:Other::Intro:31": @{@"title": @"Intro (Two)"},
                            @"spotify:local:::Track+7:40#1796": @{@"title": @"Seven"}};
    NSDictionary *table = SGLocalFileRowNames(edits, ^NSDictionary *(NSString *uri) { return SGLocalFileTags(uri); });
    NSDictionary *titles = table[@"titles"], *artists = table[@"artists"];
    BOOL tableRight = [titles[SGLocalFileTitleKey(kOwnBlank)] isEqualToString:@"Blank Space"] && [titles[SGLocalFileTitleKey(@"TRACK 7")] isEqualToString:@"Seven"] &&
                      !titles[SGLocalFileTitleKey(@"Intro")] && !titles[SGLocalFileTitleKey(@"Death Metal")] && titles.count == 2 &&
                      [artists[SGLocalFileTitleKey(@"Old Artist")] isEqualToString:@"New Artist"] && artists.count == 1;
    check(@"the names table", tableRight, [NSString stringWithFormat:@"titles %@ artists %@", titles, artists]);

    // 2-3: the real store, as Edit info saves.
    NSError *error = nil;
    BOOL saved = SGLocalFileSaveEdit(kBlank, @{@"title": @"Blank Space"}, nil, NO, &error) &&
                 SGLocalFileSaveEdit(kCsm, @{@"artist": @"New Artist"}, nil, NO, &error);
    NSArray<UILabel *> *plain = [self rowWithTitle:kOwnBlank subtitle:@"" nameFirst:YES attributed:NO];
    NSArray<UILabel *> *styled = [self rowWithTitle:kOwnBlank subtitle:@"" nameFirst:YES attributed:YES];
    NSArray<UILabel *> *late = [self rowWithTitle:kOwnBlank subtitle:@"" nameFirst:NO attributed:YES];
    NSArray<UILabel *> *csm = [self rowWithTitle:@"Csm" subtitle:@"Old Artist" nameFirst:YES attributed:NO];
    NSArray<UILabel *> *death = [self rowWithTitle:@"Death Metal" subtitle:@"" nameFirst:YES attributed:NO];
    UIColor *styledColour = [styled[0].attributedText attribute:NSForegroundColorAttributeName atIndex:0 effectiveRange:NULL];
    BOOL colourKept = [styledColour isEqual:[UIColor colorWithRed:0.65 green:0.73 blue:0.93 alpha:1]];
    check(@"a renamed file's row shows its new name", saved && [plain[0].text isEqualToString:@"Blank Space"] &&
              [styled[0].text isEqualToString:@"Blank Space"] && colourKept && [late[0].text isEqualToString:@"Blank Space"],
          [NSString stringWithFormat:@"saved %d (%@); text \"%@\", attributed \"%@\" (colour kept %d), named late \"%@\"", saved,
           error.localizedDescription ?: @"", plain[0].text, styled[0].text, colourKept, late[0].text]);

    UILabel *loose = [UILabel new];
    loose.text = kOwnBlank;
    UILabel *bar = [UILabel new];
    bar.accessibilityIdentifier = @"now-playing-title-label";
    bar.text = kOwnBlank;
    UILabel *artistAsTitle = [self rowWithTitle:@"Old Artist" subtitle:@"" nameFirst:YES attributed:NO][0];
    check(@"only rows' own labels change", [csm[1].text isEqualToString:@"New Artist"] && [csm[0].text isEqualToString:@"Csm"] &&
              [loose.text isEqualToString:kOwnBlank] && [bar.text isEqualToString:kOwnBlank] && [death[0].text isEqualToString:@"Death Metal"] &&
              [artistAsTitle.text isEqualToString:@"Old Artist"],
          [NSString stringWithFormat:@"second line \"%@\", unnamed \"%@\", bar \"%@\", not renamed \"%@\", artist as a title \"%@\"", csm[1].text,
           loose.text, bar.text, death[0].text, artistAsTitle.text]);
    [self.list removeArrangedSubview:artistAsTitle.superview.superview];
    [artistAsTitle.superview.superview removeFromSuperview];

    // 4
    SGLocalFileSaveEdit(kBlank, @{}, nil, NO, &error);
    plain[0].text = kOwnBlank;
    NSString *putBack = plain[0].text;
    SGLocalFileSaveEdit(kBlank, @{@"title": @"Blank Space (Taylor's Version)"}, nil, NO, &error);
    plain[0].text = kOwnBlank;
    styled[0].attributedText = [[NSAttributedString alloc] initWithString:kOwnBlank attributes:@{NSForegroundColorAttributeName: styledColour}];
    late[0].text = kOwnBlank;
    NSString *again = plain[0].text;
    NSString *log = SGLogContents();
    check(@"put back and renamed again, with no restart", [putBack isEqualToString:kOwnBlank] && [again isEqualToString:@"Blank Space (Taylor's Version)"] &&
              [log containsString:@"renamed title(s)"] && [log containsString:@"shown as \"Blank Space\""],
          [NSString stringWithFormat:@"put back \"%@\", renamed again \"%@\"", putBack, again]);

    NSLog(@"[harness] keep the screenshot");
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        NSLog(@"[harness] localrows checks: %lu of %lu right -- %@", (unsigned long)(sg_checks - sg_failures), (unsigned long)sg_checks,
              sg_failures ? @"FAIL" : @"PASS");
    });
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(HarnessDelegate.class));
    }
}
