// See SGSongCuts.h. The watcher looks at the player ten times a second while the playing song has cuts and is playing,
// and not at all otherwise: SPTPlayerState's position runs on by itself between the player's reports, which come only
// when the song, the context or paused change, so a cut's start cannot be waited for as an event.
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Shared/Player/PlayerState.h"
#import "SGSongCuts.h"

NSString *const SGSongCutsDidChangeNotification = @"SGSongCutsDidChangeNotification";
const double SGSongCutShortest = 0.5;
const NSUInteger SGSongCutsMost = 12;
static NSString *const kTitles = @"spotifyglass.songCuts.titles";   // URI -> "Title · Artist", for the list
// A jump lands this far before a cut's end would have been reached again by a slow seek, and is not repeated sooner.
static const double kJumpQuiet = 0.8;
static const double kEndSlack = 1.0;   // a cut ending this near the song's end runs to the end

NSString *SGSongCutsTime(double seconds) {
    long total = (long)floor(MAX(seconds, 0) + 0.0001);
    long h = total / 3600, m = (total / 60) % 60, s = total % 60;
    return h ? [NSString stringWithFormat:@"%ld:%02ld:%02ld", h, m, s] : [NSString stringWithFormat:@"%ld:%02ld", m, s];
}

NSArray<NSArray<NSNumber *> *> *SGSongCutsTidy(NSArray *cuts, double duration) {
    NSMutableArray<NSArray<NSNumber *> *> *ranges = [NSMutableArray array];
    for (id cut in [cuts isKindOfClass:NSArray.class] ? cuts : @[]) {
        if (![cut isKindOfClass:NSArray.class] || [cut count] != 2) continue;
        id a = cut[0], b = cut[1];
        if (![a isKindOfClass:NSNumber.class] || ![b isKindOfClass:NSNumber.class]) continue;
        double start = MAX(0, MIN([a doubleValue], [b doubleValue])), end = MAX([a doubleValue], [b doubleValue]);
        if (duration > 0) {
            start = MIN(start, duration);
            end = MIN(end, duration);
            if (duration - end < kEndSlack) end = duration;
        }
        if (!isfinite(start) || !isfinite(end) || end - start < SGSongCutShortest) continue;
        [ranges addObject:@[@(start), @(end)]];
    }
    [ranges sortUsingComparator:^NSComparisonResult(NSArray *x, NSArray *y) { return [x[0] compare:y[0]]; }];
    NSMutableArray<NSArray<NSNumber *> *> *joined = [NSMutableArray array];
    for (NSArray<NSNumber *> *range in ranges) {
        NSArray<NSNumber *> *last = joined.lastObject;
        if (last && range[0].doubleValue <= last[1].doubleValue + 0.05) {
            joined[joined.count - 1] = @[last[0], @(MAX(last[1].doubleValue, range[1].doubleValue))];
        } else {
            [joined addObject:range];
        }
    }
    if (joined.count > SGSongCutsMost) [joined removeObjectsInRange:NSMakeRange(SGSongCutsMost, joined.count - SGSongCutsMost)];
    return joined;
}

double SGSongCutsJumpFrom(NSArray<NSArray<NSNumber *> *> *cuts, double position, double duration) {
    double to = -1, at = position;
    // Joined cuts are apart, but a jump can land at the start of the next one: followed along.
    for (NSArray<NSNumber *> *cut in cuts) {
        double start = cut[0].doubleValue, end = cut[1].doubleValue;
        if (at >= start - 0.05 && at < end - 0.25) {
            to = end;
            at = end;
        }
    }
    if (to >= 0 && duration > 0 && duration - to < kEndSlack) to = duration;
    return to;
}

NSString *SGSongCutsDescribe(NSArray<NSArray<NSNumber *> *> *cuts, double duration) {
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    for (NSArray<NSNumber *> *cut in cuts) {
        double start = cut[0].doubleValue, end = cut[1].doubleValue;
        BOOL toEnd = duration > 0 && duration - end < kEndSlack;
        if (start < 0.05 && !toEnd) [parts addObject:[NSString stringWithFormat:@"the start to %@", SGSongCutsTime(end)]];
        else if (toEnd) [parts addObject:[NSString stringWithFormat:@"%@ to the end", SGSongCutsTime(start)]];
        else [parts addObject:[NSString stringWithFormat:@"%@ to %@", SGSongCutsTime(start), SGSongCutsTime(end)]];
    }
    return [parts componentsJoinedByString:@", "];
}

NSDictionary<NSString *, NSArray *> *SGSongCutsAll(void) {
    NSDictionary *all = [NSUserDefaults.standardUserDefaults dictionaryForKey:SGKeySongCuts];
    return [all isKindOfClass:NSDictionary.class] ? all : @{};
}

NSArray<NSArray<NSNumber *> *> *SGSongCutsFor(NSString *uri) {
    if (!uri.length) return @[];
    return SGSongCutsTidy(SGSongCutsAll()[uri], 0);
}

NSString *SGSongCutsTitleFor(NSString *uri) {
    NSDictionary *titles = [NSUserDefaults.standardUserDefaults dictionaryForKey:kTitles];
    NSString *title = [titles[uri] isKindOfClass:NSString.class] ? titles[uri] : nil;
    return title.length ? title : uri;
}

static void rememberTitle(NSString *uri, BOOL keep) {
    NSMutableDictionary *titles = [[NSUserDefaults.standardUserDefaults dictionaryForKey:kTitles] mutableCopy] ?: [NSMutableDictionary dictionary];
    if (!keep) {
        [titles removeObjectForKey:uri];
    } else {
        SPTPlayerTrack *track = SGPlayerState().track;
        if ([SGURIString(track.URI) isEqualToString:uri] && track.trackTitle.length)
            titles[uri] = track.artistName.length ? [NSString stringWithFormat:@"%@ · %@", track.trackTitle, track.artistName] : track.trackTitle;
    }
    [NSUserDefaults.standardUserDefaults setObject:titles forKey:kTitles];
}

static void songCutsChanged(void);

void SGSongCutsSet(NSString *uri, NSArray<NSArray<NSNumber *> *> *cuts, double duration) {
    if (!uri.length) return;
    NSArray *tidy = SGSongCutsTidy(cuts, duration);
    NSMutableDictionary *all = [SGSongCutsAll() mutableCopy];
    if (tidy.count) all[uri] = tidy;
    else [all removeObjectForKey:uri];
    [NSUserDefaults.standardUserDefaults setObject:all forKey:SGKeySongCuts];
    rememberTitle(uri, tidy.count > 0);
    SGLog(@"song cuts: %@ now %@", uri, tidy.count ? SGSongCutsDescribe(tidy, duration) : @"has none");
    [NSNotificationCenter.defaultCenter postNotificationName:SGSongCutsDidChangeNotification object:uri];
    songCutsChanged();
}

#pragma mark - the watcher

@interface SGSongCutsWatcher : NSObject <SGPlayerStateObserver>
@property (nonatomic, strong) NSTimer *timer;
@property (nonatomic, copy) NSString *uri;
@property (nonatomic, copy) NSArray<NSArray<NSNumber *> *> *cuts;
@property (nonatomic) CFTimeInterval lastJump;
@property (nonatomic) NSUInteger jumpsHere;   // jumps that left the position in the same cut: a seek that did not take
@end

@implementation SGSongCutsWatcher

+ (instancetype)shared {
    static SGSongCutsWatcher *watcher;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ watcher = [SGSongCutsWatcher new]; });
    return watcher;
}

- (void)playerStateDidChange:(SPTPlayerState *)state {
    NSString *uri = SGURIString(state.track.URI);
    if (![uri isEqualToString:self.uri]) {
        self.uri = uri;
        self.cuts = SGSongCutsFor(uri);
        self.lastJump = 0;
        self.jumpsHere = 0;
    }
    [self follow:state];
}

- (void)reload {
    self.cuts = SGSongCutsFor(self.uri);
    [self follow:SGPlayerState()];
}

// Looked at only while it can matter: a song with cuts, playing.
- (void)follow:(SPTPlayerState *)state {
    BOOL needed = self.cuts.count && state && !state.isPaused;
    if (needed && !self.timer) {
        self.timer = [NSTimer timerWithTimeInterval:0.1 target:self selector:@selector(tick) userInfo:nil repeats:YES];
        self.timer.tolerance = 0.02;
        [NSRunLoop.mainRunLoop addTimer:self.timer forMode:NSRunLoopCommonModes];
        [self tick];   // a cut from the very start: at once
    } else if (!needed && self.timer) {
        [self.timer invalidate];
        self.timer = nil;
    }
}

- (void)tick {
    SGSongCutsCheckNow();
}

- (NSString *)checkNow {
    SPTPlayerState *state = SGPlayerState();
    if (!state || state.isPaused || !self.cuts.count) return nil;
    if (![SGURIString(state.track.URI) isEqualToString:self.uri]) return nil;
    double position = state.position, duration = state.duration;
    double to = SGSongCutsJumpFrom(self.cuts, position, duration);
    if (to < 0) {
        self.jumpsHere = 0;
        return nil;
    }
    CFTimeInterval now = CACurrentMediaTime();
    if (now - self.lastJump < kJumpQuiet) return nil;
    if (self.jumpsHere >= 3) return nil;   // the player would not move: no endless seeking
    self.lastJump = now;
    self.jumpsHere++;
    id<SPTPlayer> player = SGPlaybackPlayer();
    NSString *what;
    if (duration > 0 && to >= duration) {
        if (state.options.repeatingTrack) {
            double start = SGSongCutsJumpFrom(self.cuts, 0, duration);
            [player seekTo:start >= 0 && start < duration ? start : 0];
            what = [NSString stringWithFormat:@"cut from %@ to the end, the song repeats: back to its start", SGSongCutsTime(position)];
        } else {
            [player skipToNextTrackWithOptions:nil];
            what = [NSString stringWithFormat:@"cut from %@ to the end: the next song", SGSongCutsTime(position)];
        }
    } else {
        [player seekTo:to];
        what = [NSString stringWithFormat:@"jumped from %@ to %@", SGSongCutsTime(position), SGSongCutsTime(to)];
    }
    SGLog(@"song cuts: %@ (%@)", what, state.track.trackTitle ?: self.uri);
    return what;
}

@end

static void songCutsChanged(void) {
    [[SGSongCutsWatcher shared] reload];
}

NSString *SGSongCutsCheckNow(void) {
    return [[SGSongCutsWatcher shared] checkNow];
}

void SGSongCutsStart(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        SGAddPlayerStateObserver([SGSongCutsWatcher shared]);
        NSUInteger songs = SGSongCutsAll().count;
        if (songs) SGLog(@"song cuts: %lu song(s) have parts cut", (unsigned long)songs);
    });
}

// At launch, once the main queue turns. Not in a harness, which starts it itself.
#ifndef SG_SONGCUTS_MANUAL
__attribute__((constructor)) static void startSongCuts(void) {
    dispatch_async(dispatch_get_main_queue(), ^{ SGSongCutsStart(); });
}
#endif
