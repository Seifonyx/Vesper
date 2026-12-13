// What a report says of the settings (App/About/Report.x): Vesper's own (spotifyglass.) switches, numbers and short
// words, one a line, and never anything under a name about an account, a token or a password.
#import <Foundation/Foundation.h>

BOOL SGReportKeyIsPrivate(NSString *key);
// `all` is the app's defaults (NSUserDefaults' dictionaryRepresentation); the lines are sorted by name.
NSString *SGReportSettingsText(NSDictionary *all);
