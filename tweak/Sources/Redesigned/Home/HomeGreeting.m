#import "Home.h"

// A short line over the title that fits the hour (the owner, 13 December 2026: "Late one tonight" after midnight), in
// place of Spotify's "Good evening". Two or three for each part of the day, the day of the year choosing which, so it
// stays the same all that part of the day and changes from one day to the next.
NSString *SGRHomeGreeting(NSDate *date) {
    NSCalendar *calendar = NSCalendar.currentCalendar;
    NSInteger hour = [calendar component:NSCalendarUnitHour fromDate:date];
    NSInteger day = [calendar ordinalityOfUnit:NSCalendarUnitDay inUnit:NSCalendarUnitYear forDate:date];
    NSArray<NSString *> *lines;
    if (hour < 5) lines = @[@"Late one tonight", @"Still up", @"The small hours"];
    else if (hour < 8) lines = @[@"Early start", @"Up with the light", @"Morning, quietly"];
    else if (hour < 12) lines = @[@"Good morning", @"Morning listening", @"A fresh start"];
    else if (hour < 17) lines = @[@"Good afternoon", @"Afternoon set", @"Halfway through the day"];
    else if (hour < 21) lines = @[@"Good evening", @"The evening star is up", @"Evening listening"];
    else lines = @[@"Late evening", @"Night listening", @"Winding down"];
    return lines[(NSUInteger)day % lines.count];
}
