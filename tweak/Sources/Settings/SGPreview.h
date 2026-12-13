// A switch's before and after (the owner, 13 December 2026: "a small before and after picture under switches that
// change how something looks"). A row with a preview (SGModRow.preview) gets a second row under it in the same card: two
// small screens side by side, Off and On, drawn by the row's block; the one the switch is at now is ringed in starlight.
// The screens are drawn, not pictures of Spotify: a few grey shapes for what stays, white for what the switch changes.
// Main thread.
#import <UIKit/UIKit.h>

@class SGModRow;

// Draws one small screen into the current context: `screen` is its rectangle, `on` which side it is.
typedef void (^SGPreviewDraw)(CGRect screen, BOOL on);

// Gives a row its preview; returns the row.
SGModRow *SGWithPreview(SGModRow *row, SGPreviewDraw draw);

// The two screens, for a page's preview row. `on` rings that side.
@interface SGPreviewPair : UIView
@property (nonatomic, copy) SGPreviewDraw draw;
@property (nonatomic) BOOL on;
+ (CGFloat)height;
@end

#pragma mark - the drawing kit, in a screen's own proportions

// A point inside `screen` from fractions of its width and height.
CGRect SGPreviewRect(CGRect screen, CGFloat x, CGFloat y, CGFloat w, CGFloat h);
// A filled shape: white at `alpha` (what the switch changes is drawn at 0.9, what stays at 0.18), corner `radius` points.
void SGPreviewFill(CGRect rect, CGFloat alpha, CGFloat radius);
void SGPreviewFillColor(CGRect rect, UIColor *color, CGFloat radius);
void SGPreviewCircle(CGPoint centre, CGFloat radius, CGFloat alpha);
// Text as a few grey lines of falling length.
void SGPreviewLines(CGRect rect, NSUInteger count, CGFloat alpha);
// The cover's colours: a soft fade of the sample cover's two colours from the top of `rect`.
void SGPreviewArtworkFade(CGRect rect, CGFloat strength);
// The sample cover: a square of the same two colours.
void SGPreviewCover(CGRect rect, CGFloat radius);
// The common pieces: a player's controls row (shuffle and repeat optional), a mini player bar, a tab bar.
void SGPreviewControls(CGRect screen, CGFloat y, BOOL sides, UIColor *sideColor);
void SGPreviewMiniPlayer(CGRect screen, BOOL deviceButton, BOOL moving);
void SGPreviewTabBar(CGRect screen);
