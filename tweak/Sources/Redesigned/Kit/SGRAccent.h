#import <UIKit/UIKit.h>

#define SGRKeyAccent @"spotifyglass.redesign.accent"   // 0xRRGGBB
#define SGRKeyAccentAuto @"spotifyglass.redesign.accent.auto"
#define SGRKeyAccentRecent @"spotifyglass.redesign.accent.recent"
#define SGRKeyPrettierIcons @"spotifyglass.redesign.prettierIcons"
#define SGKeyHideExplicit @"spotifyglass.hideExplicit"

// Vesper's colour, "starlight": a pale silver-blue, #A6BBED. It was a full blue, #4F72DB, which on every switch, play
// button, checkmark and chosen tab (where Spotify had its green) read as forced; then #B7C4E2, which the owner found a
// touch dull (13 December 2026), so a little more of the navy came back into it. It sits with the graphite and the
// navy field, and Spotify's black glyphs read on it. It marks only what is on, chosen or playing (colour by meaning).
// The native look keeps its own copy (Native/Appearance/Accent.x).
#define SGRVesperAccentRGB 0xA6BBED

extern NSNotificationName const SGRAccentDidChangeNotification;

UIColor *SGRAccentColor(void);   // nil while Spotify's own green is kept
NSString *SGRAccentLabel(void);  // "#RRGGBB", or the name of Spotify's own
void SGRPickAccent(void);        // the system colour picker over the top of the app, stored on the way out

@class SGModRow;
NSArray<SGModRow *> *SGRAppearanceRows(void);   // the accent colour, for the Appearance card
