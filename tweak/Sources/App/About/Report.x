#import <UIKit/UIKit.h>
#import <sys/utsname.h>
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "Settings/SGRestartBar.h"
#import "Diagnostics/Diagnostics.h"
#import "Diagnostics/SGBlackBox.h"
#import "App/TestRunner/TestRunner.h"
#import "About.h"
#import "Relaunch.h"
#import "Report.h"
#import "ReportText.h"

#define SGKeyReportAddScreen @"spotifyglass.report.addScreen"
#define SGKeyReportAddRecording @"spotifyglass.report.addRecording"

static NSDate *sg_opened;            // when this launch began, near enough: the tweak's load
static const NSUInteger kLogLines = 900;
static __weak UIViewController *sg_sheet;   // the report sheet while it is up

#pragma mark - what goes in

static NSString *deviceModel(void) {
    struct utsname name;
    uname(&name);
    return @(name.machine);
}

static NSString *logSinceOpened(void) {
    NSString *since = SGBlackBoxStamp(sg_opened ?: [NSDate dateWithTimeIntervalSinceNow:-3600]);
    return SGBlackBoxTail(SGLogContents(), since, kLogLines) ?: @"";
}

NSString *SGReportText(NSString *what, NSString *tree) {
    NSMutableString *text = [NSMutableString string];
    NSDateFormatter *format = [NSDateFormatter new];
    format.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    format.dateFormat = @"yyyy-MM-dd HH:mm:ss ZZZZZ";
    NSString *spotify = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"?";
    [text appendFormat:@"== Vesper report, %@\n", [format stringFromDate:NSDate.date]];
    [text appendFormat:@"Vesper %s, Spotify %@, %@ on iOS %@\n", SG_VERSION, spotify, deviceModel(), UIDevice.currentDevice.systemVersion];
    [text appendFormat:@"Look: %@. LiveContainer: %@. Open for %.0f s.\n", SGRedesignedUI() ? @"Redesigned" : @"Native",
                       SGCanRelaunch() ? @"yes" : @"no", -[sg_opened timeIntervalSinceNow]];
    [text appendFormat:@"\n== What happened\n%@\n", what.length ? what : @"(nothing written)"];
    NSDate *closed = SGBlackBoxLastDate();
    if (closed && -closed.timeIntervalSinceNow < 24 * 3600 && SGBlackBoxLastReport().length)
        [text appendFormat:@"\n== The last unexpected close\n%@\n", SGBlackBoxLastReport()];
    [text appendFormat:@"\n== Settings\n%@\n", SGReportSettingsText(NSUserDefaults.standardUserDefaults.dictionaryRepresentation)];
    if (tree.length) [text appendFormat:@"\n== The screen\n%@\n", tree];
    [text appendFormat:@"\n== Log since Spotify opened\n%@\n", logSinceOpened()];
    return text;
}

#pragma mark - the sheet

@interface SGReportPage : SGModPage <UITextViewDelegate>
@property (nonatomic, strong) UIImage *screen;
@property (nonatomic, copy) NSString *tree;
@end

@implementation SGReportPage {
    UIView *_card;
    UITextView *_words;
    UILabel *_placeholder;
    UIImageView *_thumbnail;
}

- (void)viewDidLoad {
    self.hidesBigTitle = YES;   // the pop-up's bar has it
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 190)];
    _card = [UIView new];
    _card.backgroundColor = SGCardBackground();
    _card.layer.cornerRadius = SGCornerCard;
    _card.layer.cornerCurve = kCACornerCurveContinuous;
    [header addSubview:_card];
    _words = [UITextView new];
    _words.backgroundColor = UIColor.clearColor;
    _words.textColor = UIColor.whiteColor;
    _words.tintColor = SGStarlight();
    _words.font = SGTitleFont();
    _words.delegate = self;
    _words.accessibilityLabel = @"What happened";
    _words.textContainerInset = UIEdgeInsetsMake(12, 10, 12, 10);
    [_card addSubview:_words];
    _placeholder = [UILabel new];
    _placeholder.text = @"What happened, and where? (you can leave this empty)";
    _placeholder.textColor = SGGrey();
    _placeholder.font = _words.font;
    _placeholder.numberOfLines = 2;
    [_card addSubview:_placeholder];
    if (self.screen) {
        _thumbnail = [[UIImageView alloc] initWithImage:self.screen];
        _thumbnail.contentMode = UIViewContentModeScaleAspectFill;
        _thumbnail.clipsToBounds = YES;
        _thumbnail.layer.cornerRadius = 6;
        _thumbnail.layer.borderWidth = 1;
        _thumbnail.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.15].CGColor;
        _thumbnail.isAccessibilityElement = YES;
        _thumbnail.accessibilityLabel = @"The screen you were on";
        [_card addSubview:_thumbnail];
    }
    self.headerView = header;
    [super viewDidLoad];
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
                                                                                          target:self action:@selector(close)];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat width = self.tableView.bounds.size.width, side = self.tableView.layoutMargins.left;
    UIView *header = self.tableView.tableHeaderView;
    if (header.bounds.size.width != width) {
        header.frame = CGRectMake(0, 0, width, 190);
        self.tableView.tableHeaderView = header;
    }
    _card.frame = CGRectMake(side, 16, width - 2 * side, 160);
    CGFloat thumbWidth = _thumbnail ? 72 : 0;
    _thumbnail.frame = CGRectMake(_card.bounds.size.width - thumbWidth - 12, 12, thumbWidth, 136);
    _words.frame = CGRectMake(0, 0, _card.bounds.size.width - (thumbWidth ? thumbWidth + 12 : 0), 160);
    _placeholder.frame = CGRectMake(15, 12, _words.bounds.size.width - 30, 44);
}

- (void)textViewDidChange:(UITextView *)view {
    _placeholder.hidden = view.text.length > 0;
}

- (void)close {
    [self.view endEditing:YES];
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)send {
    [self.view endEditing:YES];
    NSString *what = _words.text ?: @"";
    BOOL addScreen = self.screen && SGFlag(SGKeyReportAddScreen, YES);
    BOOL addRecording = SGFlag(SGKeyReportAddRecording, NO);
    UIImage *screen = addScreen ? self.screen : nil;
    NSString *tree = addScreen ? self.tree : nil;
    BOOL channel = SGTestChannelToken().length > 0;
    UIAlertController *wait = [UIAlertController alertControllerWithTitle:addRecording ? @"Pick the recording" : @"Sending…"
                                                                  message:addRecording ? @"Choose the screen recording to add, then the report goes." : nil
                                                           preferredStyle:UIAlertControllerStyleAlert];
    __weak SGReportPage *weakSelf = self;
    void (^write)(void) = ^{
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
            NSDateFormatter *format = [NSDateFormatter new];
            format.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
            format.dateFormat = @"yyyyMMdd-HHmmss";
            NSString *base = [@"report-" stringByAppendingString:[format stringFromDate:NSDate.date]];
            NSString *folder = SGTestResultsFolder();
            NSString *path = [folder stringByAppendingPathComponent:[base stringByAppendingPathExtension:@"txt"]];
            NSMutableArray<NSURL *> *files = [NSMutableArray array];
            NSString *text = SGReportText(what, tree);
            if (screen) {
                NSString *shot = [folder stringByAppendingPathComponent:[base stringByAppendingString:@"-shot-1.jpg"]];
                [UIImageJPEGRepresentation(screen, 0.8) writeToFile:shot atomically:YES];
                [files addObject:[NSURL fileURLWithPath:shot]];
            }
            if (addRecording) {
                // Kept with its own kind's extension (SGTestVideoKeep): AVFoundation tells a movie by its name.
                NSURL *picked = SGTestVideoPickRecording([folder stringByAppendingPathComponent:[base stringByAppendingString:@"-picked"]], 300);
                NSURL *small = [NSURL fileURLWithPath:[folder stringByAppendingPathComponent:[base stringByAppendingString:@"-recording-1.mp4"]]];
                double seconds = 0;
                NSString *why = nil;
                if (picked && SGTestVideoShrink(picked, small, 40ull * 1024 * 1024, &seconds, &why)) {
                    [files addObject:small];
                    text = [text stringByAppendingFormat:@"\n== A screen recording of %.0f s is beside this report.\n", seconds];
                } else {
                    text = [text stringByAppendingFormat:@"\n== No screen recording was added%@.\n",
                            picked ? [NSString stringWithFormat:@" (it could not be made smaller: %@)", why] : @""];
                }
                if (picked) [NSFileManager.defaultManager removeItemAtURL:picked error:nil];
            }
            [text writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:nil];
            [files insertObject:[NSURL fileURLWithPath:path] atIndex:0];
            SGLog(@"report: written, %lu files (screen %@, recording %@, %lu characters)", (unsigned long)files.count,
                  screen ? @"yes" : @"no", files.count > (screen ? 2 : 1) ? @"yes" : @"no", (unsigned long)text.length);
            dispatch_async(dispatch_get_main_queue(), ^{
                [weakSelf sendFiles:files path:path channel:channel waiting:wait];
            });
        });
    };
    [self presentViewController:wait animated:YES completion:write];
}

- (void)sendFiles:(NSArray<NSURL *> *)files path:(NSString *)path channel:(BOOL)channel waiting:(UIAlertController *)wait {
    if (!channel) {
        [wait dismissViewControllerAnimated:YES completion:^{
            UIActivityViewController *share = [[UIActivityViewController alloc] initWithActivityItems:files applicationActivities:nil];
            share.popoverPresentationController.sourceView = self.view;
            share.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1);
            [self presentViewController:share animated:YES completion:nil];
            SGLog(@"report: handed to the share sheet (no test channel token)");
        }];
        return;
    }
    wait.title = @"Sending…";
    wait.message = nil;
    SGTestChannelSendReport(path, ^(BOOL sent, NSString *why) {
        SGLog(@"report: %@", sent ? @"sent" : [@"not sent: " stringByAppendingString:why ?: @"?"]);
        [wait dismissViewControllerAnimated:YES completion:^{
            UIAlertController *result = [UIAlertController
                alertControllerWithTitle:sent ? @"Report sent" : @"Not sent"
                                 message:sent ? @"Thanks. It's with the developer now." : [NSString stringWithFormat:@"%@. You can share it instead.", why.capitalizedString ?: @"It did not go"]
                          preferredStyle:UIAlertControllerStyleAlert];
            if (sent) {
                [result addAction:[UIAlertAction actionWithTitle:@"Done" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) { [self close]; }]];
            } else {
                [result addAction:[UIAlertAction actionWithTitle:@"Share" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
                    [self sendFiles:files path:path channel:NO waiting:[UIAlertController alertControllerWithTitle:nil message:nil preferredStyle:UIAlertControllerStyleAlert]];
                }]];
                [result addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
            }
            [self presentViewController:result animated:YES completion:nil];
        }];
    });
}

@end

static BOOL sheetUp(void) {
    return sg_sheet.viewIfLoaded.window != nil;
}

void SGShowReport(UIImage *screen, NSString *tree) {
    if (sheetUp()) return;
    SGLiveSetting(SGKeyReportAddScreen);
    SGLiveSetting(SGKeyReportAddRecording);
    SGLiveSetting(SGKeyShakeToReport);
    BOOL channel = SGTestChannelToken().length > 0;
    NSMutableArray<SGModRow *> *add = [NSMutableArray array];
    if (screen) [add addObject:SGWithSymbol(SGSwitchRow(@"The screen you were on", @"A picture of it and how it's built", SGKeyReportAddScreen), @"iphone")];
    [add addObject:SGWithSymbol(SGOptionRow(@"A screen recording", @"Pick one from Photos as you send", SGKeyReportAddRecording), @"record.circle")];
    __block __weak SGReportPage *page = nil;
    SGModRow *send = SGWithSymbol(SGActionRow(channel ? @"Send report" : @"Share report",
                                              channel ? @"Straight to the developer" : @"Choose where it goes", ^{ [page send]; }),
                                  channel ? @"paperplane" : @"square.and.arrow.up");
    SGModRow *shake = SGWithSymbol(SGSwitchRow(@"Shake to report", @"Shake your iPhone on any screen to open this", SGKeyShakeToReport), @"iphone.radiowaves.left.and.right");
    shake.defaultOn = SGFlag(SGKeyUpdateTestBuilds, NO);
    SGReportPage *made = [[SGReportPage alloc] initWithTitle:@"Send a report" intro:nil sections:@[
        SGSection(@"Add", add),
        SGNotedSection(nil, @[send], @"It holds this build, your iPhone model and iOS version, Vesper's settings and its log "
                                       @"since Spotify opened. Nothing from your Spotify account."),
        SGSection(nil, @[shake]),
    ] footer:nil];
    page = made;
    made.screen = screen;
    made.tree = tree;
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:made];
    SGStyleSheetBar(nav);
    UIViewController *top = SGTopController();
    if (!top) return;
    sg_sheet = nav;
    [top presentViewController:nav animated:YES completion:nil];
    SGLog(@"report: sheet opened%@ (%@)", screen ? @" over a screen" : @"", channel ? @"test channel" : @"share sheet");
}

#pragma mark - shake to report

static UIImage *pictureOfScreen(UIWindow *window) {
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithBounds:window.bounds];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [window drawViewHierarchyInRect:window.bounds afterScreenUpdates:NO];
    }];
}

%hook UIWindow
- (void)motionEnded:(UIEventSubtype)motion withEvent:(UIEvent *)event {
    %orig;
    if (motion != UIEventSubtypeMotionShake || !self.isKeyWindow || sheetUp()) return;
    if (!SGFlag(SGKeyShakeToReport, SGFlag(SGKeyUpdateTestBuilds, NO))) return;
    static NSDate *last;
    if (last && -last.timeIntervalSinceNow < 2) return;
    last = NSDate.date;
    UIImage *screen = pictureOfScreen(self);
    NSString *tree = SGScreenTree();
    SGLog(@"report: shake, the screen kept (%.0fx%.0f, %lu characters of views)", screen.size.width, screen.size.height, (unsigned long)tree.length);
    SGShowReport(screen, tree);
}
%end

%ctor {
    sg_opened = NSDate.date;
    %init;
}
