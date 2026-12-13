// Vesper's mark in Spotify's loading pictures (SGRLoadingMark.x), for the harness to call on its stand-ins.
#import <UIKit/UIKit.h>

@class SGVesperMarkView;

extern const CGFloat SGRLoadingMarkShare, SGRLoadingMarkLeast;
// Every placeholder in one of Encore's image views styled: graphite, its glyph gone, the mark in its middle.
void SGRStyleLoadingPictures(UIView *imageView);
void SGRStyleLoadingPlaceholder(UIView *placeholder);
SGVesperMarkView *SGRLoadingMarkIn(UIView *placeholder);
