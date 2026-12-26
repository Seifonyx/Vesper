// A page of sections of rows, the shape of every feature's settings page.
#import "SGPage.h"
#import "SGPreview.h"

@interface SGModRow : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *key;
@property (nonatomic) BOOL defaultOn;
@property (nonatomic) BOOL flag;
@property (nonatomic) BOOL forceOff;
// The setting stored is a hide, and the switch reads the other way round: on shows the thing, off hides it (SGShown).
@property (nonatomic) BOOL inverted;
@property (nonatomic, copy) UIViewController *(^page)(void);
@property (nonatomic, copy) NSString *(^value)(void);
@property (nonatomic, copy) void (^action)(void);
@property (nonatomic, copy) NSString *warning;
@property (nonatomic, copy) void (^changed)(BOOL on);   // after the switch is stored; the page reloads
@property (nonatomic, strong) UIColor *color;   // title, subtitle and symbol, for a warning row
@property (nonatomic, copy) NSString *symbol;
@property (nonatomic, strong) UIImage *image;
// An ⓘ button beside the row's switch, whose tap reads this out under the row's title.
@property (nonatomic, copy) NSString *info;
@property (nonatomic, copy) BOOL (^visible)(void);
// The fixed setting (Core/SGPrefs.h SGLookFixed) that takes this row out of the page: set by SGFixedBy for a row
// whose own key is not the setting (a slider, a colour, a menu).
@property (nonatomic, copy) NSString *fixedBy;
// A choice row's: a line under each name in its list, in the same order, and what runs once one is stored.
@property (nonatomic, copy) NSArray<NSString *> *choiceNotes;
@property (nonatomic, copy) NSString *choiceFooter;   // under a choice row's list
@property (nonatomic, copy) void (^chosen)(NSInteger index);
@property (nonatomic) double minimum, maximum, step;
@property (nonatomic, copy) double (^number)(void);
@property (nonatomic, copy) void (^setNumber)(double value);
@property (nonatomic, copy) NSString *(^format)(double value);
@property (nonatomic, copy) double (^progress)(void);
@property (nonatomic, copy) NSNotificationName refreshOn;
// The key of a switch this row waits on: until it is on, the row is dimmed and cannot be used.
@property (nonatomic, copy) NSString *waitsOn;
// A switch that changes how something looks: its before and after, drawn under it (SGPreview.h, SGWithPreview).
@property (nonatomic, copy) SGPreviewDraw preview;
@end

@interface SGModSection : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSArray<SGModRow *> *rows;
@property (nonatomic, copy) NSString *footer;
@end

@interface SGModPage : SGPage
@property (nonatomic, copy) NSArray<SGModSection *> *sections;
// Rows drawn as Spotify's own settings rows (SGSpotifyStyleCell), full width with no cards or lines between them,
// for a page shown inside Spotify's Settings. Set before the page's view loads.
@property (nonatomic) BOOL spotifyStyle;
// A view over the rows in place of the intro, at its own height and the table's width (Vesper's art). Set before the
// page's view loads.
@property (nonatomic, strong) UIView *headerView;
// A view under the rows in place of the footer's note, at its own height (Vesper's empty state); may change at any time.
@property (nonatomic, strong) UIView *footerView;
- (instancetype)initWithTitle:(NSString *)title intro:(NSString *)intro sections:(NSArray<SGModSection *> *)sections footer:(NSString *)footer;
// Re-reads every row's visible block so rows that come and go on their own appear or leave now.
- (void)refreshVisibility;
@end

// The intro of every page whose switches the hooks read at launch.
extern NSString *const SGRestartNote;

SGModRow *SGSwitchRow(NSString *title, NSString *subtitle, NSString *key);   // on until switched off
// A thing on a screen, named for what it is ("Shuffle"): on shows it, off hides it. `key` is the setting that hides it.
SGModRow *SGShowRow(NSString *title, NSString *subtitle, NSString *key);
// Any switch of a setting that hides or stops something, read the other way round like SGShowRow's.
SGModRow *SGShown(SGModRow *row);
// Off until switched on, for a row that says "Hide ..." itself (scripts/check-style.py holds the two apart).
SGModRow *SGHideRow(NSString *title, NSString *subtitle, NSString *key);
// A switch for something the mod adds rather than takes away: off until it is asked for.
SGModRow *SGOptionRow(NSString *title, NSString *subtitle, NSString *key);
// A switch whose work is not finished: turning it on says so first, and offers the repo.
SGModRow *SGUnstableRow(NSString *title, NSString *subtitle, NSString *key, NSString *warning);
SGModRow *SGFlagRow(NSString *title, NSString *key);   // forces one of Spotify's flags on
SGModRow *SGKillRow(NSString *title, NSString *key);   // forces a flag Spotify ships on off
SGModRow *SGStatRow(NSString *title, NSString *(^value)(void));
SGModRow *SGActionRow(NSString *title, NSString *subtitle, void (^action)(void));
// Red, with a warning symbol: something is wrong and tapping the row says what to do about it.
SGModRow *SGWarningRow(NSString *title, NSString *subtitle, void (^action)(void));
SGModRow *SGPageRow(NSString *title, UIViewController *(^page)(void));
SGModRow *SGChoiceRow(NSString *title, NSString *subtitle, NSString *key, NSArray<NSString *> *choices, NSInteger fallback);
// A title and a value that opens a menu of choices; nothing is stored here, `chosen` does that.
SGModRow *SGMenuRow(NSString *title, NSArray<NSString *> *choices, NSString *(^value)(void), void (^chosen)(NSInteger index));
SGModRow *SGSliderRow(NSString *title, NSString *subtitle, double minimum, double maximum, double step,
                      double (^get)(void), void (^set)(double value), NSString *(^format)(double value));
SGModRow *SGLinkRow(NSString *title, NSString *subtitle, NSString *url);
SGModRow *SGStatActionRow(NSString *title, NSString *subtitle, NSString *(^value)(void), void (^action)(void));
SGModSection *SGSection(NSString *title, NSArray<SGModRow *> *rows);
// The row, left out of its page while `key` is one of Vesper's fixed look settings.
SGModRow *SGFixedBy(SGModRow *row, NSString *key);
SGModSection *SGNotedSection(NSString *title, NSArray<SGModRow *> *rows, NSString *footer);
// Gives a row its leading symbol, drawn on a tile unless the row has a colour of its own.
SGModRow *SGWithSymbol(SGModRow *row, NSString *symbol);
