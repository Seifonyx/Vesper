// The head-motion side of AirPods gestures (HeadGestures.x), which needs AirPods: only what the page calls.
#import <UIKit/UIKit.h>
#import "Shared/HeadGestures/HeadGestures.h"

SGHeadAction SGHeadGestureAction(SGHeadGesture gesture) { return SGHeadActionNothing; }
void SGSetHeadGestureAction(SGHeadGesture gesture, SGHeadAction action) {}
void SGHeadGesturesCue(SGHeadCue cue) {}
void SGHeadGesturesSettingsChanged(void) {}
BOOL SGHeadGesturesAvailable(void) { return NO; }
void SGHeadGesturesTry(double seconds, void (^done)(SGHeadGesture gesture, BOOL heard)) {}
void SGPresentHeadGesturesTeaching(UIViewController *owner, void (^closed)(void)) {}
