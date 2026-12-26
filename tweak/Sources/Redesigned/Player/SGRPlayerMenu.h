// Vesper's options sheet (12 December 2026, the owner: the song's options were "cheap" -- a narrow card at the
// edge, every name wrapping, a chevron on every row -- and a song's and a playlist's options "unorganised,
// cluttered and overwhelming"): one sheet from the bottom for a song in the player and for a page's ⋯ (a
// playlist, an album). At its top what it is about (cover, name, who); the three things done most as big buttons;
// then a few named groups, every name on one line, its value at the right; what has more inside (Sound, Lyrics,
// More) opens as a page of its own inside the sheet, sliding in, the sheet's height gliding to fit; things that
// are on or off are switches; a choice is a checkmark. The destructive row sits alone at the bottom.
//
// PlayerMenu.x builds the items from Spotify's rows and its own, and places the sheet.
#import <UIKit/UIKit.h>

@class SGRPlayerMenuSection;

@interface SGRPlayerMenuItem : NSObject
@property (nonatomic, copy) NSString *title;
// Its value, shown at the right on the same line (Sound's "+6 dB · 1×", Lyrics' source).
@property (nonatomic, copy) NSString *subtitle;
// A template drawn in the row's colour: an SF Symbol at its own size, anything else fitted to the glyph box.
@property (nonatomic, strong) UIImage *image;
@property (nonatomic) BOOL destructive;
@property (nonatomic) BOOL disabled;
// What a tap does, for a plain row; for a switch, what turning it does (after `on` has changed).
@property (nonatomic, copy) void (^action)(void);
// A page of choices: each a row with a checkmark on the one `selected`.
@property (nonatomic, copy) NSArray<SGRPlayerMenuItem *> *children;
// A view of the caller's, `expansionHeight` tall: on a row of the sheet, its own page holding it; inside a page's
// section with no title of its own, the view itself in the group.
@property (nonatomic, copy) UIView *(^makeExpansion)(void);
@property (nonatomic) CGFloat expansionHeight;
// That view draws cards of its own (Sound), so it goes on the page as it is, not on one of the sheet's cards.
@property (nonatomic) BOOL ownCards;
// A page of its own made of sections (Lyrics: its timing, its source, its background).
@property (nonatomic, copy) NSArray<SGRPlayerMenuSection *> *pageSections;
// A switch, on or off; nil for anything else.
@property (nonatomic, strong) NSNumber *on;
// One of a group's choices (a checkmark on the one `selected`): tapped, the checkmark moves to it; on a page of
// nothing but choices, the page closes a moment later. A row's `children` are choices by themselves.
@property (nonatomic) BOOL choice;
@property (nonatomic) BOOL selected;
@property (nonatomic, copy) NSString *key;
+ (instancetype)itemWithTitle:(NSString *)title image:(UIImage *)image action:(void (^)(void))action;
// Whether a tap opens a page rather than doing something.
@property (nonatomic, readonly) BOOL opens;
@end

@interface SGRPlayerMenuSection : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSArray<SGRPlayerMenuItem *> *items;
// The big buttons across the top: up to three, each a glyph over its name.
@property (nonatomic) BOOL tiles;
+ (instancetype)sectionWithItems:(NSArray<SGRPlayerMenuItem *> *)items tiles:(BOOL)tiles;
+ (instancetype)sectionWithTitle:(NSString *)title items:(NSArray<SGRPlayerMenuItem *> *)items;
@end

// The widest the sheet is laid out (an iPad, a phone on its side); a phone's is its width less the margins.
extern const CGFloat SGRPlayerMenuWidth;

@interface SGRPlayerMenuCard : UIView
// The width it is laid out at (PlayerMenu.x sets it before asking its height). 0 is SGRPlayerMenuWidth.
@property (nonatomic) CGFloat layoutWidth;
// Content taller than this scrolls. 0 is no limit.
@property (nonatomic) CGFloat maxHeight;
// Its height changed (a page in or out, a view inside grown): the caller places it again, in the same animation.
@property (nonatomic, copy) void (^sizeChanged)(SGRPlayerMenuCard *card);
// Closed by the person: VoiceOver's escape, or dragged down.
@property (nonatomic, copy) void (^onEscape)(void);

// What the sheet is about, at the top of its first page; nil image leaves the cover out.
- (void)showHeaderTitle:(NSString *)title subtitle:(NSString *)subtitle image:(UIImage *)image;
- (void)showSections:(NSArray<SGRPlayerMenuSection *> *)sections;
// Vesper's mark drawing itself in place of the rows, while the caller waits for them.
- (void)showLoading;
// A row's value, in place, wherever it is (the first page or one opened).
- (void)setSubtitle:(NSString *)subtitle forKey:(NSString *)key;
// A view of the caller's grew or shrank: its height, in place, the sheet following.
- (void)setExpansionHeight:(CGFloat)height forKey:(NSString *)key;
// The height of what shows now (the first page or the one opened over it), uncapped.
- (CGFloat)preferredHeight;
// The page opened over the first one, by its row's key; nil on the first page.
@property (nonatomic, readonly) NSString *openPageKey;
- (void)openPageForKey:(NSString *)key;
- (void)closePage;

// Up from below on a spring, its groups following one after another. `anchor` is not used any more.
- (void)growFrom:(CGPoint)anchor;
- (void)shrinkAway:(void (^)(void))completion;
@end
