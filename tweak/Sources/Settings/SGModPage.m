#import <CoreText/SFNTLayoutTypes.h>
#import <QuartzCore/QuartzCore.h>
#import "SGModPage.h"
#import "SGPageStyle.h"
#import "Core/SGCore.h"
#import <objc/runtime.h>

// The restart bar (SGRestartBar.h) says when a change waits for a restart, so a page no longer does.
NSString *const SGRestartNote = nil;

@implementation SGModRow
@end

// The row under a switch with a preview, in the same card: one per switch, kept on it so the page's lists compare
// equal from one look to the next.
@interface SGModPreviewRow : SGModRow
@property (nonatomic, weak) SGModRow *owner;
@end

@implementation SGModPreviewRow
@end

static char kPreviewRowKey;

static SGModPreviewRow *previewRowOf(SGModRow *row) {
    SGModPreviewRow *preview = objc_getAssociatedObject(row, &kPreviewRowKey);
    if (!preview) {
        preview = [SGModPreviewRow new];
        preview.owner = row;
        objc_setAssociatedObject(row, &kPreviewRowKey, preview, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return preview;
}

static BOOL previewShowsOn(SGModRow *row) {
    BOOL stored = row.flag ? (SGFlagOverride(row.key) && [SGFlagOverride(row.key) boolValue] != row.forceOff) : SGFlag(row.key, row.defaultOn);
    return stored != row.inverted;
}

@implementation SGModSection
@end

SGModRow *SGSwitchRow(NSString *title, NSString *subtitle, NSString *key) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.subtitle = subtitle;
    row.key = key;
    row.defaultOn = YES;
    return row;
}

SGModRow *SGHideRow(NSString *title, NSString *subtitle, NSString *key) {
    SGModRow *row = SGSwitchRow(title, subtitle, key);
    row.defaultOn = NO;
    return row;
}

SGModRow *SGShown(SGModRow *row) {
    row.inverted = YES;
    return row;
}

SGModRow *SGShowRow(NSString *title, NSString *subtitle, NSString *key) {
    return SGShown(SGHideRow(title, subtitle, key));
}

// A switch for something the mod adds rather than takes away: off until it is asked for.
SGModRow *SGOptionRow(NSString *title, NSString *subtitle, NSString *key) {
    SGModRow *row = SGSwitchRow(title, subtitle, key);
    row.defaultOn = NO;
    return row;
}

SGModRow *SGUnstableRow(NSString *title, NSString *subtitle, NSString *key, NSString *warning) {
    SGModRow *row = SGSwitchRow(title, subtitle, key);
    row.warning = warning;
    return row;
}

SGModRow *SGFlagRow(NSString *title, NSString *key) {
    SGModRow *row = SGHideRow(title, nil, key);
    row.flag = YES;
    return row;
}

// A flag Spotify ships on: the switch forces it off.
SGModRow *SGKillRow(NSString *title, NSString *key) {
    SGModRow *row = SGFlagRow(title, key);
    row.forceOff = YES;
    return row;
}

SGModRow *SGStatRow(NSString *title, NSString *(^value)(void)) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.value = value;
    return row;
}

SGModRow *SGActionRow(NSString *title, NSString *subtitle, void (^action)(void)) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.subtitle = subtitle;
    row.action = action;
    return row;
}

SGModRow *SGWarningRow(NSString *title, NSString *subtitle, void (^action)(void)) {
    SGModRow *row = SGActionRow(title, subtitle, action);
    row.color = SGRed();
    row.symbol = @"exclamationmark.triangle.fill";
    return row;
}

// No subtitle: a list of pages reads as a list, not as a wall of explanations.
SGModRow *SGPageRow(NSString *title, UIViewController *(^page)(void)) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.page = page;
    return row;
}

@interface SGChoicePage : SGPage
- (instancetype)initWithTitle:(NSString *)title key:(NSString *)key choices:(NSArray<NSString *> *)choices notes:(NSArray<NSString *> *)notes
                       footer:(NSString *)footer fallback:(NSInteger)fallback chosen:(void (^)(NSInteger index))chosen;
@end

@implementation SGChoicePage {
    NSString *_key;
    NSArray<NSString *> *_choices, *_notes;
    NSInteger _fallback;
    void (^_chosen)(NSInteger index);
    UIView *_footer;
}

- (instancetype)initWithTitle:(NSString *)title key:(NSString *)key choices:(NSArray<NSString *> *)choices notes:(NSArray<NSString *> *)notes
                       footer:(NSString *)footer fallback:(NSInteger)fallback chosen:(void (^)(NSInteger index))chosen {
    if (!(self = [super initWithStyle:UITableViewStyleInsetGrouped])) return nil;
    self.title = title;
    _key = key;
    _choices = choices;
    _notes = notes;
    _fallback = fallback;
    _chosen = chosen;
    _footer = footer ? SGNote(footer) : nil;
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.tableView.tableFooterView = _footer;
}

- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    if (_footer) SGFitNote(self.tableView, _footer, 16, 24);
}


- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    SGInsetForBars(self.tableView);
}

- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)_choices.count;
}

- (CGFloat)tableView:(UITableView *)table heightForHeaderInSection:(NSInteger)section {
    return CGFLOAT_MIN;
}

- (CGFloat)tableView:(UITableView *)table heightForFooterInSection:(NSInteger)section {
    return CGFLOAT_MIN;
}

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    UITableViewCell *cell = SGDequeueCell(table, @"choice");
    NSUInteger index = (NSUInteger)path.row;
    SGFillCell(cell, _choices[index], index < _notes.count ? _notes[index] : nil, nil, nil);
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    if (path.row == SGInt(_key, _fallback)) {
        UIImageView *tick = SGSymbolView(@"checkmark", 13, UIImageSymbolWeightSemibold, 16);
        tick.tintColor = SGStarlight();
        cell.accessoryView = tick;
    }
    return cell;
}

- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    [table deselectRowAtIndexPath:path animated:NO];
    SGSetInt(_key, path.row);
    if (_chosen) _chosen(path.row);
    [table reloadData];
    [self.navigationController popViewControllerAnimated:YES];
}

@end

SGModRow *SGChoiceRow(NSString *title, NSString *subtitle, NSString *key, NSArray<NSString *> *choices, NSInteger fallback) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.subtitle = subtitle;
    row.value = ^NSString *{
        NSInteger index = SGInt(key, fallback);
        return index >= 0 && index < (NSInteger)choices.count ? choices[(NSUInteger)index] : choices.firstObject;
    };
    __weak SGModRow *weakRow = row;
    row.page = ^UIViewController *{
        return [[SGChoicePage alloc] initWithTitle:title key:key choices:choices notes:weakRow.choiceNotes footer:weakRow.choiceFooter fallback:fallback chosen:weakRow.chosen];
    };
    return row;
}

SGModRow *SGMenuRow(NSString *title, NSArray<NSString *> *choices, NSString *(^value)(void), void (^chosen)(NSInteger index)) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.value = value;
    row.action = ^{
        NSString *shown = value ? value() : nil;
        UIAlertController *menu = [UIAlertController alertControllerWithTitle:title message:nil preferredStyle:UIAlertControllerStyleActionSheet];
        [choices enumerateObjectsUsingBlock:^(NSString *name, NSUInteger index, BOOL *stop) {
            NSString *label = [name isEqualToString:shown] ? [@"✓  " stringByAppendingString:name] : name;
            [menu addAction:[UIAlertAction actionWithTitle:label style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
                if (chosen) chosen((NSInteger)index);
            }]];
        }];
        [menu addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
        UIViewController *host = SGTopController();
        UIPopoverPresentationController *popover = menu.popoverPresentationController;
        if (popover) {
            popover.sourceView = host.view;
            popover.sourceRect = (CGRect){CGPointMake(CGRectGetMidX(host.view.bounds), CGRectGetMidY(host.view.bounds)), CGSizeZero};
        }
        [host presentViewController:menu animated:YES completion:nil];
    };
    return row;
}

SGModRow *SGSliderRow(NSString *title, NSString *subtitle, double minimum, double maximum, double step,
                      double (^get)(void), void (^set)(double value), NSString *(^format)(double value)) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.subtitle = subtitle;
    row.minimum = minimum;
    row.maximum = maximum;
    row.step = step;
    row.number = get;
    row.setNumber = set;
    row.format = format;
    return row;
}

SGModRow *SGLinkRow(NSString *title, NSString *subtitle, NSString *url) {
    return SGActionRow(title, subtitle, ^{ SGOpenURL(url); });
}

SGModRow *SGStatActionRow(NSString *title, NSString *subtitle, NSString *(^value)(void), void (^action)(void)) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.subtitle = subtitle;
    row.value = value;
    row.action = action;
    return row;
}

SGModSection *SGSection(NSString *title, NSArray<SGModRow *> *rows) {
    SGModSection *s = [SGModSection new];
    s.title = title;
    s.rows = rows;
    return s;
}

SGModSection *SGNotedSection(NSString *title, NSArray<SGModRow *> *rows, NSString *footer) {
    SGModSection *s = SGSection(title, rows);
    s.footer = footer;
    return s;
}

SGModRow *SGWithSymbol(SGModRow *row, NSString *symbol) {
    row.symbol = symbol;
    return row;
}

static UIFont *tabular(UIFont *font);

// A row's chevron; Spotify's is larger and in its grey.
static UIImageView *chevronView(BOOL spotify) {
    UIImageView *chevron = spotify ? SGSymbolView(@"chevron.right", 15, UIImageSymbolWeightSemibold, 20)
                                   : SGSymbolView(@"chevron.right", 13, UIImageSymbolWeightSemibold, 16);
    chevron.tintColor = spotify ? SGSpotifyGrey() : SGChevronColor();
    return chevron;
}

static UIView *valueAndChevron(NSString *text, BOOL spotify) {
    UILabel *label = [UILabel new];
    // Values change in place (a count, a time): figures that keep still.
    label.font = tabular(spotify ? SGSpotifySubtitleFont() : SGTitleFont());
    label.textColor = spotify ? SGSpotifyGrey() : SGGrey();
    label.text = text;
    [label sizeToFit];
    UIImageView *chevron = chevronView(spotify);
    CGFloat height = MAX(label.bounds.size.height, chevron.bounds.size.height);
    UIView *box = [[UIView alloc] initWithFrame:CGRectMake(0, 0, label.bounds.size.width + 6 + chevron.bounds.size.width, height)];
    label.center = CGPointMake(label.bounds.size.width / 2, height / 2);
    chevron.center = CGPointMake(box.bounds.size.width - chevron.bounds.size.width / 2, height / 2);
    [box addSubview:label];
    [box addSubview:chevron];
    return box;
}

static BOOL flagRowOn(SGModRow *row) {
    id value = SGFlagOverride(row.key);
    return value && [value boolValue] != row.forceOff;
}

static BOOL flagRowLocked(SGModRow *row) {
    return row.flag && SGLockedFlagValue(row.key, NULL) != nil;
}

static BOOL lockedRowOn(SGModRow *row) {
    id value = SGLockedFlagValue(row.key, NULL);
    return value ? [value boolValue] != row.forceOff : YES;
}

#pragma mark - the slider row

// On the row's step, counted from its minimum, without the float noise of getting there.
static double snapped(SGModRow *row, double value) {
    if (row.step > 0) value = row.minimum + round(round((value - row.minimum) / row.step) * row.step * 1e6) / 1e6;
    return MAX(row.minimum, MIN(row.maximum, value));
}

// Figures that do not shift sideways as they change, in whatever face the titles are in.
static UIFont *tabular(UIFont *font) {
    UIFontDescriptor *descriptor = [font.fontDescriptor fontDescriptorByAddingAttributes:@{
        UIFontDescriptorFeatureSettingsAttribute: @[@{UIFontFeatureTypeIdentifierKey: @(kNumberSpacingType),
                                                     UIFontFeatureSelectorIdentifierKey: @(kMonospacedNumbersSelector)}],
    }];
    return [UIFont fontWithDescriptor:descriptor size:font.pointSize];
}

// A step at a time for VoiceOver, or a twentieth of the range where the steps are too fine to swipe through.
@interface SGModSlider : UISlider
@property (nonatomic) float spokenStep;
@end

@implementation SGModSlider

- (void)accessibilityIncrement {
    self.value += self.spokenStep;
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}

- (void)accessibilityDecrement {
    self.value -= self.spokenStep;
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}

@end

@interface SGModSliderCell : UITableViewCell
+ (CGFloat)heightFor:(SGModRow *)row width:(CGFloat)width;
- (void)showRow:(SGModRow *)row;
@end

@implementation SGModSliderCell {
    SGModRow *_row;
    UILabel *_title, *_subtitle, *_value;
    SGModSlider *_slider;
    double _shown;
    BOOL _detents;   // few enough steps that the thumb jumps between them as it is dragged
}

static const CGFloat kSliderTop = 12, kSliderLine = 20, kSliderGap = 6, kSliderHeight = 28, kSliderBottom = 10;

// The line under a slider's name wraps, as every other row's does (it was cut off with "…").
static CGFloat sliderSubtitleHeight(NSString *text, CGFloat width) {
    if (!text.length) return 0;
    return 2 + ceil([text boundingRectWithSize:CGSizeMake(MAX(width, 100), CGFLOAT_MAX) options:NSStringDrawingUsesLineFragmentOrigin
                                attributes:@{NSFontAttributeName: SGSubtitleFont()} context:nil].size.height);
}

+ (CGFloat)heightFor:(SGModRow *)row width:(CGFloat)width {
    return kSliderTop + kSliderLine + sliderSubtitleHeight(row.subtitle, width - 32) + kSliderGap + kSliderHeight + kSliderBottom;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)identifier {
    if (!(self = [super initWithStyle:style reuseIdentifier:identifier])) return nil;
    self.selectionStyle = UITableViewCellSelectionStyleNone;
    _title = [UILabel new];
    _title.textColor = UIColor.whiteColor;
    _title.isAccessibilityElement = NO;
    _subtitle = [UILabel new];
    _subtitle.textColor = SGGrey();
    _subtitle.isAccessibilityElement = NO;
    _subtitle.numberOfLines = 0;
    _value = [UILabel new];
    _value.textColor = SGGrey();
    _value.textAlignment = NSTextAlignmentRight;
    _value.isAccessibilityElement = NO;
    _slider = [SGModSlider new];
    _slider.maximumTrackTintColor = [UIColor colorWithWhite:1 alpha:0.16];
    [_slider addTarget:self action:@selector(moved) forControlEvents:UIControlEventValueChanged];
    [_slider addTarget:self action:@selector(released) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    for (UIView *view in @[_title, _subtitle, _value, _slider]) [self.contentView addSubview:view];
    return self;
}

- (void)showRow:(SGModRow *)row {
    _row = row;
    NSInteger count = row.step > 0 ? (NSInteger)lround((row.maximum - row.minimum) / row.step) : 0;
    _detents = count > 0 && count <= 24;
    _title.font = SGTitleFont();
    _subtitle.font = SGSubtitleFont();
    _value.font = tabular(SGTitleFont());
    _title.text = row.title;
    _subtitle.text = row.subtitle;
    _subtitle.hidden = !row.subtitle;
    _slider.minimumTrackTintColor = SGStarlight();
    _slider.minimumValue = (float)row.minimum;
    _slider.maximumValue = (float)row.maximum;
    _slider.spokenStep = (float)(count > 0 && count <= 40 ? row.step : snapped(row, row.minimum + (row.maximum - row.minimum) / 20) - row.minimum);
    _shown = snapped(row, row.number());
    _slider.value = (float)_shown;
    _slider.accessibilityLabel = row.title;
    _slider.accessibilityHint = row.subtitle;
    [self showValue];
}

- (void)showValue {
    _value.text = _row.format ? _row.format(_shown) : [NSString stringWithFormat:@"%g", _shown];
    _slider.accessibilityValue = _value.text;
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.contentView.bounds.size.width, side = 16, y = kSliderTop;
    [_value sizeToFit];
    CGFloat valueWidth = MAX(_value.bounds.size.width, 44);
    _value.frame = CGRectMake(width - side - valueWidth, y, valueWidth, kSliderLine);
    _title.frame = CGRectMake(side, y, CGRectGetMinX(_value.frame) - side - 8, kSliderLine);
    y += kSliderLine;
    if (_row.subtitle) {
        CGFloat height = sliderSubtitleHeight(_row.subtitle, width - 2 * side);
        _subtitle.frame = CGRectMake(side, y + 2, width - 2 * side, height - 2);
        y += height;
    }
    _slider.frame = CGRectMake(side, y + kSliderGap, width - 2 * side, kSliderHeight);
}

- (void)moved {
    double value = snapped(_row, _slider.value);
    if (_detents) _slider.value = (float)value;
    if (value == _shown) return;
    _shown = value;
    if (_row.setNumber) _row.setNumber(value);
    [self showValue];
}

- (void)released {
    [_slider setValue:(float)_shown animated:YES];
}

@end

#pragma mark - the progress bar

static const NSInteger kProgressTag = 0x5347;
static const NSInteger kPreviewTag = 0x5350;

static void showProgress(UITableViewCell *cell, SGModRow *row, BOOL animated) {
    UIProgressView *bar = (UIProgressView *)[cell viewWithTag:kProgressTag];
    double progress = row.progress ? row.progress() : -1;
    if (progress < 0) {
        [bar removeFromSuperview];
        return;
    }
    if (!bar) {
        bar = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
        bar.tag = kProgressTag;
        bar.progressTintColor = SGStarlight();
        bar.trackTintColor = [UIColor colorWithWhite:1 alpha:0.12];
        bar.userInteractionEnabled = NO;
        bar.isAccessibilityElement = NO;   // the row's value says the same
        bar.translatesAutoresizingMaskIntoConstraints = NO;
        [cell addSubview:bar];
        [NSLayoutConstraint activateConstraints:@[
            [bar.leadingAnchor constraintEqualToAnchor:cell.leadingAnchor constant:16],
            [bar.trailingAnchor constraintEqualToAnchor:cell.trailingAnchor constant:-16],
            [bar.bottomAnchor constraintEqualToAnchor:cell.bottomAnchor constant:-5],
        ]];
        animated = NO;
    }
    [bar setProgress:(float)MIN(1, progress) animated:animated];
}

#pragma mark - the page

@implementation SGModPage {
    NSArray<SGModSection *> *_sections;
    NSArray<NSArray<SGModRow *> *> *_shown;   // each section's rows that show now (SGModRow.visible)
    UIView *_intro;
    UIView *_footer;
    NSTimer *_ticker;
    BOOL _live;
    NSSet<NSNotificationName> *_refreshOn;
    // How long the page takes to open, for the log: from viewWillAppear to the end of its first layout, and the
    // part of it spent making rows.
    CFTimeInterval _openedAt;
    double _rowSeconds;
    NSUInteger _rowsMade;
}

- (instancetype)initWithTitle:(NSString *)title intro:(NSString *)intro sections:(NSArray<SGModSection *> *)sections footer:(NSString *)footer {
    if (!(self = [super initWithStyle:UITableViewStyleInsetGrouped])) return nil;
    self.title = title;
    _sections = sections;
    _shown = [self rowsToShow];
    _intro = intro ? SGNote(intro) : nil;
    _footer = footer ? SGNote(footer) : nil;
    NSMutableSet<NSNotificationName> *refreshOn = [NSMutableSet set];
    for (SGModSection *s in sections) for (SGModRow *row in s.rows) {
        _live |= row.value && !row.page;
        if (row.refreshOn) [refreshOn addObject:row.refreshOn];
    }
    _refreshOn = refreshOn;
    return self;
}

- (NSArray<SGModSection *> *)sections {
    return _sections;
}

- (void)setSections:(NSArray<SGModSection *> *)sections {
    _sections = [sections copy] ?: @[];
    _shown = [self rowsToShow];
    if (self.isViewLoaded) [self.tableView reloadData];
}

// A row for a setting that is Vesper's choice now: never shown.
static BOOL SGModRowFixed(SGModRow *row) {
    return SGLookFixed(row.fixedBy) || SGLookFixed(row.key);
}

// A section none of whose rows shows now: its title and note go with them.
- (BOOL)emptyAt:(NSInteger)section {
    return _sections[(NSUInteger)section].rows.count > 0 && _shown[(NSUInteger)section].count == 0;
}

SGModRow *SGFixedBy(SGModRow *row, NSString *key) {
    row.fixedBy = key;
    return row;
}

- (NSArray<NSArray<SGModRow *> *> *)rowsToShow {
    NSMutableArray<NSArray<SGModRow *> *> *shown = [NSMutableArray arrayWithCapacity:_sections.count];
    for (SGModSection *s in _sections) {
        NSMutableArray<SGModRow *> *rows = [NSMutableArray arrayWithCapacity:s.rows.count];
        for (SGModRow *row in s.rows) {
            if (SGModRowFixed(row) || (row.visible && !row.visible())) continue;
            [rows addObject:row];
            if (row.preview && row.key) [rows addObject:previewRowOf(row)];
        }
        [shown addObject:rows];
    }
    return shown;
}

- (BOOL)showRowsThen:(void (^)(void))done {
    NSArray<NSArray<SGModRow *> *> *next = [self rowsToShow];
    if ([next isEqualToArray:_shown]) return NO;
    // A section emptied or filled takes its title and note along, which only a fresh reading of the list does.
    for (NSUInteger i = 0; i < next.count && i < _shown.count; i++) {
        if ((next[i].count == 0) == (_shown[i].count == 0)) continue;
        _shown = next;
        [self.tableView reloadData];
        if (done) done();
        return YES;
    }
    NSMutableArray<NSIndexPath *> *gone = [NSMutableArray array], *coming = [NSMutableArray array];
    [_sections enumerateObjectsUsingBlock:^(SGModSection *s, NSUInteger section, BOOL *stop) {
        NSArray<SGModRow *> *before = self->_shown[section], *after = next[section];
        [before enumerateObjectsUsingBlock:^(SGModRow *row, NSUInteger i, BOOL *stop) {
            if (![after containsObject:row]) [gone addObject:[NSIndexPath indexPathForRow:(NSInteger)i inSection:(NSInteger)section]];
        }];
        [after enumerateObjectsUsingBlock:^(SGModRow *row, NSUInteger i, BOOL *stop) {
            if (![before containsObject:row]) [coming addObject:[NSIndexPath indexPathForRow:(NSInteger)i inSection:(NSInteger)section]];
        }];
    }];
    UITableView *table = self.tableView;
    [table performBatchUpdates:^{
        self->_shown = next;
        [table deleteRowsAtIndexPaths:gone withRowAnimation:UITableViewRowAnimationFade];
        [table insertRowsAtIndexPaths:coming withRowAnimation:UITableViewRowAnimationFade];
    } completion:^(BOOL finished) {
        if (coming.count) {
            CGRect rows = CGRectNull;
            for (NSIndexPath *path in coming) rows = CGRectUnion(rows, [table rectForRowAtIndexPath:path]);
            CGFloat room = table.bounds.size.height - table.adjustedContentInset.top - table.adjustedContentInset.bottom;
            rows.size.height = MIN(rows.size.height, room);
            [table scrollRectToVisible:rows animated:YES];
        }
        if (done) done();
    }];
    return YES;
}

- (NSIndexPath *)pathOf:(UIView *)control {
    UIView *view = control;
    while (view && ![view isKindOfClass:UITableViewCell.class]) view = view.superview;
    return view ? [self.tableView indexPathForCell:(UITableViewCell *)view] : nil;
}

// Drawn as Spotify's settings, the table is a plain-width grouped one: an inset grouped table's cards cannot be
// taken off its rows.
- (void)loadView {
    if (!self.spotifyStyle) {
        [super loadView];
        return;
    }
    UITableView *table = [[UITableView alloc] initWithFrame:UIScreen.mainScreen.bounds style:UITableViewStyleGrouped];
    table.dataSource = self;
    table.delegate = self;
    self.tableView = table;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.tableView.tableHeaderView = self.headerView ?: _intro;
    self.tableView.tableFooterView = self.footerView ?: _footer;
    if (self.spotifyStyle) self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
}

- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    if (_intro && !self.headerView) SGFitNote(self.tableView, _intro, 24, 0);
    if (_footer && !self.footerView) SGFitNote(self.tableView, _footer, 16, 24);
}

- (void)setFooterView:(UIView *)footerView {
    if (_footerView == footerView) return;
    _footerView = footerView;
    if (self.isViewLoaded) self.tableView.tableFooterView = footerView ?: _footer;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    SGInsetForBars(self.tableView);
    if (_openedAt > 0) {
        SGLog(@"settings: %@ opened in %.0f ms, %lu rows made in %.0f ms", self.title ?: NSStringFromClass(self.class),
              (CACurrentMediaTime() - _openedAt) * 1000, (unsigned long)_rowsMade, _rowSeconds * 1000);
        _openedAt = 0;
    }
}

- (void)viewWillAppear:(BOOL)animated {
    _openedAt = CACurrentMediaTime();
    _rowSeconds = 0;
    _rowsMade = 0;
    [super viewWillAppear:animated];
    _shown = [self rowsToShow];
    [self.tableView reloadData];
    for (NSNotificationName name in _refreshOn) {
        [NSNotificationCenter.defaultCenter removeObserver:self name:name object:nil];
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(readValues) name:name object:nil];
    }
    if (!_live) return;
    [_ticker invalidate];
    _ticker = [NSTimer scheduledTimerWithTimeInterval:1 target:self selector:@selector(readValues) userInfo:nil repeats:YES];
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    [_ticker invalidate];
    _ticker = nil;
    for (NSNotificationName name in _refreshOn) [NSNotificationCenter.defaultCenter removeObserver:self name:name object:nil];
}

// Rows that come and go on their own (a download finishing brings its Remove row) follow here too.
- (void)readValues {
    [self showRowsThen:nil];
    for (UITableViewCell *cell in self.tableView.visibleCells) {
        NSIndexPath *path = [self.tableView indexPathForCell:cell];
        if (!path) continue;   // on its way out
        SGModRow *row = [self rowAt:path];
        if (row.progress) showProgress(cell, row, YES);
        UILabel *label = (UILabel *)cell.accessoryView;
        if (!row.value || row.page || ![label isKindOfClass:UILabel.class]) continue;
        label.text = row.value();
        [label sizeToFit];
        [cell setNeedsLayout];
    }
}

- (void)refreshVisibility {
    _shown = [self rowsToShow];
    [self.tableView reloadData];
}

- (SGModRow *)rowAt:(NSIndexPath *)path {
    return _shown[(NSUInteger)path.section][(NSUInteger)path.row];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)table {
    return (NSInteger)_sections.count;
}

- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)_shown[(NSUInteger)section].count;
}

// A slider row is laid out by hand; every other row sizes itself.
- (CGFloat)tableView:(UITableView *)table heightForRowAtIndexPath:(NSIndexPath *)path {
    SGModRow *row = [self rowAt:path];
    if ([row isKindOfClass:SGModPreviewRow.class]) return SGPreviewPair.height;
    CGFloat sides = table.style == UITableViewStyleInsetGrouped ? table.layoutMargins.left + table.layoutMargins.right : 0;
    return row.number ? [SGModSliderCell heightFor:row width:table.bounds.size.width - sides] : UITableViewAutomaticDimension;
}

- (UIView *)tableView:(UITableView *)table viewForHeaderInSection:(NSInteger)section {
    NSString *title = _sections[(NSUInteger)section].title;
    if (!title || [self emptyAt:section]) return nil;
    return self.spotifyStyle ? SGSpotifySectionHeader(table, title) : SGSectionHeader(table, title);
}

- (CGFloat)tableView:(UITableView *)table heightForHeaderInSection:(NSInteger)section {
    if ([self emptyAt:section]) return CGFLOAT_MIN;
    if (!_sections[(NSUInteger)section].title) {
        // The first card on the page sits close under the title or the search field.
        for (NSInteger before = 0; before < section; before++) if (![self emptyAt:before]) return SGSectionGap;
        return self.spotifyStyle ? SGSectionGap : SGFirstSectionGap;
    }
    return self.spotifyStyle ? SGSpotifySectionHeaderHeight : SGSectionHeaderHeight;
}

- (UIView *)tableView:(UITableView *)table viewForFooterInSection:(NSInteger)section {
    NSString *footer = _sections[(NSUInteger)section].footer;
    return footer && ![self emptyAt:section] ? SGSectionFooter(table, footer) : nil;
}

- (CGFloat)tableView:(UITableView *)table heightForFooterInSection:(NSInteger)section {
    NSString *footer = _sections[(NSUInteger)section].footer;
    return footer && ![self emptyAt:section] ? SGSectionFooterHeight(table, footer) : CGFLOAT_MIN;
}

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    CFTimeInterval start = CACurrentMediaTime();
    UITableViewCell *cell = [self cellFor:path in:table];
    _rowSeconds += CACurrentMediaTime() - start;
    _rowsMade++;
    return cell;
}

- (UITableViewCell *)cellFor:(NSIndexPath *)path in:(UITableView *)table {
    SGModRow *row = [self rowAt:path];
    if ([row isKindOfClass:SGModPreviewRow.class]) return [self previewCellFor:(SGModPreviewRow *)row in:table];
    // A row waiting on a switch that is off is dimmed and cannot be used until it is on.
    BOOL waiting = row.waitsOn && !SGFlag(row.waitsOn, NO);
    if (row.number) {
        SGModSliderCell *cell = [table dequeueReusableCellWithIdentifier:@"slider"] ?: [[SGModSliderCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"slider"];
        cell.backgroundColor = self.spotifyStyle ? UIColor.clearColor : SGCardBackground();
        [cell showRow:row];
        cell.userInteractionEnabled = !waiting;
        cell.alpha = waiting ? 0.4 : 1.0;
        return cell;
    }
    UITableViewCell *cell = SGDequeueCell(table, @"row");
    SGFillCell(cell, row.title, row.subtitle, row.color, row.symbol);
    UIListContentConfiguration *content = (UIListContentConfiguration *)cell.contentConfiguration;
    if (row.color) content.secondaryTextProperties.color = row.color;
    BOOL tile = row.symbol && !row.color;
    if (row.image) {
        content.image = [row.image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        content.imageProperties.tintColor = row.color ?: SGIconColor();
        content.imageProperties.reservedLayoutSize = CGSizeMake(24, 24);
        content.imageToTextPadding = 14;
    } else if (tile && self.spotifyStyle) {
        content.image = SGSpotifyIcon(row.symbol);
        content.imageProperties.tintColor = UIColor.whiteColor;
    } else if (tile) {
        content.image = SGTileImage(row.symbol);
    }
    if (self.spotifyStyle && row.image && !row.color) content.imageProperties.tintColor = UIColor.whiteColor;
    cell.contentConfiguration = content;
    if (self.spotifyStyle) SGSpotifyStyleCell(cell);
    BOOL leading = row.symbol || row.image;
    // A switch with its preview under it: no line between the two, they are one setting.
    cell.separatorInset = UIEdgeInsetsMake(0, row.preview && row.key ? table.bounds.size.width : leading ? 54 : 16, 0, 0);
    showProgress(cell, row, NO);

    if (row.key) {
        BOOL locked = flagRowLocked(row);
        // A lock that beats an override shows over one; the others give way to it.
        BOOL beats = NO;
        if (locked) SGLockedFlagValue(row.key, &beats);
        BOOL showsLock = locked && (beats || !SGFlagOverride(row.key));
        BOOL on = row.flag ? (showsLock ? lockedRowOn(row) : flagRowOn(row)) : SGFlag(row.key, row.defaultOn);
        if (row.inverted) on = !on;
        UISwitch *toggle = [UISwitch new];
        toggle.onTintColor = SGStarlight();
        toggle.on = on;
        toggle.enabled = !locked;
        // A disabled switch would swallow the tap; letting it through is what gets the row asked.
        toggle.userInteractionEnabled = !locked;
        [toggle addTarget:self action:@selector(toggled:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = row.info ? [self infoButtonBeside:toggle] : toggle;
        cell.selectionStyle = locked ? UITableViewCellSelectionStyleDefault : UITableViewCellSelectionStyleNone;
    } else if (row.page) {
        UIView *chevron = row.value ? valueAndChevron(row.value(), self.spotifyStyle) : chevronView(self.spotifyStyle);
        chevron.tintColor = self.spotifyStyle ? SGSpotifyGrey() : SGChevronColor();
        cell.accessoryView = chevron;
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    } else if (row.value) {
        UILabel *label = [UILabel new];
        label.font = tabular(self.spotifyStyle ? SGSpotifySubtitleFont() : SGTitleFont());
        label.textColor = self.spotifyStyle ? SGSpotifyGrey() : SGGrey();
        label.text = row.value();
        [label sizeToFit];
        cell.accessoryView = label;
        cell.selectionStyle = row.action ? UITableViewCellSelectionStyleDefault : UITableViewCellSelectionStyleNone;
    } else if (row.action) {
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    }
    // Reset every time: cells are reused, and a row that was waiting must not stay disabled after
    // its switch comes on.
    cell.userInteractionEnabled = !waiting;
    cell.alpha = waiting ? 0.4 : 1.0;
    if (waiting) cell.selectionStyle = UITableViewCellSelectionStyleNone;
    return cell;
}

- (UITableViewCell *)previewCellFor:(SGModPreviewRow *)preview in:(UITableView *)table {
    UITableViewCell *cell = [table dequeueReusableCellWithIdentifier:@"preview"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"preview"];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        SGPreviewPair *pair = [[SGPreviewPair alloc] initWithFrame:cell.contentView.bounds];
        pair.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        pair.tag = kPreviewTag;
        [cell.contentView addSubview:pair];
    }
    cell.backgroundColor = self.spotifyStyle ? UIColor.clearColor : SGCardBackground();
    SGPreviewPair *pair = (SGPreviewPair *)[cell.contentView viewWithTag:kPreviewTag];
    SGModRow *owner = preview.owner;
    if (pair.draw != owner.preview) pair.draw = owner.preview;
    pair.on = owner ? previewShowsOn(owner) : NO;
    pair.accessibilityLabel = [NSString stringWithFormat:@"%@: before and after", owner.title ?: @""];
    BOOL waiting = owner.waitsOn && !SGFlag(owner.waitsOn, NO);
    cell.alpha = waiting ? 0.4 : 1.0;
    return cell;
}

// The preview under a switch follows it as it is flipped.
- (void)showPreviewOf:(SGModRow *)row {
    if (!row.preview) return;
    for (UITableViewCell *cell in self.tableView.visibleCells) {
        NSIndexPath *path = [self.tableView indexPathForCell:cell];
        if (!path || [self rowAt:path] != previewRowOf(row)) continue;
        SGPreviewPair *pair = (SGPreviewPair *)[cell.contentView viewWithTag:kPreviewTag];
        [UIView animateWithDuration:0.25 animations:^{
            pair.on = previewShowsOn(row);
            [pair layoutIfNeeded];
        }];
        SGLog(@"settings: %@'s preview shows %@", row.title, pair.on ? @"On" : @"Off");
    }
}

- (BOOL)tableView:(UITableView *)table shouldHighlightRowAtIndexPath:(NSIndexPath *)path {
    return ![[self rowAt:path] isKindOfClass:SGModPreviewRow.class];
}

- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    SGModRow *row = [self rowAt:path];
    if ([row isKindOfClass:SGModPreviewRow.class]) return;
    if (flagRowLocked(row)) {
        [table deselectRowAtIndexPath:path animated:YES];
        [self explainLock];
        return;
    }
    if (row.page) [self.navigationController pushViewController:row.page() animated:YES];
    if (!row.action) return;
    row.action();
    [table deselectRowAtIndexPath:path animated:YES];
    [self readValues];
}

// The ⓘ to the left of the switch, the grey of a subtitle, 30pt across so it is easy to hit next to it.
- (UIView *)infoButtonBeside:(UIControl *)toggle {
    UIButton *info = [UIButton buttonWithType:UIButtonTypeSystem];
    UIImageSymbolConfiguration *symbol = [UIImageSymbolConfiguration configurationWithPointSize:17 weight:UIImageSymbolWeightRegular];
    [info setImage:[UIImage systemImageNamed:@"info.circle" withConfiguration:symbol] forState:UIControlStateNormal];
    info.tintColor = SGGrey();
    info.accessibilityLabel = @"About this switch";
    [info addTarget:self action:@selector(infoTapped:) forControlEvents:UIControlEventTouchUpInside];
    [toggle sizeToFit];
    CGFloat side = 30, gap = 8, height = MAX(side, toggle.bounds.size.height);
    UIView *box = [[UIView alloc] initWithFrame:CGRectMake(0, 0, side + gap + toggle.bounds.size.width, height)];
    info.frame = CGRectMake(0, (height - side) / 2, side, side);
    toggle.frame = CGRectMake(side + gap, (height - toggle.bounds.size.height) / 2, toggle.bounds.size.width, toggle.bounds.size.height);
    [box addSubview:info];
    [box addSubview:toggle];
    return box;
}

- (void)infoTapped:(UIButton *)button {
    NSIndexPath *path = [self pathOf:button];
    if (!path) return;
    SGModRow *row = [self rowAt:path];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:row.title message:row.info preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)toggled:(UISwitch *)toggle {
    BOOL on = toggle.on;
    NSIndexPath *path = [self pathOf:toggle];
    if (!path) return;
    SGModRow *row = [self rowAt:path];
    BOOL stored = on != row.inverted;
    if (row.flag) SGSetFlagOverride(row.key, stored ? @(!row.forceOff) : nil);
    else SGSetEnabled(row.key, stored);
    if (row.inverted) SGLog(@"settings: %@ %@", row.title, on ? @"shown" : @"hidden");
    if (row.changed) row.changed(on);
    [self showPreviewOf:row];
    void (^reload)(void) = ^{
        dispatch_async(dispatch_get_main_queue(), ^{ [self.tableView reloadData]; });
    };
    BOOL moved = [self showRowsThen:row.changed ? reload : nil];
    if (row.changed && !moved) reload();
    if (on && row.warning) [self warn:row];
}

// A locked row will not move, and nothing on it says why.
- (void)explainLock {
    UIAlertController *alert = [UIAlertController
        alertControllerWithTitle:@"Overridden by another setting"
                         message:@"Another switch is forcing this flag, so the row shows what it forces instead of taking a value of its own."
                  preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)warn:(SGModRow *)row {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:[row.title stringByAppendingString:@" is unstable"]
                                                                  message:row.warning
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Open GitHub" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        SGOpenURL(SGRepoURL);
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
