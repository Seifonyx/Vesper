// The player, stood in for: a state whose position the checks set, and a player that notes what it was asked.
#import <UIKit/UIKit.h>
#import "Shared/Player/PlayerState.h"

@interface HarnessOptions : NSObject
@property (nonatomic) BOOL repeatingTrack;
@end
@implementation HarnessOptions
@end

@interface HarnessTrack : NSObject
@property (nonatomic, strong) id URI;
@property (nonatomic, copy) NSString *trackTitle, *artistName;
@end
@implementation HarnessTrack
@end

@interface HarnessState : NSObject
@property (nonatomic, strong) HarnessTrack *track;
@property (nonatomic, strong) HarnessOptions *options;
@property (nonatomic) BOOL isPaused, isPlaying;
@property (nonatomic) double position, duration;
@end
@implementation HarnessState
@end

@interface HarnessPlayer : NSObject
@property (nonatomic, strong) NSMutableArray<NSString *> *asked;
@end
@implementation HarnessPlayer
- (instancetype)init { if ((self = [super init])) _asked = [NSMutableArray array]; return self; }
- (void)seekTo:(double)seconds { [self.asked addObject:[NSString stringWithFormat:@"seek %.1f", seconds]]; }
- (id)skipToNextTrackWithOptions:(id)options { [self.asked addObject:@"next"]; return nil; }
- (id)resume:(id)options { [self.asked addObject:@"resume"]; return nil; }
@end

HarnessState *HarnessPlaying;
HarnessPlayer *HarnessThePlayer;
static NSHashTable *sg_observers;

NSString *SGURIString(id uri) { return [uri isKindOfClass:NSString.class] ? uri : [uri isKindOfClass:NSURL.class] ? [uri absoluteString] : nil; }
void SGAddPlayerStateObserver(id<SGPlayerStateObserver> observer) {
    if (!sg_observers) sg_observers = [NSHashTable weakObjectsHashTable];
    [sg_observers addObject:observer];
}
SPTPlayerState *SGPlayerState(void) { return (SPTPlayerState *)HarnessPlaying; }
id<SPTPlayer> SGPlaybackPlayer(void) { return (id<SPTPlayer>)HarnessThePlayer; }
void HarnessTellObservers(void) {
    for (id<SGPlayerStateObserver> observer in sg_observers.allObjects) [observer playerStateDidChange:SGPlayerState()];
}
