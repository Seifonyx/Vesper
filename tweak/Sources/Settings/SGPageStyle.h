#import <UIKit/UIKit.h>
#import "SGSheetStyle.h"

UIColor *SGGrey(void);
UIColor *SGIconColor(void);     // a row icon's light grey
UIColor *SGChevronColor(void);  // a row's chevron
UIColor *SGGreen(void);
// Vesper's accent (starlight; Spotify's green, which the recolouring turns starlight, where none is set), for a tick.
UIColor *SGAccentMark(void);
// A foreground that reads on SGAccentMark, black or white by its brightness.
UIColor *SGOnAccent(void);
UIColor *SGRed(void);
UIColor *SGPageBackground(void);
UIColor *SGCardBackground(void);
UIFont *SGTitleFont(void);
UIFont *SGSubtitleFont(void);
// Takes the 13pt and 11pt fonts off Spotify's own settings list, once, so the pages match it.
void SGAdoptFonts(UIView *list, UIView *exclude);

UIImageView *SGSymbolView(NSString *name, CGFloat size, UIImageSymbolWeight weight, CGFloat box);
// A row's leading icon: the symbol alone, in SGIconColor, in a 24pt box (no tile behind it).
UIImage *SGTileImage(NSString *symbol);
// A grey note in a wrapper view, for a table header or footer; SGFitNote sizes it to its text.
UIView *SGNote(NSString *text);
void SGFitNote(UITableView *table, UIView *wrapper, CGFloat top, CGFloat bottom);
// The now playing bar and the tab bar float over the content, so a page insets itself under them.
void SGInsetForBars(UITableView *table);
// How far up from the bottom of `view`'s window the now playing bar and the tab bar reach (0 when neither shows).
CGFloat SGBarsHeight(UIView *view);

extern const CGFloat SGSectionHeaderHeight;
extern const CGFloat SGSectionGap;   // above a section with no header, so its card does not touch the one before
void SGFillCell(UITableViewCell *cell, NSString *title, NSString *subtitle, UIColor *color, NSString *symbolName);
UIView *SGSectionHeader(UITableView *table, NSString *title);
UIView *SGSectionFooter(UITableView *table, NSString *text);
CGFloat SGSectionFooterHeight(UITableView *table, NSString *text);
UITableViewCell *SGDequeueCell(UITableView *table, NSString *identifier);
// A text field on a page, drawn one way: graphite, the field corner, white text, a quiet grey placeholder, `symbol` at its
// start (nil: a small margin).
void SGStyleField(UITextField *field, NSString *placeholder, NSString *symbol);

void SGOpenURL(NSString *url);
extern NSString *const SGRepoURL;
extern NSString *const SGDiscordURL;
// The controller on top of the key window, through whatever is presented over it.
UIViewController *SGTopController(void);

void SGPresentDark(UIViewController *vc);

// Spotify's own settings rows, for TaurusX's section on its Settings page: its fonts as SGSpotifyLookFrom reads them
// off its list (the system's until then), its grey, and a row, icon and heading drawn the way it draws them.
UIFont *SGSpotifyTitleFont(void);      // a row's title (20pt on the phone on 2 December)
UIFont *SGSpotifySubtitleFont(void);   // a row's second line and its value (17pt)
UIFont *SGSpotifyHeadingFont(void);    // a section's heading: the title's font, bold and a little larger
UIColor *SGSpotifyGrey(void);          // #B3B3B3
// Reads the fonts off `list`'s labels, leaving out those inside `exclude`; YES the time it finds them.
BOOL SGSpotifyLookFrom(UIView *list, UIView *exclude);
void SGSpotifyStyleCell(UITableViewCell *cell);   // a row of SGFillCell's, in Spotify's fonts, greys and margins
UIImage *SGSpotifyIcon(NSString *symbol);         // a plain icon, tinted white by the row
extern const CGFloat SGSpotifySectionHeaderHeight;
UIView *SGSpotifySectionHeader(UITableView *table, NSString *title);
