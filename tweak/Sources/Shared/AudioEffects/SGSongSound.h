// Each song's own sound (the owner, 16 December 2026: "each tweak is saved in the song's settings itself, not for
// each song, and it is saved for the next time I play that song"). Every audio edit made while a song plays (speed,
// pitch, pitch follows speed, boost, reverb, and every Audio Lab effect, its switch, values, curves and files) is that
// song's: it is stored under the song's URI the moment it is made, and when the song plays again it comes back. A song
// with no edits plays as Spotify made it. The headphones' correction (Graphic EQ, which AutoEq fills per headphone)
// and Fade on pause are not a song's: they apply to every song.
//
// Changing songs stores nothing; the new song's sound is loaded over the old one's. Main thread.
#import <Foundation/Foundation.h>

#define SGKeySongSounds @"spotifyglass.songSounds"          // URI -> the song's values (SGSongSoundValues' shape)
#define SGKeySongSoundsMoved @"spotifyglass.songSounds.moved" // the one-time move from the global sound has run

// Posted after a song's sound was loaded (a new song, or a reset), so open panels show it.
extern NSString *const SGSongSoundDidLoadNotification;
// Posted after the playing song's sound was written (an edit settled), so a summary of it can be shown again.
extern NSString *const SGSongSoundDidSaveNotification;

// Called by every audio setter after it stored its value (AudioEffectsSettings.m, SpeedPitch.x, AudioBoost.x).
// Stores the playing song's sound, unless a song's sound is being loaded.
void SGSongSoundEdited(void);
// The player moved to `uri` (the song watcher; the harness calls it directly). Loads that song's sound.
void SGSongSoundTrackChanged(NSString *uri);
// The song whose sound the controls show, nil before one played.
NSString *SGSongSoundCurrentURI(void);
// Whether the playing song has a sound of its own, and how many songs do.
BOOL SGSongSoundHasOwn(void);
NSUInteger SGSongSoundCount(void);
// The playing song back to Spotify's own sound, its stored sound gone.
void SGSongSoundResetCurrent(void);
// The keys a song's sound is made of (Audio Lab's, without the headphones' Graphic EQ).
NSArray<NSString *> *SGSongSoundKeys(void);
