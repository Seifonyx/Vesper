// One bar for every change a restart has yet to apply (the owner, 13 December 2026: "one restart bar" in place of each
// switch saying so). While one of the mod's pages is in front, every switch, choice and flag stored (Core/SGPrefs.h
// SGWatchPrefChanges) is compared with what it held when it was first changed this launch; those that differ now are
// pending, and a glass bar at the bottom of the pages says how many, with Restart. Switching one back takes it off.
// Settings that apply at once are named with SGLiveSetting and never counted. Main thread.
#import <UIKit/UIKit.h>

// A setting that applies as soon as it is stored (the tab bar's labels): changing it needs no restart.
void SGLiveSetting(NSString *key);
// The keys whose stored value differs from what they held before this launch first changed them, sorted.
NSArray<NSString *> *SGPendingRestartKeys(void);
// What Restart does: App sets it (Spotify opened again through LiveContainer where it can); else SGRestartSpotify.
void SGSetRestartAction(void (^action)(void));
// SGPage calls these as a page appears and goes: the bar follows the page in front, and leaves with the last of them.
void SGRestartBarPageAppeared(UIViewController *page);
void SGRestartBarPageDisappeared(UIViewController *page);
// The height a page leaves free under its last row for the bar (0 while there is none).
CGFloat SGRestartBarRoom(void);
// The bar itself, for the harness; nil before it was first needed.
UIView *SGRestartBarView(void);
