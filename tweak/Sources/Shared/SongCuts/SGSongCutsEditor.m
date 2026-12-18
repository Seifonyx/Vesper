// See SGSongCutsEditor.h.
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Settings/SGPageStyle.h"
#import "Settings/SGModPage.h"
#import "Shared/Player/PlayerState.h"
#import "SGSongCuts.h"
#import "SGSongCutsEditor.h"

static const double kListenBefore = 3;

#pragma mark - the line of the song

@interface SGSongCutsLine : UIControl
@property (nonatomic) double duration, start, end, playhead;
@property (nonatomic, copy) NSArray<NSArray<NSNumber *> *> *cuts;
@property (nonatomic, copy) void (^moved)(void);
@end

@implementation SGSongCutsLine {
    NSInteger _dragging;   // 0 none, 1 the start, 2 the end
}

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = UIColor.clearColor;
        self.isAccessibilityElement = YES;
        self.accessibilityLabel = @"The part to cut";
    }
    return self;
}

- (CGFloat)xFor:(double)seconds {
    CGFloat inset = 14, width = self.bounds.size.width - 2 * inset;
    return inset + width * (self.duration > 0 ? MIN(MAX(seconds / self.duration, 0), 1) : 0);
}

- (double)secondsFor:(CGFloat)x {
    CGFloat inset = 14, width = MAX(self.bounds.size.width - 2 * inset, 1);
    return MIN(MAX((x - inset) / width, 0), 1) * self.duration;
}

- (void)drawRect:(CGRect)rect {
    CGFloat mid = self.bounds.size.height / 2, h = 8;
    CGFloat left = [self xFor:0], right = [self xFor:self.duration];
    UIBezierPath *track = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(left, mid - h / 2, right - left, h) cornerRadius:h / 2];
    [[UIColor colorWithWhite:1 alpha:0.16] setFill];
    [track fill];
    // The parts already cut: struck out, red.
    for (NSArray<NSNumber *> *cut in self.cuts) {
        CGFloat a = [self xFor:cut[0].doubleValue], b = [self xFor:cut[1].doubleValue];
        [[SGRed() colorWithAlphaComponent:0.55] setFill];
        [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(a, mid - h / 2, MAX(b - a, 2), h) cornerRadius:2] fill];
    }
    // The part being made, in the accent, with its two handles.
    CGFloat a = [self xFor:self.start], b = [self xFor:self.end];
    [[SGAccentMark() colorWithAlphaComponent:0.85] setFill];
    [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(a, mid - h / 2 - 3, MAX(b - a, 2), h + 6) cornerRadius:4] fill];
    // Upright handles, so a short part still shows both its ends apart.
    for (NSNumber *x in @[@(a), @(b)]) {
        UIBezierPath *knob = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(x.doubleValue - 4, mid - 15, 8, 30) cornerRadius:4];
        [UIColor.whiteColor setFill];
        [knob fill];
    }
    // Where the song is now.
    if (self.playhead >= 0) {
        CGFloat x = [self xFor:self.playhead];
        [[UIColor colorWithWhite:1 alpha:0.9] setFill];
        UIRectFill(CGRectMake(x - 1, mid - 18, 2, 36));
    }
}

- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    CGFloat x = [touch locationInView:self].x;
    CGFloat toStart = fabs(x - [self xFor:self.start]), toEnd = fabs(x - [self xFor:self.end]);
    _dragging = toStart <= toEnd ? 1 : 2;
    [self moveTo:x];
    return YES;
}

- (BOOL)continueTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    [self moveTo:[touch locationInView:self].x];
    return YES;
}

- (void)endTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    _dragging = 0;
}

- (void)moveTo:(CGFloat)x {
    double seconds = round([self secondsFor:x] * 2) / 2;   // half seconds under a finger
    if (_dragging == 1) self.start = MIN(seconds, MAX(self.end - SGSongCutShortest, 0));
    else if (_dragging == 2) self.end = MAX(seconds, MIN(self.start + SGSongCutShortest, self.duration));
    [self setNeedsDisplay];
    if (self.moved) self.moved();
}

@end

#pragma mark - the sheet

@implementation SGSongCutsEditor {
    NSString *_title;
    double _duration;
    SGSongCutsLine *_line;
    UILabel *_startLabel, *_endLabel, *_lengthLabel, *_note;
    UIStackView *_saved;
    UIButton *_cut;
    NSTimer *_playhead;
}

- (instancetype)initWithURI:(NSString *)uri title:(NSString *)title duration:(double)duration {
    if ((self = [super initWithNibName:nil bundle:nil])) {
        _uri = [uri copy];
        _title = [title copy];
        _duration = MAX(duration, 1);
        // A first part to start from: ten seconds from where the song is, inside it.
        double now = SGPlayerState().position;
        _start = MIN(MAX(floor(now), 0), MAX(_duration - 10, 0));
        _end = MIN(_start + 10, _duration);
        self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    }
    return self;
}

static UILabel *label(UIFont *font, UIColor *colour) {
    UILabel *made = [UILabel new];
    made.font = font;
    made.textColor = colour;
    made.adjustsFontForContentSizeCategory = YES;
    made.numberOfLines = 0;
    return made;
}

static UIButton *pill(NSString *title, NSString *symbol, BOOL primary) {
    UIButtonConfiguration *config = primary ? [UIButtonConfiguration filledButtonConfiguration] : [UIButtonConfiguration grayButtonConfiguration];
    config.title = title;
    if (symbol) {
        config.image = [UIImage systemImageNamed:symbol];
        config.imagePadding = 6;
        config.preferredSymbolConfigurationForImage = [UIImageSymbolConfiguration configurationWithPointSize:14 weight:UIImageSymbolWeightSemibold];
    }
    config.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
    if (primary) {
        config.baseBackgroundColor = SGAccentMark();
        config.baseForegroundColor = SGOnAccent();
    } else {
        config.baseForegroundColor = UIColor.whiteColor;
    }
    UIButton *button = [UIButton buttonWithConfiguration:config primaryAction:nil];
    return button;
}

- (UIView *)endCard:(NSString *)name isStart:(BOOL)isStart {
    UIStackView *card = [UIStackView new];
    card.axis = UILayoutConstraintAxisVertical;
    card.spacing = 8;
    card.alignment = UIStackViewAlignmentFill;
    UILabel *heading = label([UIFont preferredFontForTextStyle:UIFontTextStyleFootnote], SGSpotifyGrey());
    heading.text = name;
    // One line, made smaller rather than wrapped: "1:31" went over two lines between its buttons (the harness's picture,
    // 18 December 2026).
    UILabel *time = label([UIFont monospacedDigitSystemFontOfSize:26 weight:UIFontWeightSemibold], UIColor.whiteColor);
    time.textAlignment = NSTextAlignmentCenter;
    time.numberOfLines = 1;
    time.adjustsFontSizeToFitWidth = YES;
    time.minimumScaleFactor = 0.6;
    [time setContentCompressionResistancePriority:UILayoutPriorityDefaultHigh forAxis:UILayoutConstraintAxisHorizontal];
    if (isStart) _startLabel = time; else _endLabel = time;
    UIButton *less = pill(nil, @"minus", NO), *more = pill(nil, @"plus", NO);
    less.accessibilityLabel = [name stringByAppendingString:@", a second earlier"];
    more.accessibilityLabel = [name stringByAppendingString:@", a second later"];
    __weak SGSongCutsEditor *weak = self;
    [less addAction:[UIAction actionWithHandler:^(UIAction *a) { [weak nudge:isStart by:-1]; }] forControlEvents:UIControlEventPrimaryActionTriggered];
    [more addAction:[UIAction actionWithHandler:^(UIAction *a) { [weak nudge:isStart by:1]; }] forControlEvents:UIControlEventPrimaryActionTriggered];
    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[less, time, more]];
    row.spacing = 6;
    row.distribution = UIStackViewDistributionFill;
    for (UIButton *button in @[less, more]) {
        [button.widthAnchor constraintEqualToConstant:40].active = YES;
        [button.heightAnchor constraintEqualToConstant:40].active = YES;
        [button setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    }
    row.alignment = UIStackViewAlignmentCenter;
    UIButton *here = pill(isStart ? @"Start here" : @"End here", @"location", NO);
    here.accessibilityLabel = isStart ? @"Start the cut where the song is now" : @"End the cut where the song is now";
    [here addAction:[UIAction actionWithHandler:^(UIAction *a) { [weak setHere:isStart]; }] forControlEvents:UIControlEventPrimaryActionTriggered];
    for (UIView *view in @[heading, row, here]) [card addArrangedSubview:view];
    UIView *box = [UIView new];
    box.backgroundColor = SGCardBackground();
    box.layer.cornerRadius = 18;
    box.layer.cornerCurve = kCACornerCurveContinuous;
    card.translatesAutoresizingMaskIntoConstraints = NO;
    [box addSubview:card];
    [NSLayoutConstraint activateConstraints:@[
        [card.topAnchor constraintEqualToAnchor:box.topAnchor constant:12], [card.bottomAnchor constraintEqualToAnchor:box.bottomAnchor constant:-12],
        [card.leadingAnchor constraintEqualToAnchor:box.leadingAnchor constant:12], [card.trailingAnchor constraintEqualToAnchor:box.trailingAnchor constant:-12],
    ]];
    return box;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = SGPageBackground();
    UIScrollView *scroll = [UIScrollView new];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.alwaysBounceVertical = YES;
    [self.view addSubview:scroll];
    UIStackView *stack = [UIStackView new];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 16;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:self.view.topAnchor], [scroll.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor], [scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:24],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-24],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.leadingAnchor constant:20],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.trailingAnchor constant:-20],
    ]];

    UILabel *heading = label([UIFont systemFontOfSize:26 weight:UIFontWeightBold], UIColor.whiteColor);
    heading.text = @"Cut a part";
    heading.accessibilityTraits = UIAccessibilityTraitHeader;
    UILabel *song = label([UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline], SGSpotifyGrey());
    song.text = _title.length ? _title : @"This song";
    UIStackView *top = [[UIStackView alloc] initWithArrangedSubviews:@[heading, song]];
    top.axis = UILayoutConstraintAxisVertical;
    top.spacing = 2;
    [stack addArrangedSubview:top];

    _line = [SGSongCutsLine new];
    _line.duration = _duration;
    _line.start = _start;
    _line.end = _end;
    _line.playhead = -1;
    [_line.heightAnchor constraintEqualToConstant:56].active = YES;
    __weak SGSongCutsEditor *weak = self;
    _line.moved = ^{
        SGSongCutsEditor *strong = weak;
        if (!strong) return;
        strong->_start = strong->_line.start;
        strong->_end = strong->_line.end;
        [strong showPart];
    };
    UILabel *zero = label([UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightRegular], SGSpotifyGrey());
    zero.text = @"0:00";
    UILabel *total = label([UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightRegular], SGSpotifyGrey());
    total.text = SGSongCutsTime(_duration);
    total.textAlignment = NSTextAlignmentRight;
    UIStackView *ends = [[UIStackView alloc] initWithArrangedSubviews:@[zero, total]];
    ends.distribution = UIStackViewDistributionFillEqually;
    UIStackView *lineBlock = [[UIStackView alloc] initWithArrangedSubviews:@[_line, ends]];
    lineBlock.axis = UILayoutConstraintAxisVertical;
    lineBlock.spacing = 0;
    [stack addArrangedSubview:lineBlock];

    UIStackView *cards = [[UIStackView alloc] initWithArrangedSubviews:@[[self endCard:@"From" isStart:YES], [self endCard:@"To" isStart:NO]]];
    cards.spacing = 12;
    cards.distribution = UIStackViewDistributionFillEqually;
    [stack addArrangedSubview:cards];

    _lengthLabel = label([UIFont preferredFontForTextStyle:UIFontTextStyleFootnote], SGSpotifyGrey());
    _lengthLabel.textAlignment = NSTextAlignmentCenter;
    [stack addArrangedSubview:_lengthLabel];

    UIButton *listen = pill(@"Listen", @"play.fill", NO);
    listen.accessibilityHint = @"Plays from a few seconds before the part, to hear the jump";
    [listen addAction:[UIAction actionWithHandler:^(UIAction *a) { [weak listen]; }] forControlEvents:UIControlEventPrimaryActionTriggered];
    _cut = pill(@"Cut this part", @"scissors", YES);
    [_cut addAction:[UIAction actionWithHandler:^(UIAction *a) { [weak cutThisPart]; }] forControlEvents:UIControlEventPrimaryActionTriggered];
    UIStackView *actions = [[UIStackView alloc] initWithArrangedSubviews:@[listen, _cut]];
    actions.spacing = 12;
    actions.distribution = UIStackViewDistributionFillEqually;
    [listen.heightAnchor constraintEqualToConstant:50].active = YES;
    [stack addArrangedSubview:actions];

    UILabel *savedHeading = label([UIFont systemFontOfSize:20 weight:UIFontWeightBold], UIColor.whiteColor);
    savedHeading.text = @"Cut from this song";
    savedHeading.accessibilityTraits = UIAccessibilityTraitHeader;
    [stack addArrangedSubview:savedHeading];
    [stack setCustomSpacing:8 afterView:savedHeading];
    _saved = [UIStackView new];
    _saved.axis = UILayoutConstraintAxisVertical;
    _saved.spacing = 8;
    [stack addArrangedSubview:_saved];
    _note = label([UIFont preferredFontForTextStyle:UIFontTextStyleFootnote], SGSpotifyGrey());
    _note.text = @"A part cut is skipped every time this song plays. A part that runs to the end goes on to the next song.";
    [stack addArrangedSubview:_note];

    [self showPart];
    [self showSaved];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(cutsChanged:) name:SGSongCutsDidChangeNotification object:nil];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    _playhead = [NSTimer scheduledTimerWithTimeInterval:0.2 target:self selector:@selector(showPlayhead) userInfo:nil repeats:YES];
    [self showPlayhead];
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    [_playhead invalidate];
    _playhead = nil;
}

- (BOOL)playingHere {
    return [SGURIString(SGPlayerState().track.URI) isEqualToString:self.uri];
}

- (void)showPlayhead {
    double now = [self playingHere] ? SGPlayerState().position : -1;
    if (fabs(now - _line.playhead) < 0.05) return;
    _line.playhead = now;
    [_line setNeedsDisplay];
}

- (void)showPart {
    _line.start = _start;
    _line.end = _end;
    [_line setNeedsDisplay];
    _startLabel.text = SGSongCutsTime(_start);
    _endLabel.text = _duration - _end < 1 ? @"End" : SGSongCutsTime(_end);
    double length = _end - _start;
    _lengthLabel.text = [NSString stringWithFormat:@"%@ cut, the song becomes %@", SGSongCutsTime(length), SGSongCutsTime([self lengthAfter])];
    _line.accessibilityValue = [NSString stringWithFormat:@"From %@ to %@", _startLabel.text, _endLabel.text];
    _cut.enabled = length >= SGSongCutShortest;
}

// The song's length with every cut and the one being made taken out.
- (double)lengthAfter {
    NSMutableArray *all = [SGSongCutsFor(self.uri) mutableCopy];
    [all addObject:@[@(_start), @(_end)]];
    double gone = 0;
    for (NSArray<NSNumber *> *cut in SGSongCutsTidy(all, _duration)) gone += cut[1].doubleValue - cut[0].doubleValue;
    return MAX(_duration - gone, 0);
}

- (void)nudge:(BOOL)isStart by:(double)seconds {
    if (isStart) _start = MIN(MAX(_start + seconds, 0), _end - SGSongCutShortest);
    else _end = MAX(MIN(_end + seconds, _duration), _start + SGSongCutShortest);
    [self showPart];
    [[UISelectionFeedbackGenerator new] selectionChanged];
}

- (void)setHere:(BOOL)isStart {
    if (![self playingHere]) return;
    double now = round(SGPlayerState().position * 2) / 2;
    if (isStart) {
        _start = MIN(now, _duration - SGSongCutShortest);
        if (_end < _start + SGSongCutShortest) _end = MIN(_start + 10, _duration);
    } else {
        _end = MAX(now, SGSongCutShortest);
        if (_start > _end - SGSongCutShortest) _start = MAX(_end - 10, 0);
    }
    [self showPart];
    [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight] impactOccurred];
    SGLog(@"song cuts: %@ set to where the song is, %@", isStart ? @"the start" : @"the end", SGSongCutsTime(now));
}

- (void)listen {
    id<SPTPlayer> player = SGPlaybackPlayer();
    if (![self playingHere] || !player) return;
    double from = MAX(_start - kListenBefore, 0);
    [player seekTo:from];
    if (SGPlayerState().isPaused) [player resume:nil];
    SGLog(@"song cuts: listening from %@, before %@ to %@ (not cut yet: played through)", SGSongCutsTime(from), SGSongCutsTime(_start), SGSongCutsTime(_end));
}

- (void)cutThisPart {
    NSMutableArray *all = [SGSongCutsFor(self.uri) mutableCopy];
    [all addObject:@[@(_start), @(_end)]];
    SGSongCutsSet(self.uri, all, _duration);
    [[UINotificationFeedbackGenerator new] notificationOccurred:UINotificationFeedbackTypeSuccess];
    // The next part starts after this one.
    double next = MIN(_end + 5, MAX(_duration - 10, 0));
    _start = next;
    _end = MIN(next + 10, _duration);
    [self showPart];
}

- (void)removeCutAt:(NSUInteger)index {
    NSMutableArray *all = [SGSongCutsFor(self.uri) mutableCopy];
    if (index >= all.count) return;
    [all removeObjectAtIndex:index];
    SGSongCutsSet(self.uri, all, _duration);
}

- (void)cutsChanged:(NSNotification *)note {
    if ([note.object isEqual:self.uri]) [self showSaved];
}

- (void)showSaved {
    NSArray<NSArray<NSNumber *> *> *cuts = SGSongCutsFor(self.uri);
    _line.cuts = cuts;
    [_line setNeedsDisplay];
    for (UIView *view in _saved.arrangedSubviews) [view removeFromSuperview];
    if (!cuts.count) {
        UILabel *none = label([UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline], SGSpotifyGrey());
        none.text = @"Nothing yet. The whole song plays.";
        [_saved addArrangedSubview:none];
    }
    __weak SGSongCutsEditor *weak = self;
    [cuts enumerateObjectsUsingBlock:^(NSArray<NSNumber *> *cut, NSUInteger index, BOOL *stop) {
        UIView *row = [UIView new];
        row.backgroundColor = SGCardBackground();
        row.layer.cornerRadius = 14;
        row.layer.cornerCurve = kCACornerCurveContinuous;
        UIImageView *icon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"scissors"]];
        icon.tintColor = SGIconColor();
        icon.contentMode = UIViewContentModeScaleAspectFit;
        UILabel *what = label([UIFont preferredFontForTextStyle:UIFontTextStyleBody], UIColor.whiteColor);
        what.text = SGSongCutsDescribe(@[cut], self->_duration);
        what.text = [what.text stringByReplacingCharactersInRange:NSMakeRange(0, 1) withString:[[what.text substringToIndex:1] uppercaseString]];
        UILabel *length = label([UIFont preferredFontForTextStyle:UIFontTextStyleFootnote], SGSpotifyGrey());
        length.text = [SGSongCutsTime(cut[1].doubleValue - cut[0].doubleValue) stringByAppendingString:@" cut"];
        UIStackView *words = [[UIStackView alloc] initWithArrangedSubviews:@[what, length]];
        words.axis = UILayoutConstraintAxisVertical;
        UIButton *restore = pill(@"Put back", nil, NO);
        restore.accessibilityLabel = [NSString stringWithFormat:@"Put back %@", what.text];
        [restore addAction:[UIAction actionWithHandler:^(UIAction *a) { [weak removeCutAt:index]; }] forControlEvents:UIControlEventPrimaryActionTriggered];
        [restore setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        UIStackView *line = [[UIStackView alloc] initWithArrangedSubviews:@[icon, words, restore]];
        line.spacing = 12;
        line.alignment = UIStackViewAlignmentCenter;
        line.translatesAutoresizingMaskIntoConstraints = NO;
        [icon.widthAnchor constraintEqualToConstant:22].active = YES;
        [row addSubview:line];
        [NSLayoutConstraint activateConstraints:@[
            [line.topAnchor constraintEqualToAnchor:row.topAnchor constant:12], [line.bottomAnchor constraintEqualToAnchor:row.bottomAnchor constant:-12],
            [line.leadingAnchor constraintEqualToAnchor:row.leadingAnchor constant:14], [line.trailingAnchor constraintEqualToAnchor:row.trailingAnchor constant:-12],
        ]];
        [self->_saved addArrangedSubview:row];
    }];
    [self showPart];
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
}

@end

NSString *SGSongCutsSummaryForPlaying(void) {
    NSUInteger count = SGSongCutsFor(SGURIString(SGPlayerState().track.URI)).count;
    return count ? [NSString stringWithFormat:@"%lu part%@ cut", (unsigned long)count, count == 1 ? @"" : @"s"] : nil;
}

BOOL SGSongCutsPresentEditor(UIViewController *presenter) {
    SPTPlayerState *state = SGPlayerState();
    NSString *uri = SGURIString(state.track.URI);
    if (!uri.length || state.duration <= 0 || !presenter) {
        SGLog(@"song cuts: no song playing to cut");
        return NO;
    }
    NSString *title = state.track.artistName.length ? [NSString stringWithFormat:@"%@ · %@", state.track.trackTitle ?: @"", state.track.artistName]
                                                    : state.track.trackTitle;
    SGSongCutsEditor *editor = [[SGSongCutsEditor alloc] initWithURI:uri title:title duration:state.duration];
    editor.modalPresentationStyle = UIModalPresentationPageSheet;
    UISheetPresentationController *sheet = editor.sheetPresentationController;
    sheet.detents = @[UISheetPresentationControllerDetent.largeDetent];
    sheet.prefersGrabberVisible = YES;
    [presenter presentViewController:editor animated:YES completion:nil];
    SGLog(@"song cuts: the editor opened for %@ (%@ long, %lu part(s) cut)", uri, SGSongCutsTime(state.duration),
          (unsigned long)SGSongCutsFor(uri).count);
    return YES;
}

#pragma mark - Settings > Vesper > Cut parts

NSString *SGSongCutsSettingsSummary(void) {
    NSUInteger songs = SGSongCutsAll().count;
    return songs ? [NSString stringWithFormat:@"%lu song%@", (unsigned long)songs, songs == 1 ? @"" : @"s"] : @"None";
}

UIViewController *SGSongCutsSettingsPage(void) {
    NSDictionary<NSString *, NSArray *> *all = SGSongCutsAll();
    NSArray<NSString *> *uris = [all.allKeys sortedArrayUsingComparator:^NSComparisonResult(NSString *a, NSString *b) {
        return [SGSongCutsTitleFor(a) localizedCaseInsensitiveCompare:SGSongCutsTitleFor(b)];
    }];
    NSMutableArray<SGModRow *> *rows = [NSMutableArray array];
    for (NSString *uri in uris) {
        NSString *title = SGSongCutsTitleFor(uri);
        SGModRow *row = SGActionRow(title, SGSongCutsDescribe(SGSongCutsFor(uri), 0), ^{
            UIAlertController *ask = [UIAlertController alertControllerWithTitle:@"Put back what was cut?"
                message:[NSString stringWithFormat:@"%@ plays whole again.", title] preferredStyle:UIAlertControllerStyleAlert];
            [ask addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
            [ask addAction:[UIAlertAction actionWithTitle:@"Put back" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
                SGSongCutsSet(uri, @[], 0);
            }]];
            [SGTopController() presentViewController:ask animated:YES completion:nil];
        });
        row.symbol = @"scissors";
        row.visible = ^BOOL { return SGSongCutsFor(uri).count > 0; };
        row.refreshOn = SGSongCutsDidChangeNotification;
        [rows addObject:row];
    }
    if (!rows.count) {
        SGModRow *none = SGStatRow(@"No song has parts cut", ^NSString *{ return @""; });
        none.symbol = @"scissors";
        [rows addObject:none];
    }
    return [[SGModPage alloc] initWithTitle:@"Cut parts"
        intro:@"Parts of songs you cut out, skipped every time the song plays. To cut a part, open a song's options while it plays and choose Cut a part."
        sections:@[SGNotedSection(@"Songs", rows, @"Tap a song to put its parts back.")] footer:nil];
}
