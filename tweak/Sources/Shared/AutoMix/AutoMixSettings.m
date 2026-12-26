#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "AutoMix.h"

static SGModRow *contextRow(NSString *title, NSString *key) {
    SGModRow *row = SGSwitchRow(title, nil, key);
    row.waitsOn = SGKeyAutoMix;
    row.changed = ^(BOOL on) { SGAutoMixSettingsChanged(); };
    return row;
}

static NSString *configLines(void) {
    NSURL *caches = [NSFileManager.defaultManager URLsForDirectory:NSCachesDirectory inDomains:NSUserDomainMask].firstObject;
    NSURL *file = [[caches URLByAppendingPathComponent:@"spoti.pw/AdBlock" isDirectory:YES] URLByAppendingPathComponent:@"live-config.txt"];
    NSString *text = [NSString stringWithContentsOfURL:file encoding:NSUTF8StringEncoding error:nil];
    if (!text.length) return @"Nothing recorded yet: Spoof Premium is off, or Spotify has sent nothing since you opened it.";
    NSMutableArray<NSString *> *lines = [NSMutableArray array];
    for (NSString *line in [text componentsSeparatedByString:@"\n"]) {
        NSString *lower = line.lowercaseString;
        if (![lower containsString:@"crossfade"] && ![lower containsString:@"automix"] && ![lower containsString:@"gapless"]) continue;
        [lines addObject:line];
    }
    return lines.count ? [lines componentsJoinedByString:@"\n"] : @"Spotify sent nothing about crossfade or AutoMix.";
}

UIViewController *SGAutoMixSettingsPage(void) {
    SGModRow *enabled = SGOptionRow(@"AutoMix", @"Songs blend into each other", SGKeyAutoMix);
    enabled.changed = ^(BOOL on) { SGAutoMixSettingsChanged(); };
    SGModRow *style = SGChoiceRow(@"Style", nil, SGKeyAutoMixStyle, @[@"Smart blend", @"Crossfade"], 0);
    style.choiceNotes = @[@"Spotify's own mix where there is one, a crossfade for the rest",
                          @"A crossfade of the length you choose"];
    style.waitsOn = SGKeyAutoMix;
    style.chosen = ^(NSInteger index) { SGAutoMixSettingsChanged(); };
    SGModRow *length = SGSliderRow(@"Crossfade length", @"For songs Spotify has no mix for, too",
                                   1, 12, 1, ^double { return SGAutoMixBlendSeconds(); }, ^(double value) {
        SGSetInt(SGKeyAutoMixLength, (NSInteger)llround(value)); SGAutoMixSettingsChanged();
    }, ^NSString *(double value) { return [NSString stringWithFormat:@"%.0f s", value]; });
    length.waitsOn = SGKeyAutoMix;
    SGModRow *status = SGStatRow(@"Current playback", ^NSString *{ return SGAutoMixStatus(); });
    status.refreshOn = SGAutoMixStatusDidChangeNotification;
    SGModRow *last = SGStatRow(@"Last track change", ^NSString *{
        return SGAutoMixLastTransition() ?: @"None yet";
    });
    last.refreshOn = SGAutoMixStatusDidChangeNotification;
    SGModRow *apply = SGActionRow(@"Use it now", @"This style and length for what's playing", ^{
        BOOL applied = SGAutoMixApplyCurrentPlayback();
        UIViewController *top = SGTopController();
        if (!top || top.presentedViewController) return;
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:applied ? @"AutoMix is on for what's playing" : @"AutoMix is waiting"
                                                                      message:applied ? @"Smart blend uses Spotify's own mix when there is one, and crossfades when there is not." : SGAutoMixStatus()
                                                               preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
        [top presentViewController:alert animated:YES completion:nil];
    });
    apply.waitsOn = SGKeyAutoMix;
    SGModRow *preview = SGActionRow(@"Preview next transition", @"Jump to the last 15 seconds of this song", ^{
        BOOL started = SGAutoMixPreviewTransition();
        UIViewController *top = SGTopController();
        if (!top || top.presentedViewController) return;
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:started ? @"Preview started" : @"Can't preview yet"
                                                                      message:started ? @"The song jumps to its last 15 seconds. Listen for the next one to fade in."
                                                                                    : @"Play a playlist or album on this iPhone, with a song after this one."
                                                               preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
        [top presentViewController:alert animated:YES completion:nil];
    });
    preview.waitsOn = SGKeyAutoMix;
    SGModRow *details = SGStatActionRow(@"Transition details", @"What Spotify sent for this song", nil, ^{
        UIViewController *top = SGTopController();
        if (!top || top.presentedViewController) return;
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Transition details"
                                                                      message:SGAutoMixTransitionDetails() preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
        [top presentViewController:alert animated:YES completion:nil];
    });
    SGModRow *config = SGStatActionRow(@"Spotify's own settings", @"What Spotify sent about crossfade and AutoMix", nil, ^{
        UIViewController *top = SGTopController();
        if (!top || top.presentedViewController) return;
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Spotify's own settings"
                                                                      message:configLines() preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
        [top presentViewController:alert animated:YES completion:nil];
    });
    return [[SGModPage alloc] initWithTitle:@"AutoMix"
                                      intro:@"Restart Spotify, then play a playlist or an album."
                                   sections:@[
        SGSection(nil, @[enabled, style, length]),
        SGNotedSection(@"Apply to", @[
            contextRow(@"Playlists", SGKeyAutoMixPlaylists), contextRow(@"Albums", SGKeyAutoMixAlbums),
            contextRow(@"Liked Songs", SGKeyAutoMixLikedSongs), contextRow(@"Artists and radio", SGKeyAutoMixRadio),
            contextRow(@"Queued songs", SGKeyAutoMixQueue), contextRow(@"Autoplay", SGKeyAutoMixAutoplay),
            contextRow(@"No repeat songs", SGKeyAutoMixAvoidRepeats),
        ], @"Other playback keeps Spotify's own settings. Podcasts, audiobooks, local files and ads are left alone."),
        SGSection(@"Try it", @[apply, preview]),
        SGSection(@"Status", @[status, last, details, config]),
    ] footer:@"Songs Spotify has no mix for are crossfaded. On another device, that device's own sound applies."];
}