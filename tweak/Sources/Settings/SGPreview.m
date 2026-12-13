#import "SGPreview.h"
#import "SGModPage.h"
#import "SGPageStyle.h"
#import "Core/SGCore.h"

static const CGFloat kScreenWidth = 58, kScreenHeight = 104, kGap = 26, kCaption = 18, kTop = 6, kBottom = 12;

SGModRow *SGWithPreview(SGModRow *row, SGPreviewDraw draw) {
    row.preview = draw;
    return row;
}

// The ring: Vesper's starlight in its look (the colour of what is chosen), the accent in Spotify's.
static UIColor *ringColor(void) {
    return SGRedesignedUI() ? [UIColor colorWithRed:0xA6 / 255.0 green:0xBB / 255.0 blue:0xED / 255.0 alpha:1] : SGGreen();
}

@implementation SGPreviewPair {
    UIImageView *_screens[2];
    UILabel *_captions[2];
    CAShapeLayer *_ring;
}

+ (CGFloat)height {
    return kTop + kScreenHeight + 6 + kCaption + kBottom;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitImage;
    for (int i = 0; i < 2; i++) {
        _screens[i] = [UIImageView new];
        _screens[i].layer.cornerRadius = 9;
        _screens[i].layer.cornerCurve = kCACornerCurveContinuous;
        _screens[i].clipsToBounds = YES;
        [self addSubview:_screens[i]];
        _captions[i] = [UILabel new];
        _captions[i].text = i ? @"On" : @"Off";
        _captions[i].font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
        _captions[i].textAlignment = NSTextAlignmentCenter;
        [self addSubview:_captions[i]];
    }
    _ring = [CAShapeLayer layer];
    _ring.fillColor = UIColor.clearColor.CGColor;
    _ring.lineWidth = 2;
    [self.layer addSublayer:_ring];
    return self;
}

- (UIImage *)screenOn:(BOOL)on {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.opaque = YES;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(kScreenWidth, kScreenHeight) format:format];
    SGPreviewDraw draw = self.draw;
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        CGRect screen = CGRectMake(0, 0, kScreenWidth, kScreenHeight);
        [[UIColor colorWithWhite:0.07 alpha:1] setFill];
        UIRectFill(screen);
        if (draw) draw(screen, on);
    }];
}

- (void)setDraw:(SGPreviewDraw)draw {
    _draw = [draw copy];
    for (int i = 0; i < 2; i++) _screens[i].image = [self screenOn:i == 1];
}

- (void)setOn:(BOOL)on {
    _on = on;
    self.accessibilityLabel = on ? @"Preview: the switch is on" : @"Preview: the switch is off";
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat total = 2 * kScreenWidth + kGap;
    CGFloat x = (self.bounds.size.width - total) / 2;
    for (int i = 0; i < 2; i++) {
        CGRect frame = CGRectMake(x + i * (kScreenWidth + kGap), kTop, kScreenWidth, kScreenHeight);
        _screens[i].frame = frame;
        _screens[i].alpha = (i == 1) == self.on ? 1 : 0.55;
        _captions[i].frame = CGRectMake(CGRectGetMinX(frame) - 10, CGRectGetMaxY(frame) + 6, kScreenWidth + 20, kCaption);
        _captions[i].textColor = (i == 1) == self.on ? UIColor.whiteColor : SGGrey();
    }
    CGRect chosen = CGRectInset(_screens[self.on ? 1 : 0].frame, -3.5, -3.5);
    _ring.path = [UIBezierPath bezierPathWithRoundedRect:chosen cornerRadius:12].CGPath;
    _ring.strokeColor = ringColor().CGColor;
}

@end

#pragma mark - the drawing kit

CGRect SGPreviewRect(CGRect screen, CGFloat x, CGFloat y, CGFloat w, CGFloat h) {
    return CGRectMake(screen.origin.x + x * screen.size.width, screen.origin.y + y * screen.size.height,
                      w * screen.size.width, h * screen.size.height);
}

void SGPreviewFillColor(CGRect rect, UIColor *color, CGFloat radius) {
    [color setFill];
    [[UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:radius] fill];
}

void SGPreviewFill(CGRect rect, CGFloat alpha, CGFloat radius) {
    SGPreviewFillColor(rect, [UIColor colorWithWhite:1 alpha:alpha], radius);
}

void SGPreviewCircle(CGPoint centre, CGFloat radius, CGFloat alpha) {
    [[UIColor colorWithWhite:1 alpha:alpha] setFill];
    [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(centre.x - radius, centre.y - radius, 2 * radius, 2 * radius)] fill];
}

void SGPreviewLines(CGRect rect, NSUInteger count, CGFloat alpha) {
    CGFloat line = 2.5, gap = count > 1 ? (rect.size.height - count * line) / (count - 1) : 0;
    for (NSUInteger i = 0; i < count; i++) {
        CGFloat width = rect.size.width * (i == count - 1 && count > 1 ? 0.6 : 1 - 0.12 * i);
        SGPreviewFill(CGRectMake(rect.origin.x, rect.origin.y + i * (line + gap), width, line), alpha, line / 2);
    }
}

// The sample cover's two colours: a dusk blue and a warm rose, so a fade of them reads as "the cover's colours".
static UIColor *coverTop(void) { return [UIColor colorWithRed:0.33 green:0.40 blue:0.66 alpha:1]; }
static UIColor *coverBottom(void) { return [UIColor colorWithRed:0.62 green:0.36 blue:0.45 alpha:1]; }

void SGPreviewArtworkFade(CGRect rect, CGFloat strength) {
    CGContextRef context = UIGraphicsGetCurrentContext();
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    NSArray *colors = @[(id)[coverTop() colorWithAlphaComponent:strength].CGColor, (id)[coverBottom() colorWithAlphaComponent:strength * 0.6].CGColor,
                        (id)[UIColor colorWithWhite:0 alpha:0].CGColor];
    CGFloat stops[] = {0, 0.45, 1};
    CGGradientRef gradient = CGGradientCreateWithColors(space, (__bridge CFArrayRef)colors, stops);
    CGContextSaveGState(context);
    CGContextClipToRect(context, rect);
    CGContextDrawLinearGradient(context, gradient, rect.origin, CGPointMake(rect.origin.x, CGRectGetMaxY(rect)), 0);
    CGContextRestoreGState(context);
    CGGradientRelease(gradient);
    CGColorSpaceRelease(space);
}

void SGPreviewCover(CGRect rect, CGFloat radius) {
    CGContextRef context = UIGraphicsGetCurrentContext();
    CGContextSaveGState(context);
    [[UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:radius] addClip];
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    NSArray *colors = @[(id)coverTop().CGColor, (id)coverBottom().CGColor];
    CGGradientRef gradient = CGGradientCreateWithColors(space, (__bridge CFArrayRef)colors, NULL);
    CGContextDrawLinearGradient(context, gradient, rect.origin, CGPointMake(CGRectGetMaxX(rect), CGRectGetMaxY(rect)), 0);
    CGGradientRelease(gradient);
    CGColorSpaceRelease(space);
    CGContextRestoreGState(context);
}

void SGPreviewControls(CGRect screen, CGFloat y, BOOL sides, UIColor *sideColor) {
    CGFloat mid = CGRectGetMidX(screen), cy = screen.origin.y + y * screen.size.height;
    SGPreviewCircle(CGPointMake(mid, cy), 6, 0.9);
    SGPreviewFill(CGRectMake(mid - 17, cy - 3, 6, 6), 0.45, 1);
    SGPreviewFill(CGRectMake(mid + 11, cy - 3, 6, 6), 0.45, 1);
    if (!sides) return;
    UIColor *color = sideColor ?: [UIColor colorWithWhite:1 alpha:0.9];
    SGPreviewFillColor(CGRectMake(screen.origin.x + 5, cy - 2, 6, 4), color, 1);
    SGPreviewFillColor(CGRectMake(CGRectGetMaxX(screen) - 11, cy - 2, 6, 4), color, 1);
}

void SGPreviewMiniPlayer(CGRect screen, BOOL deviceButton, BOOL moving) {
    CGRect bar = SGPreviewRect(screen, 0.06, 0.74, 0.88, 0.1);
    SGPreviewFill(bar, 0.14, bar.size.height / 2);
    if (moving) {
        CGContextRef context = UIGraphicsGetCurrentContext();
        CGContextSaveGState(context);
        [[UIBezierPath bezierPathWithRoundedRect:bar cornerRadius:bar.size.height / 2] addClip];
        SGPreviewCover(bar, 0);
        SGPreviewFillColor(bar, [UIColor colorWithWhite:0 alpha:0.35], 0);
        CGContextRestoreGState(context);
    }
    SGPreviewCover(CGRectMake(bar.origin.x + 2, bar.origin.y + 2, bar.size.height - 4, bar.size.height - 4), 2);
    SGPreviewLines(CGRectMake(bar.origin.x + bar.size.height + 2, bar.origin.y + 3, bar.size.width * 0.35, bar.size.height - 6), 2, 0.5);
    SGPreviewCircle(CGPointMake(CGRectGetMaxX(bar) - 6, CGRectGetMidY(bar)), 2.5, 0.9);
    if (deviceButton) SGPreviewFill(CGRectMake(CGRectGetMaxX(bar) - 16, CGRectGetMidY(bar) - 2.5, 5, 5), 0.9, 1);
}

void SGPreviewTabBar(CGRect screen) {
    CGRect bar = SGPreviewRect(screen, 0.1, 0.87, 0.8, 0.08);
    SGPreviewFill(bar, 0.12, bar.size.height / 2);
    for (int i = 0; i < 3; i++) SGPreviewCircle(CGPointMake(bar.origin.x + bar.size.width * (0.2 + 0.3 * i), CGRectGetMidY(bar)), 2.2, i ? 0.35 : 0.8);
}
