#import "SGVesperArt.h"
#import <QuartzCore/QuartzCore.h>
#import "SGVesperArtData.h"

static const NSUInteger kStamps = sizeof(kSGVesperMarkStamps) / sizeof(kSGVesperMarkStamps[0]);

CGFloat SGVesperMarkAspect(void) {
    return (kSGVesperMarkInk[2] - kSGVesperMarkInk[0]) / (kSGVesperMarkInk[3] - kSGVesperMarkInk[1]);
}

typedef struct { CGFloat scale, originX, originY; } SGMarkFit;
// The mark's 100-unit box placed so its ink is fitted in box and centred.
static SGMarkFit markFit(CGRect box) {
    CGFloat inkWidth = kSGVesperMarkInk[2] - kSGVesperMarkInk[0], inkHeight = kSGVesperMarkInk[3] - kSGVesperMarkInk[1];
    CGFloat scale = MIN(box.size.width / inkWidth, box.size.height / inkHeight);
    return (SGMarkFit){scale, CGRectGetMidX(box) - (kSGVesperMarkInk[0] + inkWidth / 2) * scale,
                       CGRectGetMidY(box) - (kSGVesperMarkInk[1] + inkHeight / 2) * scale};
}

// Every stamp a circle wound the same way: filled, they make one shape.
static void addStamp(CGMutablePathRef path, SGMarkFit fit, CGFloat x, CGFloat y, CGFloat r) {
    r *= fit.scale;
    CGPathAddEllipseInRect(path, NULL, CGRectMake(fit.originX + x * fit.scale - r, fit.originY + y * fit.scale - r, 2 * r, 2 * r));
}

CGPathRef SGVesperMarkCreatePath(CGRect box, double progress) {
    CGMutablePathRef path = CGPathCreateMutable();
    if (CGRectIsEmpty(box) || progress <= 0) return path;
    SGMarkFit fit = markFit(box);
    NSUInteger count = (NSUInteger)llround(MIN(progress, 1) * kStamps);
    for (NSUInteger i = 0; i < count; i++) addStamp(path, fit, kSGVesperMarkStamps[i][0], kSGVesperMarkStamps[i][1], kSGVesperMarkStamps[i][2]);
    return path;
}

// How far one point of the wave swings at phase: 1 is as drawn. A ripple runs left to right; the ends dip the most
// (to 35%), the V in the middle the least (to 75%), so the mark is always readable.
static CGFloat swingAt(CGFloat x, double phase) {
    CGFloat fromMiddle = MIN(fabs(x - 50) / 40, 1);
    CGFloat depth = 0.25 + 0.4 * fromMiddle;
    CGFloat wave = 0.5 + 0.5 * sin(2 * M_PI * phase - x * 0.11);
    return 1 - depth * wave;
}

CGPathRef SGVesperMarkCreateBeatPath(CGRect box, double phase) {
    CGMutablePathRef path = CGPathCreateMutable();
    if (CGRectIsEmpty(box)) return path;
    SGMarkFit fit = markFit(box);
    for (NSUInteger i = 0; i < kStamps; i++) {
        CGFloat x = kSGVesperMarkStamps[i][0], y = kSGVesperMarkStamps[i][1];
        CGFloat line = kSGVesperMarkBaseline[1] + (x - kSGVesperMarkBaseline[0]) * kSGVesperMarkBaseline[2];
        addStamp(path, fit, x, line + (y - line) * swingAt(x, phase), kSGVesperMarkStamps[i][2]);
    }
    return path;
}

UIImage *SGVesperMarkImage(CGFloat height, UIColor *colour) {
    CGSize size = CGSizeMake(ceil(height * SGVesperMarkAspect()), height);
    UIImage *image = [[[UIGraphicsImageRenderer alloc] initWithSize:size] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        CGPathRef path = SGVesperMarkCreatePath(CGRectMake(0, 0, size.width, size.height), 1);
        CGContextAddPath(context.CGContext, path);
        CGContextSetFillColorWithColor(context.CGContext, (colour ?: UIColor.blackColor).CGColor);
        CGContextFillPath(context.CGContext);
        CGPathRelease(path);
    }];
    return colour ? image : [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

#pragma mark - The mark as a view

static const CFTimeInterval kDrawFor = 1.1, kHoldFor = 0.35, kBeat = 0.9;

@implementation SGVesperMarkView {
    CADisplayLink *_link;
    CFTimeInterval _began;
    BOOL _once;
    CGSize _beatSize;
}

+ (Class)layerClass {
    return CAShapeLayer.class;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    _progress = 1;
    self.userInteractionEnabled = NO;
    self.isAccessibilityElement = YES;
    self.accessibilityLabel = @"Vesper";
    [self tintColorDidChange];
    return self;
}

- (CAShapeLayer *)shape {
    return (CAShapeLayer *)self.layer;
}

- (void)tintColorDidChange {
    [super tintColorDidChange];
    self.shape.fillColor = self.tintColor.CGColor;
}

- (CGSize)intrinsicContentSize {
    if (_naturalHeight <= 0) return CGSizeMake(UIViewNoIntrinsicMetric, UIViewNoIntrinsicMetric);
    return CGSizeMake(ceil(_naturalHeight * SGVesperMarkAspect()), _naturalHeight);
}

- (CGSize)sizeThatFits:(CGSize)size {
    return _naturalHeight > 0 ? self.intrinsicContentSize : [super sizeThatFits:size];
}

- (void)setNaturalHeight:(CGFloat)naturalHeight {
    _naturalHeight = naturalHeight;
    [self invalidateIntrinsicContentSize];
}

- (void)setProgress:(double)progress {
    _progress = MAX(0, MIN(progress, 1));
    [self redraw];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self redraw];
    [self updateBeat];
}

- (void)redraw {
    [self showPath:SGVesperMarkCreatePath(self.bounds, _progress)];
}

- (void)showPath:(CGPathRef)path {
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.shape.path = path;
    [CATransaction commit];
    CGPathRelease(path);
}

- (void)setDrawing:(BOOL)drawing {
    if (_drawing == drawing) return;
    _drawing = drawing;
    if (drawing) _once = NO;
    [self updateLink];
    if (!drawing) self.progress = 1;
    if (_hidesWhenStopped) self.hidden = !drawing;
    [self updateBeat];
}

- (void)setBeating:(BOOL)beating {
    if (_beating == beating) return;
    _beating = beating;
    [self updateBeat];
}

// The beat runs in Core Animation, not on the main thread: the shape's path moves through the beat's shapes (each the
// same stamps, so it blends between them) and starts over. Nothing is drawn per frame here, so a list of playing
// signs costs nothing while it plays.
static NSString *const kBeatKey = @"vesper.beat";
static const int kBeatShapes = 12;

- (void)updateBeat {
    BOOL want = _beating && !_drawing && self.window && !CGRectIsEmpty(self.bounds);
    CAAnimation *running = [self.shape animationForKey:kBeatKey];
    if (!want) {
        if (running) [self.shape removeAnimationForKey:kBeatKey];
        return;
    }
    if (running && CGSizeEqualToSize(_beatSize, self.bounds.size)) return;
    _beatSize = self.bounds.size;
    NSMutableArray *shapes = [NSMutableArray arrayWithCapacity:kBeatShapes + 1];
    for (int i = 0; i <= kBeatShapes; i++) {
        CGPathRef path = SGVesperMarkCreateBeatPath(self.bounds, (double)i / kBeatShapes);
        [shapes addObject:(__bridge_transfer id)path];
    }
    CAKeyframeAnimation *beat = [CAKeyframeAnimation animationWithKeyPath:@"path"];
    beat.values = shapes;
    beat.duration = kBeat;
    beat.repeatCount = HUGE_VALF;
    beat.removedOnCompletion = NO;
    [self.shape addAnimation:beat forKey:kBeatKey];
}

- (void)drawOnce {
    _drawing = YES;
    _once = YES;
    [_link invalidate];
    _link = nil;
    _progress = 0;
    [self redraw];
    [self updateLink];
}

- (void)setHidesWhenStopped:(BOOL)hidesWhenStopped {
    _hidesWhenStopped = hidesWhenStopped;
    if (hidesWhenStopped) self.hidden = !_drawing;
}

- (void)startAnimating { self.drawing = YES; }
- (void)stopAnimating { self.drawing = NO; }
- (BOOL)isAnimating { return _drawing; }

- (void)didMoveToWindow {
    [super didMoveToWindow];
    [self updateLink];
    [self updateBeat];
}

// Runs only while drawing and on screen. No frame rate is asked for: a capped link would hold the
// screen's refresh down with it.
- (void)updateLink {
    BOOL want = _drawing && self.window;
    if (want && !_link) {
        _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick:)];
        [_link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
        _began = CACurrentMediaTime();
    } else if (!want && _link) {
        [_link invalidate];
        _link = nil;
    }
}

- (void)tick:(CADisplayLink *)link {
    CFTimeInterval since = CACurrentMediaTime() - _began;
    if (_drawing) {
        if (_once && since >= kDrawFor) {
            _drawing = NO;
            _once = NO;
            [self updateLink];
            self.progress = 1;
            [self updateBeat];
            return;
        }
        double t = MIN(fmod(since, kDrawFor + kHoldFor) / kDrawFor, 1);
        self.progress = 1 - pow(1 - t, 2.2);   // quick at first, slowing into the end, as a hand would
    }
}

- (void)removeFromSuperview {
    [_link invalidate];
    _link = nil;
    [super removeFromSuperview];
}

@end

SGVesperMarkView *SGVesperSpinner(CGFloat height, UIColor *colour) {
    SGVesperMarkView *mark = [SGVesperMarkView new];
    mark.naturalHeight = height;
    mark.frame = (CGRect){CGPointZero, mark.intrinsicContentSize};
    mark.tintColor = colour;
    mark.accessibilityLabel = @"Loading";
    mark.drawing = YES;
    return mark;
}

#pragma mark - The pixel world

typedef struct { int width, height; const char *const *rows; } SGArtData;

static SGArtData artData(SGVesperArt art) {
    switch (art) {
        case SGVesperArtUpdate: return (SGArtData){kSGVesperArtUpdateSize[0], kSGVesperArtUpdateSize[1], kSGVesperArtUpdate};
        case SGVesperArtUnplugged: return (SGArtData){kSGVesperArtUnpluggedSize[0], kSGVesperArtUnpluggedSize[1], kSGVesperArtUnplugged};
        case SGVesperArtListening:
        default: return (SGArtData){kSGVesperArtListeningSize[0], kSGVesperArtListeningSize[1], kSGVesperArtListening};
    }
}

static UIColor *paletteColour(char letter) {
    uint32_t rgb;
    switch (letter) {
        case 'W': rgb = 0xECEEF2; break;
        case 'L': rgb = 0xB0B6C0; break;
        case 'M': rgb = 0x787E8A; break;
        case 'D': rgb = 0x464B56; break;
        case 'S': rgb = 0x2C3038; break;
        case 'N': rgb = 0x223462; break;
        case 'B': rgb = 0x4F72DB; break;
        default: return nil;
    }
    return [UIColor colorWithRed:((rgb >> 16) & 0xFF) / 255.0 green:((rgb >> 8) & 0xFF) / 255.0 blue:(rgb & 0xFF) / 255.0 alpha:1];
}

CGSize SGVesperArtPixels(SGVesperArt art) {
    SGArtData data = artData(art);
    return CGSizeMake(data.width, data.height);
}

UIColor *SGVesperArtColourAt(SGVesperArt art, NSInteger x, NSInteger y) {
    SGArtData data = artData(art);
    if (x < 0 || y < 0 || x >= data.width || y >= data.height) return UIColor.clearColor;
    return paletteColour(data.rows[y][x]) ?: UIColor.clearColor;
}

UIImage *SGVesperArtImage(SGVesperArt art, CGFloat pixel) {
    SGArtData data = artData(art);
    CGFloat screen = UIScreen.mainScreen.scale ?: 2;
    CGFloat device = MAX(1, round(pixel * screen));   // each art pixel this many screen pixels
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = screen;
    format.opaque = NO;
    CGSize size = CGSizeMake(data.width * device / screen, data.height * device / screen);
    return [[[UIGraphicsImageRenderer alloc] initWithSize:size format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        CGContextRef cg = context.CGContext;
        CGContextSetShouldAntialias(cg, NO);
        CGFloat side = device / screen;
        for (int y = 0; y < data.height; y++) {
            const char *row = data.rows[y];
            for (int x = 0; x < data.width && row[x]; x++) {
                UIColor *colour = paletteColour(row[x]);
                if (!colour) continue;
                CGContextSetFillColorWithColor(cg, colour.CGColor);
                CGContextFillRect(cg, CGRectMake(x * side, y * side, side, side));
            }
        }
    }];
}

#pragma mark - Placing it

void SGVesperPlaceMarkBeforeTitle(UIView *mark, UILabel *title, CGRect line) {
    UIFont *font = title.font;
    CGFloat markHeight = round(font.capHeight * 1.25), markWidth = round(markHeight * SGVesperMarkAspect());
    // A one-line label sets its text's line in the middle of its height; the capitals' middle is half their height
    // under the ascender's top.
    CGFloat capMiddle = CGRectGetMinY(line) + (line.size.height - font.lineHeight) / 2 + font.ascender - font.capHeight / 2;
    mark.frame = CGRectMake(CGRectGetMinX(line), round(capMiddle - markHeight / 2), markWidth, markHeight);
    CGFloat titleX = CGRectGetMaxX(mark.frame) + round(markHeight * 0.3);
    title.frame = CGRectMake(titleX, CGRectGetMinY(line), MAX(0, CGRectGetMaxX(line) - titleX), line.size.height);
}

UIView *SGVesperArtHeader(SGVesperArt art, CGFloat width) {
    UIImageView *image = [[UIImageView alloc] initWithImage:SGVesperArtImage(art, 3)];
    image.layer.magnificationFilter = kCAFilterNearest;
    image.accessibilityIdentifier = @"vesper.art";
    CGSize size = image.image.size;
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, size.height + 36)];
    image.frame = CGRectMake(round((width - size.width) / 2), 28, size.width, size.height);
    image.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    header.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [header addSubview:image];
    return header;
}
