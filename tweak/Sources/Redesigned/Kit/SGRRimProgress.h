// The playing bar's progress (NowPlayingBar.x), in Vesper's way: a fine line along the bar's lower edge, just inside
// the glass, rising up into both lower corners with the bar's own curve. What has played is soft white, what is left
// a faint track. Playing, the line is lit; paused, it dims. A jump (a seek, the next song) eases there; the ordinary
// tick of a playing song does not move anything else. No colour of its own, so it sits with any cover.
#import <UIKit/UIKit.h>

@interface SGRRimProgress : UIView
@property (nonatomic, readonly) CGFloat progress;
@property (nonatomic, readonly) CGFloat thickness;
@property (nonatomic, readonly, getter=isPlaying) BOOL playing;
// The bar's corner radius, which the line's corners follow; its height's half at most.
@property (nonatomic) CGFloat radius;
- (void)setProgress:(CGFloat)progress thickness:(CGFloat)thickness playing:(BOOL)playing;
// For the harness: the faint track and the part played, on the same path.
@property (nonatomic, readonly) CAShapeLayer *trackLayer;
@property (nonatomic, readonly) CAShapeLayer *playedLayer;
@end

// How far inside the bar's edge the line's middle runs, past half its thickness, in points.
extern const CGFloat SGRRimProgressInset;
// The part played's opacity, playing and paused.
extern const CGFloat SGRRimProgressLit, SGRRimProgressDimmed;
