// Vesper's launch moment (LaunchMark.m): the mark on black over the first key window, then gone.
#import <UIKit/UIKit.h>

// How long the cover stays whole, and how long it takes to fade.
extern const NSTimeInterval SGLaunchMarkHold, SGLaunchMarkFade;
// Puts the cover over window (once per launch; nil if one was shown already). For the harness.
UIView *SGShowLaunchMark(UIWindow *window);
// The cover while it is up.
UIView *SGLaunchMarkCover(void);
