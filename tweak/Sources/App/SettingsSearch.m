#import "SettingsSearch.h"

// Other words people use for what the rows say: a query word matches when the word or one of these does.
NSArray<NSString *> *SGSettingsSearchWords(NSString *word) {
    static NSDictionary<NSString *, NSArray<NSString *> *> *also;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        also = @{
            @"color": @[@"colour"], @"colour": @[@"color"], @"colors": @[@"colours"], @"colours": @[@"colors"],
            @"gray": @[@"grey"], @"grey": @[@"gray"],
            @"dark": @[@"amoled", @"black"], @"black": @[@"amoled"], @"oled": @[@"amoled"],
            @"remove": @[@"hide"], @"hidden": @[@"hide"], @"declutter": @[@"hide"],
            @"ad": @[@"ads"], @"advert": @[@"ads"], @"adverts": @[@"ads"], @"upsells": @[@"upsell", @"ads"],
            @"vibration": @[@"haptic", @"vibrations"], @"vibrate": @[@"haptic", @"vibrations"], @"haptics": @[@"vibrations"],
            @"eq": @[@"equaliser", @"equalizer", @"audio lab"], @"equalizer": @[@"equaliser", @"audio lab"], @"equaliser": @[@"audio lab"],
            @"sound": @[@"audio"], @"volume": @[@"audio", @"boost"],
            @"lockscreen": @[@"lock screen"], @"island": @[@"live activity"], @"dynamic": @[@"live activity"],
            @"font": @[@"type", @"typeface"], @"fonts": @[@"type"], @"theme": @[@"look", @"3d"], @"icons": @[@"icon"],
            @"navbar": @[@"tab bar"], @"tabs": @[@"tab"], @"miniplayer": @[@"mini player", @"now playing"],
            @"karaoke": @[@"sing"], @"lyric": @[@"lyrics"], @"words": @[@"lyrics"],
            @"download": @[@"offline"], @"offline": @[@"download"], @"update": @[@"version"],
        };
    });
    return [@[word] arrayByAddingObjectsFromArray:also[word] ?: @[]];
}

// Every word of the query is somewhere in the row's title, line or place (in any order, any case or accent).
BOOL SGSettingsSearchMatches(NSString *query, SGModRow *row, NSString *place) {
    NSString *text = [NSString stringWithFormat:@"%@ %@ %@ %@", row.title ?: @"", row.subtitle ?: @"", place ?: @"", row.info ?: @""];
    if (row.inverted) text = [text stringByAppendingString:@" hide show"];
    for (NSString *raw in [query.lowercaseString componentsSeparatedByCharactersInSet:NSCharacterSet.whitespaceCharacterSet]) {
        if (!raw.length) continue;
        BOOL found = NO;
        for (NSString *word in SGSettingsSearchWords(raw)) {
            if ([text rangeOfString:word options:NSCaseInsensitiveSearch | NSDiacriticInsensitiveSearch].location != NSNotFound) { found = YES; break; }
        }
        if (!found) return NO;
    }
    return YES;
}
