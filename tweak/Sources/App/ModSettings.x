#import "Core/SGCore.h"
#import "Settings/SGPage.h"
#import "Settings/SGPageStyle.h"
#import "Settings/SGModPage.h"
#import "Settings/SGVesperArt.h"
#import "Settings/SGRestartBar.h"
#import "App/SettingsSearch.h"
#import "App/About/Relaunch.h"
#import "App/SettingsMerge.h"
#import "App/About/About.h"
#import "Pages.h"
#import "Places.h"

// Vesper's home: its mark and name, search over every page, and its nine places (App/Places.m). A card says so and
// installs it while a newer version is out. Search narrows the list below and folds the card away meanwhile.

// The update card: Vesper's mark, the version that is out, and Install.
@interface SGVersionCard : UIView
@property (nonatomic, copy) void (^onButton)(void);
- (void)refresh;
@end

@implementation SGVersionCard {
    UIView *_mark;
    UILabel *_name, *_status;
    UIButton *_button;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.backgroundColor = SGCardBackground();
    self.layer.cornerRadius = SGCornerCard;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    _mark = [UIView new];
    _mark.layer.cornerRadius = SGCornerField;
    _mark.layer.cornerCurve = kCACornerCurveContinuous;
    SGVesperMarkView *glyph = [SGVesperMarkView new];
    glyph.tintColor = SGOnStarlight();
    glyph.tag = 1;
    [_mark addSubview:glyph];
    _name = [UILabel new];
    _name.font = [UIFont systemFontOfSize:17 weight:UIFontWeightBold];
    _name.textColor = UIColor.whiteColor;
    _status = [UILabel new];
    _status.font = SGSubtitleFont();
    _status.textColor = SGGrey();
    _status.text = @"Ready to install";
    _button = [UIButton buttonWithType:UIButtonTypeSystem];
    _button.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    _button.layer.cornerRadius = 16;   // style: a capsule, half its height
    [_button setTitle:@"Install" forState:UIControlStateNormal];
    [_button setTitleColor:SGOnStarlight() forState:UIControlStateNormal];
    _button.backgroundColor = SGStarlight();
    _mark.backgroundColor = SGStarlight();
    [_button addTarget:self action:@selector(tapped) forControlEvents:UIControlEventTouchUpInside];
    for (UIView *view in @[_mark, _name, _status, _button]) [self addSubview:view];
    [self refresh];
    return self;
}

- (void)tapped {
    if (self.onButton) self.onButton();
}

- (void)refresh {
    _name.text = [@"Vesper " stringByAppendingString:SGUpdateVersion() ?: @(SG_VERSION)];
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width, height = self.bounds.size.height;
    _mark.frame = CGRectMake(14, (height - 52) / 2, 52, 52);
    [_mark viewWithTag:1].frame = CGRectInset(_mark.bounds, 8, 13);
    CGFloat buttonWidth = MAX(72, ceil([_button.titleLabel sizeThatFits:CGSizeMake(200, 32)].width) + 28);
    _button.frame = CGRectMake(width - 14 - buttonWidth, (height - 32) / 2, buttonWidth, 32);
    CGFloat textX = 80, textWidth = CGRectGetMinX(_button.frame) - 10 - textX;
    _name.frame = CGRectMake(textX, height / 2 - 22, textWidth, 22);
    _status.frame = CGRectMake(textX, height / 2 + 2, textWidth, 18);
}
@end

@interface SGTaurusSettingsPage : SGModPage <UITextFieldDelegate>
// Shown under Spotify's own settings on one page: it does not scroll by itself (the page around it does), takes
// the page's background, and its TaurusX title is the heading between the two.
@property (nonatomic) BOOL embedded;
- (instancetype)initWithSections:(NSArray<SGModSection *> *)sections;
@end

@implementation SGTaurusSettingsPage {
    NSArray<SGModSection *> *_allSections;
    NSArray<SGModSection *> *_indexedChildSections;
    UIView *_masthead;
    UILabel *_mastheadTitle, *_compactTitle;
    SGVesperMarkView *_mastheadMark;
    SGVersionCard *_versionCard;
    UISearchTextField *_searchField;
    BOOL _compactTitleVisible, _searching;
}

- (instancetype)initWithSections:(NSArray<SGModSection *> *)sections {
    if (!(self = [super initWithTitle:@"Vesper" intro:nil sections:sections footer:nil])) return nil;
    self.hidesBigTitle = YES;   // its masthead carries the wordmark
    _allSections = [sections copy];
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    _masthead = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.tableView.bounds.size.width, 400)];
    _masthead.backgroundColor = UIColor.clearColor;
    _masthead.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    _mastheadTitle = [UILabel new];
    _mastheadTitle.text = @"Vesper";
    // Vesper's wordmark, in its lettering, a little over a page's title.
    _mastheadTitle.font = SGDisplayFont(34);
    _mastheadTitle.textColor = UIColor.whiteColor;
    _mastheadTitle.accessibilityTraits = UIAccessibilityTraitHeader;
    // Vesper's mark before its name, in white, as its sign wherever its page shows.
    _mastheadMark = [SGVesperMarkView new];
    _mastheadMark.tintColor = UIColor.whiteColor;
    _mastheadMark.isAccessibilityElement = NO;
    _versionCard = [SGVersionCard new];
    _versionCard.onButton = ^{ SGUpdateInstall(); };
    _searchField = [[UISearchTextField alloc] initWithFrame:CGRectZero];
    _searchField.placeholder = @"Search settings";
    _searchField.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    _searchField.returnKeyType = UIReturnKeyDone;
    _searchField.clearButtonMode = UITextFieldViewModeWhileEditing;
    _searchField.font = [UIFont systemFontOfSize:16];
    _searchField.delegate = self;
    [_searchField addTarget:self action:@selector(searchChanged:) forControlEvents:UIControlEventEditingChanged];
    for (UIView *view in @[_mastheadMark, _mastheadTitle, _versionCard, _searchField]) [_masthead addSubview:view];
    self.tableView.tableHeaderView = _masthead;

    if (self.embedded) {
        // One page with Spotify's (3 December): Vesper's title, search and its nine places in rows drawn as Spotify's,
        // a gap between the groups. A newer version has a row over them in place of the card (3 December: on 0.60.6.63
        // there was no way to update to 0.60.6.64).
        _allSections = [@[SGSection(nil, @[[self updateRow]])] arrayByAddingObjectsFromArray:_allSections];
        [self setSections:_allSections];
        [_versionCard removeFromSuperview];
        // Search stays (13 December 2026): this is the page most people see Vesper's settings on.
        self.tableView.scrollEnabled = NO;
        self.tableView.backgroundColor = UIColor.clearColor;
        self.tableView.scrollsToTop = NO;
    }
    _compactTitle = [UILabel new];
    _compactTitle.text = @"Vesper";
    _compactTitle.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    _compactTitle.textColor = UIColor.whiteColor;
    [_compactTitle sizeToFit];
    _compactTitle.alpha = 0;
    _compactTitle.accessibilityElementsHidden = YES;
    if (!self.embedded) self.navigationItem.titleView = _compactTitle;
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(updateChecked)
                                               name:SGUpdateCheckedNotification object:nil];
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self name:SGUpdateCheckedNotification object:nil];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [_versionCard refresh];
}

// The card, or the row, comes with a newer version and About's value changes with it.
- (void)updateChecked {
    [_versionCard refresh];
    if (!self.isViewLoaded) return;
    [self refreshVisibility];
    [self.view setNeedsLayout];
}

// The update card as a row, there only while a newer version is out.
- (SGModRow *)updateRow {
    SGModRow *row = SGStatActionRow(@"Update", @"A new version of Vesper is out", ^NSString *{
        return SGUpdateVersion() ? [@"Install " stringByAppendingString:SGUpdateVersion()] : @"";
    }, ^{ SGUpdateInstall(); });
    row.visible = ^BOOL { return SGUpdateVersion() != nil; };
    return SGWithSymbol(row, @"arrow.down.circle");
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    return YES;
}

// A place, its pages, theirs and one more; All flags alone is hundreds of rows with a search of its own.
static const int kSearchDepth = 4;

static void collectSectionsFromPage(NSString *prefix, SGModPage *page, NSMutableArray<SGModSection *> *into, int depth) {
    if (![page isKindOfClass:SGModPage.class] || depth > kSearchDepth) return;
    for (SGModSection *sec in page.sections) {
        NSString *secTitle = sec.title.length ? [NSString stringWithFormat:@"%@ › %@", prefix, sec.title] : prefix;
        [into addObject:SGSection(secTitle, sec.rows)];
        for (SGModRow *row in sec.rows) {
            if (row.page && depth < kSearchDepth && ![row.title isEqualToString:@"All flags"]) {
                UIViewController *child = row.page();
                if ([child isKindOfClass:SGModPage.class]) {
                    collectSectionsFromPage([NSString stringWithFormat:@"%@ › %@", prefix, row.title], (SGModPage *)child, into, depth + 1);
                }
            }
        }
    }
}

- (NSArray<SGModSection *> *)indexedChildSections {
    if (_indexedChildSections) return _indexedChildSections;
    NSMutableArray<SGModSection *> *collected = [NSMutableArray array];
    for (SGModSection *sec in _allSections) {
        for (SGModRow *row in sec.rows) {
            if (!row.page) continue;
            UIViewController *child = row.page();
            if ([child isKindOfClass:SGModPage.class]) {
                collectSectionsFromPage(row.title, (SGModPage *)child, collected, 1);
            }
        }
    }
    _indexedChildSections = [collected copy];
    return _indexedChildSections;
}

- (void)searchChanged:(UITextField *)field {
    NSString *query = [field.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    BOOL searching = query.length > 0;
    if (searching != _searching) {
        _searching = searching;
        [UIView animateWithDuration:0.2 animations:^{
            self->_versionCard.alpha = searching ? 0 : 1;
        }];
        [self.view setNeedsLayout];
    }
    if (!searching) {
        [self setSections:_allSections];
        return;
    }
    NSMutableArray<SGModSection *> *results = [NSMutableArray array];
    NSMutableArray<SGModRow *> *rootMatches = [NSMutableArray array];
    for (SGModSection *sec in _allSections) {
        for (SGModRow *row in sec.rows) {
            if (SGSettingsSearchMatches(query, row, sec.title)) [rootMatches addObject:row];
        }
    }
    if (rootMatches.count) [results addObject:SGSection(@"Pages", rootMatches)];
    for (SGModSection *sec in [self indexedChildSections]) {
        NSMutableArray<SGModRow *> *matchingRows = [NSMutableArray array];
        for (SGModRow *row in sec.rows) {
            if ([rootMatches containsObject:row]) continue;
            if (SGSettingsSearchMatches(query, row, sec.title)) [matchingRows addObject:row];
        }
        if (matchingRows.count) [results addObject:SGSection(sec.title, matchingRows)];
    }
    if (!results.count) {
        SGModRow *none = SGStatRow([NSString stringWithFormat:@"Nothing called \u201c%@\u201d", query], nil);
        none.subtitle = @"Try another word, like colour, lyrics or tab bar";
        [results addObject:SGSection(nil, @[none])];
    }
    NSUInteger found = 0;
    for (SGModSection *sec in results) found += sec.rows.count;
    SGLog(@"settings: search \"%@\" found %lu rows in %lu places", query, (unsigned long)found, (unsigned long)results.count);
    [self setSections:results];
}

// Title, the update card while there is one, and search; while searching only the title and the field.
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat width = self.tableView.bounds.size.width;
    if (width <= 0) return;
    // Inside Spotify's Settings: its 12pt sides and its font for the TaurusX heading between the two lists.
    CGFloat side = self.embedded ? 12 : 16, y = self.embedded ? 28 : 4;
    if (self.embedded) _mastheadTitle.font = [SGSpotifyHeadingFont() fontWithSize:28];
    // The mark before the name, as tall as its capitals and a little over (Settings/SGVesperArt.h).
    SGVesperPlaceMarkBeforeTitle(_mastheadMark, _mastheadTitle, CGRectMake(side + (self.embedded ? 0 : 4), y, width - 2 * side - (self.embedded ? 0 : 4), 41));
    static BOOL logged;
    if (!logged) {
        logged = YES;
        SGLog(@"identity: Vesper's mark before its title, %.0fx%.0f pt at %.0f,%.0f, the title from x %.0f%@",
              _mastheadMark.frame.size.width, _mastheadMark.frame.size.height, _mastheadMark.frame.origin.x,
              _mastheadMark.frame.origin.y, _mastheadTitle.frame.origin.x,
              self.embedded ? @" (in Spotify's Settings)" : @"");
    }
    y += 41 + 14;
    if (self.embedded) {
        y -= 6;
    } else if (!_searching && SGUpdateVersion()) {
        _versionCard.hidden = NO;
        _versionCard.frame = CGRectMake(side, y, width - 2 * side, 80);
        y += 80 + 16;
    } else {
        _versionCard.hidden = YES;
    }
    _searchField.frame = CGRectMake(side, y, width - 2 * side, 40);
    y += 40 + (self.embedded ? 12 : 16);
    if (_masthead.bounds.size.width != width || _masthead.bounds.size.height != y) {
        _masthead.frame = CGRectMake(0, 0, width, y);
        self.tableView.tableHeaderView = _masthead;
    }
    [self updateCompactTitleForScrollView:self.tableView];
    // Embedded, the page around it sizes it to its rows: a change in them (a search) has it measured again. Compared
    // with the height it is given (its rows' rounded up), or a fraction under half a point asked for it again and again.
    UIView *host = self.tableView.superview;
    if (self.embedded && host && fabs(self.tableView.bounds.size.height - ceil(self.tableView.contentSize.height)) > 0.5) {
        [host setNeedsLayout];
    }
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    [self updateCompactTitleForScrollView:scrollView];
}

- (void)updateCompactTitleForScrollView:(UIScrollView *)scrollView {
    if (self.embedded) return;
    CGFloat scrolled = scrollView.contentOffset.y + scrollView.adjustedContentInset.top;
    BOOL show = scrolled >= CGRectGetMaxY(_mastheadTitle.frame);
    if (show == _compactTitleVisible) return;
    _compactTitleVisible = show;
    _compactTitle.accessibilityElementsHidden = !show;
    [UIView animateWithDuration:0.18 animations:^{ self->_compactTitle.alpha = show ? 1 : 0; }];
}

@end

static UIViewController *modSettingsPage(void) {
    // Opening the page is the only thing that asks; the cache keeps it to once every six hours.
    SGCheckForUpdate();
    NSMutableArray<SGModSection *> *sections = [NSMutableArray array];
    SGModRow *signing = SGSigningWarningRow();
    if (signing) {
        signing.visible = ^BOOL { return !SGFlag(SGKeyHideSigningWarning, NO); };
        [sections addObject:SGSection(nil, @[signing])];
    }
    [sections addObjectsFromArray:SGPlacesSections()];
    return [[SGTaurusSettingsPage alloc] initWithSections:sections];
}

#pragma mark - opening TaurusX's page

// TaurusX's page has no row of its own in the side drawer (asked on 2 December: it is under Settings already); a long
// press on the tab bar and the driver open it straight away.
static UINavigationController *navigationIn(UIViewController *page) {
    if ([page isKindOfClass:UINavigationController.class]) return (UINavigationController *)page;
    for (UIViewController *child in page.childViewControllers) {
        UINavigationController *found = navigationIn(child);
        if (found) return found;
    }
    return nil;
}

// The tab bar's controller holds no stack itself; the selected tab's sits among its parent's children.
void SGOpenModSettings(UIView *source) {
    UIViewController *owner = nil;
    for (UIResponder *r = source; r && !owner; r = r.nextResponder) {
        if ([r isKindOfClass:UIViewController.class]) owner = (UIViewController *)r;
    }
    UINavigationController *nav = nil;
    for (UIViewController *page = owner; page && !nav; page = page.parentViewController) nav = navigationIn(page);
    SGShowPage(nav.topViewController ?: SGTopController(), modSettingsPage());
}

static char kEmbedKey;

// Vesper's page under Spotify's own settings list, as tall as all its rows, laid out with SettingsMerge: Spotify's
// title over its rows, Vesper's where Spotify's Log out was, and Log out last.
static void placeEmbedded(UICollectionView *list, SGTaurusSettingsPage *page) {
    UITableView *table = page.tableView;
    CGFloat width = list.bounds.size.width;
    if (width <= 0) return;
    // Vesper's rows take Spotify's fonts once its rows are there to read them from.
    if (SGSpotifyLookFrom(list, table)) {
        [table reloadData];
        [page.view setNeedsLayout];
        [table layoutIfNeeded];
    }
    if (table.bounds.size.width != width) {
        table.frame = CGRectMake(0, table.frame.origin.y, width, MAX(table.bounds.size.height, 600));
        [table layoutIfNeeded];
    }
    SGSettingsMergePlace(list, table, ceil(table.contentSize.height), [SGSpotifyHeadingFont() fontWithSize:28]);
}

static void removeEmbedded(UICollectionView *list) {
    SGTaurusSettingsPage *page = objc_getAssociatedObject(list, &kEmbedKey);
    if (!page) return;
    [page willMoveToParentViewController:nil];
    [page.tableView removeFromSuperview];
    [page removeFromParentViewController];
    SGSettingsMergeRemove(list);
    objc_setAssociatedObject(list, &kEmbedKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static UIViewController *settingsListIn(UIViewController *page, Class kind) {
    if ([page isKindOfClass:kind]) return page;
    for (UIViewController *child in page.childViewControllers) {
        UIViewController *found = settingsListIn(child, kind);
        if (found) return found;
    }
    return nil;
}

static BOOL isSettingsRoot(UIViewController *list) {
    for (UIViewController *page in list.navigationController.viewControllers) {
        UIViewController *found = settingsListIn(page, list.class);
        if (found) return found == list;
    }
    return YES;
}

// Spotify's settings and TaurusX's on one page: TaurusX's whole page goes under the root list, its TaurusX title
// the heading between them. Its pages push onto Spotify's own stack, as the list is its parent.
%hook _TtC21Settings_PlatformImpl26SettingsListViewController
- (void)viewDidLayoutSubviews {
    %orig;
    UIViewController *controller = (UIViewController *)self;
    BOOL root = isSettingsRoot(controller);
    for (UIView *sub in controller.view.subviews) {
        if (![sub isKindOfClass:UICollectionView.class]) continue;
        UICollectionView *list = (UICollectionView *)sub;
        if (!root) {
            removeEmbedded(list);
            continue;
        }
        if (objc_getAssociatedObject(list, &kEmbedKey)) continue;
        SGTaurusSettingsPage *page = (SGTaurusSettingsPage *)modSettingsPage();
        page.embedded = YES;
        page.spotifyStyle = YES;
        [controller addChildViewController:page];
        [list addSubview:page.tableView];
        [page didMoveToParentViewController:controller];
        objc_setAssociatedObject(list, &kEmbedKey, page, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        placeEmbedded(list, page);
    }
}
%end

// Spotify's "Settings & privacy" is just Settings: the page's title, the drawer's row and the header.
// Matched loosely: the drawer writes it in other cases and with non-breaking spaces, and some builds say "and".
static BOOL isSettingsAndPrivacy(NSString *text) {
    if (![text isKindOfClass:NSString.class] || text.length < 16 || text.length > 32) return NO;
    NSString *squeezed = [[text.lowercaseString componentsSeparatedByCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet]
                          componentsJoinedByString:@""];
    return [squeezed isEqualToString:@"settings&privacy"] || [squeezed isEqualToString:@"settingsandprivacy"];
}

static NSString *renamedSettings(NSString *text) {
    return isSettingsAndPrivacy(text) ? @"Settings" : text;
}

static NSAttributedString *renamedSettingsAttributed(NSAttributedString *text) {
    if (![text isKindOfClass:NSAttributedString.class] || !isSettingsAndPrivacy(text.string)) return text;
    return [[NSAttributedString alloc] initWithString:@"Settings" attributes:[text attributesAtIndex:0 effectiveRange:NULL]];
}

// Whatever drew the row's text: a label, a text view or a button.
static void renameSettingsIn(UIView *root) {
    SGForEachView(root, ^(UIView *view) {
        if ([view isKindOfClass:UILabel.class]) {
            UILabel *label = (UILabel *)view;
            if (isSettingsAndPrivacy(label.text)) label.attributedText = renamedSettingsAttributed(label.attributedText);
        } else if ([view isKindOfClass:UITextView.class]) {
            UITextView *textView = (UITextView *)view;
            if (isSettingsAndPrivacy(textView.text)) textView.attributedText = renamedSettingsAttributed(textView.attributedText);
        }
        if (isSettingsAndPrivacy(view.accessibilityLabel)) view.accessibilityLabel = @"Settings";
    });
}

%hook UINavigationItem
- (void)setTitle:(NSString *)title {
    %orig(renamedSettings(title));
}
%end

static UIColor *planBadgeColor(void) {
    return SGStarlight();
}

static __weak UIView *sg_drawerRoot;
static char kPlanBadgeLabelKey;

static NSString *sidebarBadgeText(void) {
    NSString *text = [NSUserDefaults.standardUserDefaults stringForKey:SGKeySidebarBadgeText];
    return text.length ? text : @"Vesper";
}

static BOOL isSidebarBadgeText(NSString *text) {
    return [text isEqualToString:@"Spotify Free"] || [text isEqualToString:@"Taurine"]
        || [text isEqualToString:@"Taurus"] || [text isEqualToString:@"Vesper"]   // style: Spotify's Settings from older builds
        || [text isEqualToString:sidebarBadgeText()];
}

static BOOL isDrawerBadgeLabel(UILabel *label) {
    for (UIView *view = label; view; view = view.superview) {
        if (view == sg_drawerRoot ||
            [NSStringFromClass(view.class) containsString:@"SideDrawerListCollectionView"]) return YES;
    }
    return NO;
}

static BOOL isPlanBadgeLabel(UILabel *label) {
    return objc_getAssociatedObject(label, &kPlanBadgeLabelKey) != nil || isSidebarBadgeText(label.text);
}

static void stylePlanBadgeLabel(UILabel *label) {
    UIColor *color = planBadgeColor();
    CGFloat red = 0, green = 0, blue = 0, alpha = 0;
    [color getRed:&red green:&green blue:&blue alpha:&alpha];
    NSString *text = sidebarBadgeText();
    if (![label.text isEqualToString:text]) label.text = text;
    label.textColor = (0.2126 * red + 0.7152 * green + 0.0722 * blue) > 0.55 ? UIColor.blackColor : UIColor.whiteColor;
    label.backgroundColor = color;
    label.layer.backgroundColor = color.CGColor;
    label.layer.cornerRadius = MIN(8, CGRectGetHeight(label.bounds) / 2);
    label.clipsToBounds = YES;
    objc_setAssociatedObject(label, &kPlanBadgeLabelKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    CGRect labelBounds = label.bounds;
    for (UIView *badge = label.superview; badge && badge != sg_drawerRoot; badge = badge.superview) {
        CGRect labelFrame = [label convertRect:labelBounds toView:badge];
        if (badge.bounds.size.width > CGRectGetWidth(labelFrame) + 80 ||
            badge.bounds.size.height > CGRectGetHeight(labelFrame) + 32) break;
        badge.backgroundColor = color;
        badge.layer.backgroundColor = color.CGColor;
        badge.layer.cornerRadius = MIN(8, CGRectGetHeight(badge.bounds) / 2);
        badge.layer.masksToBounds = YES;
    }
}

static void updatePlanBadge(UIView *root) {
    SGForEachView(root, ^(UIView *view) {
        if (![view isKindOfClass:UILabel.class]) return;
        UILabel *label = (UILabel *)view;
        if (!isPlanBadgeLabel(label)) return;
        stylePlanBadgeLabel(label);
    });
}

%hook UILabel
- (void)setText:(NSString *)text {
    text = renamedSettings(text);
    %orig(text);
    if (![text isKindOfClass:NSString.class]) return;
    if (![text isEqualToString:@"Spotify Free"] && ![text isEqualToString:@"Taurine"] &&
        ![text isEqualToString:@"Taurus"] && ![text isEqualToString:@"Vesper"]) return;   // style: Spotify's Settings from older builds
    if (!isDrawerBadgeLabel(self)) return;
    stylePlanBadgeLabel(self);
}

- (void)setAttributedText:(NSAttributedString *)text {
    %orig(renamedSettingsAttributed(text));
}
%end

%hook UIButton
- (void)setTitle:(NSString *)title forState:(UIControlState)state {
    %orig(renamedSettings(title), state);
}
%end

// Keep the drawer's plan badge current as Spotify rebuilds its view.
%hook _TtC23SideDrawer_ListPageImpl18ListViewController
- (void)viewDidLayoutSubviews {
    %orig;
    sg_drawerRoot = ((UIViewController *)self).view;
    updatePlanBadge(sg_drawerRoot);
    renameSettingsIn(sg_drawerRoot);
}
%end

// The lists lay out after their controllers and again whenever their content changes.
%hook UICollectionView
- (void)layoutSubviews {
    %orig;
    SGTaurusSettingsPage *embedded = objc_getAssociatedObject(self, &kEmbedKey);
    if (embedded) placeEmbedded(self, embedded);
    // Every collection view, on every scrolled frame: the class's answer is kept, so its name is built once.
    static CFMutableDictionaryRef seen;
    if (!seen) seen = CFDictionaryCreateMutable(NULL, 0, NULL, NULL);
    Class cls = object_getClass(self);
    const void *known = CFDictionaryGetValue(seen, (__bridge const void *)cls);
    if (!known) {
        known = [NSStringFromClass(cls) containsString:@"SideDrawerListCollectionView"] ? kCFBooleanTrue : kCFBooleanFalse;
        CFDictionarySetValue(seen, (__bridge const void *)cls, known);
    }
    BOOL drawerList = known == kCFBooleanTrue;
    if (drawerList) {
        updatePlanBadge(self);
        renameSettingsIn(self);
    }
}
%end

%ctor {
    %init;
    [NSNotificationCenter.defaultCenter addObserverForName:SGSidebarBadgeTextDidChangeNotification object:nil queue:NSOperationQueue.mainQueue
                                                usingBlock:^(NSNotification *note) {
        if (sg_drawerRoot) updatePlanBadge(sg_drawerRoot);
    }];
    SGRequireClasses(@[@"_TtC21Settings_PlatformImpl26SettingsListViewController", @"_TtC23SideDrawer_ListPageImpl18ListViewController"]);
    SGRegisterPages();
    // The restart bar's Restart: Spotify opened again by LiveContainer where it can, so it comes back by itself.
    SGSetRestartAction(^{
        if (!SGCanRelaunch() || !SGRelaunch()) SGRestartSpotify();
    });
    SGCheckSigningOnce();
    SGOfferTweakRepairOnce();
    SGOfferCloseLogOnce();
}
