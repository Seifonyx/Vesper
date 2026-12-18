#import <UIKit/UIKit.h>

// The sheet that cuts parts of the playing song (SGSongCuts.h): a line of the whole song with its cut parts and the one
// being made, its start and end set to where the song is now or nudged a second at a time, Listen (from a few seconds
// before, to hear the jump), and the parts already cut, each with a button to put it back.
@interface SGSongCutsEditor : UIViewController
- (instancetype)initWithURI:(NSString *)uri title:(NSString *)title duration:(double)duration;
@property (nonatomic, readonly) NSString *uri;
// For the harness: the part being made, and what Cut this part would store.
@property (nonatomic) double start, end;
- (void)cutThisPart;
- (void)removeCutAt:(NSUInteger)index;
@end

// For the playing song, over `presenter`; NO when nothing plays.
BOOL SGSongCutsPresentEditor(UIViewController *presenter);
// The options sheet's line under "Cut a part": "2 parts cut" or nil.
NSString *SGSongCutsSummaryForPlaying(void);

// Settings > Vesper > Cut parts: every song with parts cut, what is cut, and a way to put a song's parts back.
UIViewController *SGSongCutsSettingsPage(void);
NSString *SGSongCutsSettingsSummary(void);   // "2 songs" or "None"
