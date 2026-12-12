#import <UIKit/UIKit.h>

#define SGRKeyAccent @"spotifyglass.redesign.accent"   // 0xRRGGBB
#define SGRKeyAccentAuto @"spotifyglass.redesign.accent.auto"
#define SGRKeyAccentRecent @"spotifyglass.redesign.accent.recent"
#define SGRKeyPrettierIcons @"spotifyglass.redesign.prettierIcons"
#define SGKeyHideExplicit @"spotifyglass.hideExplicit"

// Vesper's colour, "starlight": a pale silver with a breath of the navy in it, #B7C4E2. It was a full blue, #4F72DB,
// which on every switch, play button, checkmark and chosen tab (where Spotify had its green) read as forced; this one
// sits with the graphite and the navy field instead of shouting over them, and Spotify's black glyphs read on it.
// The native look keeps its own copy (Native/Appearance/Accent.x).
#define SGRVesperAccentRGB 0xB7C4E2

extern NSNotificationName const SGRAccentDidChangeNotification;

UIColor *SGRAccentColor(void);   // nil while Spotify's own green is kept
NSString *SGRAccentLabel(void);  // "#RRGGBB", or the name of Spotify's own
void SGRPickAccent(void);        // the system colour picker over the top of the app, stored on the way out

@class SGModRow;
NSArray<SGModRow *> *SGRAppearanceRows(void);   // the accent colour, for the Appearance card
