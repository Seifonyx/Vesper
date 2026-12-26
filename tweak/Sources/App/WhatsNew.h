// What's new, once per version (the owner, 13 December 2026): after Vesper updates, one small sheet with the pixel
// player and the version's three main changes, the first three lines of its notes (whats-new.md's section, as the
// release carries it: New first, then Improved, then Fixed). See everything opens the whole notes. It shows once a
// version, a few seconds after the launch mark has gone, and never on a first install. The notes come from the release
// the updater stored, or from GitHub when the build came another way; with neither, it waits for the next launch.
#import <UIKit/UIKit.h>

#define SGKeyWhatsNewSeen @"spotifyglass.whatsNew.seen"

// The first `count` lines of a release's notes, New before Improved before Fixed.
NSArray<NSString *> *SGWhatsNewHighlights(NSString *notes, NSUInteger count);
// The sheet for `version` with `notes`, presented over the top screen. Returns it, for the harness.
UIViewController *SGShowWhatsNew(NSString *version, NSString *notes);
// This version's notes again (About Vesper), from the updater's store or GitHub.
void SGShowWhatsNewAgain(void);
