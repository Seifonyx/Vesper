// The lock screen's ordered artwork views and whether moving-artwork downloads run in Low Data Mode.
// iOS 26 and up only.
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "Settings/SGSourcesPage.h"
#import "AnimatedArtwork.h"
#import "Shared/LockScreenArtwork/LockScreenArtwork.h"
#import "Shared/LockScreenLyrics/LockScreenLyrics.h"
#import "Shared/LockScreenLyrics/SGLyricsClip.h"

static NSString *const kStarCanvas = @"canvas";
static NSString *const kStarLyrics = @"lyrics";
static NSString *const kStarFill = @"fill";
static NSString *const kStarDefault = @"default";
static NSString *const kStarColorful = @"colorful";

static BOOL starViewOrderContains(NSString *key) {
    return [SGLockScreenStarViewOrder() containsObject:key];
}

NSArray *SGLockScreenMotionRows(void) {
    if (@available(iOS 26.0, *)) {
        SGLockScreenArtwork();
        SGModRow *star = SGWithSymbol(SGOptionRow(@"Change it with the star", @"Each tap of the star shows the next view",
                                                  SGKeyLockScreenStar), @"star");
        star.changed = ^(BOOL on) {
            if (!on) SGLockScreenStarEnsureView();
        };
        SGModRow *coverSize = SGSliderRow(@"Cover size", @"In the Colourful view",
            0.25, 0.85, 0.05,
            ^double { return SGLockScreenCoverArtworkScale(); },
            ^(double value) { SGSetInt(SGKeyLockScreenCoverArtworkScale, (NSInteger)lround(value * 100)); },
            ^NSString *(double value) { return [NSString stringWithFormat:@"%.0f%%", value * 100]; });
        coverSize.visible = ^BOOL { return starViewOrderContains(kStarColorful); };
        return @[SGLockScreenStarViewsRow(), star, coverSize];
    }
    return @[SGLockScreenArtworkNeedsRow()];
}

NSArray *SGLockScreenMovingRows(void) {
    return @[SGMotionSourcesRow(),
             SGOptionRow(@"Download in Low Data Mode", @"Up to about 7 MB a song", SGKeyMotionLowData)];
}

// A line under each look, in SGLyricsClipCompositionNames' order.
static NSArray<NSString *> *lookNotes(void) {
    return @[
        @"The words large over the whole artwork, each lit as it is sung",
        @"The cover, sharp and rounded, with the line under it",
        @"The cover as a spinning record, the line under it",
        @"The line in a chat bubble beside the cover",
        @"The cover as a tilted instant print, the line written on it",
        @"The cover as a cut-out sticker, the line on a label",
        @"The cover in two tones, the line over it",
    ];
}

NSArray *SGLockScreenLyricsViewRows(void) {
    if (@available(iOS 26.0, *)) {
        SGModRow *lyrics = SGWithSymbol(SGSwitchRow(@"Lyrics view", @"The words over the artwork, one of the views to show",
            SGKeyLockScreenLyricsView), @"quote.bubble");
        lyrics.changed = ^(BOOL on) {
            SGLockScreenStarEnsureView();
            SGLockScreenLyricsExclusivityChanged(SGEnabled(SGKeyLockScreenExclusiveLyrics));
        };
        SGModRow *style = SGChoiceRow(@"Movement", nil, SGKeyLockScreenLyricsStyle, @[@"Still", @"Animated"], SGLyricsClipAnimated);
        style.choiceNotes = @[@"Each line drawn once", @"Words light up as they are sung and the cover moves gently"];
        style.visible = ^BOOL { return SGLockScreenLyricsViewEnabled() && starViewOrderContains(kStarLyrics); };
        SGModRow *look = SGChoiceRow(@"Look", nil, SGKeyLockScreenLyricsLook, SGLyricsClipCompositionNames(), SGLyricsClipWords);
        look.choiceNotes = lookNotes();
        look.visible = style.visible;
        SGModRow *exclusiveLyrics = SGSwitchRow(@"Never show both", @"The line under the title rests while the Lyrics view shows",
            SGKeyLockScreenExclusiveLyrics);
        exclusiveLyrics.changed = ^(BOOL on) { SGLockScreenLyricsExclusivityChanged(on); };
        exclusiveLyrics.visible = ^BOOL { return SGLockScreenLyricsViewEnabled(); };
        return @[lyrics, style, look, exclusiveLyrics];
    }
    return @[];
}

SGModRow *SGLockScreenStarViewsRow(void) {
    SGModRow *row = SGPageRow(@"Views to show", ^UIViewController *{
        NSArray<SGSource *> *views = @[
            [SGSource sourceWithKey:kStarCanvas name:@"Canvas" detail:@"The song's own clip, or the album's moving cover"],
            [SGSource sourceWithKey:kStarLyrics name:@"Lyrics" detail:SGLockScreenLyricsViewEnabled()
                ? @"The words over the blurred cover" : @"Turn on Lyrics view first"],
            [SGSource sourceWithKey:kStarFill name:@"Fill" detail:@"The cover, fading into a blur of itself"],
            [SGSource sourceWithKey:kStarColorful name:@"Colourful" detail:@"The cover over its own moving colours, for every song"],
            [SGSource sourceWithKey:kStarDefault name:@"Default" detail:@"The album cover as iOS shows it"],
        ];
        return SGSourcesPageMakeWithMinimumOnCount(@"Views to show",
            @"The first one a song has is shown. Drag to change the order, or below the line to leave one out.",
            views, ^NSArray<NSString *> *{ return SGLockScreenStarViewOrder(); },
            ^(NSArray<NSString *> *keys) {
                NSArray<NSString *> *order = keys.count ? keys : @[kStarDefault];
                [NSUserDefaults.standardUserDefaults setObject:order forKey:SGKeyLockScreenStarViews];
                SGLockScreenStarEnsureView();
            }, 1);
    });
    row.value = ^NSString *{
        NSArray<NSString *> *current = SGLockScreenAvailableStarViews();
        if (!current.count) return @"Default";
        if (SGHidden(SGKeyLockScreenStar) && current.count > 1) {
            NSString *selected = SGLockScreenCurrentStarView();
            NSUInteger index = selected ? [current indexOfObject:selected] : NSNotFound;
            if (index != NSNotFound)
                return [NSString stringWithFormat:@"%@ (%lu/%lu)", SGLockScreenStarViewName(selected),
                        (unsigned long)index + 1, (unsigned long)current.count];
        }
        NSString *first = SGLockScreenStarViewName(current.firstObject);
        return current.count == 1 ? first : [NSString stringWithFormat:@"%@ +%lu", first, (unsigned long)current.count - 1];
    };
    return SGWithSymbol(row, @"rectangle.on.rectangle");
}

// Below iOS 26 the section stays, with one row that says why there is nothing to pick.
SGModRow *SGLockScreenArtworkNeedsRow(void) {
    return SGStatActionRow(@"Full-screen artwork", nil, ^NSString *{ return @"Needs iOS 26"; }, ^{
        NSString *message = [NSString stringWithFormat:@"This iPhone has iOS %@. The lock screen takes moving artwork "
                                                       @"from apps from iOS 26 on, so the Canvas and Apple Music's animated "
                                                       @"covers and Fill can show there once the iPhone is updated.", UIDevice.currentDevice.systemVersion];
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Needs iOS 26" message:message
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
        [SGTopController() presentViewController:alert animated:YES completion:nil];
    });
}
