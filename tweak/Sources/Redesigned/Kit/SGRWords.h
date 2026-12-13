// Vesper's own words on Spotify's empty, offline and error screens (SGRWords.x).
#import <UIKit/UIKit.h>

// Vesper's words for one of Spotify's sentences, or nil for one not known; art is the pixel scene for a heading
// (an SGVesperArt), or -1.
NSString *SGRVesperWords(NSString *spotify, NSInteger *art);
// The pixel player a label shows above it, for the harness, and its placing.
UIImageView *SGRWordsArtOf(UILabel *label);
void SGRWordsLayoutArt(UILabel *label);
