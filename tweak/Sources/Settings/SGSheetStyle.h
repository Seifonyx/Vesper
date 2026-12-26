#import <UIKit/UIKit.h>

// Vesper's one set of parts (26 December 2026: the owner approved one look for the whole app, "completed and
// harmonized"): its colours, its lettering, its two buttons and its pop-ups. Every page and sheet of Vesper's takes
// them from here (or from SGPageStyle.h, which is built on it); scripts/check-style.sh stops a build that brings a
// colour, a text size or a corner of its own.

UIColor *SGStarlight(void);     // #A6BBED: a main button, a switch that is on, a tick
UIColor *SGOnStarlight(void);   // #0F1C3C: text on it
UIColor *SGGraphite(void);      // #1B1D22: cards and pop-ups (clear of the near blacks SGRAmoled.x paints black)
UIColor *SGGraphiteRaised(void);  // #292C33: a field or a card on graphite
UIColor *SGQuietGrey(void);     // #8E8E96: a second line, a note, a heading

extern const CGFloat SGCornerCard;    // 18: a card
extern const CGFloat SGCornerField;   // 12: a search or text field, a picture
extern const CGFloat SGCornerSheet;   // 28: a pop-up

// Vesper's lettering: the system's serif, New York, bold. Titles only.
UIFont *SGDisplayFont(CGFloat size);
extern const CGFloat SGPageTitleSize;    // 30
extern const CGFloat SGSheetTitleSize;   // 26
extern const CGFloat SGSheetBarTitleSize;   // 19: the title in a pop-up's bar
extern const CGFloat SGEmptyTitleSize;   // 22

// A pop-up's title, in Vesper's lettering, on as many lines as it needs.
UILabel *SGSheetTitle(NSString *text);
// A pop-up's buttons: the main one starlight, the other plain white text under it. Both are capsules, 50 pt tall.
extern const CGFloat SGSheetButtonHeight;
UIButton *SGSheetMainButton(NSString *title);
UIButton *SGSheetPlainButton(NSString *title);
// Puts another title on one of them (a configured button keeps its own beside setTitle:'s).
void SGSheetSetTitle(UIButton *button, NSString *title);
// Graphite, dark, with the grabber and the one corner; call it as the pop-up is made.
void SGStyleSheet(UIViewController *sheet);
// The same for a pop-up with a bar at its top (a form, a list): its title in Vesper's lettering, its buttons starlight.
void SGStyleSheetBar(UINavigationController *sheet);
