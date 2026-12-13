// Search in Vesper's settings (App/ModSettings.x builds the index and shows what matches): a row matches when every
// word of the query is in its title, its line, its info or the name of the section it sits in, in any order, case or
// accent, a word also matching the other words people use for it (colour and color, dark and AMOLED...).
#import <Foundation/Foundation.h>
#import "Settings/SGModPage.h"

// The word and the other words it stands for.
NSArray<NSString *> *SGSettingsSearchWords(NSString *word);
BOOL SGSettingsSearchMatches(NSString *query, SGModRow *row, NSString *place);
