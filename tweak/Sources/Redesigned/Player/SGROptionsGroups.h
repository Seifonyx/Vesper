// Where each of Spotify's rows goes in Vesper's options sheet (SGRPlayerMenu.h), with no side effects, so
// harness/optionsheet can check it against the rows the phone showed. Spotify's rows are known by their number
// (the player's, 9.1.78) or else by their words (a page's: a playlist, an album), in English as the phone has them;
// a row not known here goes under More, never lost.
#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, SGROptionsPlace) {
    SGROptionsPlaceMore,          // under More
    SGROptionsPlaceTile,          // the big buttons across the top
    SGROptionsPlaceEdit,          // a playlist's Edit group
    SGROptionsPlaceLibrary,       // In your library: switches and where it is kept
    SGROptionsPlaceGoTo,          // a song's Go to: its album, its artist
    SGROptionsPlaceDestructive,   // alone at the bottom, in red
};

@interface SGROptionsPlacement : NSObject
@property (nonatomic) SGROptionsPlace place;
// The name it shows (shorter than Spotify's where Spotify's wraps), and its order within its group.
@property (nonatomic, copy) NSString *title;
@property (nonatomic) NSInteger order;
// A switch, and whether it is on now (Spotify's row says what tapping it would do: "Remove download..." is on).
@property (nonatomic, strong) NSNumber *on;
@property (nonatomic, copy) NSString *symbol;
@end

// A row of the player's sheet for a song.
SGROptionsPlacement *SGROptionsPlaceSongRow(NSString *identifier, NSString *title);
// A row of a page's sheet (a playlist, an album).
SGROptionsPlacement *SGROptionsPlacePageRow(NSString *title);
// The symbol for a row by its words, every row of the sheet having one (Spotify's own and Vesper's), or nil for words
// not known here: the row then takes Spotify's own glyph, else SGROptionsFallbackSymbol.
NSString *SGROptionsSymbolFor(NSString *title);
extern NSString *const SGROptionsFallbackSymbol;
