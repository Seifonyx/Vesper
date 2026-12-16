#import "SGSongSound.h"
#import "Core/SGCore.h"
#import "AudioEffects.h"
#import "AudioEffectsApply.h"
#import "AudioEffectsPresets.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/SpeedPitch.h"
#import "Shared/AudioBoost/AudioBoost.h"

NSString *const SGSongSoundDidLoadNotification = @"SGSongSoundDidLoadNotification";
NSString *const SGSongSoundDidSaveNotification = @"SGSongSoundDidSaveNotification";

// Edits come in bursts (a slider sends twenty a second): the song's sound is written this long after the last.
static const NSTimeInterval kWriteAfter = 0.4;
// Speed only applies once Spotify's output is reached; a song loaded before that tries again this often, this many times.
static const NSTimeInterval kSpeedRetry = 1;
static const NSUInteger kSpeedTries = 12;

static NSString *sg_uri;        // the song whose sound is in the controls
static NSString *sg_unwritten;  // the song whose edits wait to be written
static BOOL sg_loading;         // a song's sound is being put in place: its setters' calls are not edits

static NSUserDefaults *store(void) {
    return NSUserDefaults.standardUserDefaults;
}

static NSDictionary<NSString *, NSDictionary *> *allSongs(void) {
    NSDictionary *songs = [store() dictionaryForKey:SGKeySongSounds];
    return [songs isKindOfClass:NSDictionary.class] ? songs : @{};
}

NSString *SGSongSoundCurrentURI(void) {
    return sg_uri;
}

NSUInteger SGSongSoundCount(void) {
    return allSongs().count;
}

BOOL SGSongSoundHasOwn(void) {
    return sg_uri.length && allSongs()[sg_uri] != nil;
}

#pragma mark - what a song's sound is

// Whether Audio Lab changes what this song sounds like: an effect on, or the output stage (always on with the engine)
// away from where it starts. Values of an effect that is off change nothing, and neither does the engine's switch alone.
static BOOL dspChangesSound(void) {
    if (!SGDSPSwitch(SGKeyDSP)) return NO;
    for (NSString *key in SGSongSoundKeys()) {
        if ([SGDSPEffectOf(key) isEqualToString:key] && ![key isEqualToString:SGKeyDSP] && SGDSPSwitch(key)) return YES;
    }
    for (NSString *key in @[SGKeyDSPPostGain, SGKeyDSPLimiterThreshold, SGKeyDSPLimiterRelease]) {
        if (fabs(SGDSPNumber(key) - SGDSPRangeFor(key).fallback) > 1e-6) return YES;
    }
    return NO;
}

// The sound in the controls now, or nil when it is Spotify's own: Audio Lab changing nothing, speed 1, pitch 0, no boost.
static NSDictionary *soundNow(void) {
    NSMutableDictionary *dsp = [NSMutableDictionary dictionary];
    for (NSString *key in SGSongSoundKeys()) {
        id value = [store() objectForKey:key];
        if (value) dsp[key] = value;
    }
    BOOL own = dspChangesSound();
    double speed = SGPlayerSpeed(), boost = SGBoostGainDB();
    float pitch = SGPlayerPitch();
    BOOL follows = SGPlayerPitchFollowsSpeed();
    if (fabs(speed - 1) > 0.001 || fabsf(pitch) > 0.001f || boost > 0) own = YES;
    if (!own) return nil;
    return @{@"dsp": dsp, @"speed": @(speed), @"pitch": @(pitch), @"follows": @(follows), @"boost": @(boost)};
}

static void writeSong(NSString *uri) {
    if (!uri.length) return;
    NSDictionary *sound = soundNow();
    NSMutableDictionary *songs = [allSongs() mutableCopy];
    if ([songs[uri] isEqual:sound] || (!songs[uri] && !sound)) return;
    songs[uri] = sound;   // nil takes it away
    [store() setObject:songs forKey:SGKeySongSounds];
    SGLog(@"song sound: %@ %@ (%lu songs have their own)", uri, sound ? @"kept with the song" : @"back to Spotify's own",
          (unsigned long)songs.count);
}

static void flush(void) {
    NSString *uri = sg_unwritten;
    sg_unwritten = nil;
    if (!uri) return;
    writeSong(uri);
    [NSNotificationCenter.defaultCenter postNotificationName:SGSongSoundDidSaveNotification object:nil];
}

void SGSongSoundEdited(void) {
    if (sg_loading || !sg_uri.length) return;
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ SGSongSoundEdited(); });
        return;
    }
    // The edit is this song's even if the next one starts before it is written.
    if (sg_unwritten && ![sg_unwritten isEqualToString:sg_uri]) flush();
    BOOL scheduled = sg_unwritten != nil;
    sg_unwritten = sg_uri;
    if (scheduled) return;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kWriteAfter * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ flush(); });
}

#pragma mark - putting a song's sound in place

static void applySpeed(NSString *uri, double speed, float pitch, BOOL follows, NSUInteger tries) {
    if (![uri isEqualToString:sg_uri]) return;
    if (fabs(speed - 1) > 0.001 && !SGPlayerSpeedAllowed()) {
        if (tries >= kSpeedTries) {
            SGLog(@"song sound: %@'s speed %.2f× could not apply, Spotify's output was not reached", uri, speed);
            return;
        }
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kSpeedRetry * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            applySpeed(uri, speed, pitch, follows, tries + 1);
        });
        return;
    }
    BOOL loading = sg_loading;
    sg_loading = YES;
    SGSetPlayerPitchFollowsSpeed(follows);
    SGSetPlayerSpeed(speed);
    if (!follows) SGSetPlayerPitch(pitch);
    sg_loading = loading;
    if (tries) {
        SGLog(@"song sound: %@'s speed %.2f× applied once Spotify's output was reached", uri, speed);
        [NSNotificationCenter.defaultCenter postNotificationName:SGSpeedPitchChangedNotification object:nil];
    }
}

static void loadSong(NSString *uri) {
    NSDictionary *sound = allSongs()[uri];
    NSDictionary *dsp = [sound[@"dsp"] isKindOfClass:NSDictionary.class] ? sound[@"dsp"] : @{};
    sg_loading = YES;
    for (NSString *key in SGSongSoundKeys()) {
        id value = dsp[key];
        if (value) [store() setObject:value forKey:key];
        else [store() removeObjectForKey:key];
    }
    // The headphones' correction plays under every song, so the engine stays on for it.
    BOOL headphones = SGDSPSwitch(SGKeyDSPGraphicEq);
    BOOL master = [dsp[SGKeyDSP] boolValue] || headphones;
    [store() setBool:master forKey:SGKeyDSP];
    SGDSPApply(SGKeyDSP);
    for (NSString *key in SGSongSoundKeys()) {
        NSString *effect = SGDSPEffectOf(key);
        if ([effect isEqualToString:key] && ![key isEqualToString:SGKeyDSP] && ![key isEqualToString:SGKeyDSP8D]) SGDSPApply(effect);
    }
    double boost = [sound[@"boost"] doubleValue];
    if (fabs(SGBoostGainDB() - boost) > 0.001) SGBoostSetGainDB(boost);
    sg_loading = NO;
    double speed = sound[@"speed"] ? [sound[@"speed"] doubleValue] : 1;
    float pitch = [sound[@"pitch"] floatValue];
    BOOL follows = sound[@"follows"] ? [sound[@"follows"] boolValue] : SGPlayerPitchFollowsSpeed();
    applySpeed(uri, speed, pitch, follows, 0);
    if (sound) {
        NSUInteger effects = 0;
        for (NSString *key in dsp) effects += [SGDSPEffectOf(key) isEqualToString:key] && ![key isEqualToString:SGKeyDSP] && [dsp[key] boolValue];
        SGLog(@"song sound: %@ plays with its own sound, %lu effects, speed %.2f×, pitch %+.1f, boost %.1f dB%@", uri,
              (unsigned long)effects, speed, pitch, boost, headphones ? @", over the headphones' correction" : @"");
    } else {
        SGLog(@"song sound: %@ has none of its own, Spotify's sound%@", uri, headphones ? @" with the headphones' correction" : @"");
    }
    [NSNotificationCenter.defaultCenter postNotificationName:SGSpeedPitchChangedNotification object:nil];
    [NSNotificationCenter.defaultCenter postNotificationName:SGSongSoundDidLoadNotification object:nil];
}

void SGSongSoundTrackChanged(NSString *uri) {
    if (!uri.length || [uri isEqualToString:sg_uri]) return;
    // What was changed for the last song is its own: written before this one's sound takes the controls.
    flush();
    sg_uri = [uri copy];
    loadSong(sg_uri);
}

void SGSongSoundResetCurrent(void) {
    if (!sg_uri.length) return;
    flush();
    NSMutableDictionary *songs = [allSongs() mutableCopy];
    [songs removeObjectForKey:sg_uri];
    [store() setObject:songs forKey:SGKeySongSounds];
    SGLog(@"song sound: %@ reset to Spotify's own", sg_uri);
    loadSong(sg_uri);
}

#pragma mark - from one sound for every song to one for each

// Once: what Keep for This Song kept moves over as those songs' sounds, and the sound that was every song's is saved
// as a preset ("My sound"), so it is one tap away in Audio Lab's presets, and taken off.
static void moveOver(void) {
    if ([store() boolForKey:SGKeySongSoundsMoved]) return;
    [store() setBool:YES forKey:SGKeySongSoundsMoved];
    NSMutableDictionary *songs = [allSongs() mutableCopy];
    NSDictionary *kept = [store() dictionaryForKey:SGKeySpeedPitchSongs];
    for (NSString *uri in [kept isKindOfClass:NSDictionary.class] ? kept : @{}) {
        NSDictionary *old = kept[uri];
        if (![old isKindOfClass:NSDictionary.class] || songs[uri]) continue;
        double reverb = [old[@"reverb"] doubleValue];
        NSDictionary *dsp = reverb > 0 ? @{SGKeyDSP: @YES, SGKeyDSPReverb: @YES, SGKeyDSPReverbAmount: @(reverb)} : @{};
        songs[uri] = @{@"dsp": dsp, @"speed": old[@"speed"] ?: @1, @"pitch": old[@"pitch"] ?: @0, @"follows": old[@"follows"] ?: @NO,
                       @"boost": @0};
    }
    [store() setObject:songs forKey:SGKeySongSounds];
    BOOL global = SGBoostGainDB() > 0;
    for (NSString *key in SGSongSoundKeys()) global |= ![key isEqualToString:SGKeyDSP] && [store() objectForKey:key] != nil;
    NSString *preset = nil;
    if (global) {
        preset = SGDSPPresetUniqueName(@"My sound");
        SGDSPSaveUserPreset(preset);
    }
    SGLog(@"song sound: moved to a sound for each song, %lu kept songs carried over%@", (unsigned long)songs.count,
          preset ? [NSString stringWithFormat:@", the sound every song had saved as the preset \"%@\"", preset] : @", no sound was set for every song");
}

#pragma mark - the song playing

@interface SGSongSoundWatcher : NSObject <SGPlayerStateObserver>
@end

@implementation SGSongSoundWatcher
- (void)playerStateDidChange:(SPTPlayerState *)state {
    SGSongSoundTrackChanged(SGURIString(state.track.URI));
}
@end

__attribute__((constructor)) static void watchSongs(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        moveOver();
        static SGSongSoundWatcher *watcher;
        watcher = [SGSongSoundWatcher new];
        SGAddPlayerStateObserver(watcher);
        SGSongSoundTrackChanged(SGURIString(SGPlayerState().track.URI));
    });
}
