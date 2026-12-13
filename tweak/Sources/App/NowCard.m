// The Now card at the top of Vesper's page (NowCard.h).
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "NowCard.h"

@implementation SGNowLine {
    UIImageView *_icon, *_chevron;
    UILabel *_title, *_value;
    UIView *_rule;
}

- (instancetype)initWithRow:(SGModRow *)row last:(BOOL)last {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    _row = row;
    UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:15 weight:UIImageSymbolWeightMedium];
    _icon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:row.symbol withConfiguration:config]];
    _icon.tintColor = [UIColor colorWithWhite:1 alpha:0.72];
    _icon.contentMode = UIViewContentModeCenter;
    _title = [UILabel new];
    _title.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    _title.textColor = UIColor.whiteColor;
    _title.text = row.title;
    _value = [UILabel new];
    _value.font = [UIFont monospacedDigitSystemFontOfSize:15 weight:UIFontWeightRegular];
    _value.textColor = SGGrey();
    _value.textAlignment = NSTextAlignmentRight;
    UIImageSymbolConfiguration *small = [UIImageSymbolConfiguration configurationWithPointSize:12 weight:UIImageSymbolWeightSemibold];
    _chevron = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"chevron.right" withConfiguration:small]];
    _chevron.tintColor = [UIColor colorWithWhite:1 alpha:0.3];
    _chevron.contentMode = UIViewContentModeCenter;
    _rule = [UIView new];
    _rule.backgroundColor = [UIColor colorWithWhite:1 alpha:0.08];
    _rule.hidden = last;
    for (UIView *view in @[_icon, _title, _value, _chevron, _rule]) {
        view.userInteractionEnabled = NO;
        [self addSubview:view];
    }
    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    [self refresh];
    return self;
}

- (UILabel *)valueLabel {
    return _value;
}

- (void)refresh {
    _value.text = self.row.value ? self.row.value() : @"";
    self.accessibilityLabel = _value.text.length ? [NSString stringWithFormat:@"%@, %@", self.row.title, _value.text] : self.row.title;
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGSize size = self.bounds.size;
    _icon.frame = CGRectMake(14, 0, 24, size.height);
    _chevron.frame = CGRectMake(size.width - 14 - 10, 0, 10, size.height);
    CGFloat titleWidth = ceil([_title sizeThatFits:CGSizeMake(CGFLOAT_MAX, size.height)].width);
    _title.frame = CGRectMake(48, 0, titleWidth, size.height);
    CGFloat valueX = CGRectGetMaxX(_title.frame) + 12;
    _value.frame = CGRectMake(valueX, 0, MAX(0, CGRectGetMinX(_chevron.frame) - 8 - valueX), size.height);
    _rule.frame = CGRectMake(48, size.height - 0.5, size.width - 48, 0.5);
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.backgroundColor = highlighted ? [UIColor colorWithWhite:1 alpha:0.06] : UIColor.clearColor;
}
@end

static const CGFloat kNowLineHeight = 46, kNowHeadHeight = 34;

@implementation SGNowCard {
    UILabel *_head;
}

- (instancetype)initWithRows:(NSArray<SGModRow *> *)rows target:(id)target action:(SEL)action {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    self.backgroundColor = SGCardBackground();
    self.layer.cornerRadius = 18;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.layer.borderWidth = 1;
    self.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.06].CGColor;
    self.clipsToBounds = YES;
    self.accessibilityIdentifier = @"vesper.now";
    _head = [UILabel new];
    _head.text = @"Now";
    _head.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    _head.textColor = SGGrey();
    _head.accessibilityTraits = UIAccessibilityTraitHeader;
    [self addSubview:_head];
    NSMutableArray<SGNowLine *> *lines = [NSMutableArray array];
    for (NSUInteger i = 0; i < rows.count; i++) {
        SGNowLine *line = [[SGNowLine alloc] initWithRow:rows[i] last:i + 1 == rows.count];
        [line addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:line];
        [lines addObject:line];
    }
    _lines = lines;
    return self;
}

- (CGFloat)height {
    return kNowHeadHeight + self.lines.count * kNowLineHeight + 4;
}

- (void)refresh {
    for (SGNowLine *line in self.lines) [line refresh];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width;
    _head.frame = CGRectMake(16, 12, width - 32, 18);
    for (NSUInteger i = 0; i < self.lines.count; i++) {
        self.lines[i].frame = CGRectMake(0, kNowHeadHeight + i * kNowLineHeight, width, kNowLineHeight);
    }
}
@end
