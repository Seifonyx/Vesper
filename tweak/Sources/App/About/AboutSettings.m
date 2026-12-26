#import "Core/SGCore.h"
#import "Settings/SGPageStyle.h"
#import "Settings/SGModPage.h"
#import "Settings/SGVesperArt.h"
#import "About.h"
#import "Report.h"
#import "App/TestRunner/TestRunner.h"
#import "Relaunch.h"
#import "App/Onboarding/Onboarding.h"
#import "Shared/AutoMix/AutoMix.h"
#import "Shared/Flags/Flags.h"
#import "App/WhatsNew.h"

static void resetAll(void) {
    SGAutoMixRestorePreferences();
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    NSUInteger removed = 0;
    for (NSString *key in [store persistentDomainForName:NSBundle.mainBundle.bundleIdentifier].allKeys) {
        if (![key hasPrefix:@"spotifyglass."]) continue;
        [store removeObjectForKey:key];
        removed++;
    }
    [store setBool:YES forKey:SGKeyStock];
    SGLog(@"reset: removed %lu keys", (unsigned long)removed);
    SGRestartSpotify();
}

static void confirmReset(void) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Reset all settings?"
                                                                  message:@"Spotify restarts as it came, with every one of Vesper's settings off and your tab bar layout gone. Spotify's own settings stay."
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Reset and restart" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) { resetAll(); }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [SGTopController() presentViewController:alert animated:YES completion:nil];
}

static void clearStorage(void) {
    NSURL *caches = [NSFileManager.defaultManager URLsForDirectory:NSCachesDirectory inDomains:NSUserDomainMask].firstObject;
    if (!caches) {
        SGLog(@"storage: cache directory is unavailable");
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Nothing was cleared"
                                                                       message:@"Vesper could not find where it keeps them."
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        [SGTopController() presentViewController:alert animated:YES completion:nil];
        return;
    }

    NSArray<NSString *> *relativePaths = @[
        @"spoti.pw/Motion", @"spoti.pw/Lyrics", @"spoti.pw/LockArtwork", @"spoti.pw/Translations",
        @"spoti.pw/AutoEq/INDEX.md", @"spoti.pw/AdBlock/live-config.txt",
    ];
    NSMutableArray<NSString *> *failures = [NSMutableArray array];
    NSUInteger removed = 0;
    NSFileManager *files = NSFileManager.defaultManager;
    for (NSString *relativePath in relativePaths) {
        NSURL *url = caches;
        for (NSString *component in [relativePath componentsSeparatedByString:@"/"])
            url = [url URLByAppendingPathComponent:component];
        if (![files fileExistsAtPath:url.path]) continue;
        NSError *error = nil;
        if ([files removeItemAtURL:url error:&error]) removed++;
        else {
            [failures addObject:[NSString stringWithFormat:@"%@: %@", relativePath, error.localizedDescription ?: @"unknown error"]];
            SGLog(@"storage: could not remove %@ (%@)", relativePath, error);
        }
    }

    NSString *message = failures.count
        ? [NSString stringWithFormat:@"Removed %lu. These could not be removed:\n%@",
           (unsigned long)removed, [failures componentsJoinedByString:@"\n"]]
        : [NSString stringWithFormat:@"Removed %lu. Your downloads and settings stay as they were.",
           (unsigned long)removed];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:failures.count ? @"Some are still here" : @"Cleared"
                                                                   message:message
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [SGTopController() presentViewController:alert animated:YES completion:nil];
}

static void confirmClearStorage(void) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Clear saved artwork and lyrics?"
                                                                  message:@"The covers, clips, lyrics and translations Vesper keeps are removed. Your downloads, settings and imported files stay."
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Clear" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        clearStorage();
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [SGTopController() presentViewController:alert animated:YES completion:nil];
}

// The GitHub token the test runner's channel uses (App/TestRunner/TestChannel.m): pasted here, kept in the Keychain.
static void askForTestToken(void) {
    BOOL set = SGTestChannelToken() != nil;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Test channel token"
        message:set ? @"A token is set. Paste a new one to replace it, or remove it."
                    : @"Paste the fine-grained GitHub token made for the Vesper-tests repository (contents: read and write)."
        preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = @"github_pat_...";
        field.secureTextEntry = YES;
        field.autocorrectionType = UITextAutocorrectionTypeNo;
        field.autocapitalizationType = UITextAutocapitalizationTypeNone;
    }];
    __weak UIAlertController *weakAlert = alert;
    [alert addAction:[UIAlertAction actionWithTitle:@"Save" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *token = weakAlert.textFields.firstObject.text;
        if (token.length) SGTestChannelSetToken(token);
    }]];
    if (set) {
        [alert addAction:[UIAlertAction actionWithTitle:@"Remove" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
            SGTestChannelSetToken(@"");
        }]];
    }
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [SGTopController() presentViewController:alert animated:YES completion:nil];
}

static SGModRow *withSymbol(SGModRow *row, NSString *symbol) {
    row.symbol = symbol;
    return row;
}

// For the developer's phone: test builds, the test channel and what they measure. Shown once Test builds has been on or a
// token is kept here, or after seven taps on the version (as iOS and Android keep theirs), so nobody else meets it.
#define SGKeyDeveloper @"spotifyglass.developer"

static BOOL developer(void) {
    if (SGFlag(SGKeyDeveloper, NO)) return YES;
    if (!SGFlag(SGKeyUpdateTestBuilds, NO) && !SGTestChannelToken().length) return NO;
    SGSetEnabled(SGKeyDeveloper, YES);
    return YES;
}

static UIViewController *advancedPage(void) {
    NSMutableArray<SGModSection *> *sections = [NSMutableArray array];
    [sections addObject:SGSection(@"Spotify's hidden features", @[
        withSymbol(SGPageRow(@"Labs", ^UIViewController *{ return SGLabsPage(); }), @"testtube.2"),
        withSymbol(SGPageRow(@"All flags", ^UIViewController *{ return SGAllFlagsPage(); }), @"flag"),
    ])];
    [sections addObject:SGNotedSection(@"If something goes wrong",
        [@[withSymbol(SGPageRow(@"Device logs", ^UIViewController *{ return SGDeviceLogsPage(); }), @"list.bullet.rectangle")]
            arrayByAddingObjectsFromArray:SGCloseLogRows()], @"Kept on this iPhone. Nothing is sent unless you share it.")];
    NSMutableArray<SGModRow *> *install = [NSMutableArray array];
    // In LiveContainer: the folder's libraries signed again here, as its list does, for a library left unsigned.
    if (SGCanRelaunch() && SGTweakLibraries(NO).count) {
        [install addObject:withSymbol(SGActionRow(@"Repair Vesper and restart", @"Signs Vesper's files again, then opens Spotify", ^{
            SGSignTweaksAndRestart(SGTweakLibraries(NO));
        }), @"signature")];
    }
    [install addObject:withSymbol(SGHideRow(@"Hide the lock screen alert", @"The notice that the lock screen cannot open this copy", SGKeyHideSigningWarning), @"lock.slash")];
    [sections addObject:SGSection(@"This install", install)];
    if (developer()) {
        [sections addObject:SGSection(@"For the developer", [@[
            withSymbol(SGHideRow(@"Test builds", @"Also install builds still being tested", SGKeyUpdateTestBuilds), @"hammer"),
            withSymbol(SGActionRow(@"Test channel token", nil, ^{ askForTestToken(); }), @"key"),
        ] arrayByAddingObjectsFromArray:SGMeasuringRows()])];
    }
    return [[SGModPage alloc] initWithTitle:@"Advanced" intro:nil sections:sections footer:nil];
}

// Vesper's version, its updates, help, a backup of the settings, and what is behind it all under Advanced.
UIViewController *SGAboutPage(void) {
    SGModRow *reset = withSymbol(SGActionRow(@"Reset all settings", nil, ^{ confirmReset(); }), @"trash");
    reset.color = SGRed();
    SGModRow *clear = withSymbol(SGActionRow(@"Clear saved artwork and lyrics", @"They download again as you listen", ^{ confirmClearStorage(); }), @"externaldrive");
    clear.color = SGRed();
    NSString *spotify = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"unknown";

    __block NSUInteger taps = 0;
    SGModRow *version = withSymbol(SGStatActionRow(@"Version", nil, ^NSString *{ return @(SG_VERSION); }, ^{
        if (++taps == 7 && !developer()) {
            SGSetEnabled(SGKeyDeveloper, YES);
            SGLog(@"about: the developer's settings are shown in Advanced");
            UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, @"Developer settings shown in Advanced");
        }
    }), @"info.circle");
    __block BOOL checking = NO;
    SGModRow *update = withSymbol(SGStatActionRow(@"Updates", nil, ^NSString *{
        NSString *newer = SGUpdateVersion();
        if (newer) return [@"Install " stringByAppendingString:newer];
        return checking ? @"Checking…" : @"Up to date";
    }, ^{
        if (SGUpdateVersion()) {
            SGUpdateInstall();
            return;
        }
        checking = YES;
        __block id watch = [NSNotificationCenter.defaultCenter addObserverForName:SGUpdateCheckedNotification object:nil
                                                                            queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
            checking = NO;
            [NSNotificationCenter.defaultCenter removeObserver:watch];
        }];
        SGCheckForUpdate();
    }), @"arrow.down.circle");
    update.refreshOn = SGUpdateCheckedNotification;

    NSMutableArray<SGModSection *> *sections = [NSMutableArray array];
    [sections addObject:SGSection(nil, @[
        version, update,
        withSymbol(SGActionRow(@"What's new", nil, ^{ SGShowWhatsNewAgain(); }), @"list.star"),
        withSymbol(SGStatRow(@"Spotify", ^NSString *{ return spotify; }), @"music.note"),
    ])];
    // Send a report: the log and the setup, straight to the developer (Report.x), in place of a phone test.
    [sections addObject:SGSection(@"Help", @[
        withSymbol(SGActionRow(@"Send a report", @"Your log and settings, so something odd can be fixed", ^{ SGShowReport(nil, nil); }), @"paperplane"),
        withSymbol(SGActionRow(@"Welcome tour", nil, ^{ SGShowOnboarding(); }), @"map"),
        withSymbol(SGLinkRow(@"Taurus on Discord", @"The project Vesper is built on", SGDiscordURL), @"bubble.left.and.bubble.right"),
    ])];
    SGModRow *appIcon = SGAppIconRow();
    if (appIcon) [sections addObject:SGSection(nil, @[withSymbol(appIcon, @"app")])];
    [sections addObject:SGSection(@"Backup", @[
        withSymbol(SGActionRow(@"Export settings", nil, ^{ SGExportSettings(); }), @"square.and.arrow.up"),
        withSymbol(SGActionRow(@"Import settings", nil, ^{ SGImportSettings(); }), @"square.and.arrow.down"),
    ])];
    [sections addObject:SGSection(nil, @[
        withSymbol(SGPageRow(@"Advanced", ^UIViewController *{ return advancedPage(); }), @"wrench.and.screwdriver"),
        withSymbol(SGPageRow(@"Licences", ^UIViewController *{ return SGLicensesPage(); }), @"doc.text"),
    ])];
    [sections addObject:SGSection(nil, @[clear, reset])];

    SGModPage *page = [[SGModPage alloc] initWithTitle:@"About Vesper" intro:nil sections:sections
        footer:@"Vesper, built on Taurus by samj, natasha and arnaupq.\nContributor: @Pulse-Ice (EeveeImmersive) · Bug fixes: @darkit\n"
               @"Local Canvas, 8D audio, Flashlight sync and 3D Themes: Taurus 2 by useriscoolb"];
    // Vesper's pixel player over the build's details: the page is Vesper's own.
    page.headerView = SGVesperArtHeader(SGVesperArtListening, UIScreen.mainScreen.bounds.size.width);
    SGLog(@"identity: About shows Vesper's pixel player over its rows");
    return page;
}
