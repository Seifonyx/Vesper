// Parts of a song cut out (the owner, 18 December 2026: "a feature where I can cut a part of the song"). Each song keeps
// its own cuts, under its URI, as start and end times in seconds; while it plays, reaching a cut jumps to its end, and a
// cut that runs to the song's end goes on to the next song. Either look: the redesign's options sheet opens the editor
// (SGSongCutsEditor.h), Settings > Vesper > Player lists every song with cuts.
#import <Foundation/Foundation.h>

#define SGKeySongCuts @"spotifyglass.songCuts"   // URI -> @[@[start, end], ...], seconds, sorted, apart

extern NSString *const SGSongCutsDidChangeNotification;   // object: the URI
extern const double SGSongCutShortest;                     // seconds: a cut shorter is not kept
extern const NSUInteger SGSongCutsMost;                    // per song

// A song's cuts, sorted and apart, [] for none.
NSArray<NSArray<NSNumber *> *> *SGSongCutsFor(NSString *uri);
// Stores a song's cuts (made sorted, apart and inside the song by SGSongCutsTidy), or removes them all when empty.
void SGSongCutsSet(NSString *uri, NSArray<NSArray<NSNumber *> *> *cuts, double duration);
// Cuts sorted, the overlapping and touching ones joined, each inside 0...duration (no limit when duration <= 0), the ones
// shorter than SGSongCutShortest left out, at most SGSongCutsMost.
NSArray<NSArray<NSNumber *> *> *SGSongCutsTidy(NSArray *cuts, double duration);
// Where a song at `position` goes: -1 to play on, else the position to jump to; `duration` or more is the next song.
double SGSongCutsJumpFrom(NSArray<NSArray<NSNumber *> *> *cuts, double position, double duration);
// The cuts in words: "0:12 to 0:40, 3:10 to the end".
NSString *SGSongCutsDescribe(NSArray<NSArray<NSNumber *> *> *cuts, double duration);
NSString *SGSongCutsTime(double seconds);   // 0:12, 1:05:09
// Every song with cuts: URI -> cuts. And the titles kept beside them, for the list (SGSongCutsTitleFor).
NSDictionary<NSString *, NSArray *> *SGSongCutsAll(void);
NSString *SGSongCutsTitleFor(NSString *uri);
// The watcher: the playing song's cuts are kept to while it plays. Started at launch.
void SGSongCutsStart(void);
// One look at the player now (the watcher's tick; the harness calls it). Returns what it did, nil for nothing.
NSString *SGSongCutsCheckNow(void);
