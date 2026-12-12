#import "SGRWaveProgress.h"
#import "Core/SGCore.h"
#import "SGRTokens.h"

const CGFloat SGRWaveProgressAmplitude = 2;
const CGFloat SGRWaveProgressWavelength = 14;
static const CGFloat kInset = 8;
static const CFTimeInterval kTravel = 1.1;   // one wavelength
static NSString *const kTravelKey = @"vesper.wave.travel";

@implementation SGRWaveProgress {
    UIView *_track;
    UIView *_clip;
    CAShapeLayer *_wave;
    CGFloat _pathWidth, _pathAmplitude;
    BOOL _logged;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.userInteractionEnabled = NO;
    self.isAccessibilityElement = NO;
    _track = [UIView new];
    _track.backgroundColor = [UIColor colorWithWhite:1 alpha:0.14];
    _clip = [UIView new];
    _clip.clipsToBounds = YES;
    _wave = [CAShapeLayer layer];
    _wave.fillColor = nil;
    _wave.strokeColor = SGRAccent().CGColor;
    _wave.lineCap = kCALineCapRound;
    _wave.lineJoin = kCALineJoinRound;
    [_clip.layer addSublayer:_wave];
    [self addSubview:_track];
    [self addSubview:_clip];
    _pathWidth = -1;
    return self;
}

- (CAShapeLayer *)waveLayer {
    return _wave;
}

- (UIView *)playedClip {
    return _clip;
}

- (void)setProgress:(CGFloat)progress thickness:(CGFloat)thickness playing:(BOOL)playing {
    _progress = MIN(1, MAX(0, progress));
    _thickness = MIN(5, MAX(0, thickness));
    BOOL changed = playing != _playing;
    _playing = playing;
    self.hidden = _thickness <= 0;
    if (changed && !_logged) {
        _logged = YES;
        SGLog(@"identity: the playing bar's progress is Vesper's wave, %@", playing ? @"moving" : @"flat while paused");
    }
    [self setNeedsLayout];
}

// A wave from one wavelength before the start to one after the end, so moving it by a wavelength never shows an end.
static CGPathRef createWave(CGFloat width, CGFloat amplitude, CGFloat middle) {
    CGMutablePathRef path = CGPathCreateMutable();
    CGFloat start = -SGRWaveProgressWavelength, end = width + SGRWaveProgressWavelength;
    CGPathMoveToPoint(path, NULL, start, middle);
    for (CGFloat x = start + 1; x <= end; x += 1) {
        CGPathAddLineToPoint(path, NULL, x, middle - amplitude * sin(2 * M_PI * (x - start) / SGRWaveProgressWavelength));
    }
    return path;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = MAX(0, self.bounds.size.width - kInset * 2);
    CGFloat middle = self.bounds.size.height - 3 - _thickness / 2;
    _track.frame = CGRectMake(kInset, middle - _thickness / 2, width, _thickness);
    _track.layer.cornerRadius = _thickness / 2;
    BOOL moving = _playing && !SGRReduceMotion();
    CGFloat amplitude = _playing ? SGRWaveProgressAmplitude : 0;
    CGFloat room = SGRWaveProgressAmplitude + _thickness;
    _clip.frame = CGRectMake(kInset - _thickness / 2, middle - room, width * _progress + _thickness, room * 2);
    _wave.lineWidth = _thickness;
    _wave.strokeColor = SGRAccent().CGColor;
    _wave.frame = CGRectMake(_thickness / 2, 0, width, room * 2);
    if (width != _pathWidth || amplitude != _pathAmplitude) {
        CGPathRef path = createWave(width, amplitude, room);
        if (_pathWidth >= 0 && width == _pathWidth) {
            CABasicAnimation *ease = [CABasicAnimation animationWithKeyPath:@"path"];
            ease.fromValue = (__bridge id)_wave.path;
            ease.toValue = (__bridge id)path;
            ease.duration = 0.3;
            [_wave addAnimation:ease forKey:@"vesper.wave.ease"];
        }
        _wave.path = path;
        CGPathRelease(path);
        _pathWidth = width;
        _pathAmplitude = amplitude;
    }
    BOOL travelling = [_wave animationForKey:kTravelKey] != nil;
    if (moving && !travelling && self.window) {
        CABasicAnimation *travel = [CABasicAnimation animationWithKeyPath:@"transform.translation.x"];
        travel.fromValue = @(-SGRWaveProgressWavelength);
        travel.toValue = @0;
        travel.duration = kTravel;
        travel.repeatCount = HUGE_VALF;
        travel.removedOnCompletion = NO;
        [_wave addAnimation:travel forKey:kTravelKey];
    } else if (!moving && travelling) {
        [_wave removeAnimationForKey:kTravelKey];
    }
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    // Core Animation drops animations of a layer that leaves the window; laid out again, it is added back.
    if (!self.window) [_wave removeAnimationForKey:kTravelKey];
    [self setNeedsLayout];
}

@end
