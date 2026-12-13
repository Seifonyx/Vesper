#import <UIKit/UIKit.h>

@class SGModRow;

#define SGKeySidebarBadgeText @"spotifyglass.sidebarBadgeText"
extern NSNotificationName const SGSidebarBadgeTextDidChangeNotification;

// Redesigned UI, the one switch between the two looks, and what its ⓘ reads out.
void SGSetRedesignedUI(BOOL on);
extern NSString *const SGRedesignedUIInfo;

UIViewController *SGAppearanceSettingsPage(void);   // Colour & type for the selected look and the shared sidebar badge
SGModRow *SGLookRow(void);                          // the Redesigned UI switch, or "Needs iOS 26"
UIViewController *SGPagesSettingsPage(void);        // the redesign's Playlists, Albums and Artists on one page
UIViewController *SGPlayerSettingsPage(void);
UIViewController *SGLyricsSettingsPage(void);  // its sources in either look, and the redesign's display
UIViewController *SGNavbarPage(void);       // the tab editor of whichever look is stored
