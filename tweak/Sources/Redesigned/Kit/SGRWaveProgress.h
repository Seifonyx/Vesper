// The playing bar's progress (NowPlayingBar.x), in Vesper's way: what has played is a thin wave in the accent,
// moving while the song plays like the playing sign's (SGRPlayingSign.x), flat while it is paused; what is left is a
// faint flat line. With Reduce Motion the wave stands still.
#import <UIKit/UIKit.h>

@interface SGRWaveProgress : UIView
@property (nonatomic, readonly) CGFloat progress;
@property (nonatomic, readonly) CGFloat thickness;
@property (nonatomic, readonly, getter=isPlaying) BOOL playing;
- (void)setProgress:(CGFloat)progress thickness:(CGFloat)thickness playing:(BOOL)playing;
// For the harness: the wave's layer and the view that holds it to the part played.
@property (nonatomic, readonly) CAShapeLayer *waveLayer;
@property (nonatomic, readonly) UIView *playedClip;
@end

// The wave's height either side of the line while playing, and its length, in points.
extern const CGFloat SGRWaveProgressAmplitude;
extern const CGFloat SGRWaveProgressWavelength;
