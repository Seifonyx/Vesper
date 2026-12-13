// Vesper's checkmark on a saved song (SGRSaveCheck.h).
#import "SGRSaveCheck.h"

// The tick in a box of 19 points: the short leg down, the long one up, the corner rounded.
static CGPathRef createTick(CGRect box, BOOL heavyLegOnly) {
    CGFloat s = MIN(box.size.width, box.size.height) / 19;
    CGFloat ox = CGRectGetMidX(box) - 9.5 * s, oy = CGRectGetMidY(box) - 9.5 * s;
    CGAffineTransform t = CGAffineTransformMakeTranslation(ox + 9.5 * s, oy + 9.5 * s);
    t = CGAffineTransformRotate(t, -6 * M_PI / 180);
    t = CGAffineTransformTranslate(t, -9.5 * s, -9.5 * s);
    CGMutablePathRef path = CGPathCreateMutable();
    CGPathMoveToPoint(path, &t, 3.6 * s, 10.2 * s);
    CGPathAddLineToPoint(path, &t, 7.7 * s, 14.3 * s);
    if (!heavyLegOnly) CGPathAddLineToPoint(path, &t, 15.9 * s, 5.0 * s);
    return path;
}

@implementation SGRSaveCheck {
    CAShapeLayer *_line, *_leg;
    CGRect _pathBox;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.userInteractionEnabled = NO;
    self.isAccessibilityElement = NO;
    _line = [CAShapeLayer layer];
    _leg = [CAShapeLayer layer];
    for (CAShapeLayer *layer in @[_leg, _line]) {
        layer.fillColor = nil;
        layer.lineCap = kCALineCapRound;
        layer.lineJoin = kCALineJoinRound;
        [self.layer addSublayer:layer];
    }
    _pathBox = CGRectNull;
    [self tintColorDidChange];
    return self;
}

- (CAShapeLayer *)lineLayer {
    return _line;
}

- (void)tintColorDidChange {
    [super tintColorDidChange];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _line.strokeColor = self.tintColor.CGColor;
    _leg.strokeColor = self.tintColor.CGColor;
    [CATransaction commit];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect box = CGRectMake(CGRectGetMidX(self.bounds) - 9.5, CGRectGetMidY(self.bounds) - 9.5, 19, 19);
    if (CGRectEqualToRect(box, _pathBox)) return;
    _pathBox = box;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _line.frame = _leg.frame = self.bounds;
    CGPathRef line = createTick(box, NO), leg = createTick(box, YES);
    _line.path = line;
    _leg.path = leg;
    CGPathRelease(line);
    CGPathRelease(leg);
    _line.lineWidth = 2.3;
    _leg.lineWidth = 3.3;
    [CATransaction commit];
}

- (void)drawIn {
    [self layoutIfNeeded];
    CAMediaTimingFunction *ease = [CAMediaTimingFunction functionWithControlPoints:0.3 :0.0 :0.2 :1];
    // The leg first, heavy, then the long stroke up, as a brush makes it: about a third of a second in all.
    CABasicAnimation *leg = [CABasicAnimation animationWithKeyPath:@"strokeEnd"];
    leg.fromValue = @0;
    leg.toValue = @1;
    leg.duration = 0.12;
    leg.timingFunction = ease;
    [_leg addAnimation:leg forKey:@"vesper.check.draw"];
    CABasicAnimation *line = [CABasicAnimation animationWithKeyPath:@"strokeEnd"];
    line.fromValue = @0;
    line.toValue = @1;
    line.duration = 0.34;
    line.timingFunction = ease;
    [_line addAnimation:line forKey:@"vesper.check.draw"];
    CASpringAnimation *pop = [CASpringAnimation animationWithKeyPath:@"transform.scale"];
    pop.fromValue = @0.82;
    pop.toValue = @1;
    pop.damping = 12;
    pop.stiffness = 260;
    pop.duration = pop.settlingDuration;
    [self.layer addAnimation:pop forKey:@"vesper.check.pop"];
}

@end
