#import "WhatsNew.h"
#import "Core/SGCore.h"
#import "Settings/SGPageStyle.h"
#import "Settings/SGVesperArt.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "App/About/About.h"

#ifndef SG_VERSION
#define SG_VERSION "?"
#endif

static NSString *const kLatestRelease = @"spotifyglass.update.taurus.latest";   // App/About/Update.m's store
static const NSTimeInterval kAfterLaunch = 2.4;   // the launch mark is gone by 1.5 s

static BOOL newer(NSString *candidate, NSString *current) {
    NSArray<NSString *> *left = [candidate componentsSeparatedByString:@"."];
    NSArray<NSString *> *right = [current componentsSeparatedByString:@"."];
    for (NSUInteger i = 0; i < MAX(left.count, right.count); i++) {
        NSInteger a = i < left.count ? left[i].integerValue : 0;
        NSInteger b = i < right.count ? right[i].integerValue : 0;
        if (a != b) return a > b;
    }
    return NO;
}

NSArray<NSString *> *SGWhatsNewHighlights(NSString *notes, NSUInteger count) {
    NSArray<NSDictionary *> *sections = SGUpdateNoteSections(notes);
    NSMutableArray<NSString *> *lines = [NSMutableArray array];
    for (NSString *wanted in @[@"new", @"improve", @"fix", @""]) {
        for (NSDictionary *section in sections) {
            NSString *title = [section[@"title"] lowercaseString] ?: @"";
            BOOL known = [title hasPrefix:@"new"] || [title hasPrefix:@"improve"] || [title hasPrefix:@"fix"];
            if (wanted.length ? ![title hasPrefix:wanted] : known) continue;
            for (NSString *item in section[@"items"]) {
                if (lines.count == count) return lines;
                if (![lines containsObject:item]) [lines addObject:item];
            }
        }
    }
    return lines;
}

#pragma mark - the sheet

@interface SGWhatsNewSheet : UIViewController
- (instancetype)initWithVersion:(NSString *)version notes:(NSString *)notes;
- (CGFloat)heightForWidth:(CGFloat)width;
@end

@implementation SGWhatsNewSheet {
    NSString *_version, *_notes;
    UIImageView *_art;
    UILabel *_kicker, *_title;
    NSArray<UIView *> *_rows;
    UIButton *_done, *_all;
}

- (instancetype)initWithVersion:(NSString *)version notes:(NSString *)notes {
    if (!(self = [super initWithNibName:nil bundle:nil])) return nil;
    _version = [version copy];
    _notes = [notes copy];
    self.modalPresentationStyle = UIModalPresentationPageSheet;
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    UISheetPresentationController *sheet = self.sheetPresentationController;
    // As tall as what it holds (the harness's screenshot of 13 December: at the medium height "See everything" fell
    // off the bottom), and the large height for a long note.
    __weak SGWhatsNewSheet *weakSelf = self;
    UISheetPresentationControllerDetent *fits = [UISheetPresentationControllerDetent customDetentWithIdentifier:@"vesper.whatsNew.fits"
        resolver:^CGFloat(id<UISheetPresentationControllerDetentResolutionContext> context) {
            SGWhatsNewSheet *me = weakSelf;
            CGFloat width = me.view.bounds.size.width > 0 ? me.view.bounds.size.width : UIScreen.mainScreen.bounds.size.width;
            return MIN(context.maximumDetentValue, [me heightForWidth:width]);
        }];
    sheet.detents = @[fits, UISheetPresentationControllerDetent.largeDetent];
    sheet.prefersGrabberVisible = YES;
    sheet.preferredCornerRadius = 28;
    return self;
}

static UILabel *label(UIFont *font, UIColor *color) {
    UILabel *made = [UILabel new];
    made.font = font;
    made.textColor = color;
    made.numberOfLines = 0;
    return made;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithWhite:0.06 alpha:1];
    _art = [[UIImageView alloc] initWithImage:SGVesperArtImage(SGVesperArtUpdate, 3)];
    _art.contentMode = UIViewContentModeCenter;
    _art.isAccessibilityElement = NO;
    _kicker = label([UIFont systemFontOfSize:15 weight:UIFontWeightSemibold], SGGrey());
    _kicker.text = [@"Vesper " stringByAppendingString:_version];
    _title = label([SGRDisplayFont(UIFontTextStyleTitle1, UIFontWeightBold, UIContentSizeCategoryExtraLarge) fontWithSize:28], UIColor.whiteColor);
    _title.text = @"What's new";
    _title.accessibilityTraits = UIAccessibilityTraitHeader;
    NSMutableArray<UIView *> *rows = [NSMutableArray array];
    for (NSString *line in SGWhatsNewHighlights(_notes, 3)) {
        UIView *row = [UIView new];
        UIView *dot = [UIView new];
        dot.backgroundColor = [UIColor colorWithWhite:1 alpha:0.55];
        dot.layer.cornerRadius = 3;
        dot.tag = 1;
        UILabel *text = label([UIFont systemFontOfSize:16], UIColor.whiteColor);
        text.text = line;
        text.tag = 2;
        [row addSubview:dot];
        [row addSubview:text];
        row.isAccessibilityElement = YES;
        row.accessibilityLabel = line;
        [rows addObject:row];
    }
    _rows = rows;
    _done = [UIButton buttonWithType:UIButtonTypeCustom];
    [_done setTitle:@"Continue" forState:UIControlStateNormal];
    [_done setTitleColor:UIColor.blackColor forState:UIControlStateNormal];
    _done.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    _done.backgroundColor = UIColor.whiteColor;
    [_done addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside];
    _all = [UIButton buttonWithType:UIButtonTypeCustom];
    [_all setTitle:@"See everything" forState:UIControlStateNormal];
    [_all setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    _all.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightMedium];
    [_all addTarget:self action:@selector(everything) forControlEvents:UIControlEventTouchUpInside];
    for (UIView *view in [@[_art, _kicker, _title] arrayByAddingObjectsFromArray:[_rows arrayByAddingObjectsFromArray:@[_done, _all]]])
        [self.view addSubview:view];
}

// Where the last line ends at `width`, Continue and See everything under it with the home indicator's room: the
// height the sheet asks for.
- (CGFloat)heightForWidth:(CGFloat)width {
    [self loadViewIfNeeded];
    CGFloat side = 24, inner = width - 2 * side, y = 30;
    y += _art.image.size.height + 18 + 22;
    y += ceil([_title sizeThatFits:CGSizeMake(inner, CGFLOAT_MAX)].height) + 16;
    for (UIView *row in _rows) {
        UILabel *text = (UILabel *)[row viewWithTag:2];
        y += ceil([text sizeThatFits:CGSizeMake(inner - 18, CGFLOAT_MAX)].height) + 12;
    }
    CGFloat bottom = self.view.window.safeAreaInsets.bottom > 0 ? self.view.window.safeAreaInsets.bottom : 34;
    return y + 12 + 50 + 4 + 40 + bottom;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat width = self.view.bounds.size.width, side = 24, inner = width - 2 * side, y = 30;
    CGSize art = _art.image.size;
    _art.frame = CGRectMake((width - art.width) / 2, y, art.width, art.height);
    y += art.height + 18;
    _kicker.frame = CGRectMake(side, y, inner, 20);
    y += 22;
    CGFloat titleHeight = ceil([_title sizeThatFits:CGSizeMake(inner, CGFLOAT_MAX)].height);
    _title.frame = CGRectMake(side, y, inner, titleHeight);
    y += titleHeight + 16;
    for (UIView *row in _rows) {
        UILabel *text = (UILabel *)[row viewWithTag:2];
        CGFloat textHeight = ceil([text sizeThatFits:CGSizeMake(inner - 18, CGFLOAT_MAX)].height);
        row.frame = CGRectMake(side, y, inner, textHeight);
        text.frame = CGRectMake(18, 0, inner - 18, textHeight);
        [row viewWithTag:1].frame = CGRectMake(2, ceil(text.font.lineHeight / 2) - 3, 6, 6);
        y += textHeight + 12;
    }
    CGFloat bottom = self.view.safeAreaInsets.bottom > 0 ? self.view.safeAreaInsets.bottom : 16;
    CGFloat buttonsTop = MAX(y + 12, self.view.bounds.size.height - bottom - 50 - 8 - 40);
    _done.frame = CGRectMake(side, buttonsTop, inner, 50);
    _done.layer.cornerRadius = 25;
    _all.frame = CGRectMake(side, CGRectGetMaxY(_done.frame) + 4, inner, 40);
}

- (void)close {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)everything {
    NSString *notes = _notes;
    NSString *version = _version;
    UIViewController *page = SGTextLogPage([@"Vesper " stringByAppendingString:version], ^NSString *{
        NSMutableString *text = [NSMutableString string];
        for (NSDictionary *section in SGUpdateNoteSections(notes)) {
            if ([section[@"title"] length]) [text appendFormat:@"%@\n", section[@"title"]];
            for (NSString *item in section[@"items"]) [text appendFormat:@"•  %@\n", item];
            [text appendString:@"\n"];
        }
        return text;
    });
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
    nav.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    page.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
                                                                                          target:self action:@selector(closeAll)];
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)closeAll {
    [self.presentingViewController dismissViewControllerAnimated:YES completion:nil];
}

@end

UIViewController *SGShowWhatsNew(NSString *version, NSString *notes) {
    UIViewController *top = SGTopController();
    if (!top || top.presentedViewController) return nil;
    SGWhatsNewSheet *sheet = [[SGWhatsNewSheet alloc] initWithVersion:version notes:notes];
    [top presentViewController:sheet animated:YES completion:nil];
    return sheet;
}

#pragma mark - once per version

// This build's notes: the updater's stored release (its history keeps every version it saw), else nil.
static NSString *storedNotes(NSString *version) {
    NSDictionary *stored = [NSUserDefaults.standardUserDefaults dictionaryForKey:kLatestRelease];
    if ([stored[@"version"] isEqual:version] && [stored[@"notes"] isKindOfClass:NSString.class]) return stored[@"notes"];
    for (id entry in [stored[@"history"] isKindOfClass:NSArray.class] ? stored[@"history"] : @[]) {
        if ([entry isKindOfClass:NSDictionary.class] && [entry[@"version"] isEqual:version] && [entry[@"notes"] isKindOfClass:NSString.class])
            return entry[@"notes"];
    }
    return nil;
}

static void fetchNotes(NSString *version, void (^done)(NSString *notes)) {
    NSString *url = [NSString stringWithFormat:@"https://api.github.com/repos/Seifonyx/Vesper/releases/tags/v%@", version];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:url]
                                                           cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:8];
    [request setValue:@"application/vnd.github+json" forHTTPHeaderField:@"Accept"];
    [[NSURLSession.sharedSession dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        id json = data.length ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
        NSString *body = [json isKindOfClass:NSDictionary.class] && [json[@"body"] isKindOfClass:NSString.class] ? json[@"body"] : nil;
        dispatch_async(dispatch_get_main_queue(), ^{ done(body); });
    }] resume];
}

static void showIfUpdated(void) {
    NSString *version = @(SG_VERSION);
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    NSString *seen = [store stringForKey:SGKeyWhatsNewSeen];
    if (!seen) {
        // A first install has nothing new to tell: only a phone that has updated before (the updater's store) hears.
        if (![store dictionaryForKey:kLatestRelease]) {
            [store setObject:version forKey:SGKeyWhatsNewSeen];
            return;
        }
        seen = @"0";
    }
    if (!newer(version, seen)) return;
    void (^show)(NSString *) = ^(NSString *notes) {
        if (!notes.length) {
            SGLog(@"whats new: no notes for %@ yet, asked again next launch", version);
            return;
        }
        if (UIApplication.sharedApplication.applicationState != UIApplicationStateActive || !SGShowWhatsNew(version, notes)) {
            SGLog(@"whats new: %@ waits for the next launch (the app was busy)", version);
            return;
        }
        [store setObject:version forKey:SGKeyWhatsNewSeen];
        SGLog(@"whats new: showed %@ after %@, %lu lines: %@", version, seen, (unsigned long)SGWhatsNewHighlights(notes, 3).count,
              [SGWhatsNewHighlights(notes, 3) componentsJoinedByString:@" | "]);
    };
    NSString *notes = storedNotes(version);
    if (notes.length) show(notes);
    else fetchNotes(version, show);
}

__attribute__((constructor)) static void whatsNewAtLaunch(void) {
    static id observer;
    observer = [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidBecomeActiveNotification object:nil
                                                                queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
        [NSNotificationCenter.defaultCenter removeObserver:observer];
        observer = nil;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kAfterLaunch * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ showIfUpdated(); });
    }];
}
