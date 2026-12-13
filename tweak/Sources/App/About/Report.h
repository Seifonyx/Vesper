// Send a report (the owner, 13 December 2026: "one button in About that packs the log and your setup into a file you can
// send me when something breaks, instead of a phone test"). A sheet asks what happened, and whether to add the screen it
// was opened over and a screen recording; Send writes one text file (this build, the iPhone and iOS, the look, every
// one of Vesper's settings that is a switch or a choice, the screen's views, and the log since Spotify opened) and sends
// it with its pictures to the developer's private repository through the test channel (App/TestRunner) when a token is
// set, else hands the files to the share sheet. Nothing from the Spotify account goes in: settings whose names speak of
// tokens, accounts or passwords are left out, as is any long text.
//
// Shaking the iPhone opens it over whatever is on screen, with that screen ready to add, while Shake to report is on
// (on by default with Test builds on).
#import <UIKit/UIKit.h>

#define SGKeyShakeToReport @"spotifyglass.report.shake"

// Opens the sheet. `screen`: a picture of the screen to offer with it (nil from About: no screen to add); `tree` its views.
void SGShowReport(UIImage *screen, NSString *tree);
// The report's text as it would be written now, for the harness. `what` is the owner's words.
NSString *SGReportText(NSString *what, NSString *tree);
