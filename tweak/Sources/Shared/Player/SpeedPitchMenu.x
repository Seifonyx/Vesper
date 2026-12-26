#import <CoreText/SFNTLayoutTypes.h>
#import <objc/runtime.h>
#import "Core/SGCore.h"
#import "Settings/SGPageStyle.h"
#import "Settings/SGSheetStyle.h"
#import "Shared/AudioEffects/AudioEffects.h"
#import "Shared/AudioEffects/AudioEffectsPage.h"
#import "Shared/AudioEffects/SGSongSound.h"
#import "Shared/Haptics/Haptics.h"
#import "SpeedPitch.h"
#import "SpeedPitchPresets.h"
#import "Shared/AudioBoost/AudioBoost.h"
#import "Shared/AudioBoost/SGBoostDSP.h"

// A menu this soon after the more button's tap is the player's.
static const NSTimeInterval kMenuAfterTap = 3;
static const CGFloat kRowHeight = 56, kSliderBlockHeight = 72, kFollowHeight = 44, kPanelBottom = 12, kPresetHeight = 48;
// A group's name over its controls: Loudness, Speed and pitch, This song.
static const CGFloat kCaptionHeight = 30;
static const CGFloat kSideMargin = 16, kGrid = 8;
// The redesign's page of it: each group on a card, with this much over its first control and under its last, and a
// group's name as far in from the card's edge as the menu's own (SGRPlayerMenu.m).
static const CGFloat kCardPad = 4, kCaptionInset = 6;
static const NSTimeInterval kOpenDuration = 0.45;

static UIColor *primary(void) {
    return UIColor.whiteColor;
}

// White at the weight the sheet's own secondary text is, a step firmer with Increase Contrast.
static UIColor *secondary(void) {
    return [UIColor colorWithWhite:1 alpha:UIAccessibilityDarkerSystemColorsEnabled() ? 0.80 : 0.65];
}

// The system font at a text style's size, which stops growing past `largest` so the row still fits.
static UIFont *font(UIFontTextStyle style, UIFontWeight weight, UIContentSizeCategory largest) {
    UIContentSizeCategory current = UIApplication.sharedApplication.preferredContentSizeCategory;
    if (largest && UIContentSizeCategoryCompareToCategory(current, largest) == NSOrderedDescending) current = largest;
    UITraitCollection *traits = [UITraitCollection traitCollectionWithPreferredContentSizeCategory:current];
    CGFloat size = [UIFont preferredFontForTextStyle:style compatibleWithTraitCollection:traits].pointSize;
    return [UIFont systemFontOfSize:size weight:weight];
}

// Digits of one width, so a value does not shuffle as it counts.
static UIFont *monospacedDigits(UIFont *base) {
    if (!base) return nil;
    NSArray *features = @[@{UIFontFeatureTypeIdentifierKey: @(kNumberSpacingType), UIFontFeatureSelectorIdentifierKey: @(kMonospacedNumbersSelector)}];
    UIFontDescriptor *descriptor = [base.fontDescriptor fontDescriptorByAddingAttributes:@{UIFontDescriptorFeatureSettingsAttribute: features}];
    return [UIFont fontWithDescriptor:descriptor size:base.pointSize];
}

static void animateOpen(void (^animations)(void), void (^completion)(BOOL finished)) {
    if (UIAccessibilityIsReduceMotionEnabled()) {
        [UIView performWithoutAnimation:animations];
        if (completion) completion(YES);
        return;
    }
    [UIView animateWithDuration:kOpenDuration delay:0 usingSpringWithDamping:1 initialSpringVelocity:0
                        options:UIViewAnimationOptionAllowUserInteraction | UIViewAnimationOptionBeginFromCurrentState
                     animations:animations completion:completion];
}
static const float kMinSpeed = 0.5f, kMaxSpeed = 2, kSpeedStep = 0.05f;
static const float kMaxPitch = 12;
// Speed is applied at most this often while the slider moves.
static const NSTimeInterval kSpeedInterval = 0.05;

static NSTimeInterval sg_moreTappedAt;
static BOOL sg_open;
static char kBlockKey, kDecidedKey, kWatchedKey, kShownAtKey, kRowsInKey, kAccessoryKey;

#pragma mark - the block

NSNotificationName const SGSpeedPitchChangedNotification = @"SGSpeedPitchChangedNotification";

@interface SGSpeedPitchView : UIView
@property (nonatomic, weak) UITableView *table;
@property (nonatomic) BOOL inFooter;
// The sliders alone: no row, the panel at the top and always open, its groups on cards with the menu's own look.
@property (nonatomic) BOOL panelOnly;
- (CGFloat)desiredHeight;
- (UIView *)accessoryView;
- (void)setAccessoryView:(UIView *)accessoryView;
@end

@implementation SGSpeedPitchView {
    UIControl *_row;
    UIImageView *_icon, *_chevron;
    UILabel *_title, *_summary;
    UIView *_panel;
    UILabel *_speedName, *_pitchName, *_followName, *_fadePauseName, *_reverbName, *_boostName;
    UIControl *_effectsRow;   // Equalizer and effects: Audio Lab for this song
    UILabel *_effectsName, *_effectsValue;
    UIImageView *_effectsChevron;
    NSArray<UILabel *> *_captions;   // Loudness, Speed and pitch, More
    NSArray<UIView *> *_cards, *_lines;   // panelOnly: a card a group, and the lines between a card's controls
    UIButton *_speedValue, *_pitchValue, *_reverbValue, *_boostValue;
    UISlider *_speed, *_pitch, *_reverb, *_boost;
    UISwitch *_follow, *_fadePause;
    UIView *_accessoryView;
    // Normal, Slowed + reverb, Nightcore (SpeedPitchPresets.h), above the sliders.
    NSArray<UIButton *> *_presets;
    float _shownSpeed, _shownPitch, _shownReverb, _shownBoost;
    NSTimeInterval _speedSentAt;
    BOOL _speedPending;
    // The swipes of what the panel sits in, off while a slider is held (see sliderHeld:).
    NSHashTable<UIGestureRecognizer *> *_heldSwipes;
}

static UIImage *symbol(NSString *name, CGFloat size, UIImageSymbolWeight weight) {
    return [UIImage systemImageNamed:name withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:size weight:weight]];
}

// A glyph with its colour drawn in, so it never passes through a tint on its way to the screen.
static UIImage *paintedSymbol(NSString *name, CGFloat size, UIImageSymbolWeight weight, UIColor *color) {
    return [symbol(name, size, weight) imageWithTintColor:color renderingMode:UIImageRenderingModeAlwaysOriginal];
}

static UILabel *makeLabel(UIFont *font, UIColor *color) {
    UILabel *label = [UILabel new];
    label.font = font;
    label.textColor = color;
    label.adjustsFontForContentSizeCategory = NO;
    return label;
}

- (UIButton *)valueButton:(SEL)reset {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.titleLabel.font = monospacedDigits(font(UIFontTextStyleSubheadline, UIFontWeightSemibold, UIContentSizeCategoryExtraLarge));
    button.tintColor = primary();
    [button setTitleColor:primary() forState:UIControlStateNormal];
    [button setTitleColor:[primary() colorWithAlphaComponent:0.4] forState:UIControlStateHighlighted];
    [button setTitleColor:primary() forState:UIControlStateDisabled];
    button.contentHorizontalAlignment = UIControlContentHorizontalAlignmentRight;
    button.accessibilityHint = @"Resets it";
    [button addTarget:self action:reset forControlEvents:UIControlEventTouchUpInside];
    return button;
}

// A glyph centred in a box of one size, so both sliders' tracks start and end at the same x.
static UIImage *endImage(NSString *name, CGFloat size) {
    UIImage *glyph = paintedSymbol(name, size, UIImageSymbolWeightMedium, secondary());
    CGSize box = CGSizeMake(24, 24);
    return [[[UIGraphicsImageRenderer alloc] initWithSize:box] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [glyph drawAtPoint:CGPointMake((box.width - glyph.size.width) / 2, (box.height - glyph.size.height) / 2)];
    }];
}

- (UISlider *)slider:(float)min max:(float)max normal:(float)normal minImage:(NSString *)minImage maxImage:(NSString *)maxImage {
    UISlider *slider = [UISlider new];
    slider.minimumValue = min;
    slider.maximumValue = max;
    UIColor *track = [UIColor colorWithWhite:1 alpha:0.2];
    slider.minimumTrackTintColor = track;
    slider.maximumTrackTintColor = track;
    slider.minimumValueImage = endImage(minImage, 13);
    slider.maximumValueImage = endImage(maxImage, 17);
    UIView *tick = [UIView new];
    tick.backgroundColor = secondary();
    tick.layer.cornerRadius = 1;
    tick.userInteractionEnabled = NO;
    tick.tag = (NSInteger)(normal * 1000);
    [slider insertSubview:tick atIndex:0];
    [slider addTarget:self action:@selector(sliderMoved:) forControlEvents:UIControlEventValueChanged];
    [slider addTarget:self action:@selector(sliderReleased:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    [slider addTarget:self action:@selector(sliderHeld:) forControlEvents:UIControlEventTouchDown];
    return slider;
}

// A slider held: the swipes of everything the panel sits in are off until it is let go. On 12 December dragging Boost
// to the right closed the whole menu: the sheet Spotify's menu is in (the redesign's card sits in its container) took the
// drag for its own swipe to close. The player's volume slider does the same (Redesigned/Player/PlayerVolume.m).
- (void)sliderHeld:(UISlider *)slider {
    if (_heldSwipes) return;
    _heldSwipes = [NSHashTable weakObjectsHashTable];
    for (UIView *view = slider.superview; view; view = view.superview) {
        for (UIGestureRecognizer *recognizer in view.gestureRecognizers) {
            BOOL swipe = [recognizer isKindOfClass:UIPanGestureRecognizer.class] || [recognizer isKindOfClass:UISwipeGestureRecognizer.class];
            if (!swipe || !recognizer.enabled) continue;
            recognizer.enabled = NO;
            [_heldSwipes addObject:recognizer];
        }
    }
    if (_heldSwipes.count) SGLog(@"sound panel: %lu swipes around the panel held off while a slider is dragged", (unsigned long)_heldSwipes.count);
}

- (void)letSwipesGo {
    for (UIGestureRecognizer *recognizer in _heldSwipes) recognizer.enabled = YES;
    _heldSwipes = nil;
}

// The panel taken away mid-drag: the swipes come back with it.
- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (!self.window) [self letSwipesGo];
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [self letSwipesGo];
}

// The tick at the normal value's x on the track, found the way the thumb is placed.
static void placeTick(UISlider *slider) {
    UIView *tick = slider.subviews.firstObject;
    if (tick.subviews.count || tick.class != UIView.class) return;
    CGRect track = [slider trackRectForBounds:slider.bounds];
    float normal = tick.tag / 1000.0f;
    CGRect thumb = [slider thumbRectForBounds:slider.bounds trackRect:track value:normal];
    tick.frame = CGRectMake(roundf(CGRectGetMidX(thumb)) - 1, CGRectGetMidY(track) - 6, 2, 12);
    [slider sendSubviewToBack:tick];
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.clipsToBounds = YES;
    self.backgroundColor = UIColor.clearColor;
    self.tintColor = primary();

    _row = [UIControl new];
    [_row addTarget:self action:@selector(toggle) forControlEvents:UIControlEventTouchUpInside];
    [_row addTarget:self action:@selector(rowHighlight) forControlEvents:UIControlEventTouchDown | UIControlEventTouchDragEnter];
    [_row addTarget:self action:@selector(rowUnhighlight) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel | UIControlEventTouchDragExit];
    _row.isAccessibilityElement = YES;
    _row.accessibilityTraits = UIAccessibilityTraitButton;
    [self addSubview:_row];

    _icon = [[UIImageView alloc] initWithImage:paintedSymbol(@"slider.horizontal.3", 20, UIImageSymbolWeightRegular, secondary())];
    _icon.contentMode = UIViewContentModeCenter;
    _title = makeLabel(font(UIFontTextStyleBody, UIFontWeightRegular, UIContentSizeCategoryExtraLarge), primary());
    _title.text = @"Sound";
    _summary = makeLabel(monospacedDigits(font(UIFontTextStyleSubheadline, UIFontWeightRegular, UIContentSizeCategoryExtraLarge)), secondary());
    _summary.textAlignment = NSTextAlignmentRight;
    _chevron = [[UIImageView alloc] initWithImage:paintedSymbol(@"chevron.down", 13, UIImageSymbolWeightSemibold, secondary())];
    _chevron.contentMode = UIViewContentModeCenter;
    for (UIView *view in @[_icon, _title, _summary, _chevron]) {
        view.userInteractionEnabled = NO;
        [_row addSubview:view];
    }

    _panel = [UIView new];
    [self addSubview:_panel];
    UIFont *nameFont = font(UIFontTextStyleSubheadline, UIFontWeightRegular, UIContentSizeCategoryExtraLarge);
    _speedName = makeLabel(nameFont, secondary());
    _speedName.text = @"Speed";
    _pitchName = makeLabel(nameFont, secondary());
    _pitchName.text = @"Pitch";
    _speedValue = [self valueButton:@selector(resetSpeed)];
    _pitchValue = [self valueButton:@selector(resetPitch)];
    _speed = [self slider:kMinSpeed max:kMaxSpeed normal:1 minImage:@"tortoise.fill" maxImage:@"hare.fill"];
    _speed.accessibilityLabel = @"Speed";
    _pitch = [self slider:-kMaxPitch max:kMaxPitch normal:0 minImage:@"arrow.down" maxImage:@"arrow.up"];
    _pitch.accessibilityLabel = @"Pitch";
    _reverbName = makeLabel(nameFont, secondary());
    _reverbName.text = @"Reverb";
    _reverbValue = [self valueButton:@selector(resetReverb)];
    _reverb = [self slider:0 max:100 normal:0 minImage:@"speaker.slash.fill" maxImage:@"speaker.wave.3.fill"];
    _reverb.accessibilityLabel = @"Reverb";
    // Boost (Shared/AudioBoost): louder, held under clipping; kept until changed, for every song, like Reverb.
    _boostName = makeLabel(nameFont, secondary());
    _boostName.text = @"Boost";
    _boostValue = [self valueButton:@selector(resetBoost)];
    _boost = [self slider:0 max:SGBoostMaximumDB normal:0 minImage:@"speaker.fill" maxImage:@"speaker.plus.fill"];
    _boost.accessibilityLabel = @"Boost";
    _boost.accessibilityHint = @"Louder, without crackling";
    NSMutableArray<UILabel *> *captions = [NSMutableArray array];
    for (NSString *name in @[@"Loudness", @"Speed and pitch", @"More"]) {
        UILabel *caption = makeLabel(font(UIFontTextStyleFootnote, UIFontWeightSemibold, UIContentSizeCategoryExtraLarge), secondary());
        caption.text = name;
        caption.accessibilityTraits = UIAccessibilityTraitHeader;
        [captions addObject:caption];
    }
    _captions = captions;
    _followName = makeLabel(nameFont, secondary());
    _followName.text = @"Pitch follows speed";
    _followName.adjustsFontSizeToFitWidth = YES;
    _followName.minimumScaleFactor = 0.8;
    _followName.isAccessibilityElement = NO;
    _follow = [UISwitch new];
    _follow.onTintColor = SGGreen();
    _follow.accessibilityLabel = @"Pitch follows speed";
    _follow.accessibilityHint = @"Faster plays higher, as a record does";
    [_follow addTarget:self action:@selector(followChanged) forControlEvents:UIControlEventValueChanged];
    // Every change here is this song's own (SGSongSound.h), so there is no Keep switch: the rest of its sound, Audio
    // Lab's equalizer and effects, opens from here for this song.
    _effectsRow = [UIControl new];
    _effectsRow.isAccessibilityElement = YES;
    _effectsRow.accessibilityTraits = UIAccessibilityTraitButton;
    _effectsRow.accessibilityLabel = @"Equaliser and effects";
    _effectsRow.accessibilityHint = @"Audio Lab, for this song";
    [_effectsRow addTarget:self action:@selector(openEffects) forControlEvents:UIControlEventTouchUpInside];
    [_effectsRow addTarget:self action:@selector(effectsHighlight) forControlEvents:UIControlEventTouchDown | UIControlEventTouchDragEnter];
    [_effectsRow addTarget:self action:@selector(effectsUnhighlight) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel | UIControlEventTouchDragExit];
    _effectsName = makeLabel(nameFont, secondary());
    _effectsName.text = @"Equaliser and effects";
    _effectsName.adjustsFontSizeToFitWidth = YES;
    _effectsName.minimumScaleFactor = 0.8;
    _effectsValue = makeLabel(monospacedDigits(nameFont), secondary());
    _effectsValue.textAlignment = NSTextAlignmentRight;
    _effectsChevron = [[UIImageView alloc] initWithImage:paintedSymbol(@"chevron.right", 13, UIImageSymbolWeightSemibold, secondary())];
    _effectsChevron.contentMode = UIViewContentModeCenter;
    for (UIView *view in @[_effectsName, _effectsValue, _effectsChevron]) {
        view.userInteractionEnabled = NO;
        view.isAccessibilityElement = NO;
        [_effectsRow addSubview:view];
    }
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(songSoundLoaded) name:SGSongSoundDidLoadNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(songSoundSaved) name:SGSongSoundDidSaveNotification object:nil];
    _fadePauseName = makeLabel(nameFont, secondary());
    _fadePauseName.text = @"Fade on pause";
    _fadePauseName.adjustsFontSizeToFitWidth = YES;
    _fadePauseName.minimumScaleFactor = 0.8;
    _fadePauseName.isAccessibilityElement = NO;
    _fadePause = [UISwitch new];
    _fadePause.onTintColor = SGGreen();
    _fadePause.accessibilityLabel = @"Fade on pause";
    [_fadePause addTarget:self action:@selector(fadePauseChanged) forControlEvents:UIControlEventValueChanged];
    NSMutableArray<UIButton *> *presets = [NSMutableArray array];
    for (SGSoundPreset preset = SGSoundPresetNormal; preset <= SGSoundPresetNightcore; preset++) {
        UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
        button.tag = preset;
        button.titleLabel.font = font(UIFontTextStyleSubheadline, UIFontWeightSemibold, UIContentSizeCategoryExtraLarge);
        button.titleLabel.adjustsFontSizeToFitWidth = YES;
        button.titleLabel.minimumScaleFactor = 0.75;
        [button setTitle:SGSoundPresetName(preset) forState:UIControlStateNormal];
        [button setTitleColor:primary() forState:UIControlStateNormal];
        [button setTitleColor:[primary() colorWithAlphaComponent:0.4] forState:UIControlStateHighlighted];
        button.layer.cornerCurve = kCACornerCurveContinuous;
        button.accessibilityLabel = SGSoundPresetName(preset);
        [button addTarget:self action:@selector(presetTapped:) forControlEvents:UIControlEventTouchUpInside];
        [presets addObject:button];
        [_panel addSubview:button];
    }
    _presets = presets;
    for (UIView *view in @[_speedName, _speedValue, _speed, _followName, _follow, _effectsRow, _fadePauseName, _fadePause,
                           _pitchName, _pitchValue, _pitch, _reverbName, _reverbValue, _reverb, _boostName, _boostValue, _boost])
        [_panel addSubview:view];
    for (UILabel *caption in _captions) [_panel addSubview:caption];

    [self refresh];
    return self;
}

// The sliders' part, in groups: the presets; Loudness (Boost, Reverb); Speed and pitch (speed, the switch, and pitch
// unless it follows speed); More (the song's effects, fade on pause).
static CGFloat panelHeight(BOOL cards) {
    return kPresetHeight + kCaptionHeight * 3 + kSliderBlockHeight * 3 + kFollowHeight * 3 +
           (SGPlayerPitchFollowsSpeed() ? 0 : kSliderBlockHeight) + (cards ? kCardPad * 6 : kPanelBottom);
}

- (void)setPanelOnly:(BOOL)panelOnly {
    _panelOnly = panelOnly;
    if (!panelOnly || _cards) return;
    NSMutableArray<UIView *> *cards = [NSMutableArray array], *lines = [NSMutableArray array];
    for (NSUInteger i = 0; i < _captions.count; i++) {
        UIView *card = [UIView new];
        card.backgroundColor = [UIColor colorWithWhite:1 alpha:0.07];
        card.layer.cornerRadius = SGCornerCard;
        card.layer.cornerCurve = kCACornerCurveContinuous;
        card.accessibilityIdentifier = @"vesper.sound.card";
        [cards addObject:card];
    }
    for (int i = 0; i < 4; i++) {
        UIView *line = [UIView new];
        line.backgroundColor = [UIColor colorWithWhite:1 alpha:0.1];
        line.accessibilityIdentifier = @"vesper.sound.line";
        [lines addObject:line];
    }
    for (UIView *view in [cards arrayByAddingObjectsFromArray:lines]) {
        view.userInteractionEnabled = NO;
        [_panel insertSubview:view atIndex:0];
    }
    for (UIView *line in lines) [_panel insertSubview:line aboveSubview:cards.firstObject];
    _cards = cards;
    _lines = lines;
    for (UILabel *name in @[_boostName, _reverbName, _speedName, _followName, _pitchName, _effectsName, _fadePauseName]) name.textColor = primary();
    // What is set is light blue, up to the thumb; before, both sides of a slider were the same grey.
    for (UISlider *slider in @[_boost, _reverb, _speed, _pitch]) slider.minimumTrackTintColor = SGStarlight();
    // These start at nothing: a tick at the start would only be a mark on the light blue.
    for (UISlider *slider in @[_boost, _reverb]) {
        UIView *tick = slider.subviews.firstObject;
        if (tick.class == UIView.class && !tick.subviews.count) tick.hidden = YES;
    }
    for (UIButton *value in @[_boostValue, _reverbValue, _speedValue, _pitchValue]) {
        for (NSNumber *state in @[@(UIControlStateNormal), @(UIControlStateDisabled)]) [value setTitleColor:secondary() forState:state.unsignedIntegerValue];
    }
    for (UISwitch *toggle in @[_follow, _fadePause]) toggle.onTintColor = SGStarlight();
    for (UIButton *preset in _presets) {
        [preset setTitleColor:SGOnStarlight() forState:UIControlStateSelected];
        [preset setTitleColor:[SGOnStarlight() colorWithAlphaComponent:0.5] forState:UIControlStateSelected | UIControlStateHighlighted];
    }
    // The first of its card: pressed, it lights up inside the card's corners.
    _effectsRow.layer.cornerRadius = SGCornerCard;
    _effectsRow.layer.cornerCurve = kCACornerCurveContinuous;
    _effectsRow.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
    SGLog(@"sound panel: its three groups on cards of their own, chosen in starlight");
}

+ (CGFloat)heightOpen:(BOOL)open {
    return kRowHeight + (open ? panelHeight(NO) : 0);
}

- (CGFloat)desiredHeight {
    return [SGSpeedPitchView heightOpen:sg_open] + (self.accessoryView ? kRowHeight : 0);
}

- (UIView *)accessoryView {
    return _accessoryView;
}

- (void)setAccessoryView:(UIView *)accessoryView {
    if (_accessoryView == accessoryView) return;
    [_accessoryView removeFromSuperview];
    _accessoryView = accessoryView;
    if (accessoryView) [self addSubview:accessoryView];
    CGRect frame = self.frame;
    frame.size.height = [self desiredHeight];
    self.frame = frame;
    [self setNeedsLayout];
    if (!self.table || self.panelOnly) return;
    if (self.inFooter) self.table.tableFooterView = self;
    else self.table.tableHeaderView = self;
    [self.table invalidateIntrinsicContentSize];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width, side = kSideMargin;
    _row.frame = CGRectMake(0, 0, width, kRowHeight);
    _icon.frame = CGRectMake(side, (kRowHeight - 24) / 2, 24, 24);
    _chevron.frame = CGRectMake(width - side - 20, (kRowHeight - 20) / 2, 20, 20);
    CGFloat titleX = side + 24 + side;
    CGFloat titleWidth = MIN([_title sizeThatFits:CGSizeMake(CGFLOAT_MAX, kRowHeight)].width, CGRectGetMinX(_chevron.frame) - titleX - kGrid);
    _title.frame = CGRectMake(titleX, 0, titleWidth, kRowHeight);
    CGFloat summaryX = CGRectGetMaxX(_title.frame) + kGrid;
    _summary.frame = CGRectMake(summaryX, 0, MAX(0, CGRectGetMinX(_chevron.frame) - kGrid - summaryX), kRowHeight);

    _row.hidden = self.panelOnly;
    // Pitch stays laid out under the switch when it folds away, so it fades where it was rather than moving.
    _panel.frame = CGRectMake(0, self.panelOnly ? 0 : kRowHeight, width,
                              kPresetHeight + kCaptionHeight * 3 + kSliderBlockHeight * 4 + kFollowHeight * 3 + kCardPad * 6 + kPanelBottom);
    // The presets share the width as their names do, capsules of 34 points: each gets its name's width and an equal
    // share of what is left, so "Slowed + reverb" is whole (on 12 December, at equal widths, it read "Slowe...reverb").
    CGFloat edge = _cards ? 0 : side;
    CGFloat gap = kGrid, room = width - 2 * edge - gap * (_presets.count - 1), names = 0;
    NSMutableArray<NSNumber *> *natural = [NSMutableArray array];
    for (UIButton *preset in _presets) {
        CGFloat need = ceil([[preset titleForState:UIControlStateNormal] sizeWithAttributes:@{NSFontAttributeName: preset.titleLabel.font}].width) + 20;
        [natural addObject:@(need)];
        names += need;
    }
    CGFloat spare = (room - names) / MAX(1, _presets.count), x = edge;
    for (NSUInteger i = 0; i < _presets.count; i++) {
        // Short of room, each is shrunk in step and its words shrink to fit (minimumScaleFactor).
        CGFloat presetWidth = floor(spare >= 0 ? natural[i].doubleValue + spare : natural[i].doubleValue * room / MAX(1, names));
        _presets[i].frame = CGRectMake(x, 6, presetWidth, 34);
        _presets[i].layer.cornerRadius = 17;
        _presets[i].titleLabel.lineBreakMode = NSLineBreakByClipping;
        x += presetWidth + gap;
    }
    CGFloat y = kPresetHeight, hairline = 1 / MAX(self.traitCollection.displayScale, 1);
    BOOL follows = SGPlayerPitchFollowsSpeed();
    NSUInteger card = 0, drawn = 0, inCard = 0;
    CGFloat cardTop = 0;
    // A card is closed at the next group's name, and the last one after the last control.
    void (^closeCard)(NSUInteger, CGFloat, CGFloat) = ^(NSUInteger i, CGFloat top, CGFloat bottom) {
        if (i < self->_cards.count) self->_cards[i].frame = CGRectMake(0, top, width, bottom - top);
    };
    for (NSArray<UIView *> *line in @[@[_captions[0]], @[_boostName, _boostValue, _boost], @[_reverbName, _reverbValue, _reverb],
                                      @[_captions[1]], @[_speedName, _speedValue, _speed], @[_followName, _follow], @[_pitchName, _pitchValue, _pitch],
                                      @[_captions[2]], @[_effectsRow, _effectsRow], @[_fadePauseName, _fadePause]]) {
        if (_cards && line.count > 1) {
            BOOL folded = line[0] == _pitchName && follows;
            if (inCard++ && drawn < _lines.count) {
                UIView *between = _lines[drawn++];
                between.frame = CGRectMake(side, y, width - side, hairline);
                between.alpha = folded ? 0 : 1;
            }
        }
        if (line[0] == _effectsRow) {
            _effectsRow.frame = CGRectMake(0, y, width, kFollowHeight);
            _effectsChevron.frame = CGRectMake(width - side - 20, (kFollowHeight - 20) / 2, 20, 20);
            CGFloat nameWidth = MIN(ceil([_effectsName sizeThatFits:CGSizeMake(CGFLOAT_MAX, kFollowHeight)].width), width * 0.6);
            _effectsName.frame = CGRectMake(side, 0, nameWidth, kFollowHeight);
            CGFloat valueX = CGRectGetMaxX(_effectsName.frame) + kGrid;
            _effectsValue.frame = CGRectMake(valueX, 0, MAX(0, CGRectGetMinX(_effectsChevron.frame) - kGrid - valueX), kFollowHeight);
            y += kFollowHeight;
            continue;
        }
        if (line.count == 1) {
            if (_cards && line[0] != _captions[0]) {
                y += kCardPad;
                closeCard(card++, cardTop, y);
            }
            CGFloat inset = _cards ? kCaptionInset : side;
            line[0].frame = CGRectMake(inset, y + 8, width - 2 * inset, kCaptionHeight - 8);
            y += kCaptionHeight;
            if (_cards) {
                cardTop = y;
                y += kCardPad;
                inCard = 0;
            }
            continue;
        }
        if (line.count == 2) {
            CGSize toggle = [_follow sizeThatFits:CGSizeZero];
            line[1].frame = CGRectMake(width - side - toggle.width, y + roundf((kFollowHeight - toggle.height) / 2), toggle.width, toggle.height);
            line[0].frame = CGRectMake(side, y, MAX(0, CGRectGetMinX(line[1].frame) - kGrid - side), kFollowHeight);
            y += kFollowHeight;
            continue;
        }
        line[0].frame = CGRectMake(side, y + 4, width / 2 - side, 24);
        line[1].frame = CGRectMake(width / 2, y + 4, width / 2 - side, 24);
        line[2].frame = CGRectMake(side, y + 30, width - 2 * side, 36);
        [line[2] layoutIfNeeded];
        placeTick((UISlider *)line[2]);
        // Pitch folds away where it is while it follows speed: faded there, and what follows moves up over it.
        if (line[2] == _pitch && follows) continue;
        y += kSliderBlockHeight;
    }
    closeCard(card, cardTop, y + kCardPad);
    if (self.accessoryView) {
        self.accessoryView.frame = CGRectMake(0, self.bounds.size.height - kRowHeight, width, kRowHeight);
        [self.accessoryView setNeedsLayout];
        [self.accessoryView layoutIfNeeded];
    }
}

#pragma mark state

static float snappedSpeed(float value) {
    float speed = roundf(value / kSpeedStep) * kSpeedStep;
    return fabsf(speed - 1) < kSpeedStep * 0.6f ? 1 : speed;
}

static NSString *speedText(float speed) {
    return [NSString stringWithFormat:@"%.2f×", speed];
}

static NSString *pitchText(float pitch) {
    if (pitch == 0) return @"0";
    return [NSString stringWithFormat:@"%@%.0f", pitch > 0 ? @"+" : @"−", fabsf(pitch)];
}

static NSString *reverbText(float amount) {
    return [NSString stringWithFormat:@"%.0f%%", amount];
}

// The semitones a speed moves the pitch by while it follows, to a tenth (+3.9 at 1.25×, +12 at 2×).
static NSString *followedPitchText(float speed) {
    float semitones = roundf(12 * log2f(speed) * 10) / 10;
    if (semitones == 0) return nil;
    BOOL whole = semitones == roundf(semitones);
    return [NSString stringWithFormat:whole ? @"%@%.0f st" : @"%@%.1f st", semitones > 0 ? @"+" : @"−", fabsf(semitones)];
}

// What the row says beside its name: the speed, and the pitch where it is moved, set or followed.
static NSString *boostText(float decibels) {
    return decibels > 0 ? [NSString stringWithFormat:decibels == roundf(decibels) ? @"+%.0f dB" : @"+%.1f dB", decibels] : @"Off";
}

static NSString *summaryText(float speed, BOOL speedShown, float pitch, BOOL follows, float reverb, BOOL reverbOn, float boost) {
    NSMutableArray<NSString *> *changed = [NSMutableArray array];
    if (boost > 0) [changed addObject:boostText(boost)];
    if (speedShown && speed != 1) [changed addObject:speedText(speed)];
    NSString *moved = follows ? (speedShown ? followedPitchText(speed) : nil) : pitch != 0 ? [pitchText(pitch) stringByAppendingString:@" st"] : nil;
    if (moved) [changed addObject:moved];
    if (reverbOn) [changed addObject:reverbText(reverb)];
    return changed.count ? [changed componentsJoinedByString:@"  "] : nil;
}

// What the player and the pitch say now, onto the controls (not while a finger is on one).
- (void)refresh {
    BOOL speedAllowed = SGPlayerSpeedAllowed(), pitchAvailable = SGPlayerPitchAvailable();
    if (!_speed.tracking) _shownSpeed = snappedSpeed(SGPlayerSpeed());
    if (!_pitch.tracking) _shownPitch = SGPlayerPitch();
    if (!_reverb.tracking) _shownReverb = SGDSPNumber(SGKeyDSPReverbAmount);
    if (!_boost.tracking) _shownBoost = (float)SGBoostGainDB();
    BOOL boostable = SGBoostReachable();
    _boost.value = _shownBoost;
    _boost.enabled = boostable;
    _boost.alpha = boostable ? 1 : 0.4;
    _speed.value = _shownSpeed;
    _pitch.value = _shownPitch;
    _reverb.value = _shownReverb;
    _speed.enabled = speedAllowed;
    _pitch.enabled = pitchAvailable;
    _speed.alpha = speedAllowed ? 1 : 0.4;
    // It only means anything where speed applies, so elsewhere it is off and cannot be turned on.
    _follow.on = SGPlayerPitchFollowsSpeed();
    _follow.enabled = speedAllowed;
    _followName.alpha = speedAllowed ? 1 : 0.4;
    _effectsValue.text = SGDSPSummary();
    _effectsRow.accessibilityValue = _effectsValue.text;
    _fadePause.on = SGPlayerFadeOnPause();
    [self showValues];
}

- (void)showValues {
    BOOL speedAllowed = SGPlayerSpeedAllowed(), pitchAvailable = SGPlayerPitchAvailable();
    [UIView performWithoutAnimation:^{
        [_speedValue setTitle:speedAllowed ? speedText(_shownSpeed) : @"Unavailable here" forState:UIControlStateNormal];
        [_pitchValue setTitle:pitchAvailable ? [pitchText(_shownPitch) stringByAppendingString:_shownPitch ? @" st" : @""] : @"Unavailable" forState:UIControlStateNormal];
        [_reverbValue setTitle:reverbText(_shownReverb) forState:UIControlStateNormal];
        [_boostValue setTitle:_boost.enabled ? boostText(_shownBoost) : @"Unavailable here" forState:UIControlStateNormal];
        [_boostValue layoutIfNeeded];
        [_speedValue layoutIfNeeded];
        [_pitchValue layoutIfNeeded];
        [_reverbValue layoutIfNeeded];
    }];
    _speedValue.enabled = speedAllowed && _shownSpeed != 1;
    _pitchValue.enabled = pitchAvailable && _shownPitch != 0;
    _reverbValue.enabled = _shownReverb != 0;
    _boostValue.enabled = _boost.enabled && _shownBoost > 0;
    _boost.accessibilityValue = boostText(_shownBoost);
    BOOL follows = SGPlayerPitchFollowsSpeed();
    NSString *followed = follows ? followedPitchText(_shownSpeed) : nil;
    _speed.accessibilityValue = !speedAllowed ? @"Unavailable" : followed ? [NSString stringWithFormat:@"%@, pitch %@", speedText(_shownSpeed), followed] : speedText(_shownSpeed);
    _pitch.accessibilityValue = _shownPitch == 0 ? @"Original pitch" : [NSString stringWithFormat:@"%.0f semitones %@", fabsf(_shownPitch), _shownPitch > 0 ? @"up" : @"down"];
    _reverb.accessibilityValue = reverbText(_shownReverb);
    SGSoundPreset current = SGCurrentSoundPreset();
    for (UIButton *button in _presets) {
        BOOL chosen = button.tag == current;
        button.backgroundColor = chosen && _cards ? SGStarlight() : [UIColor colorWithWhite:1 alpha:chosen ? 0.24 : 0.08];
        button.selected = chosen;
        button.enabled = speedAllowed;
        button.alpha = speedAllowed ? 1 : 0.4;
        button.accessibilityTraits = UIAccessibilityTraitButton | (chosen ? UIAccessibilityTraitSelected : 0);
    }

    NSString *summary = summaryText(_shownSpeed, YES, _shownPitch, follows, _shownReverb, SGDSPSwitch(SGKeyDSPReverb), _shownBoost);
    _summary.text = sg_open ? nil : summary;
    _row.accessibilityLabel = summary ? [@"Sound, " stringByAppendingString:[summary stringByReplacingOccurrencesOfString:@"  " withString:@", "]] : @"Sound";
    _row.accessibilityValue = sg_open ? @"Expanded" : @"Collapsed";
    _chevron.transform = sg_open ? CGAffineTransformMakeRotation(M_PI) : CGAffineTransformIdentity;
    BOOL showsPanel = sg_open || self.panelOnly;
    _panel.alpha = showsPanel ? 1 : 0;
    _panel.accessibilityElementsHidden = !showsPanel;
    for (UIView *view in @[_pitchName, _pitchValue]) view.alpha = follows ? 0 : 1;
    _pitch.alpha = follows ? 0 : SGPlayerPitchAvailable() ? 1 : 0.4;
    for (UIView *view in @[_pitchName, _pitchValue, _pitch]) view.accessibilityElementsHidden = follows;
    [NSNotificationCenter.defaultCenter postNotificationName:SGSpeedPitchChangedNotification object:nil
                                                    userInfo:summary ? @{@"summary": summary} : nil];
}

#pragma mark actions

- (void)rowHighlight {
    _row.backgroundColor = [UIColor colorWithWhite:1 alpha:0.08];
}

- (void)rowUnhighlight {
    [UIView animateWithDuration:0.2 animations:^{ _row.backgroundColor = UIColor.clearColor; }];
}

- (void)resize {
    UITableView *table = self.table;
    CGRect frame = self.frame;
    frame.size.height = [self desiredHeight];
    BOOL inTable = table && !self.panelOnly;
    animateOpen(^{
        if (inTable) {
            [table beginUpdates];
            self.frame = frame;
            if (self.inFooter) table.tableFooterView = self;
            else table.tableHeaderView = self;
        }
        [self showValues];
        [self setNeedsLayout];
        [self layoutIfNeeded];
        if (inTable) [table endUpdates];
    }, ^(BOOL finished) {
        if (sg_open && inTable) [table scrollRectToVisible:[table convertRect:self.bounds fromView:self] animated:YES];
    });
    if (!inTable) return;
    [table invalidateIntrinsicContentSize];
    UIView *sheet = table.superview;
    for (int i = 0; sheet && i < 4; i++, sheet = sheet.superview) [sheet setNeedsLayout];
}

- (void)toggle {
    sg_open = !sg_open;
    if (sg_open) [self refresh];
    [self resize];
    UITableView *table = self.table;
    UIAccessibilityPostNotification(UIAccessibilityLayoutChangedNotification, sg_open ? _speed : nil);
    SGLog(@"speed and pitch: speed and pitch %@, table %.0f tall showing %.0f", sg_open ? @"opened" : @"closed", table.contentSize.height, table.bounds.size.height);
}

- (void)followChanged {
    SGSetPlayerPitchFollowsSpeed(_follow.on);
    _shownPitch = SGPlayerPitch();
    _pitch.value = _shownPitch;
    [self resize];
    UIAccessibilityPostNotification(UIAccessibilityLayoutChangedNotification, nil);
    SGLog(@"speed and pitch: pitch %@ speed at %.2fx", SGPlayerPitchFollowsSpeed() ? @"follows" : @"no longer follows", _shownSpeed);
}

- (void)presetTapped:(UIButton *)button {
    if (!SGApplySoundPreset((SGSoundPreset)button.tag)) return;
    SGPlayFeedback(SGFeedbackDetent);
    _speedPending = NO;
    [self refresh];
    // Pitch folds away or comes back with the switch, so the panel takes its new height.
    [self resize];
}

// Audio Lab for the song playing, over the sheet: what is changed there is kept with the song (SGSongSound.h).
- (void)openEffects {
    UIViewController *top = SGTopController();
    if (!top) return;
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:SGDSPSongPage()];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    SGStyleSheetBar(nav);
    [top presentViewController:nav animated:YES completion:nil];
    SGLog(@"song sound: Audio Lab opened for %@ from the Sound panel (%@)", SGSongSoundCurrentURI() ?: @"no song", SGDSPSummary());
}

- (void)effectsHighlight {
    _effectsRow.backgroundColor = [UIColor colorWithWhite:1 alpha:0.08];
}

- (void)effectsUnhighlight {
    [UIView animateWithDuration:0.2 animations:^{ self->_effectsRow.backgroundColor = UIColor.clearColor; }];
}

// An edit settled, here or in Audio Lab over the panel: the row says what the song's effects are now.
- (void)songSoundSaved {
    _effectsValue.text = SGDSPSummary();
    _effectsRow.accessibilityValue = _effectsValue.text;
}

// Another song's sound took the controls (or this one's was reset): the sliders show it.
- (void)songSoundLoaded {
    _speedPending = NO;
    [self refresh];
    [self setNeedsLayout];
}

- (void)fadePauseChanged {
    SGSetPlayerFadeOnPause(_fadePause.on);
}

- (void)sendSpeed {
    _speedPending = NO;
    _speedSentAt = CACurrentMediaTime();
    SGSetPlayerSpeed(_shownSpeed);
}

- (void)sliderMoved:(UISlider *)slider {
    if (slider == _speed) {
        float speed = snappedSpeed(slider.value);
        if (speed == _shownSpeed) return;
        if (speed == 1 || _shownSpeed == 1) SGPlayFeedback(SGFeedbackDetent);
        _shownSpeed = speed;
        NSTimeInterval wait = kSpeedInterval - (CACurrentMediaTime() - _speedSentAt);
        if (wait <= 0) [self sendSpeed];
        else if (!_speedPending) {
            _speedPending = YES;
            __weak SGSpeedPitchView *weakSelf = self;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(wait * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                SGSpeedPitchView *view = weakSelf;
                if (view && view->_speedPending) [view sendSpeed];
            });
        }
    } else if (slider == _pitch) {
        float pitch = roundf(slider.value);
        if (pitch == _shownPitch) return;
        if (pitch == 0 || _shownPitch == 0) SGPlayFeedback(SGFeedbackDetent);
        _shownPitch = pitch;
        SGSetPlayerPitch(pitch);
    } else if (slider == _boost) {
        // Half a decibel a step; live as it is dragged, kept until changed.
        float decibels = roundf(slider.value * 2) / 2;
        if (decibels == _shownBoost) return;
        if (decibels == 0 || _shownBoost == 0) SGPlayFeedback(SGFeedbackDetent);
        _shownBoost = decibels;
        SGBoostSetGainDB(decibels);
    } else {
        float amount = roundf(slider.value);
        if (amount == _shownReverb) return;
        if (amount == 0 || _shownReverb == 0) SGPlayFeedback(SGFeedbackDetent);
        _shownReverb = amount;
        SGDSPSetReverbAmount(amount);
    }
    [self showValues];
}

- (void)sliderReleased:(UISlider *)slider {
    [self letSwipesGo];
    if (slider == _speed) {
        slider.value = _shownSpeed;
        if (_speedPending || snappedSpeed(SGPlayerSpeed()) != _shownSpeed) [self sendSpeed];
    } else if (slider == _pitch) {
        slider.value = _shownPitch;
    } else if (slider == _boost) {
        slider.value = _shownBoost;
        SGLog(@"boost: set to %@ from the Sound panel", boostText(_shownBoost));
    } else {
        slider.value = _shownReverb;
    }
    SGPlayerSaveSongSpeedPitchIfKept();
}

- (void)resetSpeed {
    _shownSpeed = 1;
    [self sendSpeed];
    [_speed setValue:1 animated:YES];
    [self showValues];
}

- (void)resetPitch {
    _shownPitch = 0;
    SGSetPlayerPitch(0);
    [_pitch setValue:0 animated:YES];
    [self showValues];
}

- (void)resetBoost {
    _shownBoost = 0;
    SGBoostSetGainDB(0);
    [_boost setValue:0 animated:YES];
    [self showValues];
}

- (void)resetReverb {
    _shownReverb = 0;
    SGDSPSetReverbAmount(_shownReverb);
    [_reverb setValue:_shownReverb animated:YES];
    [self showValues];
}

@end

#pragma mark - the sliders for a menu of a look's own

CGFloat SGSpeedPitchPanelHeight(void) {
    return panelHeight(YES);
}

UIView *SGSpeedPitchPanelMake(void) {
    SGSpeedPitchView *panel = [[SGSpeedPitchView alloc] initWithFrame:CGRectMake(0, 0, 320, SGSpeedPitchPanelHeight())];
    panel.panelOnly = YES;
    [panel refresh];
    return panel;
}

NSString *SGSpeedPitchSummary(void) {
    return summaryText(snappedSpeed(SGPlayerSpeed()), SGPlayerSpeedAllowed(), SGPlayerPitch(), SGPlayerPitchFollowsSpeed(),
                       SGDSPNumber(SGKeyDSPReverbAmount), SGDSPSwitch(SGKeyDSPReverb), (float)SGBoostGainDB());
}

#pragma mark - the player's more button

@interface SGMoreTapWatcher : NSObject <UIGestureRecognizerDelegate>
@end

@implementation SGMoreTapWatcher
- (void)tapped {
    sg_moreTappedAt = CACurrentMediaTime();
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)recognizer shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    return YES;
}
@end

void SGPlayerMenuWatchMoreButton(UIView *button) {
    if (!button || objc_getAssociatedObject(button, &kWatchedKey)) return;
    static SGMoreTapWatcher *watcher;
    if (!watcher) watcher = [SGMoreTapWatcher new];
    objc_setAssociatedObject(button, &kWatchedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if ([button isKindOfClass:UIControl.class]) {
        [(UIControl *)button addTarget:watcher action:@selector(tapped) forControlEvents:UIControlEventTouchUpInside | UIControlEventPrimaryActionTriggered];
    }
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:watcher action:@selector(tapped)];
    tap.cancelsTouchesInView = NO;
    tap.delaysTouchesEnded = NO;
    tap.delegate = watcher;
    [button addGestureRecognizer:tap];
}

#pragma mark - the menu

static BOOL presentedFromPlayer(UIViewController *menu) {
    UIViewController *presenter = menu.navigationController.presentingViewController ?: menu.presentingViewController;
    for (UIViewController *vc = presenter; vc; vc = vc.parentViewController) {
        if ([NSStringFromClass(vc.class) containsString:@"NowPlaying"]) return YES;
    }
    return NO;
}

static void logStructure(UIView *view, int depth, NSMutableString *out) {
    if (depth > 6 || out.length > 3000) return;
    [out appendFormat:@"\n%*s%@ %@", depth * 2, "", NSStringFromClass(view.class), NSStringFromCGRect(view.frame)];
    for (UIView *child in view.subviews) {
        if ([child isKindOfClass:UITableViewCell.class]) {
            [out appendFormat:@"\n%*scell %@", (depth + 1) * 2, "", NSStringFromCGRect(child.frame)];
            continue;
        }
        logStructure(child, depth + 1, out);
    }
}

static UITableView *findTable(UIView *root, int depth) {
    if ([root isKindOfClass:UITableView.class]) return (UITableView *)root;
    if (depth > 5) return nil;
    for (UIView *child in root.subviews) {
        UITableView *table = findTable(child, depth + 1);
        if (table) return table;
    }
    return nil;
}

static BOOL isPlayerMenu(UIViewController *menu) {
    NSNumber *decided = objc_getAssociatedObject(menu, &kDecidedKey);
    if (decided) return decided.boolValue;
    BOOL tapped = sg_moreTappedAt && CACurrentMediaTime() - sg_moreTappedAt < kMenuAfterTap;
    BOOL fromPlayer = presentedFromPlayer(menu);
    BOOL ours = tapped || fromPlayer;
    if (tapped) sg_moreTappedAt = 0;
    objc_setAssociatedObject(menu, &kDecidedKey, @(ours), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    UIViewController *presenter = menu.navigationController.presentingViewController ?: menu.presentingViewController;
    SGLog(@"speed and pitch: a context menu, %@ (tapped %d, presented by %@)", ours ? @"the player's" : @"not the player's", tapped,
          presenter ? NSStringFromClass(presenter.class) : @"nothing");
    return ours;
}

BOOL SGSpeedPitchMenuIsPlayer(UIViewController *menu) {
    return menu && isPlayerMenu(menu);
}

BOOL SGSpeedPitchMenuSetAccessory(UIViewController *menu, UIView *accessory) {
    if (!menu || !accessory) return NO;
    SGSpeedPitchView *block = objc_getAssociatedObject(menu, &kBlockKey);
    if (!block) {
        UITableView *table = findTable(menu.viewIfLoaded, 0);
        if (!table) return NO;
        BOOL headerFree = !table.tableHeaderView || table.tableHeaderView.bounds.size.height < 1;
        BOOL footerFree = !table.tableFooterView || table.tableFooterView.bounds.size.height < 1;
        if (!headerFree && !footerFree) return NO;
    }
    objc_setAssociatedObject(menu, &kAccessoryKey, accessory, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [block setAccessoryView:accessory];
    return YES;
}

#pragma mark - Spotify's rows

static NSInteger rowCount(UITableView *table) {
    NSInteger rows = 0;
    for (NSInteger section = 0; section < table.numberOfSections; section++) rows += [table numberOfRowsInSection:section];
    return rows;
}

static BOOL spinning(UIView *view, int depth) {
    if ([view isKindOfClass:UIActivityIndicatorView.class]) return ((UIActivityIndicatorView *)view).isAnimating && !view.isHidden && view.alpha > 0.01;
    if (depth > 6) return NO;
    for (UIView *child in view.subviews) {
        if (spinning(child, depth + 1)) return YES;
    }
    return NO;
}

// Once, when the rows are first seen, and said only when they were late.
static void noteRows(UIViewController *menu, UITableView *table) {
    NSNumber *shownAt = objc_getAssociatedObject(menu, &kShownAtKey);
    if (!shownAt || objc_getAssociatedObject(menu, &kRowsInKey) || !table || rowCount(table) == 0) return;
    objc_setAssociatedObject(menu, &kRowsInKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSTimeInterval after = CACurrentMediaTime() - shownAt.doubleValue;
    if (after > 0.5) SGLog(@"speed and pitch: Spotify's rows came in %.1f s after the menu appeared", after);
}

static void watchRows(UIViewController *menu) {
    if (objc_getAssociatedObject(menu, &kShownAtKey)) return;
    objc_setAssociatedObject(menu, &kShownAtKey, @(CACurrentMediaTime()), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    UITableView *table = findTable(menu.view, 0);
    if (table && rowCount(table)) {
        objc_setAssociatedObject(menu, &kRowsInKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }
    __weak UIViewController *weakMenu = menu;
    for (NSNumber *wait in @[@2, @6, @15, @40]) {
        CFTimeInterval due = CACurrentMediaTime() + wait.doubleValue;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(wait.doubleValue * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            UIViewController *shown = weakMenu;
            if (!shown.viewIfLoaded.window || objc_getAssociatedObject(shown, &kRowsInKey)) return;
            UITableView *rows = findTable(shown.view, 0);
            noteRows(shown, rows);
            if (objc_getAssociatedObject(shown, &kRowsInKey)) return;
            SGLog(@"speed and pitch: no rows of Spotify's %@ s after the menu appeared (this check ran %.2f s late), spinner %@, table %.0fx%.0f holding %.0f",
                  wait, CACurrentMediaTime() - due, spinning(shown.view, 0) ? @"spinning" : @"not spinning",
                  rows.bounds.size.width, rows.bounds.size.height, rows.contentSize.height);
        });
    }
}

static void install(UIViewController *menu) {
    UIView *root = menu.viewIfLoaded;
    if (!root || !isPlayerMenu(menu)) return;
    UITableView *table = findTable(root, 0);
    SGSpeedPitchView *block = objc_getAssociatedObject(menu, &kBlockKey);
    if (!table) {
        static int logged;
        if (logged++ < 3) SGLog(@"speed and pitch: no table in %@, speed and pitch left out", NSStringFromClass(menu.class));
        return;
    }
    CGFloat width = table.bounds.size.width;
    if (width <= 0) return;
    if (!block) {
        static BOOL described;
        if (!described) {
            described = YES;
            NSMutableString *structure = [NSMutableString string];
            logStructure(root, 0, structure);
            SGLog(@"speed and pitch: table %@ header %@ footer %@, structure:%@", NSStringFromClass(table.class),
                  table.tableHeaderView ? NSStringFromClass(table.tableHeaderView.class) : @"none",
                  table.tableFooterView ? NSStringFromClass(table.tableFooterView.class) : @"none", structure);
        }
        BOOL headerFree = !table.tableHeaderView || table.tableHeaderView.bounds.size.height < 1;
        BOOL footerFree = !table.tableFooterView || table.tableFooterView.bounds.size.height < 1;
        if (!headerFree && !footerFree) {
            SGLog(@"speed and pitch: the table's header and footer are both Spotify's, speed and pitch left out");
            objc_setAssociatedObject(menu, &kDecidedKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            return;
        }
        block = [[SGSpeedPitchView alloc] initWithFrame:CGRectMake(0, 0, width, [SGSpeedPitchView heightOpen:sg_open])];
        block.inFooter = !headerFree;
        [block setAccessoryView:objc_getAssociatedObject(menu, &kAccessoryKey)];
        block.table = table;
        objc_setAssociatedObject(menu, &kBlockKey, block, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (block.inFooter) table.tableFooterView = block;
        else table.tableHeaderView = block;
        [table invalidateIntrinsicContentSize];
        return;
    }
    noteRows(menu, table);
    // Spotify replaced the view, or the table changed width: put it back at the table's width.
    UIView *placed = block.inFooter ? table.tableFooterView : table.tableHeaderView;
    if (placed != block) {
        static int logged;
        if (logged++ < 3) SGLog(@"speed and pitch: the table's %@ became %@, speed and pitch put back", block.inFooter ? @"footer" : @"header",
                                placed ? NSStringFromClass(placed.class) : @"nothing");
    }
    if (placed != block || fabs(block.frame.size.width - width) > 0.5) {
        block.frame = CGRectMake(0, block.frame.origin.y, width, [SGSpeedPitchView heightOpen:sg_open]);
        if (block.inFooter) table.tableFooterView = block;
        else table.tableHeaderView = block;
        [table invalidateIntrinsicContentSize];
    }
}

%hook _TtC24ContextMenu_InternalImpl25ContextMenuViewController
- (void)viewDidLayoutSubviews {
    %orig;
    install((UIViewController *)self);
}

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    SGSpeedPitchView *block = objc_getAssociatedObject(self, &kBlockKey);
    [block refresh];
    if (block) watchRows((UIViewController *)self);
}
%end

%ctor {
    %init;
    SGRequireClasses(@[@"_TtC24ContextMenu_InternalImpl25ContextMenuViewController"]);
}
