// Vesper's home screen widget, fed: on every change of track or of playing and paused, the title, the artist and a
// small copy of the cover go to the widget (WidgetBridge.swift) and it draws again. Its buttons are the Live Activity's
// intents (LiveActivity.x acts on them whether or not the Live Activity is on). Either look; iOS 17 and later.
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/SGLastTrack.h"

API_AVAILABLE(ios(17.0))
@interface SGWidgetBridge : NSObject
+ (void)updateWithTitle:(NSString *)title artist:(NSString *)artist paused:(BOOL)paused artwork:(NSData *)artwork;
@end

@interface SGNowPlayingWidgetFeed : NSObject <SGPlayerStateObserver>
@end

@implementation SGNowPlayingWidgetFeed {
    NSString *_sent;
}

// The cover at 300 points' worth of pixels: enough for the widget's largest, small enough for its memory.
static NSData *smallCover(UIImage *image) {
    if (!image) return nil;
    CGFloat side = 300;
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = 1;
    UIImage *small = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(side, side) format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [image drawInRect:CGRectMake(0, 0, side, side)];
    }];
    return UIImageJPEGRepresentation(small, 0.8);
}

- (void)playerStateDidChange:(SPTPlayerState *)state {
    if (@available(iOS 17.0, *)) {
        SGShownTrack *track = SGShownTrackNow();
        if (!track.title.length) return;
        BOOL paused = state.isPaused || !track.current;
        NSString *key = [NSString stringWithFormat:@"%@|%d", track.uri, paused];
        if ([key isEqualToString:_sent]) return;
        BOOL newTrack = ![[_sent componentsSeparatedByString:@"|"].firstObject isEqualToString:track.uri];
        _sent = key;
        NSString *title = track.title, *artist = track.artist ?: @"";
        if (!newTrack) {
            [SGWidgetBridge updateWithTitle:title artist:artist paused:paused artwork:nil];
            return;
        }
        SGShownTrackArtwork(track, ^(UIImage *image) {
            NSData *cover = smallCover(image);
            [SGWidgetBridge updateWithTitle:title artist:artist paused:paused artwork:cover];
            SGLog(@"widget: %@ by %@ (%@), cover %@", title, artist, paused ? @"paused" : @"playing",
                  cover ? [NSString stringWithFormat:@"%lu KB", (unsigned long)cover.length / 1024] : @"none");
        });
    }
}

@end

__attribute__((constructor)) static void feedWidget(void) {
    if (@available(iOS 17.0, *)) {
        if (!NSClassFromString(@"SGWidgetBridge")) return;
        static SGNowPlayingWidgetFeed *feed;
        feed = [SGNowPlayingWidgetFeed new];
        dispatch_async(dispatch_get_main_queue(), ^{ SGAddPlayerStateObserver(feed); });
    }
}
