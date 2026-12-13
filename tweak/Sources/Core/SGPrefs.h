#import <Foundation/Foundation.h>

#define SGKeyStock @"spotifyglass.stock"

BOOL SGFlag(NSString *key, BOOL fallback);
BOOL SGEnabled(NSString *key);   // an unset switch is on
BOOL SGHidden(NSString *key);    // an unset switch is off
void SGSetEnabled(NSString *key, BOOL on);

NSInteger SGInt(NSString *key, NSInteger fallback);
void SGSetInt(NSString *key, NSInteger value);

extern NSString *const SGFlagOverridePrefix;
id SGFlagOverride(NSString *key);
void SGSetFlagOverride(NSString *key, id value);

void SGMigrateKey(NSString *from, NSString *to);

// Told of every switch, number and flag stored through SGSetEnabled, SGSetInt and SGSetFlagOverride, after it is
// stored, with the key as stored and what it held before (nil when unset). One watcher: Settings/SGRestartBar.m's,
// which counts the changes a restart has yet to apply. Main thread or not, as the setter was called.
void SGWatchPrefChanges(void (^watcher)(NSString *key, id before));

// Vesper's look, Vesper's choice (the owner, 12 December 2026: fewer knobs, one look everyone recognises): the
// settings that only changed how Vesper looks (its colour, the player's background, the lyrics style, the playing
// sign's switch...) are fixed. Read, they give the app's own default whatever was stored; set, they are ignored; a
// choice stored by an earlier build is cleared once at launch. The rows for them are left out of the settings
// (Settings/SGModPage.m hides a row whose key is fixed, or one marked with SGFixedBy).
BOOL SGLookFixed(NSString *key);
NSArray<NSString *> *SGLookFixedKeys(void);

// Quits Spotify so the hooks read the switches afresh on the next launch; the writes reach cfprefsd first.
void SGRestartSpotify(void);
