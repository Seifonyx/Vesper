#import "SGRRimProgress.h"
#import "Core/SGCore.h"
#import "SGRTokens.h"

const CGFloat SGRRimProgressInset = 2;
const CGFloat SGRRimProgressLit = 0.92, SGRRimProgressDimmed = 0.5;
// A move this big is a jump, not the tick of a playing song: it eases over 0.35 s.
static const CGFloat kJump = 0.015;
static NSString *const kEaseKey = @"vesper.rim.ease";

@implementation SGRRimProgress {
    CAShapeLayer *_track, *_played;
    CGSize _pathSize;
    CGFloat _pathRadius, _pathThickness;
    BOOL _logged, _laidOut;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.userInteractionEnabled = NO;
    self.isAccessibilityElement = NO;
    _track = [CAShapeLayer layer];
    _played = [CAShapeLayer layer];
    for (CAShapeLayer *layer in @[_track, _played]) {
        layer.fillColor = nil;
        layer.lineCap = kCALineCapRound;
        layer.lineJoin = kCALineJoinRound;
        layer.actions = @{@"strokeEnd": NSNull.null, @"opacity": NSNull.null, @"path": NSNull.null, @"lineWidth": NSNull.null,
                          @"strokeColor": NSNull.null, @"bounds": NSNull.null, @"position": NSNull.null, @"hidden": NSNull.null};
        [self.layer addSublayer:layer];
    }
    _played.strokeEnd = 0;
    _pathSize = CGSizeMake(-1, -1);
    _radius = -1;
    return self;
}

- (CAShapeLayer *)trackLayer {
    return _track;
}

- (CAShapeLayer *)playedLayer {
    return _played;
}

- (void)setRadius:(CGFloat)radius {
    if (radius == _radius) return;
    _radius = radius;
    [self setNeedsLayout];
}

- (void)setProgress:(CGFloat)progress thickness:(CGFloat)thickness playing:(BOOL)playing {
    CGFloat was = _progress;
    BOOL wasPlaying = _playing;
    _progress = MIN(1, MAX(0, progress));
    _thickness = MIN(5, MAX(0, thickness));
    _playing = playing;
    self.hidden = _thickness <= 0;
    if (!_logged && self.window) {
        _logged = YES;
        SGLog(@"identity: the playing bar's progress runs along its lower edge into both corners, %@ at %.0f%%",
              playing ? @"lit" : @"dimmed while paused", _progress * 100);
    }
    // The part played: where it is now, eased there when it jumped (not on the first layout, and not with Reduce Motion).
    BOOL jump = _laidOut && fabs(_progress - was) > kJump && !SGRReduceMotion() && self.window;
    if (jump) {
        CABasicAnimation *ease = [CABasicAnimation animationWithKeyPath:@"strokeEnd"];
        ease.fromValue = @(((CAShapeLayer *)_played.presentationLayer ?: _played).strokeEnd);
        ease.toValue = @(_progress);
        ease.duration = 0.35;
        ease.timingFunction = [CAMediaTimingFunction functionWithControlPoints:0.2 :0.8 :0.2 :1];
        [_played addAnimation:ease forKey:kEaseKey];
    }
    _played.strokeEnd = _progress;
    // No dot at the very start before anything has played.
    _played.hidden = _progress < 0.002;
    CGFloat opacity = playing ? SGRRimProgressLit : SGRRimProgressDimmed;
    if (_laidOut && wasPlaying != playing && !SGRReduceMotion()) {
        CABasicAnimation *fade = [CABasicAnimation animationWithKeyPath:@"opacity"];
        fade.fromValue = @(((CAShapeLayer *)_played.presentationLayer ?: _played).opacity);
        fade.toValue = @(opacity);
        fade.duration = 0.3;
        [_played addAnimation:fade forKey:@"vesper.rim.fade"];
    }
    _played.opacity = opacity;
    [self setNeedsLayout];
}

// From the left side where the lower corner starts, round that corner, along the bottom, round the other corner, up to
// where it ends on the right: the bar's own outline, inset so the line sits just inside the glass's edge.
static CGPathRef createRim(CGSize size, CGFloat radius, CGFloat inset) {
    CGMutablePathRef path = CGPathCreateMutable();
    CGFloat w = size.width, h = size.height, bottom = h - inset;
    CGFloat r = MAX(0, radius - inset);
    if (r < 0.5) {
        CGPathMoveToPoint(path, NULL, inset, bottom);
        CGPathAddLineToPoint(path, NULL, w - inset, bottom);
        return path;
    }
    CGFloat top = h - radius;
    CGPathMoveToPoint(path, NULL, inset, top);
    CGPathAddArc(path, NULL, radius, top, r, M_PI, M_PI_2, true);
    CGPathAddLineToPoint(path, NULL, w - radius, bottom);
    CGPathAddArc(path, NULL, w - radius, top, r, M_PI_2, 0, true);
    return path;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGSize size = self.bounds.size;
    CGFloat radius = MIN(_radius >= 0 ? _radius : self.layer.cornerRadius, size.height / 2);
    CGFloat thickness = MAX(0.5, _thickness);
    UIColor *played = SGRPrimary();
    _track.strokeColor = [UIColor colorWithWhite:1 alpha:SGRIncreaseContrast() ? 0.22 : 0.12].CGColor;
    _played.strokeColor = played.CGColor;
    _track.frame = _played.frame = self.bounds;
    _track.lineWidth = _played.lineWidth = thickness;
    if (!CGSizeEqualToSize(size, _pathSize) || radius != _pathRadius || thickness != _pathThickness) {
        CGPathRef path = createRim(size, radius, SGRRimProgressInset + thickness / 2);
        _track.path = path;
        _played.path = path;
        CGPathRelease(path);
        _pathSize = size;
        _pathRadius = radius;
        _pathThickness = thickness;
    }
    _laidOut = YES;
}

@end
