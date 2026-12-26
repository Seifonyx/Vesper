#import <UIKit/UIKit.h>
#import "Shared/Performance/SGSwiftWarmup.h"
#import "Core/SGCore.h"
#import "Settings/SGPageStyle.h"
#import "CloseNotice.h"
#import "Diagnostics/SGBlackBox.h"
#import "Diagnostics/SGStutterLog.h"
#import "About.h"

static NSString *closeDate(void) {
    NSDate *date = SGBlackBoxLastDate();
    if (!SGBlackBoxLastReport() || !date) return @"None";
    return [NSDateFormatter localizedStringFromDate:date dateStyle:NSDateFormatterShortStyle timeStyle:NSDateFormatterShortStyle];
}

static void shareReport(UIViewController *over) {
    NSString *report = SGBlackBoxLastReport();
    if (!report.length) return;
    UIActivityViewController *share = [[UIActivityViewController alloc] initWithActivityItems:@[report] applicationActivities:nil];
    share.popoverPresentationController.sourceView = over.view;
    share.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(over.view.bounds), CGRectGetMidY(over.view.bounds), 1, 1);
    [over presentViewController:share animated:YES completion:nil];
}

static UIViewController *reportPage(void) {
    return SGTextLogPage(@"Last unexpected close", ^NSString *{
        return SGBlackBoxLastReport() ?: @"Vesper has not closed unexpectedly since this was added.";
    });
}

void SGOfferCloseLogOnce(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            if (!SGBlackBoxShouldOffer()) return;
            SGBlackBoxMarkOffered();
            NSString *first = [SGBlackBoxLastReport() componentsSeparatedByString:@"\n"].firstObject ?: @"";
            [SGTopController() presentViewController:[[SGCloseNotice alloc] initWithReason:first share:^(UIViewController *under) { shareReport(under); }] animated:YES completion:nil];
        });
    });
}

NSArray<SGModRow *> *SGCloseLogRows(void) {
    SGModRow *close = SGWithSymbol(SGStatActionRow(@"Last unexpected close", nil, ^NSString *{ return closeDate(); }, ^{
        UIViewController *top = SGTopController();
        UINavigationController *navigation = [top isKindOfClass:UINavigationController.class] ? (UINavigationController *)top : top.navigationController;
        if (navigation) [navigation pushViewController:reportPage() animated:YES];
        else [top presentViewController:[[UINavigationController alloc] initWithRootViewController:reportPage()] animated:YES completion:nil];
    }), @"exclamationmark.triangle");
    SGModRow *ask = SGWithSymbol(SGSwitchRow(@"Ask after an unexpected close", @"Offers the log the next time Vesper opens",
                                             SGKeyBlackBoxOffer), @"bell");
    return @[close, ask];
}

NSArray<SGModRow *> *SGMeasuringRows(void) {
    SGModRow *stutter = SGWithSymbol(SGOptionRow(@"Stutter log",
        @"Notes each time the screen holds still. Uses more battery",
        SGKeyStutterLog), @"waveform.path.ecg");
    stutter.changed = ^(BOOL on) {
        [NSNotificationCenter.defaultCenter postNotificationName:SGStutterLogDidChangeNotification object:nil];
    };
    SGModRow *warmup = SGWithSymbol(SGSwitchRow(@"Warm up as Vesper opens",
        @"Gets Spotify's screens ready in the first seconds. Restart to apply",
        SGKeySwiftWarmup), @"flame");
    return @[stutter, warmup];
}
