#import <objc/runtime.h>
#import "Core/SGCore.h"
#import "Settings/SGVesperArt.h"
#import "Redesigned/Kit/SGRKit.h"
#import "SGRPlayerMenu.h"
#import "SGROptionsGroups.h"

const CGFloat SGRPlayerMenuWidth = 440;

// The sheet: its corners concentric with the screen's, its content inset from them.
static const CGFloat kSheetCorner = 34, kPad = 14, kGrabberTop = 8, kGrabberHeight = 5, kGrabberGap = 12;
// The header: a cover, a name and who.
static const CGFloat kCover = 50, kCoverCorner = 9, kHeaderBottom = 10;
// The big buttons.
static const CGFloat kTileHeight = 62, kTileGap = 8;
// Groups and their rows.
static const CGFloat kGroupCorner = 18, kGroupGap = 8, kGroupTitleHeight = 24, kRowHeight = 46;
static const CGFloat kRowLead = 14, kGlyphBox = 22, kTextAfterGlyph = 12, kRowTrail = 14, kChevronBox = 14;
// A page's own top bar: its back button and its name.
static const CGFloat kNavHeight = 46, kBackSide = 34;
static const CGFloat kLoadingHeight = 96;

static UIColor *groupFill(void) {
    return [UIColor colorWithWhite:1 alpha:0.07];
}

static UIColor *pressedFill(void) {
    return [UIColor colorWithWhite:1 alpha:0.14];
}

static UIFont *rowFont(void) {
    return SGRFont(UIFontTextStyleBody, UIFontWeightRegular, UIContentSizeCategoryExtraLarge);
}

static UIFont *valueFont(void) {
    return SGRFont(UIFontTextStyleSubheadline, UIFontWeightRegular, UIContentSizeCategoryExtraLarge);
}

// The song's name at the top and a page's, in Vesper's lettering, as every pop-up's title is.
static UIFont *titleFont(void) {
    UIFont *font = SGRDisplayFont(UIFontTextStyleHeadline, UIFontWeightHeavy, UIContentSizeCategoryExtraLarge);
    return [font fontWithSize:font.pointSize + 4];
}

static UIFont *groupTitleFont(void) {
    return SGRFont(UIFontTextStyleFootnote, UIFontWeightSemibold, UIContentSizeCategoryExtraLarge);
}

static UIFont *tileFont(void) {
    return SGRFont(UIFontTextStyleFootnote, UIFontWeightMedium, UIContentSizeCategoryLarge);
}

static CGFloat hairline(UIView *view) {
    return 1 / MAX(view.traitCollection.displayScale, 1);
}

static UIImage *symbolNamed(NSString *name, CGFloat size, UIImageSymbolWeight weight) {
    return [UIImage systemImageNamed:name withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:size weight:weight]];
}

// A symbol keeps the size it was made at; a picture of Spotify's is fitted to the box.
static void placeGlyph(UIImageView *glyph, CGRect box) {
    glyph.contentMode = glyph.image.isSymbolImage ? UIViewContentModeCenter : UIViewContentModeScaleAspectFit;
    glyph.frame = glyph.image.isSymbolImage ? box : CGRectInset(box, 1, 1);
}

@implementation SGRPlayerMenuItem
+ (instancetype)itemWithTitle:(NSString *)title image:(UIImage *)image action:(void (^)(void))action {
    SGRPlayerMenuItem *item = [self new];
    item.title = title;
    item.image = image;
    item.action = action;
    return item;
}

- (BOOL)opens {
    return !self.on && (self.children.count || self.makeExpansion || self.pageSections.count);
}
@end

@implementation SGRPlayerMenuSection
+ (instancetype)sectionWithItems:(NSArray<SGRPlayerMenuItem *> *)items tiles:(BOOL)tiles {
    SGRPlayerMenuSection *section = [self new];
    section.items = items;
    section.tiles = tiles;
    return section;
}

+ (instancetype)sectionWithTitle:(NSString *)title items:(NSArray<SGRPlayerMenuItem *> *)items {
    SGRPlayerMenuSection *section = [self new];
    section.title = title;
    section.items = items;
    return section;
}
@end

#pragma mark - a row

@class SGRPlayerMenuCard;

@interface SGROptionsRow : UIControl
@property (nonatomic, readonly) SGRPlayerMenuItem *item;
- (instancetype)initWithItem:(SGRPlayerMenuItem *)item;
- (void)showValue:(NSString *)value;
- (void)showSelected:(BOOL)selected;
@property (nonatomic, readonly) UISwitch *toggle;
@end

@implementation SGROptionsRow {
    UIView *_highlight;
    UIImageView *_glyph, *_trail;
    UILabel *_title, *_value;
}

- (instancetype)initWithItem:(SGRPlayerMenuItem *)item {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    _item = item;
    UIColor *color = item.destructive ? UIColor.systemRedColor : SGRPrimary();
    _highlight = [UIView new];
    _highlight.backgroundColor = pressedFill();
    _highlight.alpha = 0;
    _highlight.userInteractionEnabled = NO;
    [self addSubview:_highlight];
    // Every row has its symbol: the caller's, else one for its words (SGROptionsGroups.m), else a plain one.
    NSString *named = item.image ? nil : SGROptionsSymbolFor(item.title);
    if (!item.image && !named && item.title.length) SGLog(@"options sheet: \"%@\" has no symbol of its own, given the plain one", item.title);
    UIImage *image = item.image ?: symbolNamed(named ?: SGROptionsFallbackSymbol, 17, UIImageSymbolWeightRegular);
    if (image) {
        _glyph = [[UIImageView alloc] initWithImage:[image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]];
        _glyph.tintColor = color;
        _glyph.userInteractionEnabled = NO;
        [self addSubview:_glyph];
    }
    _title = [UILabel new];
    _title.font = rowFont();
    _title.textColor = color;
    _title.numberOfLines = 1;
    _title.lineBreakMode = NSLineBreakByTruncatingTail;
    _title.adjustsFontSizeToFitWidth = YES;
    _title.minimumScaleFactor = 0.85;
    _title.text = item.title;
    _title.userInteractionEnabled = NO;
    [self addSubview:_title];
    _value = [UILabel new];
    _value.font = valueFont();
    _value.textColor = SGRSecondary();
    _value.textAlignment = NSTextAlignmentRight;
    _value.lineBreakMode = NSLineBreakByTruncatingTail;
    _value.text = item.subtitle;
    _value.userInteractionEnabled = NO;
    [self addSubview:_value];
    if (item.on) {
        _toggle = [UISwitch new];
        _toggle.on = item.on.boolValue;
        _toggle.onTintColor = SGRAccent();
        _toggle.accessibilityLabel = item.title;
        [_toggle addTarget:self action:@selector(toggled) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_toggle];
    } else if (item.opens || item.selected) {
        _trail = [[UIImageView alloc] initWithImage:item.opens ? symbolNamed(@"chevron.right", 13, UIImageSymbolWeightSemibold)
                                                                : symbolNamed(@"checkmark", 15, UIImageSymbolWeightSemibold)];
        _trail.tintColor = item.opens ? [UIColor colorWithWhite:1 alpha:0.3] : SGRAccent();
        _trail.contentMode = UIViewContentModeCenter;
        _trail.userInteractionEnabled = NO;
        [self addSubview:_trail];
    }
    self.enabled = !item.disabled;
    self.alpha = item.disabled ? 0.4 : 1;
    self.isAccessibilityElement = !_toggle;
    self.accessibilityTraits = UIAccessibilityTraitButton | (item.disabled ? UIAccessibilityTraitNotEnabled : 0) |
                               (item.selected ? UIAccessibilityTraitSelected : 0);
    self.accessibilityLabel = item.title;
    self.accessibilityValue = item.subtitle;
    return self;
}

- (void)toggled {
    self.item.on = @(_toggle.on);
    [[UISelectionFeedbackGenerator new] selectionChanged];
    if (self.item.action) self.item.action();
}

- (void)showValue:(NSString *)value {
    _value.text = value;
    self.accessibilityValue = value;
    [self setNeedsLayout];
}

- (void)showSelected:(BOOL)selected {
    self.item.selected = selected;
    if (!_trail && selected) {
        _trail = [[UIImageView alloc] initWithImage:symbolNamed(@"checkmark", 15, UIImageSymbolWeightSemibold)];
        _trail.tintColor = SGRAccent();
        _trail.contentMode = UIViewContentModeCenter;
        _trail.userInteractionEnabled = NO;
        [self addSubview:_trail];
    }
    if (!self.item.opens) _trail.hidden = !selected;
    self.accessibilityTraits = selected ? self.accessibilityTraits | UIAccessibilityTraitSelected
                                        : self.accessibilityTraits & ~UIAccessibilityTraitSelected;
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect bounds = self.bounds;
    CGFloat height = bounds.size.height, width = bounds.size.width;
    _highlight.frame = bounds;
    CGFloat x = kRowLead;
    if (_glyph) {
        placeGlyph(_glyph, CGRectMake(x, round((height - kGlyphBox) / 2), kGlyphBox, kGlyphBox));
        x += kGlyphBox + kTextAfterGlyph;
    }
    CGFloat right = width - kRowTrail;
    if (_toggle) {
        CGSize size = _toggle.intrinsicContentSize;
        _toggle.frame = CGRectMake(right - size.width, round((height - size.height) / 2), size.width, size.height);
        right -= size.width + 10;
    } else if (_trail && !_trail.hidden) {
        _trail.frame = CGRectMake(right - kChevronBox, round((height - kChevronBox) / 2), kChevronBox, kChevronBox);
        right -= kChevronBox + 8;
    }
    // The name first, whole: the value gets the room left, and when both do not fit, at most 45% of the row,
    // cut short at its end.
    CGFloat room = MAX(0, right - x);
    CGFloat titleWidth = MIN(room, ceil([_title sizeThatFits:CGSizeMake(CGFLOAT_MAX, height)].width));
    CGFloat valueWidth = 0;
    if (_value.text.length) {
        CGFloat wanted = ceil([_value sizeThatFits:CGSizeMake(CGFLOAT_MAX, height)].width);
        valueWidth = titleWidth + 12 + wanted <= room ? wanted : MIN(wanted, MAX(room - titleWidth - 12, room * 0.45));
        titleWidth = MIN(titleWidth, MAX(0, room - 12 - valueWidth));
    }
    _title.frame = CGRectMake(x, 0, titleWidth, height);
    _value.frame = CGRectMake(right - valueWidth, 0, valueWidth, height);
    _value.hidden = valueWidth < 24;
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    if (highlighted) _highlight.alpha = 1;
    else [UIView animateWithDuration:0.25 delay:0 options:UIViewAnimationOptionAllowUserInteraction animations:^{ self->_highlight.alpha = 0; } completion:nil];
}

@end

#pragma mark - a big button

@interface SGROptionsTile : UIControl
@property (nonatomic, readonly) SGRPlayerMenuItem *item;
- (instancetype)initWithItem:(SGRPlayerMenuItem *)item;
@end

@implementation SGROptionsTile {
    UIImageView *_glyph;
    UILabel *_title;
}

- (instancetype)initWithItem:(SGRPlayerMenuItem *)item {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    _item = item;
    self.backgroundColor = groupFill();
    self.layer.cornerRadius = kGroupCorner;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    UIImage *image = item.image;
    if (image.isSymbolImage) image = [image imageByApplyingSymbolConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:19 weight:UIImageSymbolWeightMedium]];
    _glyph = [[UIImageView alloc] initWithImage:[image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]];
    _glyph.tintColor = SGRPrimary();
    _title = [UILabel new];
    _title.font = tileFont();
    _title.textColor = SGRPrimary();
    _title.textAlignment = NSTextAlignmentCenter;
    _title.adjustsFontSizeToFitWidth = YES;
    _title.minimumScaleFactor = 0.8;
    _title.text = item.title;
    for (UIView *view in @[_glyph, _title]) {
        view.userInteractionEnabled = NO;
        [self addSubview:view];
    }
    self.enabled = !item.disabled;
    self.alpha = item.disabled ? 0.4 : 1;
    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    self.accessibilityLabel = item.title;
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect bounds = self.bounds;
    placeGlyph(_glyph, CGRectMake(round((bounds.size.width - 24) / 2), 10, 24, 24));
    _title.frame = CGRectMake(6, 37, bounds.size.width - 12, 18);
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [UIView animateWithDuration:highlighted ? 0.08 : 0.3 delay:0 options:UIViewAnimationOptionAllowUserInteraction | UIViewAnimationOptionBeginFromCurrentState animations:^{
        self.backgroundColor = highlighted ? pressedFill() : groupFill();
        self.transform = highlighted && !SGRReduceMotion() ? CGAffineTransformMakeScale(0.96, 0.96) : CGAffineTransformIdentity;
    } completion:nil];
}

@end

// The big buttons side by side, as wide as the row they are in.
@interface SGROptionsTiles : UIView
@end

@implementation SGROptionsTiles
- (void)layoutSubviews {
    [super layoutSubviews];
    NSUInteger count = self.subviews.count;
    if (!count) return;
    CGFloat width = (self.bounds.size.width - kTileGap * (count - 1)) / count;
    [self.subviews enumerateObjectsUsingBlock:^(UIView *tile, NSUInteger i, BOOL *stop) {
        // Bounds and centre: a tile pressed is scaled.
        tile.bounds = CGRectMake(0, 0, width, kTileHeight);
        tile.center = CGPointMake(i * (width + kTileGap) + width / 2, kTileHeight / 2);
    }];
}
@end

#pragma mark - a page

// One page of the sheet: the first (the header, the big buttons, the groups) or one a row opened (a top bar with
// its back button, then its groups). Its views are laid out from a plan of blocks in order.
@interface SGROptionsPage : UIView
@property (nonatomic, copy) NSString *key;          // the row it was opened from; nil for the first
@property (nonatomic, readonly) UIScrollView *scroll;
@property (nonatomic, strong) UIView *nav;
@property (nonatomic, strong) NSMutableArray<UIView *> *blocks;   // header, tiles, group titles, groups, in order
@property (nonatomic, strong) NSMapTable<UIView *, NSNumber *> *heights;   // fixed heights (embeds, titles)
- (CGFloat)contentHeightForWidth:(CGFloat)width;
@end

@implementation SGROptionsPage

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    _scroll = [UIScrollView new];
    _scroll.showsHorizontalScrollIndicator = NO;
    _scroll.alwaysBounceVertical = YES;
    _scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [self addSubview:_scroll];
    _blocks = [NSMutableArray array];
    _heights = [NSMapTable weakToStrongObjectsMapTable];
    return self;
}

- (void)addBlock:(UIView *)block height:(CGFloat)height {
    [_blocks addObject:block];
    [_heights setObject:@(height) forKey:block];
    [_scroll addSubview:block];
}

- (CGFloat)heightOf:(UIView *)block width:(CGFloat)width {
    NSNumber *fixed = [_heights objectForKey:block];
    if (fixed.doubleValue >= 0) return fixed.doubleValue;
    // A group: the sum of what it holds.
    CGFloat height = 0;
    for (UIView *sub in block.subviews) {
        NSNumber *row = [_heights objectForKey:sub];
        height += row ? row.doubleValue : 0;
    }
    return height;
}

- (CGFloat)contentHeightForWidth:(CGFloat)width {
    CGFloat y = _nav ? kNavHeight : 0;
    for (UIView *block in _blocks) y += [self heightOf:block width:width];
    return ceil(y + kPad);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect bounds = self.bounds;
    CGFloat width = bounds.size.width, inner = width - 2 * kPad;
    CGFloat top = 0;
    if (_nav) {
        _nav.frame = CGRectMake(0, 0, width, kNavHeight);
        top = kNavHeight;
    }
    _scroll.frame = CGRectMake(0, top, width, bounds.size.height - top);
    CGFloat y = 0;
    for (UIView *block in _blocks) {
        CGFloat height = [self heightOf:block width:width];
        // Transforms (the entrance) are left alone: bounds and centre.
        block.bounds = CGRectMake(0, 0, inner, height);
        block.center = CGPointMake(kPad + inner / 2, y + height / 2);
        // A group's rows, one under another, a hairline between them from the words.
        CGFloat rowY = 0;
        UIView *previous = nil;
        for (UIView *sub in block.subviews) {
            NSNumber *rowHeight = [_heights objectForKey:sub];
            if (!rowHeight) continue;
            sub.frame = CGRectMake(0, rowY, inner, rowHeight.doubleValue);
            rowY += rowHeight.doubleValue;
            previous = sub;
        }
        for (UIView *sub in block.subviews) {
            if (![sub.accessibilityIdentifier isEqualToString:@"vesper.options.separator"]) continue;
            UIView *above = objc_getAssociatedObject(sub, @selector(layoutSubviews));
            CGFloat lead = [above isKindOfClass:SGROptionsRow.class] && ((SGROptionsRow *)above).item.image ? kRowLead + kGlyphBox + kTextAfterGlyph : kRowLead;
            sub.frame = CGRectMake(lead, CGRectGetMaxY(above.frame) - hairline(self), inner - lead, hairline(self));
            [block bringSubviewToFront:sub];
        }
        (void)previous;
        y += height;
    }
    _scroll.contentSize = CGSizeMake(width, y + kPad);
    _scroll.showsVerticalScrollIndicator = y + kPad > _scroll.bounds.size.height + 0.5;
}

@end

#pragma mark - the sheet

@interface SGRPlayerMenuCard () <UIGestureRecognizerDelegate, UIScrollViewDelegate>
@end

@implementation SGRPlayerMenuCard {
    UIView *_backdrop, *_tint, *_grabber, *_clip;
    NSMutableArray<SGROptionsPage *> *_pages;
    NSArray<SGRPlayerMenuSection *> *_sections;
    NSString *_headerTitle, *_headerSubtitle;
    UIImage *_headerImage;
    SGVesperMarkView *_spinner;
    UIPanGestureRecognizer *_drag;
    BOOL _entered;
    // Pages built ahead, unseen, by their row's key, so opening one is only its slide (12 December: Sound was made
    // as it was tapped, and the slide stuttered before it started).
    NSMutableDictionary<NSString *, SGROptionsPage *> *_ready;
    CGFloat _releaseSpeed;   // points a second downwards, when let go of to close
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    // Glass takes the appearance it inherits, and this is not in a navigation stack Spotify made dark.
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.tintColor = SGRPrimary();
    self.accessibilityViewIsModal = YES;
    self.accessibilityIdentifier = @"vesper.options";
    // A soft shadow under it; the glass draws its own edge.
    self.layer.shadowColor = UIColor.blackColor.CGColor;
    self.layer.shadowOpacity = 0.32;
    self.layer.shadowRadius = 28;
    self.layer.shadowOffset = CGSizeMake(0, -4);
    _pages = [NSMutableArray array];
    _ready = [NSMutableDictionary dictionary];

    // Liquid Glass, lightly tinted with Vesper's graphite (12 December, the owner: "more liquid glass, not so strong"):
    // what is behind shows through and the glass catches the light at its edge, the tint keeping the words readable
    // over a bright cover. It was graphite at 84% over a blur, which read as a solid panel. Where transparency is
    // reduced, graphite.
    if (SGRReduceTransparency()) {
        _backdrop = [UIView new];
        _backdrop.backgroundColor = SGRGraphite();
        _backdrop.layer.cornerRadius = kSheetCorner;
        _backdrop.layer.cornerCurve = kCACornerCurveContinuous;
    } else {
        UIVisualEffect *effect = SGGlassEffect();
        if ([effect respondsToSelector:@selector(setTintColor:)]) [(id)effect setTintColor:[SGRGraphite() colorWithAlphaComponent:0.42]];
        UIVisualEffectView *glass = [[UIVisualEffectView alloc] initWithEffect:effect];
        glass.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
        _backdrop = glass;
        // Before iOS 26 the glass is a blur with no tint of its own: the graphite film over it, lighter than it was.
        if (![effect respondsToSelector:@selector(setTintColor:)]) {
            _tint = [UIView new];
            _tint.backgroundColor = [SGRGraphite() colorWithAlphaComponent:0.45];
            _tint.userInteractionEnabled = NO;
        }
    }
    _backdrop.userInteractionEnabled = NO;
    [self addSubview:_backdrop];

    // What it holds, clipped to its shape over the glass.
    _clip = [UIView new];
    _clip.clipsToBounds = YES;
    _clip.layer.cornerRadius = kSheetCorner;
    _clip.layer.cornerCurve = kCACornerCurveContinuous;
    [self addSubview:_clip];
    if (_tint) [_clip addSubview:_tint];
    _grabber = [UIView new];
    _grabber.backgroundColor = [UIColor colorWithWhite:1 alpha:0.22];
    _grabber.layer.cornerRadius = kGrabberHeight / 2;
    _grabber.isAccessibilityElement = NO;
    [_clip addSubview:_grabber];

    _drag = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(dragged:)];
    _drag.delegate = self;
    [self addGestureRecognizer:_drag];
    return self;
}

- (BOOL)accessibilityPerformEscape {
    if (_pages.count > 1) {
        [self closePage];
        return YES;
    }
    if (self.onEscape) self.onEscape();
    return self.onEscape != nil;
}

- (CGFloat)width {
    return self.layoutWidth > 0 ? self.layoutWidth : (self.bounds.size.width > 0 ? self.bounds.size.width : SGRPlayerMenuWidth);
}

#pragma mark building a page

- (UIView *)groupTitle:(NSString *)title {
    UILabel *label = [UILabel new];
    label.text = title;
    label.font = groupTitleFont();
    label.textColor = SGRSecondary();
    label.accessibilityTraits = UIAccessibilityTraitHeader;
    // Its words a little in from the group's edge, low in their room, near the group under them.
    UIView *holder = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.width - 2 * kPad, kGroupTitleHeight)];
    label.frame = CGRectMake(6, 4, holder.bounds.size.width - 12, kGroupTitleHeight - 6);
    label.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [holder addSubview:label];
    return holder;
}

- (UIView *)separatorUnder:(UIView *)above {
    UIView *line = [UIView new];
    line.backgroundColor = SGRHairline();
    line.userInteractionEnabled = NO;
    line.accessibilityIdentifier = @"vesper.options.separator";
    objc_setAssociatedObject(line, @selector(layoutSubviews), above, OBJC_ASSOCIATION_ASSIGN);
    return line;
}

- (void)addSection:(SGRPlayerMenuSection *)section to:(SGROptionsPage *)page {
    if (!section.items.count) return;
    if (section.tiles) {
        SGROptionsTiles *tiles = [SGROptionsTiles new];
        for (SGRPlayerMenuItem *item in [section.items subarrayWithRange:NSMakeRange(0, MIN(3, section.items.count))]) {
            SGROptionsTile *tile = [[SGROptionsTile alloc] initWithItem:item];
            [tile addTarget:self action:@selector(tileTapped:) forControlEvents:UIControlEventTouchUpInside];
            [tiles addSubview:tile];
        }
        [page addBlock:tiles height:kTileHeight + kGroupGap + 2];
        return;
    }
    if (section.title.length) [page addBlock:[self groupTitle:section.title] height:kGroupTitleHeight];
    UIView *group = [UIView new];
    BOOL ownCards = section.items.count == 1 && section.items.firstObject.ownCards;
    group.backgroundColor = ownCards ? UIColor.clearColor : groupFill();
    group.layer.cornerRadius = ownCards ? 0 : kGroupCorner;
    group.layer.cornerCurve = kCACornerCurveContinuous;
    group.clipsToBounds = YES;
    UIView *previous = nil;
    for (SGRPlayerMenuItem *item in section.items) {
        UIView *view;
        CGFloat height;
        // A view of the caller's, inside a page: itself in the group.
        if (page.key && item.makeExpansion && (item.title.length == 0 || section.items.count == 1)) {
            view = item.makeExpansion() ?: [UIView new];
            view.accessibilityIdentifier = view.accessibilityIdentifier ?: [@"vesper.options.embed." stringByAppendingString:item.key ?: @""];
            objc_setAssociatedObject(view, @selector(addSection:to:), item, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            height = item.expansionHeight;
        } else {
            SGROptionsRow *row = [[SGROptionsRow alloc] initWithItem:item];
            if (!item.on) [row addTarget:self action:@selector(rowTapped:) forControlEvents:UIControlEventTouchUpInside];
            view = row;
            height = kRowHeight;
        }
        if (previous) [group addSubview:[self separatorUnder:previous]];
        [group addSubview:view];
        [page.heights setObject:@(height) forKey:view];
        previous = view;
    }
    // The group's height is its rows' (heightOf: adds them up).
    [page addBlock:group height:-1];
    [page.heights setObject:@(-1) forKey:group];
    // The room under it before the next group's title.
    UIView *gap = [UIView new];
    gap.userInteractionEnabled = NO;
    [page addBlock:gap height:kGroupGap];
}

- (UIView *)header {
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.width - 2 * kPad, kCover)];
    header.isAccessibilityElement = YES;
    header.accessibilityTraits = UIAccessibilityTraitHeader;
    header.accessibilityLabel = [@[_headerTitle ?: @"", _headerSubtitle ?: @""] componentsJoinedByString:@", "];
    CGFloat x = 4;
    if (_headerImage) {
        UIImageView *cover = [[UIImageView alloc] initWithImage:_headerImage];
        cover.contentMode = UIViewContentModeScaleAspectFill;
        cover.clipsToBounds = YES;
        cover.layer.cornerRadius = kCoverCorner;
        cover.layer.cornerCurve = kCACornerCurveContinuous;
        cover.frame = CGRectMake(x, 0, kCover, kCover);
        cover.accessibilityIdentifier = @"vesper.options.cover";
        [header addSubview:cover];
        x += kCover + 12;
    }
    CGFloat inner = self.width - 2 * kPad;
    UILabel *title = [UILabel new];
    title.text = _headerTitle;
    title.font = titleFont();
    title.textColor = SGRPrimary();
    UILabel *subtitle = [UILabel new];
    subtitle.text = _headerSubtitle;
    subtitle.font = valueFont();
    subtitle.textColor = SGRSecondary();
    CGFloat titleHeight = ceil(title.font.lineHeight), subtitleHeight = _headerSubtitle.length ? ceil(subtitle.font.lineHeight) : 0;
    CGFloat textTop = round((kCover - titleHeight - subtitleHeight - (subtitleHeight ? 2 : 0)) / 2);
    title.frame = CGRectMake(x, textTop, inner - x - 4, titleHeight);
    subtitle.frame = CGRectMake(x, textTop + titleHeight + 2, inner - x - 4, subtitleHeight);
    for (UILabel *label in @[title, subtitle]) {
        label.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        [header addSubview:label];
    }
    header.autoresizesSubviews = YES;
    return header;
}

- (SGROptionsPage *)pageWithSections:(NSArray<SGRPlayerMenuSection *> *)sections key:(NSString *)key title:(NSString *)title {
    SGROptionsPage *page = [SGROptionsPage new];
    page.key = key;
    page.scroll.delegate = self;
    if (key) {
        UIView *nav = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.width, kNavHeight)];
        UIButton *back = [UIButton buttonWithType:UIButtonTypeSystem];
        back.backgroundColor = groupFill();
        back.layer.cornerRadius = kBackSide / 2;
        [back setImage:symbolNamed(@"chevron.left", 15, UIImageSymbolWeightSemibold) forState:UIControlStateNormal];
        back.tintColor = SGRPrimary();
        back.accessibilityLabel = @"Back";
        back.frame = CGRectMake(kPad, round((kNavHeight - kBackSide) / 2) - 2, kBackSide, kBackSide);
        [back addTarget:self action:@selector(closePage) forControlEvents:UIControlEventTouchUpInside];
        UILabel *name = [UILabel new];
        name.text = title;
        name.font = titleFont();
        name.textColor = SGRPrimary();
        name.textAlignment = NSTextAlignmentCenter;
        name.accessibilityTraits = UIAccessibilityTraitHeader;
        name.frame = CGRectMake(kPad + kBackSide + 8, 0, self.width - 2 * (kPad + kBackSide + 8), kNavHeight - 4);
        name.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        [nav addSubview:name];
        [nav addSubview:back];
        page.nav = nav;
        [page addSubview:nav];
    } else if (_headerTitle.length) {
        [page addBlock:[self header] height:kCover + kHeaderBottom];
    }
    for (SGRPlayerMenuSection *section in sections) [self addSection:section to:page];
    return page;
}

// The sections of the page a row opens: its own, or its choices, or its view.
- (NSArray<SGRPlayerMenuSection *> *)sectionsOpenedBy:(SGRPlayerMenuItem *)item {
    if (item.pageSections.count) return item.pageSections;
    if (item.children.count) {
        for (SGRPlayerMenuItem *child in item.children) child.choice = YES;
        return @[[SGRPlayerMenuSection sectionWithTitle:nil items:item.children]];
    }
    SGRPlayerMenuItem *embed = [SGRPlayerMenuItem new];
    embed.key = item.key;
    embed.makeExpansion = item.makeExpansion;
    embed.expansionHeight = item.expansionHeight;
    embed.ownCards = item.ownCards;
    objc_setAssociatedObject(item, @selector(sectionsOpenedBy:), embed, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return @[[SGRPlayerMenuSection sectionWithTitle:nil items:@[embed]]];
}

- (void)rebuildFirstPage {
    SGROptionsPage *old = _pages.firstObject;
    SGROptionsPage *page = [self pageWithSections:_sections ?: @[] key:nil title:nil];
    if (_spinner) {
        // The mark at its own size in the middle of the room it waits in.
        UIView *holder = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.width - 2 * kPad, kLoadingHeight)];
        _spinner.center = CGPointMake(holder.bounds.size.width / 2, kLoadingHeight / 2);
        _spinner.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin |
                                    UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
        [holder addSubview:_spinner];
        [page addBlock:holder height:kLoadingHeight];
    }
    if (old) {
        page.frame = old.frame;
        page.hidden = old.hidden;
        [_clip insertSubview:page aboveSubview:old];
        _pages[0] = page;
        [page layoutIfNeeded];
        page.scroll.contentOffset = old.scroll.contentOffset;
        [old removeFromSuperview];
    } else {
        [_clip addSubview:page];
        [_pages addObject:page];
    }
    [_clip bringSubviewToFront:_grabber];
    [self setNeedsLayout];
    UIAccessibilityPostNotification(UIAccessibilityLayoutChangedNotification, nil);
}

- (void)showHeaderTitle:(NSString *)title subtitle:(NSString *)subtitle image:(UIImage *)image {
    if ([title isEqualToString:_headerTitle] && [subtitle isEqualToString:_headerSubtitle] && image == _headerImage) return;
    _headerTitle = title;
    _headerSubtitle = subtitle;
    _headerImage = image;
    if (_pages.count) [self rebuildFirstPage];
}

- (void)showSections:(NSArray<SGRPlayerMenuSection *> *)sections {
    _sections = sections;
    [_ready removeAllObjects];
    if (_entered) [self buildAheadSoon];
    [_spinner removeFromSuperview];
    _spinner = nil;
    [self rebuildFirstPage];
    // A page open over the first one stays, made afresh from the new rows when its row is still there.
    if (_pages.count > 1) {
        NSString *key = _pages.lastObject.key;
        SGRPlayerMenuItem *item = [self itemForKey:key in:sections];
        if (item.opens) {
            SGROptionsPage *fresh = [self pageWithSections:[self sectionsOpenedBy:item] key:key title:item.title];
            SGROptionsPage *old = _pages.lastObject;
            fresh.frame = old.frame;
            [_clip insertSubview:fresh aboveSubview:old];
            [old removeFromSuperview];
            _pages[_pages.count - 1] = fresh;
        }
    }
}

- (void)showLoading {
    _sections = nil;
    _spinner = SGVesperSpinner(20, SGRSecondary());
    [self rebuildFirstPage];
}

- (SGRPlayerMenuItem *)itemForKey:(NSString *)key in:(NSArray<SGRPlayerMenuSection *> *)sections {
    if (!key) return nil;
    for (SGRPlayerMenuSection *section in sections) {
        for (SGRPlayerMenuItem *item in section.items) {
            if ([item.key isEqualToString:key]) return item;
            SGRPlayerMenuItem *inside = [self itemForKey:key in:item.pageSections];
            if (inside) return inside;
        }
    }
    return nil;
}

- (NSArray<SGROptionsPage *> *)allPages {
    return [_pages arrayByAddingObjectsFromArray:_ready.allValues];
}

// The pages the first page's rows open, built unseen once the sheet is up and still, one a turn of the main loop.
- (void)buildAheadSoon {
    __weak SGRPlayerMenuCard *weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.65 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ [weakSelf buildAhead]; });
}

- (void)buildAhead {
    if (!self.window) return;
    for (SGRPlayerMenuSection *section in _sections) {
        for (SGRPlayerMenuItem *item in section.items) {
            NSString *key = item.key ?: item.title;
            if (!item.opens || !key || _ready[key]) continue;
            BOOL open = NO;
            for (SGROptionsPage *page in _pages) if ([page.key isEqualToString:key]) open = YES;
            if (open) continue;
            _ready[key] = [self pageWithSections:[self sectionsOpenedBy:item] key:key title:item.title];
            // One now, the next a moment later, so no frame waits on all of them.
            [self buildAheadSoonAfter:0.05];
            return;
        }
    }
}

- (void)buildAheadSoonAfter:(NSTimeInterval)delay {
    __weak SGRPlayerMenuCard *weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ [weakSelf buildAhead]; });
}

- (void)eachRow:(void (^)(SGROptionsRow *row))block {
    for (SGROptionsPage *page in [self allPages])
        for (UIView *blockView in page.blocks)
            for (UIView *sub in blockView.subviews)
                if ([sub isKindOfClass:SGROptionsRow.class]) block((SGROptionsRow *)sub);
}

- (void)setSubtitle:(NSString *)subtitle forKey:(NSString *)key {
    [self itemForKey:key in:_sections].subtitle = subtitle;
    [self eachRow:^(SGROptionsRow *row) {
        if ([row.item.key isEqualToString:key]) [row showValue:subtitle];
    }];
}

- (void)setExpansionHeight:(CGFloat)height forKey:(NSString *)key {
    BOOL changed = NO;
    SGRPlayerMenuItem *item = [self itemForKey:key in:_sections];
    if (item) item.expansionHeight = height;
    for (SGROptionsPage *page in [self allPages]) {
        for (UIView *blockView in page.blocks) {
            for (UIView *sub in blockView.subviews) {
                SGRPlayerMenuItem *embedded = objc_getAssociatedObject(sub, @selector(addSection:to:));
                if (![embedded.key isEqualToString:key] || fabs([[page.heights objectForKey:sub] doubleValue] - height) < 0.5) continue;
                embedded.expansionHeight = height;
                [page.heights setObject:@(height) forKey:sub];
                changed = YES;
            }
        }
    }
    if (!changed) return;
    [self layoutIfNeeded];
    SGRAnimate(SGRMotionLayout, ^{
        [self setNeedsLayout];
        if (self.sizeChanged) self.sizeChanged(self);
        [self layoutIfNeeded];
    }, nil);
}

#pragma mark pages in and out

- (NSString *)openPageKey {
    return _pages.count > 1 ? _pages.lastObject.key : nil;
}

- (void)openPageForKey:(NSString *)key {
    SGRPlayerMenuItem *item = [self itemForKey:key in:_sections];
    if (item.opens) [self open:item];
}

- (void)open:(SGRPlayerMenuItem *)item {
    SGROptionsPage *under = _pages.lastObject;
    NSString *key = item.key ?: item.title;
    SGROptionsPage *page = _pages.count == 1 ? _ready[key] : nil;
    if (page) [_ready removeObjectForKey:key];
    else page = [self pageWithSections:[self sectionsOpenedBy:item] key:key title:item.title];
    page.alpha = 1;
    page.transform = CGAffineTransformIdentity;
    CGRect frame = under.frame;
    page.frame = CGRectOffset(frame, frame.size.width, 0);
    [_clip addSubview:page];
    [_clip bringSubviewToFront:_grabber];
    [_pages addObject:page];
    [page layoutIfNeeded];
    SGLog(@"options sheet: \"%@\" opened as a page", item.title);
    [self layoutIfNeeded];
    page.frame = CGRectOffset(frame, frame.size.width, 0);
    [UIView animateWithDuration:SGRReduceMotion() ? 0.2 : 0.5 delay:0 usingSpringWithDamping:0.9 initialSpringVelocity:0
                        options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction animations:^{
        if (self.sizeChanged) self.sizeChanged(self);
        [self setNeedsLayout];
        [self layoutIfNeeded];
        under.alpha = 0;
        under.transform = SGRReduceMotion() ? CGAffineTransformIdentity : CGAffineTransformMakeTranslation(-frame.size.width * 0.3, 0);
    } completion:^(BOOL finished) {
        under.hidden = YES;
    }];
    UIAccessibilityPostNotification(UIAccessibilityScreenChangedNotification, page.nav);
}

- (void)closePage {
    if (_pages.count < 2) return;
    SGROptionsPage *page = _pages.lastObject, *under = _pages[_pages.count - 2];
    [_pages removeLastObject];
    under.hidden = NO;
    [self layoutIfNeeded];
    CGFloat width = page.bounds.size.width;
    [UIView animateWithDuration:SGRReduceMotion() ? 0.2 : 0.45 delay:0 usingSpringWithDamping:0.92 initialSpringVelocity:0
                        options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction animations:^{
        under.alpha = 1;
        under.transform = CGAffineTransformIdentity;
        page.transform = CGAffineTransformMakeTranslation(width, 0);
        if (self.sizeChanged) self.sizeChanged(self);
        [self setNeedsLayout];
        [self layoutIfNeeded];
    } completion:^(BOOL finished) {
        [page removeFromSuperview];
        // Ready for the next time, as it was.
        [self buildAheadSoonAfter:0.1];
    }];
    UIAccessibilityPostNotification(UIAccessibilityScreenChangedNotification, nil);
}

#pragma mark taps

- (void)tileTapped:(SGROptionsTile *)tile {
    if (tile.item.action) tile.item.action();
}

- (void)rowTapped:(SGROptionsRow *)row {
    SGRPlayerMenuItem *item = row.item;
    if (item.opens) {
        [[UISelectionFeedbackGenerator new] selectionChanged];
        [self open:item];
        return;
    }
    // A choice: the checkmark moves to it among its group's choices; on a page of nothing but choices, back to the
    // page under it a moment later.
    SGROptionsPage *page = _pages.lastObject;
    BOOL onChoicePage = NO;
    if (item.choice) {
        onChoicePage = page.key != nil;
        for (UIView *sibling in row.superview.subviews) {
            if (![sibling isKindOfClass:SGROptionsRow.class]) continue;
            SGROptionsRow *other = (SGROptionsRow *)sibling;
            if (other.item.choice) [other showSelected:other == row];
        }
        for (UIView *blockView in page.blocks)
            for (UIView *sub in blockView.subviews)
                if ([sub isKindOfClass:SGROptionsRow.class] && !((SGROptionsRow *)sub).item.choice) onChoicePage = NO;
        [[UISelectionFeedbackGenerator new] selectionChanged];
    }
    if (item.action) item.action();
    if (onChoicePage) {
        __weak SGRPlayerMenuCard *weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.28 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            SGRPlayerMenuCard *strong = weakSelf;
            if (strong && strong->_pages.lastObject == page) [strong closePage];
        });
    }
}

#pragma mark dragged down

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)recognizer {
    if (recognizer != _drag) return YES;
    CGPoint velocity = [_drag velocityInView:self];
    if (velocity.y <= 0 || fabs(velocity.x) > velocity.y) return NO;
    CGPoint at = [_drag locationInView:self];
    // Above the list: the grabber, and a page's top bar. The list hands its own drags over (scrollViewDidScroll:).
    return at.y < self.topRoom + (_pages.lastObject.nav ? kNavHeight : 0);
}

- (void)dragged:(UIPanGestureRecognizer *)drag {
    CGFloat pulled = [drag translationInView:self.superview].y;
    // Up, it gives a little and no more; down, it follows the finger.
    CGFloat by = pulled >= 0 ? pulled : -8 * (1 - 1 / (1 - pulled / 40));
    if (drag.state == UIGestureRecognizerStateChanged) {
        self.transform = CGAffineTransformMakeTranslation(0, by);
        return;
    }
    if (drag.state != UIGestureRecognizerStateEnded && drag.state != UIGestureRecognizerStateCancelled) return;
    [self settle:drag.state == UIGestureRecognizerStateEnded ? [drag velocityInView:self.superview].y : 0];
}

// Let go of, dragged down: far or fast enough, it closes, going on at the finger's speed; else it springs back.
- (void)settle:(CGFloat)speed {
    CGFloat by = self.transform.ty;
    if ((by > 110 || speed > 900) && self.onEscape) {
        _releaseSpeed = MAX(0, speed);
        SGLog(@"options sheet: dragged down, closed");
        self.onEscape();
        return;
    }
    [UIView animateWithDuration:0.5 delay:0 usingSpringWithDamping:0.86 initialSpringVelocity:fabs(by) > 1 ? -speed / by : 0
                        options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction animations:^{
        self.transform = CGAffineTransformIdentity;
    } completion:nil];
}

// The list pulled down at its top moves the sheet instead of bouncing (12 December: on a playlist's sheet, as tall
// as the screen, a drag down scrolled the list inside a sheet that stayed put); pushed back up, the sheet goes first.
- (void)scrollViewDidScroll:(UIScrollView *)scroll {
    if (scroll != _pages.lastObject.scroll || !(scroll.isTracking || scroll.isDragging)) return;
    CGFloat offset = scroll.contentOffset.y, by = self.transform.ty;
    if (offset >= 0 && by <= 0) return;
    self.transform = CGAffineTransformMakeTranslation(0, MAX(0, by - offset));
    if (offset != 0) scroll.contentOffset = CGPointZero;
}

- (void)scrollViewWillEndDragging:(UIScrollView *)scroll withVelocity:(CGPoint)velocity targetContentOffset:(inout CGPoint *)target {
    if (scroll != _pages.lastObject.scroll || self.transform.ty <= 0) return;
    *target = CGPointZero;
    // The list's speed is in points a millisecond, upwards; the sheet's in points a second, downwards.
    [self settle:-velocity.y * 1000];
}

#pragma mark layout

- (CGFloat)topRoom {
    return kGrabberTop + kGrabberHeight + kGrabberGap;
}

- (CGFloat)preferredHeight {
    SGROptionsPage *page = _pages.lastObject;
    CGFloat content = page ? [page contentHeightForWidth:self.width] : kLoadingHeight;
    return ceil(self.topRoom + content);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect bounds = self.bounds;
    _clip.frame = bounds;
    _backdrop.frame = bounds;
    if ([_backdrop isKindOfClass:UIVisualEffectView.class]) SGShapeGlass(_backdrop, kSheetCorner, NO);
    _tint.frame = bounds;
    _grabber.frame = CGRectMake(round((bounds.size.width - 38) / 2), kGrabberTop, 38, kGrabberHeight);
    [self shapeShadow:bounds];
    CGRect pageFrame = CGRectMake(0, self.topRoom, bounds.size.width, bounds.size.height - self.topRoom);
    for (SGROptionsPage *page in _pages) {
        // A page sliding (a transform) keeps its place; bounds and centre.
        page.bounds = (CGRect){CGPointZero, pageFrame.size};
        page.center = CGPointMake(CGRectGetMidX(pageFrame), CGRectGetMidY(pageFrame));
    }
}

// The shadow's shape, moving with the sheet's size in the same animation: a shadow path does not animate by itself,
// and it jumped to the new size while the sheet glided there (12 December).
- (void)shapeShadow:(CGRect)bounds {
    CGPathRef path = [UIBezierPath bezierPathWithRoundedRect:bounds cornerRadius:kSheetCorner].CGPath;
    CGPathRef now = self.layer.shadowPath;
    if (now && CGPathEqualToPath(now, path)) return;
    CABasicAnimation *sizing = nil;
    for (NSString *key in self.layer.animationKeys) {
        CAAnimation *animation = [self.layer animationForKey:key];
        if ([animation isKindOfClass:CABasicAnimation.class] && [((CABasicAnimation *)animation).keyPath hasPrefix:@"bounds"]) {
            sizing = (CABasicAnimation *)animation;
            break;
        }
    }
    if (sizing && now) {
        CABasicAnimation *shadow = [sizing copy];
        shadow.keyPath = @"shadowPath";
        shadow.additive = NO;
        shadow.fromValue = (__bridge id)(((CALayer *)self.layer.presentationLayer).shadowPath ?: now);
        shadow.toValue = (__bridge id)path;
        [self.layer addAnimation:shadow forKey:@"shadowPath"];
    }
    self.layer.shadowPath = path;
}

#pragma mark coming and going

- (void)growFrom:(CGPoint)anchor {
    [self layoutIfNeeded];
    CGFloat height = self.bounds.size.height;
    BOOL first = !_entered;
    _entered = YES;
    NSArray<UIView *> *blocks = first ? _pages.firstObject.blocks : @[];
    // Its start, at once: below the screen, its groups waiting a little lower and unseen.
    if (SGRReduceMotion()) {
        self.alpha = 0;
    } else {
        self.alpha = 1;
        self.transform = CGAffineTransformMakeTranslation(0, height + 40);
        for (UIView *block in blocks) {
            block.alpha = 0;
            block.transform = CGAffineTransformMakeTranslation(0, 16);
        }
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        if (SGRReduceMotion()) {
            [UIView animateWithDuration:0.2 animations:^{ self.alpha = 1; }];
            return;
        }
        [UIView animateWithDuration:0.55 delay:0 usingSpringWithDamping:0.86 initialSpringVelocity:0
                            options:UIViewAnimationOptionAllowUserInteraction | UIViewAnimationOptionBeginFromCurrentState animations:^{
            self.transform = CGAffineTransformIdentity;
        } completion:nil];
        // What it holds comes in just after it, one block after another, from a little below.
        [blocks enumerateObjectsUsingBlock:^(UIView *block, NSUInteger i, BOOL *stop) {
            [UIView animateWithDuration:0.5 delay:0.06 + MIN(i, 12) * 0.022 usingSpringWithDamping:0.9 initialSpringVelocity:0
                                options:UIViewAnimationOptionAllowUserInteraction animations:^{
                block.alpha = 1;
                block.transform = CGAffineTransformIdentity;
            } completion:nil];
        }];
    });
    [self buildAheadSoon];
}

- (void)shrinkAway:(void (^)(void))completion {
    self.userInteractionEnabled = NO;
    CGFloat height = self.bounds.size.height;
    if (SGRReduceMotion()) {
        [UIView animateWithDuration:0.2 animations:^{ self.alpha = 0; } completion:^(BOOL finished) { if (completion) completion(); }];
        return;
    }
    CGFloat left = MAX(1, height + 40 - self.transform.ty), speed = _releaseSpeed;
    dispatch_async(dispatch_get_main_queue(), ^{
        [UIView animateWithDuration:0.4 delay:0 usingSpringWithDamping:1 initialSpringVelocity:speed / left
                            options:UIViewAnimationOptionBeginFromCurrentState animations:^{
            self.transform = CGAffineTransformMakeTranslation(0, height + 40);
        } completion:^(BOOL finished) {
            if (completion) completion();
        }];
    });
}

@end
