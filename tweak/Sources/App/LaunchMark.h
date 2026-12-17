// Vesper's launch moment (LaunchMark.m): black over the app's first window as it comes, the mark drawn on it once the
// app is in front, gone once Spotify's own launch screen has.
#import <UIKit/UIKit.h>

// The least the mark stays up, the most it waits for Spotify's launch screen to go, and how long it takes to fade.
extern const NSTimeInterval SGLaunchMarkHold, SGLaunchMarkLongest, SGLaunchMarkFade;
// Puts the cover over window and draws the mark (nil while a cover is up). For the harness.
UIView *SGShowLaunchMark(UIWindow *window);
// The cover while it is up.
UIView *SGLaunchMarkCover(void);
// Whether the app is still in the background for a window that became key: its cover waits, undrawn, until it is not. Replaced
// by the harness, which cannot put the app in the background.
extern BOOL (*SGLaunchMarkInBackground)(UIWindow *window);
