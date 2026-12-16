// Vesper's launch moment (LaunchMark.m): the mark on black over the app's first key window once the app is in front, then gone.
#import <UIKit/UIKit.h>

// How long the cover stays whole, and how long it takes to fade.
extern const NSTimeInterval SGLaunchMarkHold, SGLaunchMarkFade;
// Puts the cover over window (once per launch; nil if one was shown already). For the harness.
UIView *SGShowLaunchMark(UIWindow *window);
// The cover while it is up.
UIView *SGLaunchMarkCover(void);
// Whether the app is still in the background for a window that became key: the mark waits until it is not. Replaced
// by the harness, which cannot put the app in the background.
extern BOOL (*SGLaunchMarkInBackground)(UIWindow *window);
