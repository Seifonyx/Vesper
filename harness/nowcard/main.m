// The Now card at the top of Vesper's page (App/NowCard.m), with four rows as the page gives it (Audio Lab, Lyrics,
// Lock Screen, AutoMix). Checks:
//   1 a heading "Now", then one line per row in order, each its page's icon, name and what it is set to, a chevron
//   2 the card is as tall as its lines; the lines share its width, a rule between them and none under the last
//   3 a long value ends inside the line (before the chevron), never over the name
//   4 a tap on the second line sends that line, whose row opens its page; a value that changes shows after refresh
// The screen is kept. Logs "nowcard checks: n of 4 right -- PASS".
#import <UIKit/UIKit.h>
#import "Settings/SGModPage.h"
#import "App/NowCard.h"

void SGLogMessage(NSString *message) { NSLog(@"[harness] tweak: %@", message); }
UIColor *SGGrey(void) { return [UIColor colorWithWhite:0.6 alpha:1]; }
UIColor *SGCardBackground(void) { return [UIColor colorWithRed:0x1B / 255.0 green:0x1D / 255.0 blue:0x22 / 255.0 alpha:1]; }

@implementation SGModRow
@end

static NSUInteger checks, failures;

static void check(BOOL right, NSString *what) {
    checks++;
    if (!right) failures++;
    NSLog(@"[harness] check %lu %@ -- %@", (unsigned long)checks, what, right ? @"ok" : @"WRONG");
}

static SGModRow *row(NSString *title, NSString *symbol, NSString *value) {
    SGModRow *r = [SGModRow new];
    r.title = title;
    r.symbol = symbol;
    __block NSString *said = value;
    r.value = ^NSString *{ return said; };
    r.page = ^UIViewController *{ UIViewController *page = [UIViewController new]; page.title = title; return page; };
    return r;
}

static NSString *lyricsValue = @"LRCLIB +2";

@interface HarnessDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) SGNowLine *tapped;
@end

@implementation HarnessDelegate {
    SGNowCard *_card;
    NSArray<SGModRow *> *_rows;
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [UIViewController new];
    UIView *root = self.window.rootViewController.view;
    root.backgroundColor = UIColor.blackColor;
    [self.window makeKeyAndVisible];
    SGModRow *lyrics = row(@"Lyrics", @"text.quote", nil);
    lyrics.value = ^NSString *{ return lyricsValue; };
    _rows = @[row(@"Audio Lab", @"slider.horizontal.3", @"Boost +6.0 dB, Speed 1× and a very long list of effects that runs on"),
              lyrics, row(@"Lock Screen", @"lock.iphone", @"Lyrics"), row(@"AutoMix", @"arrow.triangle.merge", @"Off")];
    _card = [[SGNowCard alloc] initWithRows:_rows target:self action:@selector(open:)];
    _card.frame = CGRectMake(16, 120, root.bounds.size.width - 32, _card.height);
    [root addSubview:_card];
    [_card layoutIfNeeded];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ [self runChecks]; });
    return YES;
}

- (void)open:(SGNowLine *)line {
    self.tapped = line;
}

static NSArray<UILabel *> *labelsIn(UIView *view) {
    NSMutableArray<UILabel *> *labels = [NSMutableArray array];
    for (UIView *sub in view.subviews) if ([sub isKindOfClass:UILabel.class]) [labels addObject:(UILabel *)sub];
    return labels;
}

- (void)runChecks {
    // 1 heading and lines
    UILabel *head = labelsIn(_card).firstObject;
    BOOL order = _card.lines.count == 4;
    NSMutableArray<NSString *> *said = [NSMutableArray array];
    BOOL parts = YES;
    for (NSUInteger i = 0; i < _card.lines.count; i++) {
        SGNowLine *line = _card.lines[i];
        order &= line.row == _rows[i];
        NSArray<UILabel *> *labels = labelsIn(line);
        NSUInteger images = 0;
        for (UIView *sub in line.subviews) if ([sub isKindOfClass:UIImageView.class] && ((UIImageView *)sub).image) images++;
        parts &= labels.count == 2 && images == 2 && [labels[0].text isEqualToString:_rows[i].title] && [line.valueLabel.text isEqualToString:_rows[i].value()];
        [said addObject:[NSString stringWithFormat:@"%@ \"%@\"", labels.firstObject.text, line.valueLabel.text]];
    }
    check([head.text isEqualToString:@"Now"] && order && parts,
          [NSString stringWithFormat:@"lines: heading \"%@\", %@", head.text, [said componentsJoinedByString:@", "]]);

    // 2 heights and rules
    SGNowLine *last = _card.lines.lastObject;
    BOOL tall = fabs(CGRectGetMaxY(last.frame) + 4 - _card.bounds.size.height) < 0.5;
    BOOL wide = YES, rules = YES;
    for (SGNowLine *line in _card.lines) {
        wide &= fabs(line.frame.size.width - _card.bounds.size.width) < 0.5 && line.frame.size.height >= 44;
        UIView *rule = nil;
        for (UIView *sub in line.subviews) if (![sub isKindOfClass:UILabel.class] && ![sub isKindOfClass:UIImageView.class]) rule = sub;
        rules &= line == last ? (rule.hidden || !rule) : (rule && !rule.hidden && rule.frame.size.height <= 1);
    }
    check(tall && wide && rules, [NSString stringWithFormat:@"layout: card %.0f pt tall, last line ends at %.0f, lines full width and 44 pt or more %d, rules between %d",
                                                            _card.bounds.size.height, CGRectGetMaxY(last.frame), wide, rules]);

    // 3 a long value stays in its line
    SGNowLine *first = _card.lines.firstObject;
    UILabel *name = labelsIn(first).firstObject;
    UIImageView *chevron = nil;
    for (UIView *sub in first.subviews) if ([sub isKindOfClass:UIImageView.class]) chevron = (UIImageView *)sub;
    BOOL fits = CGRectGetMinX(first.valueLabel.frame) >= CGRectGetMaxX(name.frame) && CGRectGetMaxX(first.valueLabel.frame) <= CGRectGetMinX(chevron.frame);
    check(fits, [NSString stringWithFormat:@"long value: name ends %.0f, value %@, chevron from %.0f",
                                           CGRectGetMaxX(name.frame), NSStringFromCGRect(first.valueLabel.frame), CGRectGetMinX(chevron.frame)]);

    // 4 tap and refresh
    [_card.lines[1] sendActionsForControlEvents:UIControlEventTouchUpInside];
    UIViewController *page = self.tapped.row.page();
    lyricsValue = @"Musixmatch";
    [_card refresh];
    check(self.tapped == _card.lines[1] && [page.title isEqualToString:@"Lyrics"] && [_card.lines[1].valueLabel.text isEqualToString:@"Musixmatch"]
          && [_card.lines[1].accessibilityLabel isEqualToString:@"Lyrics, Musixmatch"],
          [NSString stringWithFormat:@"tap: line \"%@\" sent, opens \"%@\"; after a change it says \"%@\" (\"%@\")", self.tapped.row.title, page.title,
                                     _card.lines[1].valueLabel.text, _card.lines[1].accessibilityLabel]);
    NSLog(@"[harness] keep the screenshot");
    NSLog(@"[harness] nowcard checks: %lu of %lu right -- %@", (unsigned long)(checks - failures), (unsigned long)checks,
          failures || checks != 4 ? @"FAIL" : @"PASS");
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(HarnessDelegate.class));
    }
}
