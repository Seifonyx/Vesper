// What SGSongSound.m calls and the harness does not build: the engine (each apply logged), the player's speed and
// pitch, Boost and the player state. The setters tell the song store of each change, as the real ones do.
#import <UIKit/UIKit.h>
#import "Shared/Player/PlayerState.h"
#import "Shared/AudioEffects/SGSongSound.h"

NSNotificationName const SGSpeedPitchChangedNotification = @"SGSpeedPitchChangedNotification";
NSUInteger HarnessApplies = 0;
void SGDSPApply(NSString *effect) { HarnessApplies++; }

static double sg_speed = 1, sg_boost = 0;
static float sg_pitch = 0;
static BOOL sg_follows = NO;
double SGPlayerSpeed(void) { return sg_speed; }
BOOL SGPlayerSpeedAllowed(void) { return YES; }
void SGSetPlayerSpeed(double speed) { sg_speed = speed; SGSongSoundEdited(); }
float SGPlayerPitch(void) { return sg_pitch; }
void SGSetPlayerPitch(float semitones) { sg_pitch = semitones; SGSongSoundEdited(); }
BOOL SGPlayerPitchFollowsSpeed(void) { return sg_follows; }
void SGSetPlayerPitchFollowsSpeed(BOOL follows) { sg_follows = follows; if (follows) sg_pitch = 0; SGSongSoundEdited(); }
double SGBoostGainDB(void) { return sg_boost; }
void SGBoostSetGainDB(double decibels) { sg_boost = decibels; SGSongSoundEdited(); }

NSString *SGURIString(id uri) { return [uri isKindOfClass:NSString.class] ? uri : nil; }
SPTPlayerState *SGPlayerState(void) { return nil; }
void SGAddPlayerStateObserver(id<SGPlayerStateObserver> observer) {}
