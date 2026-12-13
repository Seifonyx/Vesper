// Figures that keep still (the owner, 13 December 2026: "times and counts stop jiggling as they change"). In the
// redesign every label whose text is a figure (a time like 2:47 or -1:05:12, a count, a percentage) is drawn with
// fixed-width digits, so a ticking time or a growing count does not shift sideways and a column of them lines up.
// Called from Kit/SGRWords.x's UILabel hooks; nothing else is changed about the label.
#import <UIKit/UIKit.h>

// Whether `text` is a figure in this sense: short, and mostly digits with only : . , % - + / and spaces around them.
BOOL SGRIsFigure(NSString *text);
// Gives `label` fixed-width digits when `text` is a figure (its font, or each font of `attributed`). Returns what to set
// for an attributed text (itself when nothing changes).
void SGRTabularLabel(UILabel *label, NSString *text);
NSAttributedString *SGRTabularText(NSAttributedString *attributed);
