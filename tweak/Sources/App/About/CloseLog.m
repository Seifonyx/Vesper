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
    return SGTextLogPage(@"Last Unexpected Close", ^NSString *{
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

NSArray<SGModRow *> *SGDiagnosticsRows(void) {
    SGModRow *close = SGWithSymbol(SGStatActionRow(@"Last unexpected close", nil, ^NSString *{ return closeDate(); }, ^{
        UIViewController *top = SGTopController();
        UINavigationController *navigation = [top isKindOfClass:UINavigationController.class] ? (UINavigationController *)top : top.navigationController;
        if (navigation) [navigation pushViewController:reportPage() animated:YES];
        else [top presentViewController:[[UINavigationController alloc] initWithRootViewController:reportPage()] animated:YES completion:nil];
    }), @"exclamationmark.triangle");
    SGModRow *ask = SGWithSymbol(SGSwitchRow(@"Ask after an unexpected close", @"Offers the log from just before, once, the next time Vesper opens",
                                             SGKeyBlackBoxOffer), @"bell");
    SGModRow *stutter = SGWithSymbol(SGOptionRow(@"Stutter log",
        @"Notes in Device logs each time the screen holds still for a tenth of a second or more, and the view laid out then. Uses more battery while on",
        SGKeyStutterLog), @"waveform.path.ecg");
    stutter.changed = ^(BOOL on) {
        [NSNotificationCenter.defaultCenter postNotificationName:SGStutterLogDidChangeNotification object:nil];
    };
    SGModRow *warmup = SGWithSymbol(SGSwitchRow(@"Warm up as Vesper opens",
        @"Gets Spotify's screens ready in the background in Vesper's first seconds, so they hold still less the first time they open. Restart to apply",
        SGKeySwiftWarmup), @"flame");
    return @[close, ask, stutter, warmup];
}
