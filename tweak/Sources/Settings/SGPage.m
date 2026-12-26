#import "SGPage.h"
#import "SGPageStyle.h"
#import "SGRestartBar.h"
#import "Core/SGCore.h"


static BOOL sg_pagesConform;
static const CGFloat kTitleRoom = 46, kTitleHeight = 40;

@implementation SGPage {
    UILabel *_bigTitle, *_smallTitle;
    BOOL _appeared, _smallShows;
}

// Inset grouped cards on Spotify's dark grey, a hairline between the rows of a card.
- (void)viewDidLoad {
    [super viewDidLoad];
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.tableView.backgroundColor = SGPageBackground();
    self.tableView.separatorColor = [UIColor colorWithWhite:1 alpha:0.07];
    self.tableView.sectionHeaderTopPadding = 0;
    [self addBigTitle];
}

- (UILabel *)bigTitle {
    return _bigTitle;
}

- (void)setTitle:(NSString *)title {
    [super setTitle:title];
    if (!self.isViewLoaded) return;
    if (!_bigTitle) [self addBigTitle];
    _bigTitle.text = title;
    if (!_smallTitle) return;
    CGPoint middle = _smallTitle.center;
    _smallTitle.text = title;
    [_smallTitle sizeToFit];
    _smallTitle.center = middle;
}

// The title sits in room of its own above the list's first point, as a pulled-down spinner does, so a page keeps its
// header view, its sections and its heights as they are.
- (void)addBigTitle {
    if (_bigTitle || self.hidesBigTitle || !self.title.length) return;
    _bigTitle = [UILabel new];
    _bigTitle.text = self.title;
    _bigTitle.font = SGDisplayFont(SGPageTitleSize);
    _bigTitle.textColor = UIColor.whiteColor;
    _bigTitle.adjustsFontSizeToFitWidth = YES;
    _bigTitle.minimumScaleFactor = 0.7;
    _bigTitle.accessibilityTraits = UIAccessibilityTraitHeader;
    _bigTitle.accessibilityIdentifier = @"vesper.page.title";
    [self.tableView addSubview:_bigTitle];
    UIEdgeInsets inset = self.tableView.contentInset;
    inset.top += kTitleRoom;
    self.tableView.contentInset = inset;
    if (self.navigationItem.titleView) return;
    _smallTitle = [UILabel new];
    _smallTitle.text = self.title;
    _smallTitle.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    _smallTitle.textColor = UIColor.whiteColor;
    [_smallTitle sizeToFit];
    _smallTitle.alpha = 0;
    _smallTitle.accessibilityElementsHidden = YES;
    // In a view of its own: the navigation bar sets its title view's alpha to 1 as a page is pushed, and the small
    // title showed with the big one (the tour of 26 December).
    UIView *holder = [[UIView alloc] initWithFrame:_smallTitle.bounds];
    _smallTitle.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin |
                                   UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    [holder addSubview:_smallTitle];
    self.navigationItem.titleView = holder;
}

// Laid out at every frame of a scroll, as the page's view is its list.
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    if (!_bigTitle) return;
    UITableView *table = self.tableView;
    CGFloat side = (table.style == UITableViewStyleInsetGrouped ? table.layoutMargins.left : 16) + 4;
    CGRect frame = CGRectMake(side, -kTitleRoom, table.bounds.size.width - 2 * side, kTitleHeight);
    if (!CGRectEqualToRect(_bigTitle.frame, frame)) _bigTitle.frame = frame;
    CGFloat top = -table.adjustedContentInset.top;
    // Until it shows, the list starts at its title (its room was added once the list had its place).
    if (!_appeared && table.contentOffset.y > top && table.contentOffset.y <= top + kTitleRoom + 1) table.contentOffset = CGPointMake(0, top);
    BOOL small = table.contentOffset.y - top >= kTitleHeight - 6;
    if (small == _smallShows) return;
    _smallShows = small;
    [UIView animateWithDuration:0.18 animations:^{ self->_smallTitle.alpha = small ? 1 : 0; }];
}

// The restart bar follows the pages: it shows over the one in front while changes wait for a restart.
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    _appeared = YES;
    SGRestartBarPageAppeared(self);
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    SGRestartBarPageDisappeared(self);
}

// The gaps of a page that says nothing else: small over the first card, the same between the rest, none under them. The
// two view methods have to be there: without them a table takes no notice of a height and leaves a gap of its own,
// which made the pages built by hand looser than the rest (the page tour of 26 December).
- (UIView *)tableView:(UITableView *)table viewForHeaderInSection:(NSInteger)section {
    return nil;
}

- (UIView *)tableView:(UITableView *)table viewForFooterInSection:(NSInteger)section {
    return nil;
}

- (CGFloat)tableView:(UITableView *)table heightForHeaderInSection:(NSInteger)section {
    if (table.style == UITableViewStylePlain) return CGFLOAT_MIN;
    return section ? SGSectionGap : SGFirstSectionGap;
}

- (CGFloat)tableView:(UITableView *)table heightForFooterInSection:(NSInteger)section {
    return CGFLOAT_MIN;
}

- (NSString *)spt_pageIdentifier {
    return @"spotifyglass";
}

- (NSURL *)spt_pageURI {
    return [NSURL URLWithString:@"spotify:internal:spotifyglass"];
}

@end

void SGRegisterPages(void) {
    // Swift's own name for the protocol, which is what the runtime registers it under.
    Protocol *page = objc_getProtocol("_TtP19Tome_PageAttributes17SPTPageController_") ?: objc_getProtocol("SPTPageController");
    sg_pagesConform = page && class_addProtocol(SGPage.class, page);
    if (!sg_pagesConform) SGLog(@"SPTPageController not found, the mod's pages are presented instead of pushed");
}

void SGShowPage(UIViewController *owner, UIViewController *page) {
    if (owner.navigationController && sg_pagesConform) [owner.navigationController pushViewController:page animated:YES];
    else [owner presentViewController:[[UINavigationController alloc] initWithRootViewController:page] animated:YES completion:nil];
}
