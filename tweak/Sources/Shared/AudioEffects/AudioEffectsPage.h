#import <UIKit/UIKit.h>
#import "AudioEffects.h"

UIViewController *SGDSPSettingsPage(void);
// Audio Lab for the song playing, opened from its Sound panel; what is changed is kept with the song (SGSongSound.h).
UIViewController *SGDSPSongPage(void);
// What the Mod Settings row reads out: Off, On, or how many effects are on.
NSString *SGDSPSummary(void);

// The pages the effects' rows push (AudioEffectsLibraryPage.m & AudioEffectsPresetsPage.m).
UIViewController *SGDSPLibraryPage(SGDSPFileKind kind);
UIViewController *SGDSPGraphicEqPage(void);
UIViewController *SGDSPPresetsPage(void);
UIViewController *SGDSPHeadphonesPage(void);

// Summaries for file and headphone rows.
NSString *SGDSPChosenFile(SGDSPFileKind kind);
NSString *SGDSPHeadphoneSummary(void);