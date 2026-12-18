#import <Foundation/Foundation.h>

// Spotify's Swift conformances looked up once at launch, on a background thread (SGSwiftWarmup.m).
#define SGKeySwiftWarmup @"spotifyglass.performance.warmup"
#define SGKeySwiftWarmupRunning @"spotifyglass.performance.warmupRunning"
#define SGKeySwiftWarmupUnfinished @"spotifyglass.performance.warmupUnfinished"

typedef struct {
    NSUInteger images, records, primed, generic, objc, other, failed;
    double seconds;
    BOOL finished;   // NO when the time ran out first
} SGSwiftWarmupResult;

// Which images are warmed: the app's own (its binary and frameworks), not Vesper's libraries.
BOOL SGSwiftWarmupTakesImage(NSString *path, NSString *bundlePath);
// The work itself, on the calling thread, for at most `budget` seconds; `bundlePath` picks the images. Logs as it goes.
SGSwiftWarmupResult SGSwiftWarmupRun(NSString *bundlePath, NSTimeInterval budget);
// Whether to run at this launch: the switch on, and not two launches in a row whose warm-up did not finish (as it would
// not if a type's set-up crashed: then the switch is turned off and the log says where). Marks this one as running.
BOOL SGSwiftWarmupShouldStart(void);
void SGSwiftWarmupStart(void);
