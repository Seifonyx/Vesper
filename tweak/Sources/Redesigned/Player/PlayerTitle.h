#import <UIKit/UIKit.h>

// The player's song name in Vesper's lettering. Spotify's label keeps the frame it was given: a name the serif would
// draw wider is set as much smaller, so nothing moves and no name is cut that was whole.
// `marquee` is the view with the identifier now-playing-title-label; its labels are dressed again whenever Spotify sets
// their text. YES when a label changed.
BOOL SGRPlayerTitleDress(UIView *marquee);
