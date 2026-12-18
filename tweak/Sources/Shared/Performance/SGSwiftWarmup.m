// Spotify's screens stuttered the first time each opened, and on 18 December 2026 the stutter log's samples (0.63.0.2)
// showed where: Spotify's own Swift code asking the runtime whether a type conforms to a protocol
// (swift_conformsToProtocol, swift_dynamicCast, swift_getTypeByMangledName), with no Vesper code under them. The runtime
// answers a question it has not been asked before by reading every conformance record of every loaded image, and keeps
// the answer. iOS has those answers worked out ahead for an app it launches (dyld's prebuilt tables); Spotify inside
// LiveContainer is loaded as a library, so it most likely goes without, and each first question reads them all.
//
// Here the questions are asked once, on a background thread as the app opens: every conformance record in the app's own
// images whose type is not generic, its type's metadata made and the runtime asked about it, so the answer is kept before
// a screen needs it. A launch whose warm-up does not finish turns it off (SGSwiftWarmupShouldStart), so a type whose
// set-up crashes cannot crash every launch.
#import <UIKit/UIKit.h>
#import <dlfcn.h>
#import <mach-o/dyld.h>
#import <mach-o/getsect.h>
#import <QuartzCore/QuartzCore.h>
#import "Core/SGCore.h"
#import "SGSwiftWarmup.h"

typedef struct {
    const void *metadata;
    uintptr_t state;
} SGMetadataResponse;
typedef SGMetadataResponse (*SGMetadataAccessor)(uintptr_t request);
typedef const void *(*SGConformsTo)(const void *type, const void *protocol);

static const NSTimeInterval kBudget = 30;

static const void *relativeTarget(const int32_t *field) {
    return *field ? (const char *)field + *field : NULL;
}

// A pointer whose low bit says it points at the pointer (to something in another image) rather than at the thing.
static const void *indirectableTarget(const int32_t *field) {
    int32_t offset = *field;
    if (!offset) return NULL;
    const char *target = (const char *)field + (offset & ~1);
    return (offset & 1) ? *(const void *const *)target : target;
}

BOOL SGSwiftWarmupTakesImage(NSString *path, NSString *bundlePath) {
    if (!path.length || !bundlePath.length) return NO;
    NSString *inside = [bundlePath hasSuffix:@"/"] ? bundlePath : [bundlePath stringByAppendingString:@"/"];
    if (![path hasPrefix:inside]) return NO;
    NSString *name = path.lastPathComponent.lowercaseString;
    return ![name containsString:@"spotifyglass"] && ![name containsString:@"taurus"] && ![name hasSuffix:@".dylib"];
}

SGSwiftWarmupResult SGSwiftWarmupRun(NSString *bundlePath, NSTimeInterval budget) {
    SGSwiftWarmupResult result = {0};
    result.finished = YES;
    SGConformsTo conforms = (SGConformsTo)dlsym(RTLD_DEFAULT, "swift_conformsToProtocol");
    if (!conforms) {
        SGLog(@"warmup: the Swift runtime's swift_conformsToProtocol was not found, nothing done");
        return result;
    }
    CFTimeInterval start = CACurrentMediaTime();
    NSMutableArray<NSString *> *names = [NSMutableArray array];
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    for (uint32_t i = 0; i < _dyld_image_count() && result.finished; i++) {
        const char *cName = _dyld_get_image_name(i);
        NSString *path = cName ? @(cName) : nil;
        if (!SGSwiftWarmupTakesImage(path, bundlePath)) continue;
        unsigned long size = 0;
        const uint8_t *section = getsectiondata((const struct mach_header_64 *)_dyld_get_image_header(i), "__TEXT", "__swift5_proto", &size);
        if (!section || size < sizeof(int32_t)) continue;
        result.images++;
        [names addObject:path.lastPathComponent];
        const int32_t *records = (const int32_t *)section;
        NSUInteger count = size / sizeof(int32_t);
        result.records += count;
        for (NSUInteger k = 0; k < count; k++) {
            if ((k & 511) == 0) {
                if (CACurrentMediaTime() - start > budget) {
                    result.finished = NO;
                    break;
                }
                // Where it was, so a warm-up that never finished can say which record it was on.
                [defaults setObject:[NSString stringWithFormat:@"%@ record %lu of %lu", path.lastPathComponent, (unsigned long)k,
                                     (unsigned long)count] forKey:SGKeySwiftWarmupRunning];
            }
            const int32_t *descriptor = relativeTarget(&records[k]);
            if (!descriptor) { result.other++; continue; }
            const void *protocol = indirectableTarget(&descriptor[0]);
            uint32_t flags = ((const uint32_t *)descriptor)[3];
            unsigned kind = (flags >> 3) & 0x7;           // how the conforming type is named
            if (!protocol || (flags & (1u << 18))) { result.other++; continue; }   // a protocol's own conformance
            const uint32_t *type = NULL;
            if (kind == 0) type = relativeTarget(&descriptor[1]);
            else if (kind == 1) {
                const void *const *slot = relativeTarget(&descriptor[1]);
                type = slot ? *slot : NULL;
            } else {
                result.objc++;   // an Objective-C class: the runtime finds those another way
                continue;
            }
            if (!type) { result.other++; continue; }
            unsigned typeKind = type[0] & 0x1F;           // class 16, struct 17, enum 18
            if (typeKind < 16 || typeKind > 18) { result.other++; continue; }
            if (type[0] & 0x80) { result.generic++; continue; }   // needs its arguments to be made
            SGMetadataAccessor access = (SGMetadataAccessor)relativeTarget((const int32_t *)&type[3]);
            if (!access) { result.other++; continue; }
            const void *metadata = access(0).metadata;
            if (!metadata) { result.failed++; continue; }
            conforms(metadata, protocol);
            result.primed++;
        }
    }
    result.seconds = CACurrentMediaTime() - start;
    SGLog(@"warmup: %lu conformance(s) looked up in %.0f ms (%.0f us each), of %lu record(s) in %@; generic %lu, Objective-C %lu, "
          @"other %lu, no metadata %lu%@",
          (unsigned long)result.primed, result.seconds * 1000, result.primed ? result.seconds * 1e6 / result.primed : 0,
          (unsigned long)result.records, names.count ? [names componentsJoinedByString:@", "] : @"no image",
          (unsigned long)result.generic, (unsigned long)result.objc, (unsigned long)result.other, (unsigned long)result.failed,
          result.finished ? @"" : [NSString stringWithFormat:@"; stopped at the %.0f s limit", budget]);
    return result;
}

// An unfinished warm-up is also what quitting the app in its first seconds leaves, so one is let go; a second in a row,
// as a type whose set-up crashes would leave at every launch, turns it off.
BOOL SGSwiftWarmupShouldStart(void) {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    if (!SGFlag(SGKeySwiftWarmup, YES)) {
        [defaults removeObjectForKey:SGKeySwiftWarmupRunning];
        [defaults removeObjectForKey:SGKeySwiftWarmupUnfinished];
        SGLog(@"warmup: off");
        return NO;
    }
    NSString *unfinished = [defaults stringForKey:SGKeySwiftWarmupRunning];
    if (unfinished.length) {
        NSInteger times = [defaults integerForKey:SGKeySwiftWarmupUnfinished] + 1;
        if (times >= 2) {
            [defaults setBool:NO forKey:SGKeySwiftWarmup];
            [defaults removeObjectForKey:SGKeySwiftWarmupRunning];
            [defaults removeObjectForKey:SGKeySwiftWarmupUnfinished];
            SGLog(@"warmup: turned off, the last %ld did not finish (the last at %@)", (long)times, unfinished);
            return NO;
        }
        [defaults setInteger:times forKey:SGKeySwiftWarmupUnfinished];
        SGLog(@"warmup: the last one did not finish (at %@), running again", unfinished);
    } else {
        [defaults removeObjectForKey:SGKeySwiftWarmupUnfinished];
    }
    [defaults setObject:@"starting" forKey:SGKeySwiftWarmupRunning];
    return YES;
}

// The app Spotify's code is in, from where its player track class was loaded: inside LiveContainer the main bundle may
// be LiveContainer's own. Up to the ".app" the image sits in.
static NSString *spotifyAppPath(void) {
    Class track = NSClassFromString(@"SPTPlayerTrack");
    Dl_info info;
    if (track && dladdr((__bridge const void *)track, &info) && info.dli_fname) {
        NSString *image = @(info.dli_fname);
        NSRange app = [image rangeOfString:@".app/" options:NSBackwardsSearch];
        if (app.location != NSNotFound) return [image substringToIndex:app.location + 4];
    }
    return NSBundle.mainBundle.bundlePath;
}

void SGSwiftWarmupStart(void) {
    if (!SGSwiftWarmupShouldStart()) return;
    NSString *bundlePath = spotifyAppPath();
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        SGSwiftWarmupRun(bundlePath, kBudget);
        [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeySwiftWarmupRunning];
    });
}

// Once the app's images are loaded: on the first turn of the main queue. Not in a harness, which runs it itself.
#ifndef SG_SWIFT_WARMUP_MANUAL
__attribute__((constructor)) static void startWarmup(void) {
    dispatch_async(dispatch_get_main_queue(), ^{ SGSwiftWarmupStart(); });
}
#endif
