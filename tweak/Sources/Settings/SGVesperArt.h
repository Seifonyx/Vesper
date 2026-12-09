#import <UIKit/UIKit.h>

// Vesper's own art, for any layer to show: its mark and its pixel world (Settings/SGVesperArtData.h, drawn by
// scripts/identity/).
//
// The mark is a line of sound whose loudest swing is a V, brushed, tilted 10 degrees. It is wider than tall
// (SGVesperMarkAspect, width over height), and is drawn fitted in a box with its ink centred.

CGFloat SGVesperMarkAspect(void);
// The mark fitted in box, drawn from its start up to progress (0 to 1: 1 is the whole mark).
CGPathRef SGVesperMarkCreatePath(CGRect box, double progress) CF_RETURNS_RETAINED;
// The whole mark, height points tall, in colour (a template image when colour is nil, to take a view's tint).
UIImage *SGVesperMarkImage(CGFloat height, UIColor *colour);
// The whole mark fitted in box with its wave swinging about the line it rides on, as at phase (0 to 1, a beat):
// the swings shrink and grow in a ripple from left to right, the V moving least, so it stays the mark.
CGPathRef SGVesperMarkCreateBeatPath(CGRect box, double phase) CF_RETURNS_RETAINED;

// The mark as a view, in its tintColor, fitted in its bounds. While drawing is on it draws itself again and again
// (about a second a stroke, then a short hold), as Vesper's sign of waiting; off, it shows whole.
@interface SGVesperMarkView : UIView
@property (nonatomic) double progress;
@property (nonatomic, getter=isDrawing) BOOL drawing;
// Vesper's sign of playing: on, the wave swings to a beat (about 0.9 s) while the view is on screen; off, still.
@property (nonatomic, getter=isBeating) BOOL beating;
// Its size for Auto Layout: naturalHeight tall and as wide as the mark is (0, the default: none of its own).
@property (nonatomic) CGFloat naturalHeight;
// Draws itself once from nothing (on screen), then stays whole.
- (void)drawOnce;
// The calls of a UIActivityIndicatorView, so the mark can stand in for one: animating is drawing.
@property (nonatomic) BOOL hidesWhenStopped;
- (void)startAnimating;
- (void)stopAnimating;
- (BOOL)isAnimating;
@end

// Vesper's waiting sign in place of a spinner: the mark height points tall in colour, drawing itself, with an
// accessibility label of "Loading".
SGVesperMarkView *SGVesperSpinner(CGFloat height, UIColor *colour);

// The pixel world: an original pixel music player with earbuds, tilted, its screen navy.
typedef NS_ENUM(NSInteger, SGVesperArt) {
    SGVesperArtListening,   // lyrics on its screen, earbuds in, notes: welcome, About, empty lists
    SGVesperArtUpdate,      // the mark on its screen: the update sheet, What's New
    SGVesperArtUnplugged,   // screen dark, the cable loose: offline, nothing found, after a crash
};
// The art's size in its own pixels.
CGSize SGVesperArtPixels(SGVesperArt art);
// The art with each of its pixels a square about pixel points wide, snapped to whole screen pixels so none blurs.
UIImage *SGVesperArtImage(SGVesperArt art, CGFloat pixel);
// The colour of one of the art's pixels (clear outside it or where it has none), for checks.
UIColor *SGVesperArtColourAt(SGVesperArt art, NSInteger x, NSInteger y);

// Sets Vesper's mark before a title label on one line (line: where the title's line goes): the mark as tall as the
// title's capitals and a quarter more, its middle on theirs, a gap, then the title to the line's end.
void SGVesperPlaceMarkBeforeTitle(UIView *mark, UILabel *title, CGRect line);
// A page's empty state for a table's header: the art centred, its pixels about 3 points, with room around it.
UIView *SGVesperArtHeader(SGVesperArt art, CGFloat width);
