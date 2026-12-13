#import "ReportText.h"

// A setting worth sending: a switch, a number or a short word, under a name that is not about an account.
BOOL SGReportKeyIsPrivate(NSString *key) {
    NSString *lower = key.lowercaseString;
    for (NSString *word in @[@"token", @"password", @"secret", @"session", @"cookie", @"auth", @"account", @"email", @"user",
                             @"login", @"credential", @"apikey", @"api_key", @"soulseek"])
        if ([lower containsString:word]) return YES;
    return NO;
}

NSString *SGReportSettingsText(NSDictionary *all) {
    NSMutableArray<NSString *> *lines = [NSMutableArray array];
    for (NSString *key in [all.allKeys sortedArrayUsingSelector:@selector(compare:)]) {
        if (![key hasPrefix:@"spotifyglass."] || SGReportKeyIsPrivate(key)) continue;
        id value = all[key];
        NSString *shown = nil;
        if ([value isKindOfClass:NSNumber.class]) shown = [value stringValue];
        else if ([value isKindOfClass:NSString.class] && [value length] <= 60) shown = [NSString stringWithFormat:@"\"%@\"", value];
        else if ([value isKindOfClass:NSArray.class]) shown = [NSString stringWithFormat:@"(%lu items)", (unsigned long)[value count]];
        if (shown) [lines addObject:[NSString stringWithFormat:@"%@ = %@", [key substringFromIndex:13], shown]];
    }
    return [lines componentsJoinedByString:@"\n"];
}
